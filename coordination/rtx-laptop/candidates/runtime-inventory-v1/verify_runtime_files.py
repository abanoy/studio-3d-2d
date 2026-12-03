"""Windows file-only inventory candidate. No runtime code is loaded or written.

The manifest anchor is independent of the caller-supplied manifest. This is a
bounded point-in-time check, not future loader admission or a filesystem freeze.
"""
import argparse
import ctypes
from ctypes import wintypes as w
import hashlib
import json
import os
from pathlib import Path
import re
import stat
import time

MANIFEST_SHA256 = 'cbbf256056ca9f65af8f4c47d8166ac3e07c5034ab5a92a17c72b62577279e30'
ARCHIVE_SHA256 = '8f806f293809691f77f04629e743912a756ba4073fe4faffe19bfcb98e312f29'
MAX_BYTES = 768 * 1024 * 1024
MAX_FILE = 128 * 1024 * 1024
MAX_ENTRIES = 512
REPARSE = 0x400

class Refusal(ValueError):
    pass

class FileInfo(ctypes.Structure):
    _fields_=[('attributes',w.DWORD),('creation',w.FILETIME),('access',w.FILETIME),
              ('write',w.FILETIME),('volume',w.DWORD),('size_hi',w.DWORD),
              ('size_lo',w.DWORD),('links',w.DWORD),('index_hi',w.DWORD),('index_lo',w.DWORD)]

def safe_path(value):
    if not isinstance(value, str) or len(value) > 220:
        raise Refusal('invalid manifest path')
    parts = value.split('/')
    if len(parts) > 16 or any(not re.fullmatch(r'[A-Za-z0-9_. -]+', p)
                            or p in ('.', '..') or p.endswith(('.', ' '))
                            or p.split('.')[0].upper() in {'CON','PRN','AUX','NUL',
                                *('COM'+str(i) for i in range(10)),
                                *('LPT'+str(i) for i in range(10))}
                            for p in parts):
        raise Refusal('unsafe manifest path: ' + repr(value))
    return value

def no_duplicates(pairs):
    result = {}
    for key, value in pairs:
        if key in result:
            raise Refusal('duplicate JSON key')
        result[key] = value
    return result

def parse_manifest(data, expected_sha=MANIFEST_SHA256, expected_files=129):
    if len(data) > 65536 or hashlib.sha256(data).hexdigest() != expected_sha:
        raise Refusal('manifest digest/size differs from independent anchor')
    value = json.loads(data, object_pairs_hook=no_duplicates)
    if set(value) != {'format', 'archive_sha256', 'files'} or value['format'] != 'has_runtime_inventory_1' or value['archive_sha256'] != ARCHIVE_SHA256:
        raise Refusal('manifest schema/archive mismatch')
    if not isinstance(value['files'], list) or len(value['files']) != expected_files:
        raise Refusal('manifest file count mismatch')
    result, folded, total = {}, set(), 0
    for item in value['files']:
        if not isinstance(item, dict) or set(item) != {'path','bytes','sha256'}:
            raise Refusal('manifest entry schema')
        name = safe_path(item['path'])
        if name.casefold() in folded:
            raise Refusal('case-insensitive duplicate path')
        folded.add(name.casefold())
        size = item['bytes']
        if type(size) is not int or not 0 <= size <= MAX_FILE:
            raise Refusal('manifest file byte bound')
        total += size
        if total > MAX_BYTES or not isinstance(item['sha256'],str) or not re.fullmatch('[0-9a-f]{64}',item['sha256']):
            raise Refusal('manifest aggregate/hash bound')
        result[name] = item
    if any('/'.join(n.split('/')[:i]) in result for n in result for i in range(1,len(n.split('/')))):
        raise Refusal('file/directory path conflict')
    return result

def check_stat(path):
    s = os.lstat(path)
    if s.st_file_attributes & REPARSE or stat.S_ISLNK(s.st_mode):
        raise Refusal('reparse point refused')
    return s

def root_path(root):
    raw = os.fspath(root)
    if raw.startswith(('\\\\', '\\\\?\\')) or not os.path.isabs(raw) or '..' in Path(raw).parts:
        raise Refusal('ordinary absolute local drive root required')
    root = Path(os.path.abspath(raw))
    if len(str(root)) > 220 or root == Path(root.anchor):
        raise Refusal('bounded non-volume root required')
    for p in reversed((root, *root.parents)):
        if not stat.S_ISDIR(check_stat(p).st_mode):
            raise Refusal('root ancestor is not a directory')
    return root

class Reader:
    """Open final component without following reparses; validate handle path before read."""
    def __init__(self):
        if os.name != 'nt':
            raise Refusal('Windows-only candidate')
        self.k = ctypes.WinDLL('kernel32', use_last_error=True)
        self.k.CreateFileW.argtypes=[w.LPCWSTR,w.DWORD,w.DWORD,ctypes.c_void_p,w.DWORD,w.DWORD,w.HANDLE]
        self.k.CreateFileW.restype=w.HANDLE
        self.k.CloseHandle.argtypes=[w.HANDLE]
        self.k.GetFinalPathNameByHandleW.argtypes=[w.HANDLE,w.LPWSTR,w.DWORD,w.DWORD]
        self.k.GetFinalPathNameByHandleW.restype=w.DWORD
        self.k.ReadFile.argtypes=[w.HANDLE,ctypes.c_void_p,w.DWORD,ctypes.POINTER(w.DWORD),ctypes.c_void_p]
        self.k.ReadFile.restype=w.BOOL
        self.k.GetFileInformationByHandle.argtypes=[w.HANDLE,ctypes.POINTER(FileInfo)]
        self.k.GetFileInformationByHandle.restype=w.BOOL
        self.handles=[]

    def close(self):
        for h in reversed(self.handles):
            self.k.CloseHandle(h)
        self.handles=[]

    def open(self,path,directory=False):
        # Files deny other write/delete handles until the entire inspection ends.
        # Directories allow read/write sharing; concurrent additions are NOT frozen.
        h=self.k.CreateFileW(str(path),0x80 if directory else 0x80000000,
                            3 if directory else 1,None,3,0x00200000 | (0x02000000 if directory else 0),None)
        if h == ctypes.c_void_p(-1).value:
            raise Refusal('cannot open/lock file or directory (Windows error %d)' % ctypes.get_last_error())
        self.handles.append(h)
        info=FileInfo()
        if not self.k.GetFileInformationByHandle(h,ctypes.byref(info)):
            raise Refusal('cannot inspect opened handle metadata')
        if info.attributes & REPARSE or bool(info.attributes & 16)!=directory:
            raise Refusal('opened handle reparse/type refused')
        if not directory and info.links!=1:
            raise Refusal('opened file has multiple hardlinks')
        buf=ctypes.create_unicode_buffer(1024)
        n=self.k.GetFinalPathNameByHandleW(h,buf,len(buf),0)
        if not n:
            raise Refusal('cannot verify opened handle path (Windows error %d)' % ctypes.get_last_error())
        if n>=len(buf) or buf.value.removeprefix('\\\\?\\').casefold()!=str(path).casefold():
            raise Refusal('opened handle path differs; alias/reparse escape refused')
        # Metadata is checked after open as well. Handle final-path validation above
        # precedes every read, so parent-junction substitution cannot redirect reads.
        s=check_stat(path)
        if not directory and (not stat.S_ISREG(s.st_mode) or s.st_nlink!=1):
            raise Refusal('nonregular or hardlinked file refused')
        return h,s

    def digest(self,h,maximum,deadline):
        out=hashlib.sha256(); count=0; buf=ctypes.create_string_buffer(1024*1024)
        while True:
            if time.monotonic()>deadline:
                raise Refusal('inspection deadline exceeded')
            used=w.DWORD()
            if not self.k.ReadFile(h,buf,len(buf),ctypes.byref(used),None):
                raise Refusal('file read failed')
            if not used.value:
                break
            count+=used.value
            if count>maximum:
                raise Refusal('file grew beyond declared bound')
            out.update(buf.raw[:used.value])
        return count,out.hexdigest()

def scan(root,reader,deadline):
    files={}; dirs={''}; stack=[root]; entries=0
    while stack:
        directory=stack.pop()
        if time.monotonic()>deadline:
            raise Refusal('inspection deadline exceeded')
        reader.open(directory,True)
        with os.scandir(directory) as listing:
            for e in listing:
                entries+=1
                if entries>MAX_ENTRIES:
                    raise Refusal('filesystem entry budget exceeded')
                rel=Path(e.path).relative_to(root).as_posix(); safe_path(rel)
                s=check_stat(e.path)
                if stat.S_ISDIR(s.st_mode):
                    dirs.add(rel);stack.append(Path(e.path))
                elif stat.S_ISREG(s.st_mode) and s.st_nlink==1:
                    files[rel]=(s.st_size,s.st_mtime_ns,s.st_dev,s.st_ino)
                else:
                    raise Refusal('nonregular/hardlinked entry: '+rel)
    if len({n.casefold() for n in files})!=len(files):
        raise Refusal('case alias refused')
    return files,dirs

def inspect(root,expected,seconds=120):
    root=root_path(root); reader=Reader(); deadline=time.monotonic()+seconds
    try:
        # Pin ordinary ancestors against rename/deletion while paths are checked.
        for parent in reversed(root.parents):
            reader.open(parent,True)
        before,dirs=scan(root,reader,deadline)
        wanted_dirs={''}|{n.rsplit('/',1)[0] for n in expected if '/' in n}
        wanted_dirs|={ '/'.join(n.split('/')[:i]) for n in expected for i in range(1,len(n.split('/'))) }
        missing=sorted(set(expected)-set(before)); extra=sorted(set(before)-set(expected))
        changed=[]; checked=0; total=0
        for name in sorted(set(expected)&set(before)):
            item=expected[name]
            if before[name][0]!=item['bytes']:
                changed.append({'path':name,'reason':'size','expected_bytes':item['bytes'],'actual_bytes':before[name][0]});continue
            h,s=reader.open(root/Path(name))
            total+=s.st_size
            if total>MAX_BYTES:
                raise Refusal('aggregate read budget exceeded')
            count,digest=reader.digest(h,item['bytes'],deadline)
            checked+=1
            if count!=item['bytes'] or digest!=item['sha256']:
                changed.append({'path':name,'reason':'sha256','expected_sha256':item['sha256'],'actual_sha256':digest})
        after,after_dirs=scan(root,reader,deadline)
        if before!=after or dirs!=after_dirs:
            raise Refusal('inventory mutated during inspection')
        extras_dirs=sorted(dirs-wanted_dirs)
        return {'format':'has_runtime_inventory_result_1','ok':not(missing or extra or changed or extras_dirs),
                'scope':'file-only point-in-time; no runtime availability or future-loader guarantee',
                'missing':missing,'extra':extra,'changed':changed,'extra_directories':extras_dirs,
                'files_hashed':checked,'bytes_hashed':total}
    finally:
        reader.close()

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--runtime',required=True)
    parser.add_argument('--manifest',type=Path,default=Path(__file__).with_name('runtime-files-129.json'))
    args=parser.parse_args()
    try:
        # Bounded read; manifest is data, never executed. Embedded digest authenticates it.
        with args.manifest.open('rb') as f:
            data=f.read(65537)
        expected=parse_manifest(data)
        result=inspect(args.runtime,expected)
    except (OSError,ValueError,TypeError,KeyError) as e:
        print(json.dumps({'format':'has_runtime_inventory_result_1','ok':False,'refused':str(e)}))
        return 2
    print(json.dumps(result,sort_keys=True));return 0 if result['ok'] else 3

if __name__=='__main__':
    raise SystemExit(main())
