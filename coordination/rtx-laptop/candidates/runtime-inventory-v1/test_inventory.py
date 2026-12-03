"""Isolated files/directories only; no helper/runtime execution."""
import hashlib
import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest
import verify_runtime_files as v

BASE=Path(__file__).resolve().parent

def encoded(files):
    return json.dumps({'format':'has_runtime_inventory_1','archive_sha256':v.ARCHIVE_SHA256,'files':files}).encode()

class InventoryChecks(unittest.TestCase):
    def setUp(self):
        self.temp=tempfile.TemporaryDirectory(prefix='inventory-fixture-',dir=BASE)
        self.root=Path(self.temp.name);(self.root/'plugins').mkdir()
        (self.root/'config.json').write_bytes(b'config')
        (self.root/'plugins'/'shader.spv').write_bytes(b'shader')
        self.spec={n:{'path':n,'bytes':len(b),'sha256':hashlib.sha256(b).hexdigest()}
                   for n,b in [('config.json',b'config'),('plugins/shader.spv',b'shader')]}
    def tearDown(self):
        self.temp.cleanup()
    def test_clean_no_writes(self):
        before={p.relative_to(self.root).as_posix():(p.read_bytes(),p.stat().st_mtime_ns)
                for p in self.root.rglob('*') if p.is_file()}
        r=v.inspect(self.root,self.spec);self.assertTrue(r['ok']);self.assertEqual(r['files_hashed'],2)
        self.assertEqual(before,{p.relative_to(self.root).as_posix():(p.read_bytes(),p.stat().st_mtime_ns)
                for p in self.root.rglob('*') if p.is_file()})
    def test_exact_missing_changed_extra(self):
        (self.root/'plugins'/'shader.spv').unlink()
        (self.root/'config.json').write_bytes(b'CONFIG')
        (self.root/'unknown.dll').write_bytes(b'not executable')
        r=v.inspect(self.root,self.spec)
        self.assertFalse(r['ok']);self.assertEqual(r['missing'],['plugins/shader.spv'])
        self.assertEqual(r['extra'],['unknown.dll']);self.assertEqual(r['changed'][0]['path'],'config.json')
        self.assertEqual(r['changed'][0]['reason'],'sha256')
    def test_size_and_empty_directory(self):
        (self.root/'config.json').write_bytes(b'longer config');(self.root/'unexpected').mkdir()
        r=v.inspect(self.root,self.spec)
        self.assertEqual(r['changed'][0]['reason'],'size');self.assertEqual(r['extra_directories'],['unexpected'])
    def test_hardlink_refusal(self):
        os.link(self.root/'config.json',self.root/'alias')
        with self.assertRaisesRegex(v.Refusal,'hardlink'):
            v.inspect(self.root,self.spec)
    def test_junction_and_root_ancestor_refusal(self):
        outside=self.root/'outside';outside.mkdir();(outside/'secret').write_bytes(b'never read')
        link=self.root/'redirect'
        r=subprocess.run(['cmd','/d','/c','mklink','/J',str(link),str(outside)],capture_output=True)
        self.assertEqual(r.returncode,0,r.stderr)
        try:
            with self.assertRaisesRegex(v.Refusal,'reparse'):
                v.inspect(self.root,self.spec)
            with self.assertRaisesRegex(v.Refusal,'reparse'):
                v.inspect(link,self.spec)
        finally:
            os.rmdir(link)
    def test_manifest_anchor_and_schema(self):
        data=encoded(list(self.spec.values()));sha=hashlib.sha256(data).hexdigest()
        self.assertEqual(len(v.parse_manifest(data,sha,2)),2)
        with self.assertRaisesRegex(v.Refusal,'anchor'):
            v.parse_manifest(data+b' ',sha,2)
        for name in ['../escape','/root','C:/x','a\\b','a:stream','CON','AUX.txt','a/../b','a//b','trailing.','a/ trailing ']:
            with self.subTest(name=name),self.assertRaises(v.Refusal):
                v.safe_path(name)
        for mutate in ['duplicate','oversize','aggregate','schema','jsonduplicate']:
            items=[dict(x) for x in self.spec.values()]
            if mutate=='duplicate':items[1]['path']='CONFIG.JSON'
            if mutate=='oversize':items[0]['bytes']=v.MAX_FILE+1
            if mutate=='aggregate':items=[{'path':str(i),'bytes':v.MAX_FILE,'sha256':'0'*64} for i in range(7)]
            if mutate=='schema':items[0]['unexpected']=1
            data=encoded(items)
            if mutate=='jsonduplicate':data=data.replace(b'"format":',b'"format":"x","format":',1)
            with self.subTest(mutate=mutate),self.assertRaises(v.Refusal):
                v.parse_manifest(data,hashlib.sha256(data).hexdigest(),len(items))
    def test_budget_and_deadline(self):
        old=v.MAX_ENTRIES;v.MAX_ENTRIES=1
        try:
            with self.assertRaisesRegex(v.Refusal,'budget'):v.inspect(self.root,self.spec)
        finally:v.MAX_ENTRIES=old
        with self.assertRaisesRegex(v.Refusal,'deadline'):v.inspect(self.root,self.spec,seconds=-1)
    def test_manifest_anchor_real(self):
        spec=v.parse_manifest((BASE/'runtime-files-129.json').read_bytes())
        self.assertEqual(len(spec),129);self.assertEqual(sum(x['bytes'] for x in spec.values()),604479154)
    def test_open_files_deny_write_and_handles_release(self):
        original=v.Reader.digest; observed=[]
        def probe(reader,h,maximum,deadline):
            try:
                with (self.root/'config.json').open('ab') as f:f.write(b'x')
            except PermissionError:
                observed.append(True)
            return original(reader,h,maximum,deadline)
        v.Reader.digest=probe
        try:
            self.assertTrue(v.inspect(self.root,self.spec)['ok'])
            self.assertEqual(len(observed),2)
        finally:v.Reader.digest=original
        (self.root/'config.json').write_bytes(b'new')
    def test_concurrent_addition_refused(self):
        original=v.Reader.digest
        def probe(reader,h,maximum,deadline):
            (self.root/'new-config').write_bytes(b'extra')
            return original(reader,h,maximum,deadline)
        v.Reader.digest=probe
        try:
            with self.assertRaisesRegex(v.Refusal,'mutated'):
                v.inspect(self.root,self.spec)
        finally:v.Reader.digest=original

if __name__=='__main__':unittest.main(verbosity=2)
