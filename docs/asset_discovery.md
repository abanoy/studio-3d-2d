# Asset discovery browser

Current continuation: `worker/asset-discovery-booth-links-20261201`, in
`D:/HAS/asset-browser/checkout-sites-20261201`, following the qualified portable
browser increment `6857c78b`. The directory now has36 sources, including the20
requested non-English homepages and three further researched indices/creator pages.
Current headless checks pass core111/sites168/navigation67/embedded40. BowlRoll
is now website-only: current terms require administrator permission for automatic
collection, and no published syndication grant was established. Prior actual public
metadata100→200, English55/Japanese22 and in-flight cancellation. Native menu129
and portable-browser18 retain their earlier explicit source scopes below.
New browser profile/cache stays beside the checkout in ignored output; no new
shared Studio hook is required. Source links, limitations and research evidence:
[expanded website directory](asset_discovery_sources_2026-12-01.md).

Earlier preview follow-up: `worker/asset-discovery-preview-20261130`, independently checked
out from `origin/main` `1e59f9fb446b63ce508fc41ca1192f91b8704a7c`.
The November 30 increment changes discovery modules only; the existing Studio
hooks remain sufficient. Native website verification is recorded separately below.

Originally implemented on `worker/asset-browser-live-20261121`, based on GitHub `main`
`243e6a1edf1aee5cd07f107a34775db49a2caa01` (checked November 21, 2026).
Continues the preserved initial `worker/asset-browser-20261121` / `85d07df0`
implementation; that earlier branch and its checkout outputs are retained.
This feature checkout integrates the browser into normal Studio with two menu
hooks and one shutdown hook. Other checkouts and installed Studio remain unchanged.

Final integrated verification: **ec411bf4349054c57ec5aa8cef92fd2bd45c2d5c** passed
the 183-group canonical Windows Full, exit 0 with source unchanged and all 259
unique private jobs closed. Discovery behavior has its own retained focused
checks; Full does not contain a discovery-specific group. See the
[completion handoff](asset_discovery_completion_2026-12-01.md) for exact scopes,
source identity, launch and remaining limitations.

## Launch

From this checkout, with the existing Godot 4.6 stable standard installation:

```powershell
python run.py
# Simple: Add → Asset discovery…; Advanced: Discover
# Standalone browser, without the rest of Studio:
python tools/asset_discovery_demo.py
```

Alternatively set `HYBRID_GODOT` to that engine's executable first. No dependency
installation, model files or project are needed. The engine project/main scene
remains unchanged. The demo offers Neon, Classic light and
Classic dark using the existing `studio_theme.gd` implementation.

Local starts offline. Choose one or more directories; filename search updates
the list, and the format menu combines with it. Clear directories starts over.
Selecting a filename shows its full path and extension-only evidence. **Use
selected local file** emits a path to the parent; the standalone demo reports
that selection without importing anything. Cancellation keeps partial filenames.
**Preview GLB geometry** explicitly opens a separate, orbitable geometry-only
window for supported GLBs. It does not change the Studio project or source file,
start a converter or fetch external resources. See its limits below.

Directories, provider, separate Local/Online format filters, the last tab and name
expansion choice survive restart in a personal JSON file. The standalone default
is `output/discovery-preferences.json`; the Studio bridge places it beside the
existing display preferences. It is not embedded in HAS projects. Network access
always restarts off; discovery preferences never store queries, accounts,
credentials or images. The optional website browser has its own WebView2 profile,
which can retain normal site cookies and sessions outside the repository.
Returning to Local rescans saved directories; missing directories report errors.
Settings are schema-checked, limited to 32 directories / 64 KiB, and replaced by
temporary-file rename. Failed writes retain the previous file. Malformed settings
show defaults and a useful error without being overwritten on startup.

Online has independent website and format menus. Enable online access and press
Search (or Enter). An empty query starts discovery. The first batch targets 100
unique listings across the available metadata providers. Scrolling to the bottom
requests another batch; **Load another batch** provides the same explicit fallback.
Each adds up to another 100, preserving the relative order of earlier results while
moving newly discovered exact matches ahead of broad matches. This is a target,
not a fabricated quota: restricted, exhausted or failing providers can produce
fewer results. Website search links do not count as listings.
An activity bar shows work in progress. For a website-only provider, **Open
website search** is available directly beside the paging controls, even with
online access disabled. Other website/query variations are under provider details.

Single-click selects a listing. Double-click, Enter or **Open source page** opens
it in the default browser. Merely selecting a row never opens a website or fetches
a model. Subscriptions, conversion and model execution are not part of discovery.
**Thumbnail preview** is a separate opt-in, off by default. With online access
enabled, it loads only the selected result's supplied Poly Haven/Sketchfab CDN
image. **Try 3D preview** separately requests a supported public GLB, currently
limited to declared Khronos catalogue variants. A thumbnail never establishes a 3D preview or
access permission. Other providers do not gain image requests via website links.

## Implemented boundaries

| Area | Behavior |
| --- | --- |
| Local enumeration | PMX/PMD, VRM, MDL, GLB/glTF, FBX, OBJ and Blend filenames; recursive selected directories; hidden entries and links skipped. No archive or model parsing. |
| Explicit local preview | GLB only, maximum 8 MiB, embedded geometry buffers only. Materials/images/animations/morphs/cameras/extras/extensions are removed from an in-memory preview copy before import. Required extensions and compressed buffers are refused. No source file is rewritten. Counts, buffer bounds, node hierarchy and instanced vertex counts are bounded; at most 256 joints per skin. A separate world/camera renders plain geometry with an orbit slider. Parsing is synchronous after the explicit click; full-material/native-format previews remain unsupported. |
| Format labels | MMD, SFM, VRM, GMod, glTF, FBX, OBJ, Blend, Source MDL and Unknown. Title/tag hints visibly say **(inferred)**; the Khronos catalogue's explicit variants are declared metadata. The selected-row details explain that file contents were not inspected. Provider identity alone never supplies a format. |
| Local MDL | Labelled Source MDL. SFM/GMod cannot be distinguished from the extension; neither compatibility is invented. |
| Access | Sketchfab viewerUrl gives Preview (source-site viewer); isDownloadable=true gives Downloadable, not a tested retrieval; explicit isProtected=true gives Password. Missing download/login/password information remains Unknown in labels/evidence. No current adapter has evidence for an item-specific Login required badge. |
| Names | Original query, ASCII width/case/spacing normalization, reverse word order, explicit aliases, individual words. Expand names can be disabled. Original titles are retained. |
| Aliases | Only Hatsune Miku / Miku Hatsune / 初音ミク / 初音未来 are bundled; primary references are in the source notes. Unknown names are not translated. |
| Query disclosure | Shows generated variations and actual Sketchfab queries sent. Poly Haven/feed matching is local against fetched metadata. Website searches let the user choose a variation. |
| Ranking | Exact loaded titles first, then contained full/reordered names and known aliases, then broad words. Newly fetched exact matches move ahead of earlier broad matches; existing rows retain their relative order and the visible row anchor is restored. Unfetched remote matches cannot be ranked. |
| Duplicates | Provider item IDs and source-page URLs (without query/fragment for the three current path-ID adapters); distinct entries sharing a title remain distinct. |
| Requests | One metadata request at a time, at least 600 ms apart, at most six requests per batch, 12-second timeout, 4 MiB response limit, no redirects/cookies/authentication. Normal editing never opts into networking. |
| Throttling | HTTP 429 stops that provider, preserves partial results and observes numeric Retry-After (at least 60 seconds). Without the header, wait 60 seconds; unrecognized/date-form hints pause that provider for the session. No automatic retry. Search can retry other failures. |
| Cache | Poly Haven metadata in memory for ten minutes; no persistent network cache or downloaded artwork. |
| Thumbnail bounds | Approved HTTPS image endpoints only; no redirects/auth/cookies. One image request at a time, at least 600 ms apart, 8-second timeout, 1 MiB encoded limit, dimensions checked before decoding (maximum 1024x1024), aspect-preserving display up to 768 pixels on the longest side, eight cached images/errors in memory. Failures show a placeholder; 429 pauses image requests for this browser session. |
| Cancellation | Search/filter changes, Cancel, disabling network, switching tabs and closing the wrapper stop obsolete work. Generation checks reject late responses. |
| Local limits | 50,000 entries, 10,000 matching filenames, 32 directory levels; scan slices at most 128 entries / about 3 ms per frame. Errors and limits are reported. Slow filesystem calls themselves can still stall; arbitrary network-drive latency is not solved by this cooperative scanner. |

## Integration hooks (primary worker applies separately)

The **three-line app.gd integration is already applied on this feature branch**. It is the
only shared application source changed. Renderer/model/import/world files,
project.godot and the canonical verifier remain untouched. The independent patch
is retained for the primary to review or apply when adopting modules separately:

```powershell
git apply --check docs/asset_discovery_integration.patch
git apply docs/asset_discovery_integration.patch
```

Do not apply that patch again after adopting this branch's integrated app.gd.
The patch keeps app.gd's original CRLF source context and line endings.

One line adds **Asset discovery…** to Simple's Add menu. Another calls
`preload("res://src/discovery/studio_bridge.gd").install(self, toolbar)` beside
Installed in Advanced. The module owns its button/window and needs no app member.
A third line awaits the bridge's `finish()` in `quit_studio`, after setting
`closing_studio`. It drains pending browser requests before the SceneTree quits.
The earlier patch-only increment was tested in a disposable copy. Current tests
copy the already integrated application source, verify exactly one bridge install
and exercise both real entry points. They never modify the primary's checkout.

The bridge captures recovery session/revision, sequence owner/generation and
world/joint selections when opened. The deferred local callback checks them again,
checks active import/export/project/dialog/height-review/sequence operations and
**source_import.bundle_active**, validates the file and supported extension, then
calls the ordinary `import_actions.add(path, true, 0)`. The window is closed before
that call. Stale or busy callbacks report an error and preserve the scene; they
never silently retarget another scene or selection. Online actions remain browser
only. No HAS schema changes or alternate import pipeline are introduced.

For embedding, instantiate `browser.gd` in an existing Control, inherit the parent
theme, and connect `local_file_selected(path)`. `source_page_opened(url)` is an
optional notification. Call `cancel()` before hiding a retained panel; freeing
the panel also cancels work. `window.gd` already does this when closed. The wrapper
returns a Window and exposes its panel via `get_meta("discovery_panel")`.
Embedded panels may set `preferences_path` before adding them to the tree; use an
empty string for session-only behavior. The wrapper accepts the same setting in
its optional third options dictionary. The guarded Studio bridge is the preferred
import integration; the raw panel signal does not itself enforce host ownership.

## Actual verification and limits

`python tests/verify_asset_discovery.py` passes **88 runtime checks** in Godot
4.6 stable, headless. It operates production Controls, including viewport mouse
events for Search and the online Tree, FileDialog directory-selection signal,
filter/button/tab signals, real filesystem enumeration of synthetic empty model
filenames, and production response parsers through an injected metadata transport.
Browser openings are intercepted; no owner browser is opened by tests.

Coverage includes mixed 100 + 100 batches, preserved first-batch order, repeated
IDs/URLs, distinct same-title records, Japanese queries/RSS, exact ranking,
Unknown/protected metadata, malformed JSON/field types/RSS, 403, timeout, 429,
cooldown, cancellation, stale replies, online opt-out, safe source URLs, unchanged
fixture files, three themes, and the standalone window's open/close lifecycle.
The initial run found truncated RSS accepted by Godot's parser; explicit nesting
and closure checks fixed it. Pointer testing also exposed reselect activation;
the final Tree handler opens directly from the clicked row and supports Enter.

The earlier `e1383a38` live probe (`--live --require-listings`) passed using
the actual production HTTPRequest and UI paths with host network access. Initial
discovery returned **100 real individual listings** (76 Poly Haven / 24 Sketchfab),
then **200 total** (152 / 48) with no repeated identities or lost earlier entries.
The English name search returned **54** unique listings after five queries,
including Japanese/Chinese aliases; **21** matched a separate `初音ミク` query.
The name search honestly stopped short of 100 with more available. A real
in-flight request was cancelled, its HTTPRequest released and loading cleared.
Cold startup was offline; opening a real result's source URL was intercepted
in the test. No model/image file or actual download was requested. Counts are
observations of that run, not permanent provider guarantees. The non-strict
`--live` mode records provider outages without inventing a success requirement.
Earlier restricted-shell DNS failures remain historical failures; host access
resolved that test environment limitation.

`python tests/verify_asset_discovery.py --graphical` passed **100 runtime checks**
on the private Windows desktop with Intel OpenGL, including pointer interaction
and six inspected PNG captures: Neon, Classic light and Classic dark at 1240x860
and 960x700. Each owned child/desktop/job closed; no foreground child was observed.
The earlier restricted-shell private-desktop refusal remains historical. The
new layout assertion initially confused native pixels with stretched viewport
coordinates; comparing the viewport boundary fixed the fixture. The fixture now
uses the same background surface as the demo, preserving readable Classic text.
No application tolerance was relaxed. Captures stay ignored in output, outside
Git. See `docs/benchmarks/asset_discovery_2026-11-21.json` for safe run observations.
Only focused discovery checks ran; no complete-suite or owner-acceptance claim.

Remaining limitations: several providers are website-only, BowlRoll's historical
mixed-content feed is not currently RSS, known-type filtering can exclude useful
Unknown entries, and aliases are deliberately small. Fully materialled/native
3D previews, sounds and account APIs are later work. Thumbnails are selected-item previews rather
than an image grid; cache and opt-in last for the current browser instance.
There are no blocking owner decisions for this increment.

The live BowlRoll endpoint returned HTML instead of RSS (HTTP 200). Its historical
RSS adapter remains available if RSS returns, but current BowlRoll discovery is
website-only in practice. No HTML scraping fallback was added. Steam, SFMLab,
BOOTH and VRoid likewise have website actions rather than fabricated result rows.

## Persistence, thumbnails and guarded integration follow-up

The persistence increment is based on the preserved `e1383a38` browser. Its
patch-only scope is historical; the subsequent integration increment applies the
two hooks in this feature checkout and adds explicit local geometry preview.

```powershell
# New checks: thumbnail limits + two-process persistence + patched real Studio
python tests/verify_asset_discovery_additions.py
python tests/verify_asset_discovery_additions.py --graphical
# Thumbnail/persistence scopes without another Studio run
python tests/verify_asset_discovery_additions.py --persistence-only
# Actual public provider/filter/image retrieval, separate from fixture tests
python tests/verify_asset_discovery.py --live --require-listings
```

Executed scopes, kept separate:

- **21 thumbnail checks:** generated PNG/JPEG/WebP decoding, pre-decode dimension
  and encoded-byte limits, approved URLs, offline default, selected-row opt-in,
  eight-entry cache bound, 503/429, cancellation/stale image rejection and visible
  inferred-format labels. Fixture images/transport do not prove provider access.
- **17 persistence checks in two fresh processes:** actual Unicode directories,
  independent filters/provider/tab/expansion, network opt-in not saved, clear-list
  persistence, malformed/oversized/invalid values, failed-write preservation and
  no startup rewrite of corrupt settings. These are actual JSON writes/readbacks.
- **22 patched real-Studio checks per theme headlessly**, then **23 per theme
  on private Windows desktops** (extra capture check): Simple menu, Advanced
  toolbar, offline opening, online-only source action, bundle queue and active
  operation guards, stale document/world/joint/sequence refusal, missing and
  unsupported files, real generated-GLB import and Undo. The patch is applied only
  to a disposable source copy; the root app.gd hash is checked before/after.
- **100 standalone private-desktop checks** rerun after the additions, including
  six inspected theme/size layouts. Two real-Studio captures were also inspected.
- Updated **live provider probe** retrieved 100 then 200 real mixed listings,
  English/Japanese hits, an MMD-filtered Sketchfab subset, and one public Poly
  Haven thumbnail after explicit opt-in. It checked actual in-flight cancellation.
  Current counts and safe evidence are in
  `docs/benchmarks/asset_discovery_persistence_integration_2026-11-21.json`.

Observed failures were fixed rather than waived: JSON numeric tabs deserialize
as floats (the preference reader now validates/canonicalizes them); the initial
integration fixture compared doubled Windows argument separators with normalized
scanner paths (the launcher now passes forward-slash paths); a NUL literal in a
validation check emitted parser warnings (validation now checks UTF-8 bytes).
Initial attempts and local captures remain in ignored output; no private model,
generated binary or thumbnail image was added to Git. Earlier 88/100 checks and
100→200 / 54-English / 21-Japanese retrieval remain historical scopes, not a new
single aggregate run. No complete-suite or owner-acceptance claim is made.

## Integrated geometry-preview checkpoint

The subsequent feature-branch increment includes the two normal Studio hooks
and **Preview GLB geometry**. A current focused invocation passed **109 checks**:
17 preview, 21 thumbnail, 17 two-process persistence, and 27 integrated Studio
controls in each of Neon/Classic on private Windows desktops. Preview images
were inspected and show the generated cube. Preview preserves source bytes and
the Studio world; the same selected cube then imports through ordinary
ImportActions and is removed by ordinary Undo. The normal main.tscn entry also
started headlessly and exited successfully in a bounded startup smoke without
recovering an existing project. No installation was changed.

The live provider probe on the integrated code returned 100→200 mixed listings,
55 English-name hits, 22 Japanese-name hits, eight MMD-filtered Sketchfab hits,
one explicitly enabled public thumbnail and real cancellation cleanup. These
counts are observations, not provider guarantees. Current safe evidence is in
`docs/benchmarks/asset_discovery_integrated_preview_2026-11-21.json`.

The preview hierarchy validator initially needed an explicit GDScript int type;
that compile failure occurred before graphical launch and was fixed. Materials,
animation/morph fidelity, preview conversion of other formats and large GLBs
remain unsupported. The full HAS suite and owner acceptance are separate work.

## Native shutdown follow-up

An additional live lifecycle audit found a real leak: closing a browser during
its native HTTPRequest freed its nodes, but Godot reported one resource still
in use at exit. The wrapper now hides/cancels immediately, allows a frame for
nested service work to unwind, then frees the window. Explicit local imports
wait until that close completes and recheck ownership/busy/closing state.

Studio's shutdown hook similarly awaits the bridge before quitting. New live
checks close the actual window during a native connection and quit actual Studio
with one pending. Both free the window/service/request without ScriptError,
ObjectDB-leak or resources-still-in-use diagnostics. Run them independently:

```powershell
python tests/verify_asset_discovery.py --close-live
python tests/verify_asset_discovery.py --quit-live
```

The current headless additions run passes **111 checks**, including 28 real
Studio controls per theme, with new refusal checks for a closing application
and a scene change during deferred close. Earlier 109/private graphical results
remain historical; no new GPU run was performed while the primary owns that
slot. Safe evidence is `docs/benchmarks/asset_discovery_shutdown_2026-11-21.json`.
The primary should adopt the current three-hook patch rather than the older
two-menu-hook checkpoint alone.

## Primary-review selection correction

Selections are reconciled against the current scanner/provider rows and active
filters before rendering, source actions, preview or Use. Filtering to zero or
clearing directories now deselects the Tree, clears the selected record and
disables local actions. The actions also recheck before the deferred refresh can
run. The wrapper revalidates the chosen path during its close delay, suppressing
an import if the filter/directories/selection changed after Use was clicked.
Focused checks pass: 104 browser controls (including both stale-action routes)
and the separate 111 headless additions controls, with valid import/Undo retained.
No shared application source changed in this corrective increment. See
`docs/benchmarks/asset_discovery_selection_2026-11-21.json`.

## Follow-up Studio import policy

On `worker/asset-browser-followup-20261121`, the Studio bridge supplies its
supported local extensions to the panel. A selected `.blend` stays listed, but
its button reads **Studio import unavailable**, remains disabled and explains
that a supported GLB export is needed. Forced button signals and delayed
callbacks also check this policy, keeping the browser open and the scene intact.
Standalone panels without a host restriction keep their existing path-callback
semantics. Focused headless checks pass: 107 browser and 117 additions controls,
including 31 actual Studio checks per theme. Shared app/render/import/world
sources are unchanged by this follow-up.

## Follow-up automatic batches and source notices

The follow-up branch adds bottom-of-list batches from wheel/pan, scrollbar and
Down/Page Down/End input. Each still passes through the existing provider limits.
Programmatic anchor restoration, layout changes and idle frames do not request
more results. Cancel, a new search, tab changes and disabling online access
invalidate pending scroll actions. Exhausted and unavailable sources do not
loop; the manual batch control remains available for short lists and failures.

Opening a Source Filmmaker or Garry's Mod Workshop search first explains that
retrieval remains with the source site/Steam and individual requirements vary.
**Open source website** is explicit. **Do not show again for this source** is
saved only after confirmation, independently for the two applications. Cancel
does not open a page or save the choice. Older preference files remain valid;
remembering a notice never opts into online metadata access.

Studio reuses the last local Source-browser discovery cache when available and
labels it as possibly out of date. A configured GMod folder can be reported as
an existing folder only. Missing detection remains **Unknown**. No new Steam
scan, program, subscription, installation or download is started. Neither a
folder nor a cached detection establishes ownership, a license or item access.

Focused CPU checks: 108 browser controls; 24 paging guards (explicit scrollbar
ranges because headless Godot does not draw native scrollbar ranges); 135
additions controls, including 14 notice/restart checks and 33 real Studio checks
per theme. Live retrieval still returns 100 then 200 distinct listings, 55
English-name hits, 22 Japanese-name hits and eight MMD-filtered hits; optional
thumbnail loading and native cancellation pass. BowlRoll still returns HTML
instead of RSS and is honestly unavailable as a fetched listing provider.
These observations do not establish future provider availability.

```powershell
python tests/verify_asset_discovery.py --paging
python tests/verify_asset_discovery_additions.py --notices-only
```

Native private-desktop qualification then found and fixed a real scrollbar bug:
the first recursive search chose a hidden editor's nested bar. The lookup now
prefers the Tree's own direct bar. A CPU regression assertion checks that parent.
Actual graphical wheel paging passes **24 checks**, including 100→200→300→400→500,
exhaustion, cancellation and malformed/unavailable providers. Native notice
checks pass **18 controls** across fresh Neon and Classic processes, with real
Cancel/checkbox/Open clicks and inspected, fitting notice captures. The first
notice fixture sent events to the wrong embedded viewport; its corrected root
routing passes. Failed runs and private launcher receipts remain preserved.
All actual private jobs/desktops closed; none reached the owner's foreground.
No full HAS suite was rerun for this independent browser increment. See
`docs/benchmarks/asset_discovery_native_paging_notices_2026-11-21.json`.

## November 30: larger preview and optional website browser

The draggable split gives most of the width to a right-hand preview pane.
Source images retain their aspect ratio. Single-click selects; double-click or
an explicit source action opens the default browser. A source without fetched
listings still offers **Browse website here** after online access is enabled.

**Browse website here** explicitly starts a Windows child-window WebView2 host.
Back, Forward, Reload, Stop and Close website operate the normal website.
The displayed address stays visible. **Use this page** keeps its current address
and title in a separate, session-only Kept pages list, deduplicated and capped at
100. These are website links with **Unknown** access, not fetched model results.
Double-click a kept page to open its source externally. This action never invokes
the Studio import callback. Unsupported destinations remain browsable but cannot
be kept as a recognized provider link. SFMLab homepage/challenge links are not
misrepresented as individual model listings.

Site JavaScript runs normally within WebView2. Users handle any site login or
access check themselves; Studio does not solve challenges, inject cookies from
another browser, extract a protected catalogue, or fetch a page invisibly.
Anubis may still refuse the embedded browser. SFMLab's [terms](https://sfmlab.com/about/tos/)
restrict automated scraping; its current home response was an Anubis check.
The source website and default-browser fallback remain available.

**Focus preview** opens the official public Sketchfab embedded viewer when the
current model URL identifies one. Turning it off returns to the original source
page, including its normal canonical redirect. Alternatively, a recognized
Sketchfab iframe can be enlarged using a reversible local style. An unfamiliar
website, login page or access check is left unchanged. This is not a general HTML
stripper and does not extract page content. Controls outside the website remain
available to turn focus off or close. Some provider viewers need their own Play
button before interactive 3D starts; this normal action was tested too.

The native host exposes no Studio objects or web-message bridge to page scripts.
Its private loopback control connection requires a random per-launch handshake.
Downloads, automatic popups, device/location/notification permission requests and
external-application launches are blocked. HTTPS navigation remains normal.
User-initiated new-window links stay in the same pane. A site whose sign-in needs
separate popups may therefore require the default browser instead.
The host exits when its connection or owning Studio process closes. Cancel,
network opt-out, switching tabs and closing discovery close it; reopening Studio
does not automatically reopen a website.

Preparation uses the already installed WebView2 Runtime and an existing native
compiler. No compiler, browser or application is installed:

```powershell
python -B tools/build_discovery_webview.py --fetch-sdk
python -B tools/asset_discovery_demo.py
```

The build retrieves only the pinned Microsoft native SDK header, x64 loader and
license into ignored `output/webview2-sdk`, checks the package SHA-256, then builds
`has_webview_host.exe`. The installed LLVM-MinGW compiler is detected; elsewhere
pass `--compiler` or set `HYBRID_CLANG`. This is a standard Godot build with no
.NET packages. Generated executables, SDK files, browser profiles and captures
are not committed. Runtime distribution must include the host, Microsoft loader
and its license; `HYBRID_WEBVIEW_HOST` can point to that host beside the loader.
Without preparation, a useful error leaves the default-browser action working.
The separate profile now defaults to this checkout's ignored
`output/discovery-web-profile` (earlier builds used `user://discovery-web-profile`);
it does not reuse the
owner's Edge/Chrome profile. Normal site cookies/login sessions and browser cache
may persist there. Website viewers fetch their own ordinary web resources;
blocking file downloads does not turn off a website's image/WebGL resource loads.

**Try 3D preview** is independent of the website browser. It explicitly fetches
only a catalogue-declared Khronos binary GLB, at most 8 MiB, with no redirects,
cookies or authentication. The existing geometry sanitizer mounts it in an
isolated viewport; materials and animation are omitted. No model is written to
disk or imported into the project. Cancellation/stale responses are discarded;
429 pauses this preview source for the session. Other sources retain their
image fallback. In particular, Sketchfab's [download API](https://sketchfab.com/developers/download-api/downloading-models)
requires OAuth; the ordinary [embedded viewer](https://sketchfab.com/developers/viewer)
is a separate browser-based route, not evidence of download permission.

New directory choices and actual capabilities:

| Source | Implemented discovery method and limits |
| --- | --- |
| [Khronos sample assets](https://github.com/KhronosGroup/glTF-Sample-Assets) | Fixed public JSON index, local name/tag matching and 100-result pool batches; declared glTF variants and supplied PNG/JPEG/WebP screenshots. Per-model README/license, not a character marketplace. |
| [Niconi 3D / ニコニ立体](https://3d.nicovideo.jp/) | Japanese model community link only; current search/API/access unverified. |
| [DeviantArt](https://www.deviantart.com/search) | Website query link; may include artwork or creator download links. API OAuth is not configured. |
| [Kenney](https://kenney.nl/assets) | Source catalogue link with 3D asset packs; no fabricated individual-model cards or automatic pack extraction. |
| [OpenGameArt](https://opengameart.org/art-search-advanced) | Website `keys` query; mixed media, individual license/files must be checked. No catalogue API configured. |

Existing SFMLab, Steam Workshop, BOOTH and VRoid remain honest website-only
providers. New links do not contribute to the approximately 100 fetched-result
target. Unknown formats/access stay Unknown; no new ownership claim is inferred.

Focused verification for this increment:

```powershell
python -B tests/verify_asset_discovery.py
python -B tests/verify_asset_discovery.py --preview-browser
python -B tests/verify_asset_discovery.py --embedded
python -B tests/verify_asset_discovery_additions.py
python -B tests/verify_asset_discovery.py --preview-live
# Serial private Windows graphics only, after coordinating the GPU slot:
python -B tests/verify_discovery_webview_native.py --live
python -B tests/verify_discovery_webview_native.py --live --viewer-only
python -B tests/verify_asset_discovery.py --preview-browser --graphical
```

Current CPU controls pass: browser 109, preview interactions 33, embedded-pane
connection/kept-link/lifecycle/layout/focus controls 40, additions 136. The latter includes
actual disposable Studio import guards in both themes. Injected transport is
identified separately from live checks. Actual HTTP retrieved 151 Khronos
metadata entries, eight Box-query matches and the public Box GLB; its safe
headless geometry mount passed. Sketchfab returned 100 Touhou results and a real
768x432 source image; its direct model request was refused locally with the OAuth
explanation. This proves retrieval/structural checks, not native appearance.
The first preview fixture exposed a split-offset mistake and an off-tree camera
call; both were corrected. A live fixture initially observed image loading too
early; waiting for deferred selection work produced actual image success.

After the primary explicitly released the GPU slot, private Windows checks
passed **46 native browser controls**, **13 focused provider Play/render controls**
and **37 graphical model/image preview controls**. Actual Chromium-child clicks,
Use this page, Back/Forward, attachment-download cancellation, a non-HTTPS link,
pending-request cancellation/host exit, and the real DiscoveryWindow wrapper in
both native and Godot-embedded modes were exercised. Native window bounds are
checked against the real Windows parent client area, not only Godot coordinates.
Neon and both Classic layouts were inspected, including 960x700. Root Godot
captures exclude native child windows; review composites are explicitly named
`*-composite.png`, combining the separate authentic Godot and WebView captures
at the verified physical bounds. They are not presented as direct screen grabs.

Normal WebView2 navigation reached **SFMLab Home** and its public **[Portal 2]
Humanoinds turrets, co-op bots, cores and glados** project page; explicit Use kept
the exact project URL as an Unknown-access link. No login, Anubis modification,
catalogue scrape or model-file retrieval was used. Sketchfab's official focused
viewer loaded a public **Cat in a Box** model; a targeted native Play click
produced an inspected 3D render, beyond its initial poster image. This does not
guarantee future access to every provider, account or item.

Capture review exposed and fixed a real native-positioning bug: CanvasItem's
screen transform omitted root stretch in this setup, and the host also treated
client coordinates as absolute screen coordinates. The fix uses the viewport's
native transform and parent-client bounds. A stronger assertion correctly failed
before that correction. Another failed fixture compared Sketchfab's placeholder
API URL with a later canonical URL; it now follows the actual source identity and
records the address before focus. A reserved-property parse failure and a test
type-inference error were also corrected; failed receipts/captures are preserved.

All private jobs/desktops closed with no foreground child, and the GPU slot was
explicitly released. Native runs were serial: authoritative sessions 59887
(browser46), 53191 (Play13), and the graphical preview receipt
`asset_discovery_preview_browser_dc289da098c94b82a73e64e6902a072a.json` (37).
Safe evidence is in
`docs/benchmarks/asset_discovery_preview_webview_2026-11-30.json`; captures,
generated SDK/host files and browser profiles remain outside Git. No complete
HAS suite was rerun for this increment. No owner manual test or additional
`app.gd`/import-pipeline hook is needed.

## December 1: website search and popup follow-up

On `worker/asset-discovery-navigation-20261130`, **Search** and Enter navigate
the active website pane as well as updating fetched listings when shown.
Website-only providers open their normal search after explicit online opt-in.
**Show listings** starts on; turning it off expands the website pane and stops
model-metadata requests. Enabling networking after explicitly choosing list-off
mode honors that website choice. This toggle is session-only; networking still
starts off. Choosing All websites returns to mixed-list mode.

Pasting a supported HTTPS source address into Search opens that exact address;
it is never encoded as a model-name query or sent to a metadata API. The matching
website filter is selected when its source is unambiguous. User-supplied URL
parameters are retained, including the supplied SFMLab example:

```text
https://sfmlab.com/?query=touhou&furry=2&nsfw=2
https://polyhaven.com/all?s=touhou
```

Plain SFMLab searches use `?query=`, and Poly Haven website searches use
`/all?s=`; the latter website can include non-model asset types. These are normal
website pages, not new catalogue APIs. Content-filter parameters are not invented
or forced into plain searches. An unsupported URL reports an error and is not
silently sent elsewhere as keywords. Addresses up to 8192 characters fit the
search field; ordinary provider-name queries retain their existing 200-character
limit. Whitespace/control characters and backslashes are rejected in source URLs.

Choosing another website redirects the existing pane and carries over only the
search words. If the input was a source search URL, its `query`/`s`/`q` terms are
used; a model permalink without search terms opens the next site's directory.
The previous URL is not pasted into that website's search field. Site changes
during native-browser startup retain only the latest destination, sent after
authentication/readiness; an obsolete startup URL is not fetched first. Search
navigation also resets the old model's Focus state.

Godot-embedded context menus and dropdowns are detected in both discovery and
the containing window. The native browser temporarily hides while those menus
are open, then returns without reloading or losing the current page. This fixes
the native-child-window stacking conflict rather than allowing menus behind it.
Explicit dialog overlays remain covered too. The native host now reports actual
Win32 child visibility for focused verification.

Build the corrected helper into a separate ignored directory when an earlier
browser or Studio process might still be running:

```powershell
python -B tools/build_discovery_webview.py --output-dir output/webview2-navigation
# Native focused checks, only after obtaining the serial private graphics slot:
python -B tests/verify_discovery_webview_native.py --live --navigation-only
# Headless controls:
python -B tests/verify_asset_discovery.py --navigation
```

The native runner selects that separate host automatically for navigation-only
checks. Production now also discovers a complete prepared `output/webview2-navigation`
host when the normal `output/webview2-sdk` host/loader pair is absent. An explicit
`HYBRID_WEBVIEW_HOST` still selects a full `has_webview_host.exe` path. No running
application, previous host, loader, original project or installed tool is replaced.

Actual follow-up CPU checks pass: navigation37, existing embedded40, browser109,
preview33 and paging25. Navigation controls include real Godot right-click menus,
provider dropdowns, direct source URLs, query transfer, rapid startup changes,
invalid-address refusal, full-width website mode and offline guards. Injected
host transport is explicitly separate from real Win32 visibility. The native host
builds, and the focused native fixture parses and exits at its headless guard.
After the primary's explicit GPU release, the focused private Windows run passed
**28 native checks** in session21090. Actual search/address right clicks and the
website dropdown were exercised; Win32 child visibility acknowledgements prove
the browser hides while the menus are open and returns without a source reload.
Popup captures were inspected. List-off fills the window width and stays within
the actual Windows client bounds. Pasted URLs, selected-site redirects, plain
Enter searches, no metadata requests in website mode and network-off host exit
passed. No owner desktop was activated; its job and desktop closed, and the GPU
slot was explicitly returned to the primary worker.

The first native attempt (session58447) failed startup: Godot/Windows omitted an
empty launch argument, shifting the optional test-origin argument. The production
launch now supplies an explicit `about:blank` marker, which the host skips until
the authenticated latest destination arrives. That failure and both private
receipts are retained. Follow-up navigation37 and embedded40 CPU checks pass.

Live routing observations are deliberately separate from catalogue availability:
Poly Haven `/all?s=touhou` loaded **All Assets • Poly Haven**. The exact supplied
SFMLab query and its `furry=2&nsfw=2` parameters were retained, but that request
displayed **Making sure you're not a bot!**. This verifies routing and presentation,
not successful SFMLab search results or bypassing Anubis. Normal source-site
verification stays with the user. Historical November 30 native passes remain
separate. Runtime-modified tracked log/bytecode files found at task start remain
untouched and excluded from the commit. Current evidence is recorded in
`docs/benchmarks/asset_discovery_navigation_2026-12-01.json`.

### December1 expanded website directory

The website selector now includes the20 requested non-English sources, including
Aplaybox/模之屋, for33 total. Each addition opens its documented homepage in the
right browser pane; no invented site-search URL or scraped model cards. Pasted
Aplaybox model pages and Use this page are recognized with Unknown access. The
long menu and provider details scroll. Source notes disclose indices, mixed-asset
catalogues, creator restrictions and geospatial-only scope.

See [the complete source directory and further character-model scouting](asset_discovery_sources_2026-12-01.md).
Focused headless controls pass129sites/37navigation/40embedded/109browser/33preview.
No new shared Studio hook or native host change is required. The subsequent
private Windows site-menu run passed129 checks (session24389), including actual
menu bounds in three themes; job/desktop closed without owner focus. This uses
a host fixture and does not qualify live homepage access.

### Portable browser data and prepared runtime

The browser profile now stays in `output/discovery-web-profile` beside this
checkout. On the verified D: workspace, new browser cookies/cache therefore stay
on D:. Existing C: profiles are preserved and are not silently copied. To choose
another writable directory, set `HYBRID_WEBVIEW_PROFILE` to its absolute path;
the existing per-view `profile_override` takes priority for isolated tests.
Malformed paths, existing files and unavailable profile directories fail visibly
before starting a browser or local listener. Read-only checkouts need an explicit
writable profile directory. The profile is private runtime data, excluded from Git.

Host discovery checks the standard prepared `output/webview2-sdk` pair, then the
qualified `output/webview2-navigation` pair. A configured host is respected and
never silently replaced if missing. Discovery neither downloads nor installs it.

Focused command: `python -B tests/verify_asset_discovery.py --runtime`.
The32 checks use real directories and failure cases with intercepted process
launches. Separate native qualification is `python -B tests/verify_discovery_webview_native.py --portable-only`:
it clears host/profile overrides, uses original local HTML and checks actual
WebView2 startup, pixels, pointer navigation and close/reopen. It requires the
coordinated private graphics slot and an already prepared host; no live provider
retrieval is involved.

Actual portable native result: **18 checks pass** on a private Windows desktop.
The prepared host was discovered without either environment override; real
WebView2 populated the D: project profile, rendered the original local page,
accepted a native pointer click and closed/reopened that profile successfully.
The private job/desktop closed without owner focus; graphics slot released.
An initial capture-readiness failure is retained separately: the PNG existed
before its exclusive native stream closed. The fixture now waits for readable
complete PNG bytes, retaining the original image/size/pixel assertions. No new
live-provider search or access claims follow from this local qualification.

The later community-source follow-up adds MMD 백서 (Korean source-link index),
MMD-YBK (Chinese reference/navigation wiki) and sizu's Japanese creator page,
bringing the directory to36. Each is homepage-only, clearly distinguished from
an API/model host. It also preserves Japanese words in lowercase-escaped pasted
queries and rejects scoped shared-host paths that normalize into another directory.
See the source directory for evidence and limitations. Current focused sites168
and navigation37 pass; earlier native menu/portable results keep their original scope.

The December1 current-source7130 live metadata check passed in11.27s:
100 mixed listings, then200 unique; English-name55, Japanese-name22 and8 MMD
labels from actual Sketchfab metadata. The optional Poly Haven thumbnail loaded,
cold start stayed offline, source opening was intercepted and actual in-flight
cancellation released HTTP/loading. BowlRoll returned HTML rather than RSS and
was reported unavailable; its entries are not counted as successful feed results.
This is public metadata/one explicit thumbnail evidence, not new-source scraping,
model download, verified file formats/rights or native model appearance.

BowlRoll access correction supersedes the historical feed descriptions above.
[Current official terms](https://bowlroll.net/about/rules), Article8 paragraph1
item2, restrict mechanical data collection without administrator permission.
Planner found no current published RSS grant on the official home/help/listing.
BowlRoll is therefore **Website only**. Mixed searches and selecting BowlRoll
send zero automatic metadata requests; the old endpoint is rejected before
transport/HTTP creation. Source pages/search still open explicitly in the browser.
No hidden alternative feed, HTML scraping or thumbnail hotlinking replaces it.
Historical RSS parsing fixtures remain offline compatibility tests only; renewed
RSS reachability alone must not automatically re-enable collection. Core111,
sites168, navigation37 and embedded40 pass after this correction.

BOOTH creator-shop addresses such as `https://shop-name.booth.pm/` are now
recognized for pasted navigation and Use this page, following official BOOTH
shop-URL help. Matching is limited to one valid shop DNS label; malformed,
credential-bearing, port-bearing, encoded or lookalike hosts are refused.
Kept shop links have Unknown access and produce no catalogue/download claim.
Current navigation67 and sites168 pass; this follow-up leaves provider count36,
BowlRoll restrictions, native host and integration hooks unchanged.
