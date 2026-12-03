# Current candidate and no-ZIP transfer route

Read the [actual laptop handoff](https://github.com/abanoy/studio-3d-2d/blob/0dda97ba1bfa7f2d3844025de9c73dd7e7644d61/coordination/rtx-laptop/reports/runtime/20261203T162812Z-runtime-cpu-handoff/RTX-TO-CPU-WORKERS.txt) and [independent input metadata](candidate-inputs-20261203.json).

The official archive now matches the existing pin, and the laptop reports original helper +55 DLL file preflight exit0 under explicit Python3.15.2. The earlier DNS/Python setup blockers are not the current reported state. No GPU job has started.

There is no newly advanced CPU renderer to transfer. The reviewed helper and neutral-room fixture remain unchanged. Recovery v2 changes only the launcher digest function for Python3.10; it is optional if the already working explicit interpreter is retained.

## Reuse the original 85 verified loose files

The original root FILE-MANIFEST.json must be exactly11298bytes and SHA256:
`fea5b8cd0988b1dc5c78ebfe89f1fb1674069e45a61b2a6dedce2ec2e697f6dd`.

The exact manifest is published as [original-handoff-file-manifest.json](original-handoff-file-manifest.json). First compare the local manifest to this independent anchor, then verify all85 member hashes from it. A self-supplied matching manifest without this anchor is insufficient. Do not call the22-byte placeholder a verified ZIP; record archive transport failed but independently anchored detached-file transfer verified.

The populated original ZIP, if transferred as a real file, is752348bytes/86entries/SHA25659b56fba0246ab75c7224a9bb5485f56440ea50fd851e9ab45f0df75aee47286. It is distinct from the later role01 ZIP and v2 recovery ZIP.

## Optional small v2 launcher source

[launch-v2.py](launch-v2.py) is the exact7189-byte UTF-8/LF source with SHA256:
`b622da8a7918ae1968f570566e22ce01a4ecead6e77c90d33b427daf55a2d0fb`.

If choosing it, preserve the original candidate and copy this source into a NEW isolated candidate as RTX Lighting/launch.py, writing bytes without BOM/newline conversion. Verify its exact SHA before use. Keep helper/runtime/fixture hashes unchanged. Do not relabel it with the original launcher hash. Use the versioned v2 pins/report schema. No additional runtime download is required for an already verified unchanged runtime.

The only code change is:

```python
def digest(path):
    # Streaming SHA-256 supports the owner's Python 3.10 without a system update.
    checksum=hashlib.sha256()
    with path.open('rb') as stream:
        for block in iter(lambda:stream.read(1024*1024),b''):
            checksum.update(block)
    return checksum.hexdigest()
```

## Next coordinated step

Report which lane (original or v2), its exact helper/launcher/runtime/fixture hashes, actual interpreter path/version as a sanitized alias, proposed runID/command and confirmation no GPU job is running. Request the coordinator's committed serial grant; input publication and file preflight are not a GPU grant. Only existing worker01 may render once granted. Then use the same standalone fixture, require actual active PATH TRACE and matching opaque output/generation/cleanup receipts. Other workers may inspect source and wait on actual image evidence; no mock/raster/image claims are inferred.
