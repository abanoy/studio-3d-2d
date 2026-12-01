# Expanded website directory — December 1, 2026

Twenty requested sources are now selectable in Asset discovery, bringing the
directory to 33. These additions are **Website only**. Select Online, enable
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

Additional leads requiring more verification: [MMD 백서 resources](https://mmd-baekseo.vercel.app/resources)
(Korean index), [Bahamut MMD board](https://forum.gamer.com.tw/B.php?bsn=60610)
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
