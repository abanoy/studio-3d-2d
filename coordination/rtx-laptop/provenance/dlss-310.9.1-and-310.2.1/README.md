# DLSS 310.9.1 / CNN Ray Reconstruction 310.2.1 provenance

## Result and scope

All four DLSS DLLs and both accompanying license files in the existing pinned OpenRemix Windows ZIP match the **size and computed Git blob SHA-1** of the corresponding official NVIDIA/DLSS repository blobs at the exact declared revisions. The measured SHA256 values also match OpenRemix's pinned sources.sha256. This closes the file/version/license correspondence question for these six files. It does not establish license compliance of a proposed distribution, signatures, runtime activation, performance or RTX 2060 qualification.

No vendor binary was downloaded, no DLL loaded and no GPU queried. The existing archive was read only; packages, pins and the GPU lease were unchanged.

## Revisions and actual files

OpenRemix commit `c43ea6bdcbb3dfe18151b5a85d1079d4854f6f44` declares:
- Main SDK revision [374959484e79a640feaba44c93ac8cfb0a03f5b5](https://github.com/NVIDIA/DLSS/tree/374959484e79a640feaba44c93ac8cfb0a03f5b5), version 310.9.1: SR nvngx_dlss.dll, RR nvngx_dlssd.dll, frame-generation nvngx_dlssg.dll and LICENSE.txt.
- Older revision [af199869c51cf2d71cc64d3db5064788ff38eb02](https://github.com/NVIDIA/DLSS/tree/af199869c51cf2d71cc64d3db5064788ff38eb02), version 310.2.1: only RR nvngx_dlssd.dll plus its own LICENSE.txt, retained for the selected CNN RR model.

The archive is 332,011,880 bytes / SHA256 `8f806f293809691f77f04629e743912a756ba4073fe4faffe19bfcb98e312f29`. Three DLL resource versions read 310,9,1,0 and the older RR reads 310,2,1,0. Resource inspection did not execute these libraries. mapping.json records every measured size/SHA256/Git blob, official path/revision/size/blob and equality result. Official trees report full binary sizes, not LFS pointer sizes.

The license files are distinct:
- 310.9.1: 26,620 bytes, SHA256 `d4216e39ebef5f9b50a6712ebb37beeb5379862a67733a9999c651f21592aaf0`, Git blob `80756566d773cdac55179c5ae16c4495df7f73b5`.
- 310.2.1: 27,176 bytes, SHA256 `21b5daec892b12bea692e66bc8fe45cf5902ccaf3a7b831e78050d8859881c37`, Git blob `8e8c157bbe2f7cfbbd25aa02b42c9f867fe71728`.

## Source chain and loader interpretation

The pinned [upstream declaration](https://github.com/OpenRenderCollective/OpenRemix/blob/c43ea6bdcbb3dfe18151b5a85d1079d4854f6f44/third_party/dlss/upstream.json), [artifact hashes](https://github.com/OpenRenderCollective/OpenRemix/blob/c43ea6bdcbb3dfe18151b5a85d1079d4854f6f44/third_party/dlss/sources.sha256) and [Meson installation](https://github.com/OpenRenderCollective/OpenRemix/blob/c43ea6bdcbb3dfe18151b5a85d1079d4854f6f44/third_party/dlss/meson.build) explicitly distinguish these two directories and rename the older LICENSE-310.2.1.txt to the older directory's LICENSE.txt.

[ngx.cpp](https://github.com/OpenRenderCollective/OpenRemix/blob/c43ea6bdcbb3dfe18151b5a85d1079d4854f6f44/src/native/upscale/ngx.cpp#L79) selects adjacent dlss/310.9.1 normally; when the CNN RR model is selected it searches dlss/310.2.1 first and restarts NGX to change model. The older library is intentional, not an unexplained mixed-version replacement. This is source behavior, not evidence of which library any laptop run actually loaded.

The upstream README's Linux RTX 2080 measurements and model/driver comments are not Windows RTX 2060 test evidence. Presence of the frame-generation DLL does not confer support on Turing. Current HAS diagnostic trials have upscaling disabled and must continue to report actual pathtrace activation separately.

## License consequences and limits

Both exact official [310.9.1 license](https://github.com/NVIDIA/DLSS/blob/374959484e79a640feaba44c93ac8cfb0a03f5b5/LICENSE.txt) and [310.2.1 license](https://github.com/NVIDIA/DLSS/blob/af199869c51cf2d71cc64d3db5064788ff38eb02/LICENSE.txt) are NVIDIA RTX SDK agreements, not OpenRemix's Apache license. Preserve both complete texts with their corresponding files.

Their distribution provisions require incorporation in an application with material additional functionality, protective downstream terms and compliance with restrictions; standalone SDK distribution is restricted. Their supplements impose SDK attribution and NVIDIA mark placement for applications incorporating DLSS/NGX, with separate mark-use conditions. Retaining a license file or adding a credit line alone does not demonstrate all these obligations are met. Third-party terms can apply separately. This note maps the exact files and highlights requirements; it does not approve a bundle or certify legal compliance. Keep the runtime separate pending review of the actual distribution and applicable terms.

Remaining questions include signatures/authenticity beyond source-blob identity, toolchain and dispatch-library linkage, compliance of application branding/terms and other runtime dependencies. No package regeneration or new GPU trial follows from this audit.
