# Residual audit handoff for Main

This consolidates the bounded component audits as of 2026-12-03. It is not a request to edit Main or a whole-runtime compliance certificate. Existing packages and pins remain frozen.

## Component correspondence completed

- XeSS: [PR9](https://github.com/abanoy/studio-3d-2d/pull/9), commit3f0fad6308e3bb61b8a128bf9b0298ba695ab9c2. Exact official SDK3.0.2 DLL and both notices match. DLL PE2.0.2.68 is a component version.
- DLSS: [PR11](https://github.com/abanoy/studio-3d-2d/pull/11), commitd60b3a62bfb71b5bcab28af74c886fd5a6102cc1. Four DLLs and both version-specific licenses match official NVIDIA blobs. Proprietary distribution/attribution/mark conditions still require application-level review.
- FidelityFX: companion README.md/mapping.json in this review. Three Windows Vulkan DLLs and license match official SDK2.4.0 blobs; all three DLL paths are expressly listed under the license's MIT-style exception.

Do not repeat those comparisons without changed bytes or a specific new concern.

## Still unresolved

1. OIDN/oneTBB: [PR10](https://github.com/abanoy/studio-3d-2d/pull/10), commit6e8e57db073b8e401138e288bf1e74a3019427f6 confirms source dependency/version/notice mapping, not individual vendor DLL equality. Exact CUDA release configuration and direct vendor per-file attestation remain unknown. Adjacent SYCL/UR components and their complete binary identities remain separate.
2. Whole runtime/toolchain provenance: static dispatch libraries, source-built/modified FSR3.1 shaders/code, other linked third-party components, build receipts and signature/authenticity checks are not certified by these per-file comparisons. Existing role04 compiler-runtime concerns remain open.
3. Distribution: complete component inventory and notices, downstream application terms and any required branding/permissions must be reviewed for the actual proposed bundle. Runtime remains separately obtained; these notes do not clear general redistribution.
4. Launcher/process ownership: role04 identified a launch-to-Job gap, inherited environment/plugin admission and missing receipt format/frame-count validation. Role02 reports a suspended-start/receipt candidate, but PR6 head ca52b4215c0a140d1b177d43c3cf2f6adf4259d7 last inspected contained report.md only. No source patch has been adopted; source review is required when actually published. This is the last source-availability observation, not a claim that no future patch exists.
5. Runtime qualification: the original real laptop epoch1 ended without a successful output/receipt or confirmed active pathtrace. Diagnostic transfer/source/CPU checks are not a GPU pass. Main integration, image/color/lighting correctness, particles/volumes/cels and animation parity remain unqualified. Saved unsupported intent must be refused, not silently dropped.

These residual items are separate from the immutable helper's CPU-reviewed diagnostic changes. No new GPU trial, package rebuild or shared Main file reservation is implied.
