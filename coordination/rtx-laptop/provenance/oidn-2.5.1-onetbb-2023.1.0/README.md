# OIDN 2.5.1 / oneTBB 2023.1.0 provenance mapping

This source-only audit reads the existing pinned OpenRemix archive. No DLL was loaded, vendor binary archive downloaded, GPU queried, or package/lease changed. It establishes the intended dependency chain, measured local inventory and notice correspondence. It does **not** establish individual DLL equality to the vendor release or whole-runtime redistribution clearance.

## Confirmed chain

OpenRemix commit `c43ea6bdcbb3dfe18151b5a85d1079d4854f6f44` pins the official OIDN Windows x64 2.5.1 ZIP to SHA256 `f11f91bc072a5e3a564515724cb72ab8fcfbc445c84a84c197ff9b16cc01396f`. Its dependency fetch checks that digest before extraction. Both packaging paths copy all OIDN bin DLLs and doc/*.txt. The Windows packager prefers OIDN's same-named TBB DLLs over the separately compiled OpenUSD TBB. The cross-build script likewise explicitly uses OIDN's newer TBB at runtime. Therefore the OpenUSD build dependency 2021.13.0 and packaged TBB 2023.1.0 are distinct roles, not by themselves a mismatch.

Primary OpenRemix sources: [dependency pin](https://github.com/OpenRenderCollective/OpenRemix/blob/c43ea6bdcbb3dfe18151b5a85d1079d4854f6f44/scripts/common/build-dependencies.py), [Windows packager](https://github.com/OpenRenderCollective/OpenRemix/blob/c43ea6bdcbb3dfe18151b5a85d1079d4854f6f44/scripts/windows/package-runtime.py), [cross-build packaging](https://github.com/OpenRenderCollective/OpenRemix/blob/c43ea6bdcbb3dfe18151b5a85d1079d4854f6f44/scripts/linux/build-windows-remix.py).

OIDN tag v2.5.1 resolves to commit `6602ee2ca38a1a2a02135beed8f6e68eed630180`. Its [build script](https://github.com/RenderKit/oidn/blob/6602ee2ca38a1a2a02135beed8f6e68eed630180/scripts/build.py#L17) explicitly selects TBB_VERSION=2023.1.0 and downloads the official Windows oneTBB archive. Official release metadata pins OIDN ZIP size 56,619,412 / digest above and [oneTBB v2023.1.0](https://github.com/uxlfoundation/oneTBB/releases/tag/v2023.1.0) Windows ZIP size 21,569,804 / SHA256 `cf6ee0c600fcb5c3a9b65e3e6e4781669d06f1bb1e37970d145fcde08eed8da9`. These release archive identities are source metadata, not independently downloaded bytes in this audit.

## Actual packaged inventory

Existing OpenRemix ZIP: 332,011,880 bytes, SHA256 `8f806f293809691f77f04629e743912a756ba4073fe4faffe19bfcb98e312f29`.

All six OpenImageDenoise DLL PE version resources report 2.5.1. tbb12.dll, tbbbind.dll, tbbbind_2_0.dll and tbbbind_2_5.dll report 2023.1.0. These resources are declarative metadata, not executable qualification. Complete measured sizes/SHA256/Git-blob hashes for these and adjacent SYCL/UR DLLs are in mapping.json. No embedded manifest member was found in this archive; the source packager's intended manifest cannot be treated as actual shipped attestation.

## Notice correspondence and license selection

The packaged licenses/OIDN/third-party-programs.txt is **byte-identical** to source Git blob `5752f575c9b255eefdc539fdd6ba2ce2f9631ff8`. The packaged LICENSE.txt, third-party-programs-oneTBB.txt and third-party-programs-DPCPP.txt match the corresponding pinned source **text after CRLF/LF and trailing-newline normalization**, not byte-for-byte. mapping.json retains actual archive hashes separately from locally saved comparison text; the latter was written with an additional final newline and is not an upstream byte anchor.

OIDN's [CMake license selection](https://github.com/RenderKit/oidn/blob/6602ee2ca38a1a2a02135beed8f6e68eed630180/CMakeLists.txt#L148) installs doc/BINARY-LICENSE.txt renamed LICENSE.txt only when OIDN_DEVICE_CUDA is enabled **and** OIDN_DEVICE_CUDA_API matches Runtime.*; otherwise it installs root Apache-2.0 LICENSE.txt. The actual package contains the Apache text. Thus existence of a separate binary agreement in source does not prove that it applies to this particular build or was omitted. Conversely, the Apache file is not proof that all packaged vendor binaries/dependencies have only Apache terms. The exact release build's CUDA API selection has not been independently attested here.

The main OIDN third-party-programs.txt includes oneTBB's Apache-2.0 license text. The companion oneTBB file carries distinct dependency notices (including ITT/hwloc); it should not be substituted for the main license text. Preserve all four packaged OIDN notice files. Relevant pinned [root license](https://github.com/RenderKit/oidn/blob/6602ee2ca38a1a2a02135beed8f6e68eed630180/LICENSE.txt), [binary agreement](https://github.com/RenderKit/oidn/blob/6602ee2ca38a1a2a02135beed8f6e68eed630180/doc/BINARY-LICENSE.txt), [third-party terms](https://github.com/RenderKit/oidn/blob/6602ee2ca38a1a2a02135beed8f6e68eed630180/third-party-programs.txt).

## Remaining bounded gap

Unlike the XeSS audit, no official per-DLL Git blob or per-file release manifest was found and compared. Source pin + matching resource versions + packaging intent do not prove these exact DLLs came unchanged from the pinned vendor ZIP. Closing that requires an approved direct vendor archive comparison or authoritative signed/per-file attestation; neither is performed here. CUDA configuration, signatures, toolchain provenance, SYCL/UR full component identity and runtime functionality remain separate questions. Runtime stays separate; no blanket redistribution or laptop readiness claim follows.
