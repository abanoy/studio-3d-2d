"""Optional isolated OpenRemix job. Preflight is CPU/file-only; --run opts into GPU execution."""
import argparse, ctypes, hashlib, json, os, struct, subprocess, sys, time, uuid
from pathlib import Path

ROOT=Path(__file__).resolve().parent

def digest(path):
    # Streaming SHA-256 supports the owner's Python 3.10 without a system update.
    checksum=hashlib.sha256()
    with path.open('rb') as stream:
        for block in iter(lambda:stream.read(1024*1024),b''):
            checksum.update(block)
    return checksum.hexdigest()

def preflight(helper, runtime, manifest):
    if os.name!='nt' or struct.calcsize('P')!=8:raise ValueError('Windows x64 process required')
    if not helper.is_file():raise ValueError('helper is absent')
    pin=json.loads(manifest.read_text())
    if digest(helper)!=pin['helper_sha256']:raise ValueError('helper hash differs from reviewed build')
    for name,expected in pin['runtime_dlls'].items():
        p=runtime/name
        if not p.is_file() or digest(p)!=expected:raise ValueError('runtime file missing or wrong pinned version: '+name)
    return dict(files_verified=True,backend_available='untested',scope='CPU file/hash checks only; GPU support and driver untested',runtime_commit=pin['commit'],api='0.1003.0')

class Job:
    """Windows job kills ONLY its assigned owned process tree on closure."""
    def __init__(self, process):
        from ctypes import wintypes as w
        class Basic(ctypes.Structure):
            _fields_=[('process_time',ctypes.c_int64),('job_time',ctypes.c_int64),('flags',w.DWORD),('min_ws',ctypes.c_size_t),('max_ws',ctypes.c_size_t),('active',w.DWORD),('affinity',ctypes.c_size_t),('priority',w.DWORD),('scheduling',w.DWORD)]
        class IO(ctypes.Structure):_fields_=[(n,ctypes.c_uint64) for n in ('read_ops','write_ops','other_ops','read_bytes','write_bytes','other_bytes')]
        class Extended(ctypes.Structure):_fields_=[('basic',Basic),('io',IO),('process_mem',ctypes.c_size_t),('job_mem',ctypes.c_size_t),('peak_process',ctypes.c_size_t),('peak_job',ctypes.c_size_t)]
        self.k=ctypes.WinDLL('kernel32',use_last_error=True)
        self.k.CreateJobObjectW.argtypes=[ctypes.c_void_p,w.LPCWSTR];self.k.CreateJobObjectW.restype=w.HANDLE
        self.k.SetInformationJobObject.argtypes=[w.HANDLE,ctypes.c_int,ctypes.c_void_p,w.DWORD];self.k.SetInformationJobObject.restype=w.BOOL
        self.k.AssignProcessToJobObject.argtypes=[w.HANDLE,w.HANDLE];self.k.AssignProcessToJobObject.restype=w.BOOL
        self.k.CloseHandle.argtypes=[w.HANDLE];self.k.CloseHandle.restype=w.BOOL
        self.handle=self.k.CreateJobObjectW(None,None)
        info=Extended();info.basic.flags=0x2000 # JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE
        if not self.handle or not self.k.SetInformationJobObject(self.handle,9,ctypes.byref(info),ctypes.sizeof(info)) or not self.k.AssignProcessToJobObject(self.handle,int(process._handle)):
            self.close();process.kill();process.wait();raise OSError('cannot isolate owned renderer process')
    def close(self):
        if self.handle:self.k.CloseHandle(self.handle);self.handle=None

def render(helper,runtime,scene,output_root,frames,timeout,manifest):
    status=preflight(helper,runtime,manifest)
    with scene.open('rb') as f:header=f.read(32)
    if len(header)!=32 or header[:8]!=b'HASRTX01':raise ValueError('snapshot version mismatch')
    generation=struct.unpack_from('<Q',header,8)[0]
    width,height=struct.unpack_from('<II',header,16)
    validation=subprocess.run([str(helper),'--validate',str(scene)],capture_output=True,text=True,timeout=20)
    if validation.returncode:raise ValueError(validation.stderr)
    job_root=output_root/('job-'+uuid.uuid4().hex);job_root.mkdir(parents=True)
    output=job_root/'image.bmp';cancel=job_root/'cancel';started=time.monotonic()
    env=os.environ.copy();env['REMIX_CONFIG_DIR']=str(job_root/'profile')
    # Fresh job cwd/profile prevents reading or writing an owner's existing profile.
    process=None;job=None
    try:
        with (job_root/'helper.log').open('w') as log:
            process=subprocess.Popen([str(helper),'--render',str(scene),str(runtime/'remix.dll'),str(output),str(frames),str(cancel),'I_ACCEPT_UNTESTED_GPU_EXECUTION'],cwd=job_root,env=env,stdout=log,stderr=log,creationflags=subprocess.CREATE_NEW_PROCESS_GROUP|subprocess.CREATE_NO_WINDOW)
            job=Job(process)
            while process.poll() is None:
                if cancel.exists() or time.monotonic()-started>timeout:
                    cancel.touch();raise TimeoutError('job cancelled or timed out; owned process tree will close')
                time.sleep(.2)
            if process.returncode:raise RuntimeError('renderer refused; inspect '+str(job_root/'helper.log'))
        receipt=json.loads(Path(str(output)+'.json').read_text())
        if receipt.get('generation')!=generation or receipt.get('active_backend')!='pathtrace':raise ValueError('stale generation or non-pathtrace output refused')
        if receipt.get('output_width')!=width or receipt.get('output_height')!=height or not 0<receipt.get('presented_width',0)<=16384 or not 0<receipt.get('presented_height',0)<=16384:raise ValueError('receipt dimensions mismatch')
        data=output.read_bytes()
        if len(data)!=54+width*height*4 or data[:2]!=b'BM' or struct.unpack_from('<I',data,10)[0]!=54 or struct.unpack_from('<IiiHHI',data,14)!=(40,width,-height,1,32,0):raise ValueError('unexpected BMP layout/dimensions')
        if any(a!=255 for a in data[57::4]):raise ValueError('nonopaque output refused')
        status.update(completed=True,generation=generation,image=str(output),seconds=time.monotonic()-started,qualification='Runtime executed on this machine; image quality, RTX2060, performance and HAS parity require separate checks')
        (job_root/'result.json').write_text(json.dumps(status,indent=2));return status
    finally:
        if job:job.close()
        if process and process.poll() is None:process.kill();process.wait(timeout=10)

def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('--runtime-root',type=Path,required=True);p.add_argument('--helper',type=Path,default=ROOT/'has-openremix.exe');p.add_argument('--manifest',type=Path,default=ROOT/'runtime-pin.json');p.add_argument('--scene',type=Path,default=ROOT/'fixtures'/'neutral-room.hasrtx');p.add_argument('--output-root',type=Path,default=ROOT/'results');p.add_argument('--frames',type=int,default=64);p.add_argument('--timeout',type=int,default=600);p.add_argument('--run',action='store_true');a=p.parse_args()
    if not 1<=a.frames<=4096 or not 1<=a.timeout<=600:p.error('frames 1..4096; timeout 1..600 seconds')
    args=[x.resolve() for x in (a.helper,a.runtime_root,a.scene,a.output_root,a.manifest)]
    helper,runtime,scene,output,manifest=args
    try:
        result=render(helper,runtime,scene,output,a.frames,a.timeout,manifest) if a.run else preflight(helper,runtime,manifest)
        print(json.dumps(result,indent=2));return 0
    except (Exception,KeyboardInterrupt) as e:print(json.dumps(dict(available=False,completed=False,error=str(e))),file=sys.stderr);return 3

if __name__=='__main__':sys.exit(main())
