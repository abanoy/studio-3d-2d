# Windows FidelityFX / FSR file correspondence

The three packaged Vulkan FidelityFX DLLs and their LICENSE.md are byte-identical by computed Git blob SHA-1 plus size to the official SDK revision declared by OpenRemix. Full measured SHA256 and per-file comparisons appear in mapping.json. No binary download/load, GPU work, rebuild, package/pin change or lease change occurred.

## Exact source chain

OpenRemix `c43ea6bdcbb3dfe18151b5a85d1079d4854f6f44` has a [submodule declaration](https://github.com/OpenRenderCollective/OpenRemix/blob/c43ea6bdcbb3dfe18151b5a85d1079d4854f6f44/third_party/fidelityfx/upstream.json) for official FidelityFX-SDK v2.4.0, revision `7539ae8b6568ad29ed78a753404351daf3b5cca7`. Its [Meson install](https://github.com/OpenRenderCollective/OpenRemix/blob/c43ea6bdcbb3dfe18151b5a85d1079d4854f6f44/third_party/fidelityfx/meson.build) and [Windows packager](https://github.com/OpenRenderCollective/OpenRemix/blob/c43ea6bdcbb3dfe18151b5a85d1079d4854f6f44/scripts/windows/package-runtime.py#L117) copy precisely these three signedbin DLLs and Kits/FidelityFX/docs/license.md into fidelityfx/.

Actual existing OpenRemix archive: 332,011,880 bytes, SHA256 `8f806f293809691f77f04629e743912a756ba4073fe4faffe19bfcb98e312f29`.

| File | Bytes | PE version | Official Git blob |
|---|---:|---|---|
| amd_fidelityfx_loader_vk.dll | 39184 | 1.0.2.4555 | fb9877780927cd41ee0a25d5cd9314da118ddd27 |
| amd_fidelityfx_upscaler_vk.dll | 36135696 | 4.1.2.4555 | 9e2fade37c51fc2fd6323218bf3d736969e9dd2a |
| amd_fidelityfx_framegeneration_vk.dll | 36806928 | 4.0.2.4555 | ed7b4c7552821bed77b2839129a8c19514781835 |
| LICENSE.md | 65770 | n/a | aef7adddbcf121c1f7f1248fe97de0f7f7a3d719 |

Official [non-LFS tree metadata](https://api.github.com/repos/GPUOpen-LibrariesAndSDKs/FidelityFX-SDK/git/trees/7539ae8b6568ad29ed78a753404351daf3b5cca7?recursive=1) reports the complete DLL sizes and these matching blobs. SDK 2.4.0 is an umbrella version; differing component PE versions do not demonstrate mixed provenance. File resources were read without executing DLLs. The directory name signedbin does not substitute for an independent Authenticode validation, which was not performed.

## Specific license mapping

The exact packaged [license](https://github.com/GPUOpen-LibrariesAndSDKs/FidelityFX-SDK/blob/7539ae8b6568ad29ed78a753404351daf3b5cca7/Kits/FidelityFX/docs/license.md) is 65,770 bytes / SHA256 `32357259b965d6a8001e9e508ba60eda6034027c5923a7d226ffbaff813c2bfb`.

Its opening default terms specify binary redistribution and restrictions, **but the following enumerated exception list explicitly names all three selected Vulkan DLLs**, at lines 651, 654 and 658. That list concludes at line 983 and assigns the MIT-style permission/copyright-retention/disclaimer terms at lines 986–992. Consequently the default opening restrictions must not be blindly assigned to these named exceptions. Preserve the complete actual license rather than a replacement credit or truncated paragraph. This is a path-specific reading of this revision, not a license claim for every SDK or runtime file.

## Distinguish the separate FSR 3.1 source path

The separate [fsr31 upstream file](https://github.com/OpenRenderCollective/OpenRemix/blob/c43ea6bdcbb3dfe18151b5a85d1079d4854f6f44/third_party/fsr31/upstream.json) declares SDK v1.1.4 commit c6efa6bf7f2027b3ec94f28578bb5965eabb9e55 / FSR 3.1.4, with copied and patched source hashes. Its [Meson file](https://github.com/OpenRenderCollective/OpenRemix/blob/c43ea6bdcbb3dfe18151b5a85d1079d4854f6f44/third_party/fsr31/meson.build) builds a static library with OpenRemix shader blobs. That source-built path is not the identity of the three official Windows DLLs above; source declarations alone do not attest the static code in the release remix.dll.

[ffx_library.cpp](https://github.com/OpenRenderCollective/OpenRemix/blob/c43ea6bdcbb3dfe18151b5a85d1079d4854f6f44/src/native/upscale/ffx_library.cpp) loads the adjacent FidelityFX loader and resolves its API. Provider selection can be affected by REMIX_FSR_VERSION. Presence of these libraries does not establish a selected/active provider, FSR/frame-generation support on RTX 2060, or runtime correctness. No existing package is changed by this audit; optional upscalers remain separate from the actual pathtrace admission gate.
