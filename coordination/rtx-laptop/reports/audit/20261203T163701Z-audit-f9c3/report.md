# Worker 04 packaging, reproducibility and component notice audit

- Format: has_rtx_audit_report_1
- Role: 04-audit
- Run/report ID: 20261203T163701Z-audit-f9c3
- Observed UTC timestamp: 2026-12-03T16:37:01Z
- State: completed (CPU audit; open packaging and qualification gaps below)
- Authoritative coordination commit read: `90f22e2f8e26461c8c386f574bee075395d4c073`
- GPU execution performed by this worker: NO
- Dependent role01 evidence: none for this audit. The [separate CPU preflight handoff](https://github.com/abanoy/studio-3d-2d/blob/0dda97ba1bfa7f2d3844025de9c73dd7e7644d61/coordination/rtx-laptop/reports/runtime/20261203T162812Z-runtime-cpu-handoff/RTX-TO-CPU-WORKERS.txt) reports Python 3.15.2 and 55 matching runtime DLLs, with no rendering. No images inspected.
- Supersedes: none.

## Transfer and exact inputs

- Role04 ZIP: 765,013 bytes, 97 entries, SHA-256 `15fddcdfc81ae491b881695e8016081032b0ca39c663d907c79f801019b89c4d` matches the live catalog and sidecar. Python 3.10 `ZipFile.testzip()` passed; no duplicate/case-colliding names, unsafe path syntax or unlisted members. All 96 listed member digests and their loose copies matched. Role manifest SHA-256 `f31fc5147a075050e6c491644ce86977a630040f2b0cf458889de6fc234e794e`.
- Original handoff ZIP: local placeholder 22 bytes, SHA-256 `8739c76e681f900923b900c9df0ef75cf421d39cabb54650c4b9ad19b6a76d85`, zero entries. Expected 752,348 bytes/86 entries and `59b56fba0246ab75c7224a9bb5485f56440ea50fd851e9ab45f0df75aee47286`. Original ZIP transport failed. Detached original manifest passed independent 11,298-byte/SHA-256 anchor `fea5b8cd0988b1dc5c78ebfe89f1fb1674069e45a61b2a6dedce2ec2e697f6dd`; all 85 loose members verified.
- All 34 portable files match the role ZIP, extracted role copy, independently anchored original manifest, and original loose portable bytes. Portable inventory hash `432e6fa1c546fb4fdd709429215c3c3f56c2045e778e5997d05cc3242e4b9971`. Only PE is the adapter helper, with no runtime DLLs, mock DLLs, runtime ZIP or game payload in the portable inventory. Neutral fixture SHA-256 `3d326cba8c0b8c0a32d7bc5bd8465be150512eee71e7ff3de1ebd4f7f0524ba4`. A targeted portable text search found no credential assignment. The portable README contains a developer-local absolute path in its build section. Sanitize that line on a separately reviewed packaging revision before public distribution.
- Reviewed AMD64 helper `bbf86573ef244563095bf8e60d7bcaef9d9d926de6e046eebd3766a0a0e56d9b`; launcher `99e7ef222acde4e4e022ddcd4837e8d89e75471d640170227eb784ea89954dfc`; runtime pin JSON `a939aaac6c6da7e4831dd3d395376ad4d304cf32f6802474693f0ae99df85016`; fetch script `f63933951537d02fcba4903d538f40058a30554160c6371745ce3f67e7a0ce46`. Pinned runtime/source reference is OpenRemix `c43ea6bdcbb3dfe18151b5a85d1079d4854f6f44`. Frozen `remix_c.h` `6071f56944b523d34e899f3517c6a5ac208740946046e23c71b199f2cb015761` and `remix_native_ext.h` `39514b786a3188e51abfcfec1cf406b1a8c5c1e2969b7479d6b7039a0e291e1a` match the frozen manifest. Header macros and helper initialization agree on API 0.1003.0. Adapter inputs are the transfer source files, with no asserted Main checkout equivalence.

## Separate official runtime and extraction

Local separate runtime ZIP verified at 332,011,880 bytes and `8f806f293809691f77f04629e743912a756ba4073fe4faffe19bfcb98e312f29`. CRC passed, 129 files matched the separate extraction byte-for-byte, and all 55 DLLs matched the exact pin set, including `remix.dll` `bac6812c67e3d54ed168ad94305d35bc12fd34edc5d36a4c5ea6327ebd5944e1`. Coordination records identify GitHub asset [825836483](https://api.github.com/repos/OpenRenderCollective/OpenRemix/releases/assets/825836483). Direct old asset metadata retrieval was unavailable through the web tool. The [publisher's mutable nightly page](https://github.com/OpenRenderCollective/OpenRemix/releases/tag/nightly) displayed a different build, `31fed6a`, when retrieved. The original fetcher downloads the mutable URL, checks exact length and digest before extraction, and refuses a changed nightly. Preserve that refusal and obtain only the exact separate official archive.

I tested the extract script's occupied-destination path with a disposable directory and sentinel. It threw before download, and the sentinel survived. Source also refuses an existing download file. The fresh extraction uses `Expand-Archive` without `-Force`. I verified the existing extraction against ZIP bytes. I did not perform a new live fetch, simulate a concurrent destination creator or simulate a partial extraction failure. The existence checks and extraction are separate operations. An interrupted extraction can leave a directory that the next invocation refuses.

## Rebuild

The original README identifies LLVM-MinGW clang++ 22.1.2 with `-std=c++17 -Wall -Wextra -Werror -O2 -static -municode`. The named compiler was absent here. The original loose `Developer Review/build.ps1` was independently verified at `cbe53bfe509acf53be717fd3878800ccccf8e1d69a5b705f98891647ae4c24fd`; the role04 source review itself omits the recipe. I rebuilt the unchanged helper source `d9ec36dc5a15d947a331d893367465c67f577262a0da7cbaf017afd78a3bb685` and the two verified headers with installed VS 2022 Build Tools, MSVC x64 19.41.34120.0 and Windows SDK 10.0.22621.0. From a disposable build directory, with `SOURCE` pointing to the verified helper source and its original relative header layout intact:

```bat
call vcvars64.bat 10.0.22621.0 -vcvars_ver=14.41
cl /Bv /nologo /std:c++17 /EHsc /O2 /MT /W4 /Fohelper.obj /Fehas-openremix.exe "%SOURCE%" /link /Brepro
dumpbin /dependents has-openremix.exe
```

Build succeeded. PE SHA-256 `baf4d9600af1a8c1b4ccd7ab2d5b86f9d3618cea70ff5e0e8e64adffb9cacd51`. Static import inspection showed KERNEL32 alone in this rebuild versus KERNEL32 and msvcrt for the reviewed build. The source was unchanged, and the compiler, flags and linked CRT differ. This is a compile result without binary-equivalence or behavioral claims. The reviewed pin rejects this alternative PE. It was kept out of the portable tree and no helper, API double or runtime was launched. Verify archives independently with `Get-FileHash -Algorithm SHA256`, `python -m zipfile -t <archive>`, and SHA-256 of each member against the anchored manifest.

## Component identity and notice gaps

- SDK: NVIDIA retained MIT header notice, carried as `SDK-MIT.txt` (`daa2bd037389ab7bda65cbbcf34fa66e6b532eb669e31ee1a481f282e50fd6a7`). HAS MIT and OpenRemix Apache-2.0 root and component notices are in the portable tree. The SDK copies identify the header source, and optional vendor binaries carry separate terms.
- Reviewed static toolchain: LLVM Apache-2.0 with LLVM exceptions plus MinGW-w64 runtime/compiler and winpthreads notices are staged under `licenses/toolchain/`. Exact static archives/objects and the toolchain archive digest/link map are missing from the audited transfer. The MSVC /MT experiment has a separate toolchain and CRT provenance.
- DLSS DLL file resources show 310.2.1 and 310.9.1. Both directories contain different NVIDIA SDK license files. The upstream credits document 310.9.1. A component record for 310.2.1 Ray Reconstruction and confirmation that each DLL is a listed redistributable under its matching terms remain open for any bundle.
- Windows FidelityFX package is identified as signed FSR SDK 2.4.0 in the frozen upstream credits. DLL file resources are loader 1.0.2.4555, upscaler 4.1.2.4555, frame generation 4.0.2.4555. The shipped AMD license includes conditional binary terms and file exceptions. Preserve the matching full text and map these exact binaries to the vendor SDK revision before considering a bundle. The separate upstream Linux FSR 3.1.4 MIT entry does not establish Windows binary terms.
- XeSS upstream credits identify SDK 3.0.2. The packaged `libxess.dll` PE resource is 2.0.2.68. This may reflect separate SDK/library versioning. Resolve the paired vendor release before redistribution. The runtime carries Intel Simplified Software License and a third-party programs file under `xess/`.
- OIDN 2.5.1, verified via PE resources, ships Apache-2.0 plus OIDN, DPCPP and oneTBB third-party files. Match the CUDA/HIP/SYCL device dependencies to their specific notice obligations before bundling. `tbb12.dll` reports 2023.1.0. The OIDN oneTBB file identifies itself as a companion to an Intel end-user license. A matching standalone oneTBB primary license and version/source mapping for all bind variants were not found in the 129-file runtime tree.
- OpenUSD 25.11 is identified by frozen upstream credits and the runtime contains the USD DLLs and plugin resources. Binary file resources did not independently establish the USD version. The runtime tree lacks a standalone OpenUSD license/notice directory. The portable supplement contains the Tomorrow Open Source Technology License 1.0 and bundled notices under the OpenUSD scene attribution filename. Bind the exact parser binaries, version and their dependencies to the corresponding upstream notice set before bundling. SDL3 PE resources show 3.4.14 and the matching-version notice is in the portable supplement. Separate runtime-root OpenRemix and SDL3 license files were not found in the 129-file runtime tree.

Keep distribution scoped to adapter/source/notices and a separate, user-obtained official runtime that matches the pin. The observed optional-component terms and gaps do not support bundling the runtime.

## Launcher and helper boundaries

- Original preflight checks the reviewed helper hash and 55 configured DLL hashes. Original `hashlib.file_digest` is unavailable under this host's Python 3.10, confirmed by interpreter introspection. The optional coordinator-published v2 streaming-hash launcher is separately pinned at `b622da8a7918ae1968f570566e22ce01a4ecead6e77c90d33b427daf55a2d0fb`. Keep an independently verified pin map. Original preflight accepts an alternate manifest, does not reject extra files or verify non-DLL assets, and leaves a gap between hash check and use. Use a dedicated verified runtime tree with controlled write access.
- Helper opens an absolute `remix.dll` using `LOAD_LIBRARY_SEARCH_DLL_LOAD_DIR | LOAD_LIBRARY_SEARCH_DEFAULT_DIRS`, which includes the helper application directory, system directories and registered user directories. Inspecting the initial call does not verify all subsequent vendor/plugin loads. The launcher creates a fresh per-job cwd and sets child-only `REMIX_CONFIG_DIR` to its job profile path. It inherits the rest of the environment. Actual vendor profile and load behavior remain unverified.
- Launcher assigns the started process to a Windows kill-on-close Job Object. A process creation-to-assignment window remains because the child is started unsuspended. Timeout/cancel and exception paths close the job and kill/wait the direct process if still alive. Helper polls cancellation between frames and before output. The source does not attest that all descendants have stopped after job close. Use coordinator-owned cleanup confirmation and verify the containment gap separately.
- Helper writes BMP/receipt before shutdown. A nonzero shutdown sets helper exit 2 and the launcher refuses before reading the receipt or writing completed result. Output artifacts can remain after failure. Consume the validated completion result plus its receipt/image, and do not infer success from a BMP on disk. Launcher validates generation, active pathtrace, output/presented dimensions, exact BMP extent/layout and opaque BGRA alpha. It does not check receipt format or submitted frame count. The isolated patch below tightens those two checks. Presented-frame identity and real output remain worker01/03 evidence.
- The portable entry point launches its standalone helper only. It contains no app installation, renderer replacement or system setup. The detached Godot snapshot source is separate review material. Inspection found no edits to normal Godot/native/Cycles entry points within this handoff, and their current owner checkout was outside scope. Stop the owned experiment and return to the original app without replacing its renderer.
- RTX laptop open items include live dependency/profile behavior, GPU/driver and device admission, actual pathtrace, owner process-tree cleanup, images/receipts, performance and existing app integration. No role01 GPU trial, adapter implementation or image qualification was performed by 04.

## Exact proposed patch

Proposed for an isolated candidate only. Python 3.10 syntax compilation passed on the in-memory patched source. No behavioral run and no frozen input edits. Patch text SHA-256 (UTF-8 LF, including final LF) `27357db96fb9eea1ce6e46590f8453773cfb4b9af355e65683ec8792d3a2f346`; patched launcher bytes with original line endings `b699ad01737b78001b2cd4a69170417093bdc709bddcaec520a8b455e12c9157`. Any adoption requires distinct candidate pin and review.

```diff
--- a/RTX Lighting/launch.py
+++ b/RTX Lighting/launch.py
@@ -61,4 +61,6 @@
             if process.returncode:raise RuntimeError('renderer refused; inspect '+str(job_root/'helper.log'))
         receipt=json.loads(Path(str(output)+'.json').read_text())
+        if receipt.get('format')!='has_openremix_receipt_1' or type(receipt.get('frames')) is not int or receipt['frames']!=frames:
+            raise ValueError('receipt format or frame count mismatch')
         if receipt.get('generation')!=generation or receipt.get('active_backend')!='pathtrace':raise ValueError('stale generation or non-pathtrace output refused')
         if receipt.get('output_width')!=width or receipt.get('output_height')!=height or not 0<receipt.get('presented_width',0)<=16384 or not 0<receipt.get('presented_height',0)<=16384:raise ValueError('receipt dimensions mismatch')
```

Owned resources: disposable occupied destination was cleaned up. Compiler artifacts were isolated and excluded from publication. Next coordinator step: use the independently anchored loose transfer if the original ZIP placeholder persists, keep runtime separate, and reserve any pin-changing correction for a reviewed candidate. No shared ledger or status changes.
