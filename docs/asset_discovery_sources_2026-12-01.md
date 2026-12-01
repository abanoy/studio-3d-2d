# Expanded website directory — December 1, 2026

Twenty requested sources were added to the original13. Three further researched
sources below bring the current directory to36. These additions are **Website only**. Select Online, enable
online access, choose a source and press Search. Each new source opens the exact
homepage below in the existing right browser pane. Studio does not submit the
typed keywords to these sites: use their on-site search. Switching sources while
the website pane is active navigates to the selected homepage. Network-off stays
offline. This does not add API search results or download permission claims.

A pasted recognized source permalink opens that page instead of the homepage.
For Aplaybox, `https://www.aplaybox.com/details/model/…` is recognized. **Use this
page** keeps a session link with Unknown access; it does not import or download
the model. Existing public-metadata providers keep their previous behavior.

| Source | Homepage | Scope / limitation |
| --- | --- | --- |
| Aplaybox / 模之屋 | https://www.aplaybox.com/ | Chinese character/MMD community; creator conditions vary. |
| VPVP wiki | https://w.atwiki.jp/vpvpwiki/ | Japanese creator/model index; not the file host. |
| みつけたねいろ | https://3d-arts.misanyan.jp/ | Japanese model/creator index; automated access can fail. |
| Hololive MMD | https://www.mmd.hololive.tv/ | Official Japanese character portal; per-model terms. |
| Zunko | https://zunko.jp/ | Official character resources; item formats and terms vary. |
| Kizuna AI | https://kizunaai.com/ | Official site with Download resources. |
| Mahiro | https://mahirounder.hatenablog.com/ | Creator's published MMD/MME-only terms; Studio use not cleared. |
| MMD くる～ん | https://niko-kroon.cafeblog.jp/ | Creator restricts use to MMD/related tools. |
| CG模型网 | https://www.cgmodel.com/ | Chinese model marketplace; verification/account/payment may apply. |
| Aigei | https://www.aigei.com/ | Chinese mixed asset library; not all resources are models. |
| ACON | https://www.acon3d.com/ko | Korean digital-asset marketplace; account/item licenses vary. |
| 3D溜溜网 | https://www.3d66.com/ | Chinese scene/interior/CG library; free/paid items. |
| JustEasy | https://www.justeasy.cn/ | Chinese architecture/interior/SketchUp resources. |
| 欧模网 | https://www.om.cn/ | Chinese model/design marketplace; access checks possible. |
| 3ddd | https://3ddd.ru/ | Russian furniture/architecture/scene marketplace. |
| 3D-Baza | https://3d-baza.com/ru | Russian models including characters/animals/scenes. |
| 3D1 Brasil | https://3d1.com.br/ | Portuguese CG community; includes tutorials and models. |
| C4Dzone | https://www.c4dzone.com/it/ | Italian C4D community; models, scans, rigs and other resources. |
| archinoah | https://www.archinoah.de/ | German architecture/CAD libraries; conversion may be needed. |
| PLATEAU | https://www.mlit.go.jp/plateau/ | Official Japanese city datasets, not a rigged-character catalogue. |

No individual file, ownership, current login requirement or Studio compatibility
is established merely by putting a site in this directory. API availability and
keyword search syntax for these twenty remain unqualified. Site access challenges
stay visible in the normal browser; no hidden fetch or bypass was added.

## Further scouting: character-focused leads

These are research links, **not additional integrated providers**. Primary pages
were inspected on December 1; no model files were retrieved.

* [MMD-YBK](https://mmdybk.vercel.app/) is a Chinese MMD documentation/navigation
  hub. Its source directory and multilingual glossary help find original creators;
  it is not an independent model host.
* [sizu's MMD page](https://www.eonet.ne.jp/~ayame/mmd/) is a Japanese creator's
  own distribution page, with Yukkuri Reimu/Marisa, Scarlet sisters and Cirno.
  The page identifies PMX/PMD work and was last updated January 25, 2020.
  Historical page availability does not establish current per-file availability
  or unrestricted use; downloads and individual terms were not tested.
* [Site-Builder's MMD model/clothing directory](https://site-builder.wiki/posts/21922)
  is a Japanese index linking creator and model categories. Use this specific
  page; its general homepage covers many unrelated technical subjects.
* [Jinxxy](https://jinxxy.com/) is a creator marketplace for avatars, clothing,
  props and worlds, with a language selector. It is primarily English, rather
  than another Chinese MMD community. Purchases/terms vary; no API configured.
* [VRCMods](https://vrcmods.com/) has avatars, models/props, clothing and animations.
  Primarily English and VRChat/Unity-oriented; packages are not guaranteed HAS
  imports. Site-wide free-download wording does not establish per-item rights.

[Aplaybox's own About page](https://www.aplaybox.com/aboutUs) distinguishes public
distribution, contacting the creator and showcase-only publication. It is a useful
character-discovery source, but a rendered model page must not automatically be
labeled Downloadable. Its app requires JavaScript; direct text-only retrieval can
return only that requirement. No public search/download API was established.

Additional leads requiring more verification: [Bahamut MMD board](https://forum.gamer.com.tw/B.php?bsn=60610)
(Traditional Chinese; automated access403), and [奈西MMD](https://www.naiximmd.com/)
(Chinese forum indexed in search, direct home timed out). These have not been
added as verified model catalogues.

Do not revive outdated recommendations blindly. [HIKKY's Vket Store closure
notice](https://magazine.vket.com/n/n2fbdab5150cc) says the store/download service
closed May 9, 2025; the active Vket event site is a different service. uploader.jp
also published a November 25, 2026 closure notice. Neither is added as an active
distribution provider.

## Focused verification and integration

`python -B tests/verify_asset_discovery.py --sites` exercises all20 production
selection handlers with an authenticated local host fixture, exact homepage and
permalink routing, offline refusal, Unknown kept-link labels, saved source ID,
and theme layout configuration. It makes zero metadata requests. This is not
live-provider retrieval or native rendering. `--sites --graphical` is the separate
private-desktop menu-size check; run only with the coordinated graphics slot.

The long provider-details area now scrolls and the website menu requests a480px
maximum. Initial headless testing reported three height failures (954/840/840px)
despite a480px maximum/minimum bound. The cause was a zero width maximum, below
the menu's positive minimum width: Godot4.6 discards that entire window limit.
Setting both axes to valid limits (960×480) fixes all three original assertions;
the final headless fixture passes129 checks with zero metadata requests. See
[Godot's limit validation](https://github.com/godotengine/godot/blob/4.6-stable/scene/main/window.cpp#L441).
The initial failures are preserved in the evidence summary. The subsequent
private Windows run (session24389) passed129 checks, including actual rendered
menu bounds in Neon/Classic light/Classic dark. Its job and desktop closed; no
owner focus was taken and the graphics slot was returned. Website navigation
uses an authenticated transport fixture here: no live-site/WebView availability
claim is made.

No new Studio hooks are required: adopt `catalog.gd` and `browser.gd` over the
qualified cf556c13 navigation increment. Existing toolbar/menu and shutdown hooks,
local import guards, native host and source-only online behavior are unchanged.

## Further integrated sources: Korean, Chinese and Japanese

| Source | Opening page | What was established |
| --- | --- | --- |
| MMD 백서 | https://mmd-baekseo.vercel.app/resources | Korean curated source-link index with on-page search and filters. Not a file host; licensing badges summarize original terms and do not replace them. |
| MMD-YBK | https://mmdybk.vercel.app/ | Chinese MMD tutorial/reference wiki and navigation index. Not a model file host or verified model-search API. |
| sizu MMD | https://www.eonet.ne.jp/~ayame/mmd/ | Japanese creator's original Touhou/Yukkuri MMD distribution page; PMX/PMD mentioned. Page last dated2020; per-file availability, terms and Studio compatibility remain unqualified. |

Planner inspected the Korean/Chinese public primary pages. The Korean index's
own search controls and original-source links were visible, but no submitted
query URL contract, public API or thumbnail reuse permission was established.
Chinese wiki search likewise does not establish an individual-model catalogue API.
Both therefore use their documented opening page with on-site navigation. The
Japanese creator page was inspected as a public primary text page, without
retrieving its files. Its shared ISP host is trusted only within `/~ayame/mmd/`.
There is no blanket trust for other eonet creators or other vercel.app sites.

All three support pasted source links and Use this page with Unknown access.
Saved selections reopen the real production browser offline. They produce no
synthetic model cards, metadata scraping, thumbnail fetch or automatic import.

The added scoped-host checks exposed a Godot4.6 percent-decoding issue: lowercase
hex escapes lost their `%` instead of decoding. Normalizing only valid escape
hex digits before decoding now preserves surrounding case and Japanese text
during an actual cross-site query transfer. Scoped creator/wiki/ministry links
also reject plain or encoded dot segments that a browser could normalize outside
the intended directory. These checks do not bypass any website restriction.

Focused current results: **168 headless site/control checks**, zero metadata
requests/imports, plus navigation37. The earlier129-check private Windows menu
result covers the earlier33-source version; it is not relabeled as a36-source
graphical result. Browser/host/window code is unchanged in this source increment.

BowlRoll is now website-only, superseding any historical RSS-mode descriptions.
Planner's primary-source check found current official terms Article8(1)2 restrict
mechanical collection without administrator permission, and no advertised feed
grant was established. See https://bowlroll.net/about/rules . The application now
schedules no BowlRoll metadata requests and rejects the historical endpoint.
Ordinary user-controlled website browsing/search remains available. No alternative
API/feed, HTML extraction or thumbnail reuse permission is inferred.

## BOOTH creator-shop links and further Japanese leads

BOOTH's [official shop-announcement help](https://booth.pixiv.help/hc/ja/articles/115005850707)
documents creator shops as `https://<shop>.booth.pm/`; its
[subdomain-management help](https://booth.pixiv.help/hc/ja/articles/231285048)
also describes shop subdomains. Such links now work with pasted addresses and
Use this page. Recognition allows exactly one syntactically valid ASCII DNS
shop label under `booth.pm`, with HTTPS and existing control-character rules;
credentials, ports, encoded hosts, deeper subdomains and lookalike suffixes fail.
This identifies the platform only. It does not prove that a shop exists or that
any item can be downloaded, imported or used; kept links remain Unknown.
Focused navigation67/sites168 pass with an authenticated host fixture. No new
native rendering, site access or model download is claimed by this URL fix.

Further Planner-researched primary homepages, **not additional integrated providers**:

* [VirtualCast Store](https://virtualcast.jp/store/) is a live Japanese creator
  marketplace with user/official stores and search controls. The
  [official2023 integration announcement](https://blog.virtualcast.jp/blog/2023/03/website-integration/)
  moved THE SEED ONLINE into this service. Use the current homepage; do not
  mechanically rewrite old detail paths or assume old redirects still work.
  Search submission/API, thumbnail reuse and per-item download rights are unverified.
* [QUAPPA-EL](https://www.quappael.com/) is a Japanese creator's own MMD-model
  distribution site, with character/prop categories and terms/Q&A links. Per-item
  suitability, access, terms and current formats must be checked at the source.
* [YOYOGI MORI](https://yoyogimori.com/) is an original Japanese avatar/fashion
  brand. This domain has **no hyphen**. Its linked
  [BOOTH shop](https://yoyogi-mori.booth.pm/) did not expose usable product cards
  during research; current inventory, access and purchase/download availability
  remain unqualified. It is an original-brand lead, not another general model API.

Planner inspected the public primary pages without retrieving models or images.
No API/thumbnail permission or blanket usage rights follow from these homepages.
