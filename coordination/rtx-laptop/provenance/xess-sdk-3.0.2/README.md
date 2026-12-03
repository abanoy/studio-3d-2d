# XeSS SDK3.0.2 → packaged SR DLL2.0.2.68: specific provenance mapping

**Finding:** the apparent version discrepancy is resolved for this component. The packaged `xess/libxess.dll` is the content-addressed vendor file in Intel's SDKv3.0.2 commit. Its PE FileVersion/ProductVersion2.0.2.68 is therefore a legitimate vendor-bundle/component pairing, not evidence that OpenRemix shipped an unrelated XeSS binary. This closes the binary/version and paired-notice identity gap **for XeSS only**.

No helper/runtime package, source implementation, pin or executable changed. No DLL load, renderer, GPU, rebuild or public binary upload occurred. [Machine-readable measured evidence](mapping.json) records exact identities and limits.

## Pinned chain

1. OpenRemix `c43ea6bdcbb3dfe18151b5a85d1079d4854f6f44` [upstream.json](https://github.com/OpenRenderCollective/OpenRemix/blob/c43ea6bdcbb3dfe18151b5a85d1079d4854f6f44/third_party/xess/upstream.json) declares Intel SDKtagv3.0.2/revision`8fe81bdbbaf00b3c1b733fd0d830c333dc84e6f0`; the actual gitlink and .gitmodules point to that revision of intel/xess.
2. Intel's annotated tagv3.0.2 is tag object`5ec517a49a1ba8c4ad640361e4eb5227bf0742a5`, whose [target](https://api.github.com/repos/intel/xess/git/tags/5ec517a49a1ba8c4ad640361e4eb5227bf0742a5) is the same8fe81bdb commit.
3. The [Meson rule](https://github.com/OpenRenderCollective/OpenRemix/blob/c43ea6bdcbb3dfe18151b5a85d1079d4854f6f44/third_party/xess/meson.build) consumes its xess/inc headers and selects only bin/libxess.dll for Windows SR. The [Windows packaging rule](https://github.com/OpenRenderCollective/OpenRemix/blob/c43ea6bdcbb3dfe18151b5a85d1079d4854f6f44/scripts/windows/package-runtime.py#L122) copies that binary plus LICENSE.txt and third-party-programs.txt into xess/. The [common packaging rule](https://github.com/OpenRenderCollective/OpenRemix/blob/c43ea6bdcbb3dfe18151b5a85d1079d4854f6f44/scripts/common/package-remix.py#L88) does the analogous bin/xess copy.
4. Intel's [pinned README](https://github.com/intel/xess/blob/8fe81bdbbaf00b3c1b733fd0d830c333dc84e6f0/README.md) describes an SDK bundle containing SR, frame generation and low latency. The bundle's version label does not require each component PE resource to share its major version. No inference that OpenRemix integrates every XeSS3 feature follows.

## Exact packaged-byte evidence

The already verified official OpenRemix ZIP is332011880bytes/SHA256
`8f806f293809691f77f04629e743912a756ba4073fe4faffe19bfcb98e312f29`.

Its selected files were read as bytes, without loading or disassembling the DLL. Git blob identity was computed as SHA1 of `blob <byte length> NUL <bytes>` and compared to the [official Intel8fe81bdb tree](https://api.github.com/repos/intel/xess/git/trees/8fe81bdbbaf00b3c1b733fd0d830c333dc84e6f0?recursive=1):

- **libxess.dll:**77795704bytes; vendor/measured Gitblob`548837c12b215d189884d54db0a480cd3bf2bfd1`; measured SHA256`251659dd84a3e84de67c886a4186e01f3eca49b00641906fe38bb6b807e5d5b7`. Its local PE resource says FileVersion/ProductVersion2.0.2.68, CompanyIntel Corporation, ProductXeSS SDK, OriginalFilenamelibxess.dll.
- **LICENSE.txt:**4194bytes; vendor/measured Gitblob`af0f489e662568d63cb1215a00940e4931343914`; measured SHA256`784be42c39a4a4d03cf85d88e15e59d75828fca773ce45b8dbfffbd7eaf208df`.
- **third-party-programs.txt:**35788bytes; vendor/measured Gitblob`34215d3c141d43114264c6cd4c338e14390f2edb`; measured SHA256`e8d8899dbfc4de0e8ca25560be9358e03c1405d7c956d20a1838c3c709b9b51c`.

The vendor tree supplies Git blob IDs; the SHA256 values above are measurements of the packaged bytes, not claims of a separately published Intel checksum list. All three identities match the same vendor commit. The header `inc/xess/xess.h` is blob`69d654d3ef49770c0bec7c7b869b44735decfe90`; its xessGetVersion API was not invoked. PE metadata is not a runtime API-version observation.

## Terms and exact remaining scope

The paired [Intel Simplified Software License (October2022)](https://github.com/intel/xess/blob/8fe81bdbbaf00b3c1b733fd0d830c333dc84e6f0/LICENSE.txt) permits unmodified binary use/redistribution subject to its notice/terms, nonendorsement and no reverse-engineering/decompilation/disassembly/modification conditions. Its separate-third-party clause points to the [paired notice file](https://github.com/intel/xess/blob/8fe81bdbbaf00b3c1b733fd0d830c333dc84e6f0/third-party-programs.txt); those terms remain applicable. Preserve both exact files and satisfy their conditions in any later distribution decision.

**Closed:** XeSS vendor revision, packaged binary identity, the SDK/component-version pairing, and primary/third-party notice pairing. No unresolved XeSS identity mismatch remains in this observation.

**Not established:** runtime xessGetVersion or GPU behavior, Authenticode-chain verification, compliance for a proposed distribution, or the other runtime/toolchain component gaps. This note does not grant blanket redistribution clearance, change the separate-runtime design, qualify RTX2060/XeSS features, or alter the diagnostic trial.
