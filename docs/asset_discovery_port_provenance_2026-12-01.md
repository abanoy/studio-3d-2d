# Discovery port provenance for the Wind/helper review

This is a review handoff, not a manifest refresh or new Wind qualification.
Runtime source remains **10abb5be56b717f1e91f7fbcbb04ac4e6212e714**.
No unchanged tests were rerun, graphics started, or main files edited for this handoff.

Both failed Full5c0b guard manifests (`tests/wind_review_port_files.json` and
`tests/helper_preview_port_files.json`) expect the six discovery files' exact
bytes from **1e59f9fb446b63ce508fc41ca1192f91b8704a7c**. All six comparisons pass.
All six actual files in frozen `D:/HAS/main/full-5c0b-20261201` exactly match the
delivered10abb5be Git blobs. These are known, bounded changes from the guard's
actual baseline, rather than unexplained hash drift.

The [machine record](benchmarks/asset_discovery_port_provenance_2026-12-01.json)
contains both guard rows, raw/LF hashes, exact commits and every per-file hunk
header. The complete six-file review diff is retained at:
`D:/HAS/asset-browser/checkout-sites-20261201/output/discovery-port-provenance/base1e59-to10abb-six-files.patch`
(59,399 bytes; SHA256 `1e430ed73ddb4308a36a5cff01936d55519b8f26f85b740819c74f41529f9ffb`).

| File | Actual hunk scope and lineage |
| --- | --- |
| `browser.gd` | d698: large right split pane, single-select/double-open, explicit image/geometry/website controls and session kept links. cf556: pasted URLs, site switching, list-off mode and navigation. fcfccdd: bounded provider menu/details and homepage disclosure.47e: BowlRoll website-only disclosure. No renderer/project import change. |
| `catalog.gd` | d698: Khronos and website-only source entries, bounded source/viewer URL recognition. cf556: URL/provider/query routing. fcfccdd:20 explicit homepage providers.7130:3 researched indices/creator, lowercase percent decoding and shared-host path boundaries.47e: BowlRoll Website only.10abb: strict BOOTH shop-authority recognition. |
| `local_preview.gd` | **Unchanged since qualified d698.** Extract `prepare_bytes` and reusable `_content`; mount bounded GLB geometry inline while retaining the local preview window.8MiB limit and sanitizer retained; camera positioning works before tree attachment. No materials/animation/project import. |
| `providers.gd` | **Unchanged since qualified d698.** Bounded Khronos index/source/binary-variant metadata, fixed URL construction and declared-format evidence. Select the best valid Sketchfab thumbnail up to1024px. No OAuth/download API or blanket rights inference. |
| `service.gd` | d698: add fixed Khronos metadata endpoint to existing bounded batches.47e: remove BowlRoll from scheduler and endpoint allowlist, reject it before transport/HTTP; unsupported sources never fall through to the old feed. Existing cancellation, response/request limits retained. |
| `thumbnail.gd` | **Unchanged since qualified d698.** Exact Khronos screenshot URL allowance; preserve aspect ratio up to768px instead of96px square. Existing1MiB payload/1024px header and type limits retained. |

## Qualified checkpoints and retained evidence

* **d698219bc0c478b0cb72d7462da291e29e89e0d1**:
  [preview/native record](benchmarks/asset_discovery_preview_webview_2026-11-30.json).
  CPU109browser/33preview/136additions; actual private native37model-image,
  46browser and13viewer-Play. Includes actual public Khronos Box GLB/image and
  Sketchfab image fallback; the three unchanged files above retain these bytes.
* **cf556c13e9d315481157fc41d609b044c4e1fc8e**:
  [navigation record](benchmarks/asset_discovery_navigation_2026-12-01.json).
  CPU37navigation and28private native Search/site-change/context/dropdown checks;
  actual child visibility acknowledgements. SFMLab query showed Anubis, not search success.
* **fcfccdd480b96225f24d7740871be04fdf616066**, evidence **c56a687a**:
  [site record](benchmarks/asset_discovery_sites_2026-12-01.json),129CPU and129private
  Windows menu/controls for33sources. Initial height failures are retained and fixed.
* **4436c7992406570e32b62312f8252dc3f1e476f2**, qualified **6857c78b**:
  [portable record](benchmarks/asset_discovery_portable_2026-12-01.json),32runtime
  controls and18actual private default-host/D-profile/pixels/pointer/reopen checks.
  This changes embedded_web/new runtime_paths, not the six guard files.
* **7130afff281c574f44752ae29602d7dd1e776b8c**, evidence **7d59dbd0**:
  [community/live record](benchmarks/asset_discovery_community_sources_2026-12-01.json).
  Sites168/core109/navigation37; actual live100→200unique, English55/Japanese22,
  MMD8, thumbnail and cancellation. BowlRoll returned HTML, not successful RSS.
* **47e6ee1fac6cc98f00e4bb0752fe01547ea6886c**:
  [BowlRoll record](benchmarks/asset_discovery_bowlroll_access_2026-12-01.json).
  Core111/sites168/navigation37/embedded40; zero automatic BowlRoll transport,
  rejected legacy endpoint. Genuine generated Khronos fixture preserves three-provider diversity.
* **10abb5be56b717f1e91f7fbcbb04ac4e6212e714**:
  [BOOTH record](benchmarks/asset_discovery_booth_links_2026-12-01.json).
  Navigation67/sites168; actual pasted shop and Use control with an authenticated
  host fixture, Unknown bookmark and strict spoof/credential/port/encoding boundaries.
  No live shop/API/download qualification is inferred.

## Review boundary

These increments edit no shared `app.gd`, renderer, model, Source import or world
files. Discovery is instantiated through the existing explicit toolbar/menu hook;
its network/profile/GLB actions require opening/opt-in. It is not Wind's evaluator,
helper simulation, model renderer or movie pipeline. New dependencies to review
with the pane are `embedded_web.gd`, `model_preview_fetch.gd`,
`web_runtime_paths.gd` and the optional native `tools/discovery_webview_host.cpp`.
Their matching retained evidence is linked above.

This handoff does **not** approve `src/app.gd` or any other unmatched guard path.
Main must review those separately. Earlier native/source scopes stay explicit;
no historical pass is relabeled as a successful current Full.
