"""Final diagnostic PE cases, including full 20k pending/reset guards. CPU only."""
import concurrent.futures,hashlib,json,os,re,subprocess,time
from pathlib import Path
root=Path(__file__).resolve().parents[1];helper=root/'build/has-openremix-prep-diag-v3.exe';mock=root/'build/cpu-prep-diag-v3.dll';scene=root/'fixtures/neutral-room.hasrtx'
folder=root/'evidence/CPU_ONLY_PREP_DIAG_V3_FINAL';folder.mkdir(exist_ok=True)
def run(case):
 mode,expected,submitted,max_ready,transitions=case
 output=folder/(mode+'_CPU_MOCK_NOT_A_RENDER.bmp');receipt=Path(str(output)+'.json');cancel=folder/(mode+'.cancel');cleanup=folder/(mode+'.cleanup')
 for p in (output,receipt,cancel,cleanup):p.unlink(missing_ok=True)
 env=os.environ.copy();env.update(HAS_MOCK_MODE=mode,HAS_MOCK_LOG=str(cleanup));start=time.monotonic()
 result=subprocess.run([str(helper),'--render',str(scene),str(mock),str(output),'3',str(cancel),'I_ACCEPT_UNTESTED_GPU_EXECUTION'],capture_output=True,text=True,env=env,timeout=220)
 assert result.returncode==expected,(mode,result.stderr[-1500:])
 lines=[s for s in result.stderr.splitlines() if s.startswith('HAS_PREP_DIAG_V3 ')]
 fields=[dict(re.findall(r'(\w+)=("[^"]*"|\S+)',line)) for line in lines]
 final=[f for f in fields if f['kind']=='final'];assert len(final)==1;last=final[0]
 assert (int(last['submitted']),int(last['max_ready']),int(last['transitions']))==(submitted,max_ready,transitions),(mode,last)
 assert last['requested_frames']=='3' and last['generation']=='1'
 assert last['backend_requested']=='1' and last['last_pre_present_drawable_width']=='640' and last['last_pre_present_drawable_height']=='360'
 assert last['pipelines_requested']=='70' and last['pipelines_completed']=='70' and last['pipelines_failed']=='0'
 assert last['caps_reason']=='"CPU_ONLY capability  fixture "' and last['prep_failure_reason']=='"CPU_ONLY prep  fixture "'
 elapsed=[int(f['elapsed_ms']) for f in fields];assert elapsed==sorted(elapsed) and elapsed[0]>=0
 assert len(lines)<=85 and 'meshes=0 materials=0 lights=0' in cleanup.read_text()
 if mode=='permanent':assert last['pending']=='1' and last['loading']=='1' and last['max_ready']=='0'
 if mode=='alternating':assert last['pending']=='1' and last['loading']=='0' and last['max_ready']=='1' and len(lines)==85
 if expected:assert not output.exists() and not receipt.exists()
 else:assert json.loads(receipt.read_text())['frames']==3
 row={'case':mode,'expected_exit':expected,'observed_exit':result.returncode,'duration_seconds':round(time.monotonic()-start,3),'submitted':submitted,'max_ready':max_ready,'transitions':transitions,'diagnostic_records':len(lines),'first_record':lines[0],'final_record':lines[-1],'fake_handles_cleaned':True,'passed':True}
 print(mode,'passed',row['duration_seconds'],'seconds',flush=True);return row
cases=[('success',0,3,3,1),('pending',0,5,3,2),('fallback',2,1,0,1),('failed',2,1,0,1)]
rows=[run(c) for c in cases]
print('Starting two CPU-only full20k guard cases; actual candidate delays/caps retained',flush=True)
with concurrent.futures.ThreadPoolExecutor(max_workers=2) as pool:
 rows.extend(pool.map(run,[('permanent',2,20000,0,1),('alternating',2,20000,1,20000)]))
assert hashlib.sha256((root/'build/has-openremix.exe').read_bytes()).hexdigest()=='bbf86573ef244563095bf8e60d7bcaef9d9d926de6e046eebd3766a0a0e56d9b'
report={'scope':'CPU/build/API-double ONLY; actual final diagnostic PE and original Sleep5/20k/10min guards used; no real OpenRemix DLL/device/GPU','helper_sha256':hashlib.sha256(helper.read_bytes()).hexdigest(),'original_helper_unchanged':True,'tests':rows}
(root/'evidence/prep-diag-v3-final-cpu-checks.json').write_text(json.dumps(report,indent=2))
print('6 focused final diagnostic cases passed; no actual renderer/GPU',flush=True)
