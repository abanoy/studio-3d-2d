# Preparation diagnostics v3 r2 — frozen source review

The original laptop trial failed preparation. This **diagnostics-only** helper successor observes the same existing prep/capability queries; it does not fix or weaken readiness, change the renderer, or adopt launcher hardening.

[Source](helper_prep_diag_v3.cpp), [bounded diff](helper-prep-diag-v3.patch), [exact pins](candidate.json), [CPU evidence with retained supervision failure](cpu-checks.json).

## Exact observations

- pending/loading/failed and requested/completed/failed pipeline counters;
- requested/active backend, supported bits and separately bounded/control/quote-sanitized caps.unavailableReason and prep.failureReason;
- maximum consecutive ready streak and observed flag/counter/reason transitions;
- monotonic elapsed_ms from the existing helper-loop clock;
- last_pre_present_drawable_width/height from GetWindowState BEFORE Present, distinct from actual presented/readback dimensions; requested output size and generation.

There are no additional runtime/device queries, waits, submissions or readbacks. Clock reads/log output are CPU observations. At most64 change records,20 periodic records and1 cached final record are emitted at the unchanged20k cap. Local real logs still need privacy review.

All original guards remain: default64 consecutive ready frames, pending/loading reset, failed-prep and active-pathtrace refusal,20k cap,10minute helper deadline, output generation and opacity checks. Neither raising the cap nor accepting busy/raster frames is part of this patch.

## CPU evidence: six cases across two supervision runs

Actual identical final diagnostic PE + CPU API double were used with real Sleep5/20k/10min guards; no accelerated helper variant and no actual OpenRemix DLL or GPU.

Five cases passed in the first harness: success, transient pending→ready, raster refusal, failed-preparation refusal, and full20k alternating pending (max ready1,20k transitions,85-record bound). Their passing console/assertion provenance and rechecked zero fake resource counts are carried forward; raw per-case diagnostic rows were not persisted when the later permanent case hit the harness's220s timeout. That supervision failure is explicitly retained, not called a helper/GPU failure.

ONLY permanent pending was rerun using a named CPU successor with650s outer supervision, leaving the candidate's own limits unchanged. It exited2 after314.337s at20k presents, max ready0,1 transition,22 records, no BMP/receipt and zero fake resource handles. Final cached reasons, requested backend1, dimensions and monotonic timing were checked. Wait times are observed aggregates; no independent system timer-resolution measurement is claimed.

[Initial harness](cpu_test_driver.py), [permanent-only successor](cpu_permanent_successor.py), [CPU-only API double source](cpu_test_double.cpp). Test sources expect the original worker layout under src/build/evidence and the pinned headers under upstream; the double is never a real rendering backend. Do not package it as one.

## Immutable identity and build

Original raw helper source SHA256 d9ec36dc5a15d947a331d893367465c67f577262a0da7cbaf017afd78a3bb685.
New r2 source SHA256 431ec3e518fd56009e6680bf14857d3b33a2456f0b45d1596e641fa412fc948a.
r2 helper PE SHA256 d77bdf7e220e763136cfe192223a9789bf66c0ff16c5643d0c2c7b2b08b748ec.
r2 diff SHA256 d5b3d66b2cbe716931ca747e861008108d62e0c8bdf786a29ca8038b68c9edeb.

r1 commit16a4fe0518fdb6c3c99b606786433696772c56d7 and its081c8... PE remain preserved. These new pins do not describe r1.

Build the source as src/helper_prep_diag_v3.cpp with its frozen ../upstream SDK headers. Existing x64 LLVM-MinGW clang++22.1.2 used -std=c++17 -Wall -Wextra -Werror -O2 -static -municode. MSVC/other toolchains may produce a different PE and require an explicit separate pin review. The final binary stays local, not in GitHub.

## Scope still open

A new diagnostic transfer must pin this changed helper in its own runtime-pin.json; the original manifest correctly rejects it. Runtime/fixture remain unchanged and separate. Exact launcher selection, input review, NEW run ID and committed coordinator grant are required before any GPU trial. No new run is authorized by this review artifact.

Audit04's receipt patch27357db9... is not stacked here. Worker02's ca52b421 report had no actual source when read; source was requested in issue3comment7385423871. Suspended Job assignment/strict receipt claims remain unadopted until that source is compared. Original/v2 launcher containment, inherited environment, non-DLL/plugin inventory and runtime/toolchain notice provenance gaps remain explicit. Main still owns source reservation. No runtime rebundling clearance, image quality, GPU performance or HAS integration pass is claimed.

## Frozen additive laptop transfer (review only)

[Transfer checksum/input catalog](transfer.json), [independent exact file manifest](transfer-file-manifest.json), [candidate runtime pin](candidate-runtime-pin.json), [one-value manifest diff](runtime-pin-only.patch), [file-only acceptance/refusal checks](transfer-cpu-checks.json).

The new local ZIP is **RTX Prep Diagnostics v3 r2.zip**, 604283 bytes/39 entries/SHA256 `7f66307618fdc75f31f0d8eab3761d2b967e79d5bf56d871d5a20df8ed43a19b`. Independent root FILE-MANIFEST SHA256 `aac349e5b55415ec10d22019e2c5179396264537e3362fe32ac46712e8975f21`. It contains the diagnostic helperd77b..., unchanged ORIGINAL launcher99e7..., NEW runtime-pin.json21bb... and unchanged neutral fixture. Runtime DLLs stay separate. All members/CRC were checked; no old package was overwritten.

No launcher source diff exists: the bytes are unchanged. Only runtime-pin.json's helper_sha256 value changed, as the manifest diff shows. Positive new-helper/new-pin file preflight passed; new-helper/old-pin and old-helper/new-pin both refused exit3. [Strict report schema](runtime-report.schema.json) and [not-run template](runtime-report-template.json) describe exactly this chosen original-launcher/diagnostic-helper pairing.

At extraction ROOT, file-only preflight is `& '.\\Run Diagnostic.ps1' -PythonExe '<actual existing compatible x64 Python executable>' -RuntimeRoot '<existing verified runtime folder>'`. Use the already verified explicit Python3.15.2 on the laptop; do not accidentally select default3.10 with this original launcher. No installation is requested. The same command plus `-Run` is a GPU trial ONLY after Root's matching source/input review and committed NEW serial grant. Default wrapper has no -Run. [Wrapper source](Run-Diagnostic.ps1) is published for review; ZIP filename has spaces.

The failed epoch1 remains complete/released. No transfer/preflight/publication constitutes another GPU grant. Report a new runID, exact input hashes/command and no-active-owned-process confirmation before requesting one. Logs are local; publish only reviewed sanitized bounded observations and terminal/cleanup evidence. The source commit in this package is022ee298c0a76ed978374861386144b9c48a9a50; this later catalog commit adds transfer artifacts without changing that source/PE.
