# Preparation diagnostics v3 — bounded source review

This is a **diagnostics-only helper successor** for the failed epoch1 run. It adds observations of the preparation and capability structs that the existing loop already queries. It is not a renderer rewrite, hardening adoption or readiness fix.

[Exact source](helper_prep_diag_v3.cpp), [bounded diff](helper-prep-diag-v3.patch), [candidate pins](candidate.json), [four CPU API-double cases](cpu-checks.json).

The failed original run, its inputs and release remain preserved. Original helper/source, v2 launcher and all prior archives are unchanged. No actual OpenRemix DLL, GPU or driver was initialized to build/test this candidate.

## Change to review

- Copy existing queried pending/loading/failed, requested/completed/failed pipeline counters, requested/active backend, supported bits and unavailableReason into a local trace.
- Track max ready streak and transitions; log actual GetWindowState drawable width/height separately from requested output size and frame generation.
- Emit at most64 changes, every1000th presentation (at most20) and one final cached summary. Reason is bounded and control/quote sanitized; local logs still need privacy review.
- Cached destructor summary uses no API query, wait, submission or readback.
- **All existing readiness guards,64-frame default,20k cap,10minute helper deadline, active-pathtrace refusal and output checks remain unchanged.** No raster fallback is accepted and no frame is relabeled ready.

A final summary can distinguish never-ready max_ready=0 from interrupted short streaks. It cannot by itself identify upstream cause or prove an image correct. API counters are named exactly as supplied; do not infer that a log's pipeline-created count means preparation is complete.

## Build identity

Original raw source SHA256 d9ec36dc5a15d947a331d893367465c67f577262a0da7cbaf017afd78a3bb685.
New source SHA256 3dc9ddf199f79b8bb1d0ff124c9a2d36c33873ac74f67f95074bf221ef1330e2.
Diff SHA256 b891758bdf3f47a6010f1b6cd5d669a324d391638429e49f5868ff3ba613adaa.
CPU-built helper SHA256 081c8ce29ab256bda366e74d3efe2ca9a3acefafd197914b3f1533f0a4623926.

Source retains the frozen relative ../upstream SDK includes. For a build, place it as src/helper_prep_diag_v3.cpp beside the original source, with the same two pinned headers under upstream/. Existing LLVM-MinGW clang++22.1.2, x64C++17, -Wall -Wextra -Werror -O2 -static -municode produced the named local PE. The binary remains local under the isolated worker build directory, not in GitHub.

## Focused checks and limits

Four real helper executions used the CPU-only API double: immediate success, two pending frames then three ready frames, raster-backend refusal and failed-preparation refusal. Final cached counters/max streak matched expected values, original failure exits remained and fake handles cleaned up. Original helper SHA was rechecked unchanged. Mock images are kept only in clearly marked internal CPU evidence, not published or transferred as renders.

This does not exercise actual OpenRemix preparation, hardware, image quality, laptop cancellation or real device cleanup. A new reviewed helper hash, exact selected launcher, report pin schema and fresh run request/committed coordinator grant are required. No automatic rerun is authorized.

## Keep other changes separate

Audit04's exact receipt format/frame-count patch27357db9... was identity/syntax checked but is not included. Worker02's report claims suspended Job assignment and strict receipt checks, but its ca52b421 committed folder had only report.md when read; actual source was requested via issue3comment7385423871. Do not stack either claim/patch into this diagnostic helper. Launcher containment, inherited environment, non-DLL/runtime-plugin inventory and license/toolchain provenance remain explicit separate review items. Main still owns shared adapter reservation.
