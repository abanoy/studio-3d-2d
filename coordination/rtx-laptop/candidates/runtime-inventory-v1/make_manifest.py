"""One-time authoring only: reads the existing independently pinned archive."""
import hashlib, json, pathlib, zipfile
root=pathlib.Path(__file__).resolve().parent
p=root.parents[1]/'upstream/openremix-windows-x64.zip'
sha=hashlib.sha256(p.read_bytes()).hexdigest()
assert sha=='8f806f293809691f77f04629e743912a756ba4073fe4faffe19bfcb98e312f29'
with zipfile.ZipFile(p) as z:
 files=[{'path':x.filename,'bytes':x.file_size,'sha256':hashlib.sha256(z.read(x)).hexdigest()} for x in z.infolist() if not x.is_dir()]
assert len(files)==129 and len({x['path'].casefold() for x in files})==129
data=(json.dumps({'format':'has_runtime_inventory_1','archive_sha256':sha,'files':sorted(files,key=lambda x:x['path'])},indent=2)+'\n').encode()
(root/'runtime-files-129.json').write_bytes(data)
print(json.dumps({'bytes':len(data),'sha256':hashlib.sha256(data).hexdigest(),'files':len(files),'total_bytes':sum(x['bytes'] for x in files)}))
