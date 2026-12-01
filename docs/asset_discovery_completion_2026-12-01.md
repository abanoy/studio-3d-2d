# Asset discovery: integrated completion handoff

Runtime source is **10abb5be56b717f1e91f7fbcbb04ac4e6212e714**. The later
`a59f67eb` provenance handoff and this increment change documentation only.
Workspace: `D:/HAS/asset-browser/checkout-sites-20261201`.
Branch: `worker/asset-discovery-port-handoff-20261201`.

The primary integrated the browser into the reviewed acceptance revision
**ec411bf4349054c57ec5aa8cef92fd2bd45c2d5c**. All fourteen discovery GDScript
modules match byte-for-byte in this checkout, the frozen Full checkout and
`D:/HAS/main/source-snapshot-20261201`. No new shared application hook is needed.

## Verification and scope

The exact combined Full completed session 36294, exit 0/reaped, in 4936.56 seconds:
183 result groups,1283 functional sources unchanged, revision unchanged,21 movie
groups,259 unique private jobs closed and260 receipt paths with provenance checked.
Its one nonzero private job was the expected converter-cancellation test.
The final report and completion record are fresh. No browser correction was found.

Canonical Full has **no discovery-specific result group**. Its pass establishes
the broader integrated regression gate; the browser-specific evidence is retained
separately. The current integration reports were inspected directly:

| Requirement | Implementation and actual evidence |
| --- | --- |
| Local/Online, directory/filename/format filters, offline startup, errors and stale selection | `browser.gd`, `local_scan.gd`, `catalog.gd`; integrated core 111. Tests include select→filter-to-zero/Clear directories, deferred actions, unavailable/malformed replies, cancellation and obsolete responses. |
| Saved directories/preferences and safe Studio use | `preferences.gd`, `studio_bridge.gd`; retained persistence write 4/read 13 and real Studio Neon 27/Classic 27, plus current sites 168 real preference reopen. Guard checks project/scene/selection/sequence ownership, busy operations and `bundle_active`; `.blend` remains listed but cannot close the Studio browser for an unsupported import. |
| Source/type/access evidence and about100-result increments | `providers.gd`, `service.gd`, `catalog.gd`; core 111, earlier paging 25 and actual private paging/notices checks. Retained live source 7130 returned 100→200 unique listings from Khronos/Poly Haven/Sketchfab, English 55/Japanese 22, eight metadata-inferred MMD matches, a permitted thumbnail and actual in-flight cancellation. These are dated observations, not guaranteed future quotas. |
| Query variants and exact ranking | Local deterministic full/reordered/keyword/curated Miku aliases, disclosed generated and sent queries; core 111 and the retained live query results. Unknown names are not guessed translations. |
| International website list |36 sources, including23 added homepages/indices/creators. Integrated sites 168 checks all 23 exact homepage routes, filters, Unknown kept links and three theme layouts; it does not prove live search/API support. Research and source limitations are in the linked directory. |
| Single-select, double-open and large right preview | `browser.gd` split pane and explicit actions; core 111 and retained native preview/image 37, browser 46 and public-viewer Play 13. Optional images and explicit bounded public Khronos GLB geometry preview do not imply a general download API. |
| Embedded page, pasted links, site switching, list-off and Use this page | `embedded_web.gd`, `catalog.gd`, native host; current navigation 67 and earlier actual private navigation 28, including native popup visibility acknowledgement. Poly Haven loaded; SFMLab showed its access challenge. No challenge bypass or extracted catalogue is claimed. BOOTH shop recognition has 67 headless boundary/control checks, not a live shop-inventory qualification. |
| Portable startup/profile and failure handling | Integrated runtime 32 plus actual private portable 18, with rendered original localhost pixels, pointer, close/reopen, checkout-local D: profile, default prepared host detection and closed job/desktop. Native tests keep their dated scope. |
| Safe browsing and provider restrictions | Online startup remains off; metadata/image/GLB jobs are bounded and cancellable. Browsing never automatically downloads, converts or executes models. BowlRoll is website-only and its retired automatic endpoint is rejected before transport. Embedded pages have no Studio object bridge; ordinary visible login/challenge remains for the user. |

The [machine record](benchmarks/asset_discovery_completion_2026-12-01.json)
binds all fourteen source hashes, the exact Full receipt/report hashes and the
five current integrated focused reports. Earlier native/live evidence and fixes
remain linked in the [port provenance handoff](asset_discovery_port_provenance_2026-12-01.md).
No unchanged tests or live-provider requests were repeated for this audit.

## Launch and integration

From this checkout, using the existing Godot 4.6 standard installation:

```powershell
python -B tools/asset_discovery_demo.py
# Or normal Studio:
python -B run.py
```

Studio: Simple **Add → Asset discovery…**, or Advanced **Discover**.
The three existing `app.gd` hooks remain sufficient: menu opens
`AssetDiscoveryBridge`, toolbar installs `studio_bridge.gd`, and quit awaits
its `finish()`. Do not reapply the old patch to an already integrated checkout.
No renderer/model/Source-import/world hook was added by these follow-ups.

Embedded browsing requires a prepared native host/loader and the existing
Windows WebView2 runtime. The portable resolver searches the documented ignored
output locations; an unavailable host gives an explanation and leaves ordinary
default-browser links usable. It installs nothing. New default profile/cache
is `output/discovery-web-profile`; an absolute `HYBRID_WEBVIEW_PROFILE` can override it.
Installed tools remain on C:, while new project files, outputs and caches stay D:.
Existing C: originals and owner-managed `D:/cloudflare` are preserved.

## Explicit remaining limitations

This completes the agreed usable first-version/integration scope, not every
future model-preview idea in the master plan. Native PMX/VRM/MDL/full-material
local preview is unsupported; explicit geometry preview is bounded GLB only.
There is no automatic model retrieval, conversion, execution, Steam subscription,
account login or license/ownership inference. Sounds remain a later extension.

The 36-entry directory is not 36 query adapters or an exhaustive world index.
Aplaybox search/API/thumbnail permission remains unverified and it opens its
homepage. SFMLab can require its normal visible access challenge. BowlRoll has
no qualified automatic collection permission/feed. Homepage reachability never
establishes model availability. Provider outages and sparse searches remain
honest partial results. Source metadata labels can be inferred/Unknown; files
were not inspected to establish native compatibility.

Additional researched leads (VirtualCast, Quappa-EL, corrected YOYOGI MORI domain)
remain documented rather than represented as qualified new adapters. No owner
decision is required to use this increment. Future authenticated integrations or
broader native previews need separate scoped implementation and qualification.
The main worker's separate native tracer and human/device review are outside
the ec411 Full and this handoff.
