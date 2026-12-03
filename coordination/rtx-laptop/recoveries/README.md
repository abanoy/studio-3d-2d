# Runtime setup recovery v2

Actual worker report: [blocked run](https://github.com/abanoy/studio-3d-2d/issues/3#issuecomment-7384556727). Three observed blockers: empty 22-byte transfer ZIP, GitHub DNS resolution failure, and Python 3.10 lacking hashlib.file_digest. No GPU run occurred.

[Independent transfer checksums and CPU receipts](runtime-setup-v2.json), [v2 pins](runtime-setup-v2-pins.json), [strict v2 runtime report schema](runtime-setup-v2-report.schema.json), and [129-file exact official runtime manifest](runtime-files-c43ea6b.json).

## Transfer two real files

- Recovery ZIP: **01 Runtime Recovery v2.zip**, 609099 bytes, 42 entries, SHA-256 `68854e94ddada3049962d03be2c032670b042dd31c7cd8893be77104ebf2dc30`.
- Separate, unchanged official archive: **OpenRemix c43ea6b OFFICIAL UNCHANGED.zip**, 332011880 bytes, SHA-256 `8f806f293809691f77f04629e743912a756ba4073fe4faffe19bfcb98e312f29`.

These files are supplied locally by the owner, not uploaded to GitHub. Use a real file copy to the laptop, such as USB/shared storage, if chat attachment handling replaces ZIPs or strips binaries. Keep all shipped notices and supplemental notices. The official archive was copied byte-for-byte for the same owner's offline machine; this is not a general binary redistribution clearance.

The recovery ZIP includes a Python 3.10-compatible streaming SHA-256 launcher. Only hashing convenience changed; helper/runtime bytes and rendering/availability guards are unchanged. New launcher SHA-256 is `b622da8a7918ae1968f570566e22ce01a4ecead6e77c90d33b427daf55a2d0fb`; the original launcher's different SHA remains in the frozen baseline pins. No system Python upgrade is required by this fix. Actual Python3.10 execution remains for the laptop worker to confirm; local checks used 3.10 grammar and emulated the missing function.

## Exact extraction layout

At the recovery extraction ROOT, beside Prepare Runtime.ps1 and the RTX Lighting subfolder:

```powershell
& '.\Prepare Runtime.ps1' -ArchivePath '<actual transferred official ZIP path>'
python '.\RTX Lighting\launch.py' --runtime-root '.\RTX Lighting\runtime'
```

Replace the angle-bracket path with the actual on-disk archive location. Preparation extracts to RTX Lighting/runtime and hashes files; it does not initialize Vulkan, load the renderer or imply GPU availability. Occupied destinations and mismatches are refused. Explicit -Download uses official immutable asset ID 825836483 and still requires identical bytes/hash. A restricted-tool DNS failure requires its normal approved network escalation; do not change DNS or bypass pins.

If only loose recovery files survive attachment handling, first compare their FILE-MANIFEST.json against independently published SHA-256 `b2d5b77e2c48e86652a47e1ed1662a5e61688881b5c528063bf5f62be0ca84fb`, then run Verify Handoff.ps1 with that ExpectedManifestSha256. Every file must match. An empty ZIP is never accepted as the archive. If only the exact official extracted runtime survives, -LooseRuntimeRoot verifies all 129 files against the independently anchored RUNTIME-FILES.json and copies only matches. This is a verified-file transfer route, not skipped integrity checking.

Use the versioned v2 report schema/pins when reporting this changed launcher, with explicit coordinator review before any run. Do not claim the old launcher hash describes it. The old report schema continues to describe the original baseline. The coordinator may open the runtime gate only against the exact applicable versioned schema and real observed matching artifacts.

The GPU ledger remains ungranted/free. Only the existing worker01 may request a fresh committed lease after setup and v2 input review. Workers02/03/04 must not launch competing GPU jobs. All GPU/image/performance/HAS integration qualification remains open.
