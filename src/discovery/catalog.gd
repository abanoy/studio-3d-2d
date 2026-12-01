extends RefCounted
## Metadata only. No importer, model loader, subprocess or account access.
const FORMATS := ["All", "MMD", "SFM", "VRM", "GMod", "glTF", "FBX", "OBJ", "Blend", "Source MDL", "Unknown"]
const PROVIDERS := [
	{"id":"polyhaven", "name":"Poly Haven", "mode":"API", "note":"Public model metadata; cached in memory for 10 minutes. File format and access stay Unknown without item evidence."},
	{"id":"sketchfab", "name":"Sketchfab", "mode":"API", "note":"Public search API, 24 per request. Access may be blocked; no account or download API is used."},
	{"id":"bowlroll", "name":"BowlRoll", "mode":"Website only", "note":"Japanese MMD distribution website. Current terms restrict automatic collection without administrator permission; no current published feed grant established. Browse/search on the website. Studio sends no automatic metadata or thumbnail requests."},
	{"id":"steam_sfm", "name":"Steam Workshop (SFM)", "mode":"Website only", "note":"Official QueryFiles API needs a key. Open website search; no scraping, subscriptions or ownership assumptions."},
	{"id":"steam_gmod", "name":"Steam Workshop (GMod)", "mode":"Website only", "note":"Official QueryFiles API needs a key. Access and retrieval depend on the app/item; check its source page."},
	{"id":"sfmlab", "name":"SFMLab", "mode":"Website only", "note":"Terms restrict scraping; Anubis protection observed. Search in your browser. API catalogue access has not been established."},
	{"id":"booth", "name":"BOOTH", "mode":"Website only", "note":"Japanese/English marketplace search; no verified public catalogue API. Listings can be paid or require login; check each page."},
	{"id":"vroid", "name":"VRoid Hub", "mode":"Website only", "note":"Japanese/English VRM directory. API needs registered application/OAuth. Public preview does not prove download permission."},
	{"id":"khronos", "name":"Khronos sample assets", "mode":"Catalogue", "note":"Public glTF model index and supplied screenshots; explicit GLB preview when a binary variant is listed. Check each model README for license/credit. These are samples, not a character marketplace."},
	{"id":"niconico", "name":"Niconi 3D / ニコニ立体", "mode":"Website only", "note":"Japanese model/MMD community. Search on the source website; current access and API availability are unverified. No scraping or login bypass."},
	{"id":"deviantart", "name":"DeviantArt", "mode":"Website only", "note":"MMD creators also distribute models here. Results may be artwork or external links; download/access/format Unknown until checked. API authentication is not configured."},
	{"id":"kenney", "name":"Kenney assets", "mode":"Website only", "note":"Creator-published themed asset packs, including 3D. Browse the source catalogue; no verified individual-model API or automatic pack extraction."},
	{"id":"opengameart", "name":"OpenGameArt", "mode":"Website only", "note":"Community art catalogue including 3D. Search can also return 2D/audio; check the item license, format and supplied files. No catalogue API configured."},
	{"id":"aplaybox", "name":"Aplaybox / 模之屋", "mode":"Website only", "home":"https://www.aplaybox.com/", "aliases":["aplaybox.com"], "note":"Chinese character/model community, including MMD. Homepage only; search on the website. Some items are preview-only or have creator-specific requirements. Format and access stay Unknown without item evidence."},
	{"id":"vpvp", "name":"VPVP wiki", "mode":"Website only", "home":"https://w.atwiki.jp/vpvpwiki/", "path_scope":true, "note":"Japanese MMD model index linking to creators and distribution pages. Homepage only; not a file host. Follow each creator's current source and terms."},
	{"id":"misanyan", "name":"みつけたねいろ", "mode":"Website only", "home":"https://3d-arts.misanyan.jp/", "note":"Japanese MMD creator/model discovery directory. Homepage only; automated access may be blocked. Index entries do not establish download availability."},
	{"id":"hololive_mmd", "name":"Hololive MMD", "mode":"Website only", "home":"https://www.mmd.hololive.tv/", "aliases":["mmd.hololive.tv"], "note":"Official Hololive character-model portal. Homepage only; check each model and the project's current usage terms."},
	{"id":"zunko", "name":"Zunko / ずんだもん", "mode":"Website only", "home":"https://zunko.jp/", "aliases":["shop.zunko.jp"], "note":"Official Japanese character resources, including MMD/VRM items. Homepage only; individual model conditions and formats vary."},
	{"id":"kizunaai", "name":"Kizuna AI", "mode":"Website only", "home":"https://kizunaai.com/", "note":"Official Japanese site with model/motion resources under Download. Homepage only; use the original item's current conditions."},
	{"id":"mahiro", "name":"Mahiro MMD", "mode":"Website only", "home":"https://mahirounder.hatenablog.com/", "note":"Japanese creator distribution page. Published terms limit model use to MMD/MME; Studio use has not been cleared. Homepage only."},
	{"id":"kroon", "name":"MMD くる～ん", "mode":"Website only", "home":"https://niko-kroon.cafeblog.jp/", "note":"Japanese creator model list. Published terms restrict use to MMD and related tools; do not assume Studio permission. Homepage only."},
	{"id":"cgmodel", "name":"CG模型网", "mode":"Website only", "home":"https://www.cgmodel.com/", "aliases":["search.cgmodel.com"], "note":"Chinese model marketplace with character, rigged-model and scene categories. Homepage only; site verification/account/payment may apply. No catalogue API configured."},
	{"id":"aigei", "name":"Aigei / 爱给网", "mode":"Website only", "home":"https://www.aigei.com/", "note":"Chinese mixed asset library with 3D, animation and rigging categories. Homepage only; formats and access depend on the item."},
	{"id":"acon", "name":"ACON / 에이콘", "mode":"Website only", "home":"https://www.acon3d.com/ko", "note":"Korean digital-asset marketplace with webtoon backgrounds, characters and props. Homepage only; purchases/account and item licenses vary."},
	{"id":"3d66", "name":"3D溜溜网", "mode":"Website only", "home":"https://www.3d66.com/", "note":"Chinese scene/interior library plus CG models. Homepage only; free/paid and account requirements vary. A catalogue label does not prove Studio compatibility."},
	{"id":"justeasy", "name":"建E网 / JustEasy", "mode":"Website only", "home":"https://www.justeasy.cn/", "aliases":["3d.justeasy.cn", "su.justeasy.cn"], "note":"Chinese architecture/interior and SketchUp assets. Homepage only; regional access, account and item usage conditions may apply."},
	{"id":"om", "name":"欧模网 / OM", "mode":"Website only", "home":"https://www.om.cn/", "note":"Chinese model/design marketplace. Homepage only; access checks and account requirements may apply. Item rights and availability are not verified."},
	{"id":"3ddd", "name":"3ddd", "mode":"Website only", "home":"https://3ddd.ru/", "note":"Russian model marketplace focused on furniture, architecture and scene assets. Homepage only; free/paid conditions vary by item."},
	{"id":"3dbaza", "name":"3D-Baza", "mode":"Website only", "home":"https://3d-baza.com/ru", "note":"Russian model marketplace including characters, animals and scene assets. Homepage only; formats and access must be checked per item."},
	{"id":"3d1", "name":"3D1 Brasil", "mode":"Website only", "home":"https://3d1.com.br/", "note":"Portuguese-language Brazilian CG community with model and scene downloads. Homepage only; some pages are tutorials or other resources."},
	{"id":"c4dzone", "name":"C4Dzone (IT)", "mode":"Website only", "home":"https://www.c4dzone.com/it/", "note":"Italian Cinema 4D community with model, scan and rigged-character downloads. Homepage only; also contains plugins/tutorials. No automatic software downloads."},
	{"id":"archinoah", "name":"archinoah (DE)", "mode":"Website only", "home":"https://www.archinoah.de/", "note":"German architecture community with 3D/CAD libraries. Homepage only; formats can need conversion and are not guaranteed Studio imports."},
	{"id":"plateau", "name":"PLATEAU", "mode":"Website only", "home":"https://www.mlit.go.jp/plateau/", "path_scope":true, "note":"Official Japanese city-model datasets. Homepage only; these are environments/geospatial data, not rigged characters or guaranteed ready-to-import files."},
	{"id":"baekseo", "name":"MMD 백서 (Korean index)", "mode":"Website only", "home":"https://mmd-baekseo.vercel.app/resources", "note":"Korean curated model/source-link index with on-site filters. Not a file host. Permission badges summarize original terms; read the creator's source. Homepage only; no verified query URL/API or thumbnail reuse permission."},
	{"id":"mmdybk", "name":"MMD-YBK (Chinese reference)", "mode":"Website only", "home":"https://mmdybk.vercel.app/", "note":"Chinese MMD tutorial/reference wiki and source-navigation index, not a model file host. Homepage only; use its on-site navigation. No model search API or thumbnail reuse permission established."},
	{"id":"sizu", "name":"sizu MMD (Japanese creator)", "mode":"Website only", "home":"https://www.eonet.ne.jp/~ayame/mmd/", "path_scope":true, "note":"Japanese creator's own Touhou/Yukkuri MMD distribution page, last dated2020. Homepage only; PMX/PMD are mentioned, but individual files, current availability, usage terms and Studio compatibility have not been checked."}
]
# Explicit proper-name aliases, not generated translations. Source and scope in docs.
const ALIASES := {"hatsune miku":["初音ミク", "初音未来"], "miku hatsune":["初音ミク", "初音未来"], "初音ミク":["Hatsune Miku", "Miku Hatsune", "初音未来"], "初音未来":["Hatsune Miku", "初音ミク"]}

static func normalize(value: String) -> String:
	var out := value.to_lower().strip_edges()
	# Deterministic full-width ASCII and ideographic-space folding.
	var folded := ""
	for char in out:
		var code := char.unicode_at(0)
		folded += String.chr(code - 0xfee0) if code >= 0xff01 and code <= 0xff5e else " " if code == 0x3000 else char
	out = folded.replace("_", " ").replace("-", " ")
	while out.contains("  "): out = out.replace("  ", " ")
	return out

static func variations(query: String, expand := true) -> Array:
	var original := query.strip_edges().left(200)
	if original.is_empty(): return []
	var out: Array = [original]
	if not expand: return out
	var normal := normalize(original)
	var words := normal.split(" ", false)
	if normal != original: out.append(normal)
	if words.size() > 1:
		words.reverse()
		out.append(" ".join(words))
	# Aliases precede broad words so a six-request budget includes original scripts.
	for alias in ALIASES.get(normal, []): out.append(alias)
	for word in normal.split(" ", false): out.append(word)
	var unique: Array = []
	for value in out:
		if value not in unique: unique.append(value)
	return unique.slice(0, 8)

static func provider(id: String) -> Dictionary:
	for row in PROVIDERS:
		if row.id == id: return row
	return {}

static func website_url(id: String, query: String) -> String:
	query = query.strip_edges()
	if looks_like_url(query):
		if safe_page(query) and page_provider(query) == id: return query
		query = page_query(query) if safe_page(query) else ""
	var q := query.left(200).uri_encode()
	var source := provider(id)
	if source.has("home"): return source.home # Explicit homepage fallback; no invented search syntax.
	match id:
		"polyhaven": return "https://polyhaven.com/all" + ("?s=" + q if not q.is_empty() else "")
		"sketchfab": return "https://sketchfab.com/search?type=models&q=" + q
		"bowlroll": return "https://bowlroll.net/file/keyword/" + q if not q.is_empty() else "https://bowlroll.net/file/"
		"steam_sfm": return "https://steamcommunity.com/workshop/browse/?appid=1840&searchtext=" + q
		"steam_gmod": return "https://steamcommunity.com/workshop/browse/?appid=4000&searchtext=" + q
		"sfmlab": return "https://sfmlab.com/" + ("?query=" + q if not q.is_empty() else "") # Owner-supplied normal website search URL; no scraping.
		"booth": return "https://booth.pm/en/search/" + q if not q.is_empty() else "https://booth.pm/en/browse/3D%20Models"
		"vroid": return "https://hub.vroid.com/en/" # OAuth API only; use the website search UI.
		"khronos": return "https://github.khronos.org/glTF-Assets/"
		"niconico": return "https://3d.nicovideo.jp/"
		"deviantart": return "https://www.deviantart.com/search?q=" + q
		"kenney": return "https://kenney.nl/assets"
		"opengameart": return "https://opengameart.org/art-search-advanced?keys=" + q
	return ""

static func safe_page(url: String) -> bool:
	if url.length() > 8192 or url.contains("\\"): return false
	for char in url:
		if char.unicode_at(0) <= 32 or char.unicode_at(0) == 127: return false
	if _booth_shop(url): return true
	if url.begins_with("https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/"):
		return RegEx.create_from_string("^https://github\\.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/[A-Za-z0-9_-]+$").search(url) != null
	for host in ["polyhaven.com", "sketchfab.com", "bowlroll.net", "steamcommunity.com", "sfmlab.com", "booth.pm", "hub.vroid.com", "github.khronos.org", "3d.nicovideo.jp", "www.deviantart.com", "kenney.nl", "opengameart.org"]:
		if url.begins_with("https://" + host + "/") and not url.contains("\n") and not url.contains("\r"): return true
	for source in PROVIDERS:
		if source.has("home") and _homepage_source_matches(source, url): return true
	return false

static func _booth_shop(url: String) -> bool:
	if not url.begins_with("https://"): return false
	# BOOTH documents creator shops as <shop-name>.booth.pm. Match the entire
	# authority, so credentials, ports, encoded hosts and lookalike suffixes fail.
	var host := url.get_slice("/", 2).get_slice("?", 0).get_slice("#", 0).to_lower()
	return RegEx.create_from_string("^[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\\.booth\\.pm$").search(host) != null

static func _homepage_source_matches(source: Dictionary, url: String) -> bool:
	var home: String = source.home
	if source.get("path_scope", false):
		if not url.begins_with(home): return false
		# A shared host's raw prefix must not escape its creator/wiki directory
		# after normal browser URL normalization.
		var path := decode_percent(url.substr(url.find("/", 8)).get_slice("?", 0).get_slice("#", 0))
		if path.contains("\\"): return false
		for segment in path.split("/"):
			if segment in [".", ".."]: return false
		return true
	if url.begins_with("https://" + home.get_slice("/", 2) + "/"): return true
	for host in source.get("aliases", []):
		if url.begins_with("https://" + str(host) + "/"): return true
	return false

static func looks_like_url(text: String) -> bool:
	return text.begins_with("www.") or RegEx.create_from_string("^[A-Za-z][A-Za-z0-9+.-]*:").search(text) != null

static func decode_percent(value: String) -> String:
	# Godot4.6 uri_decode drops '%' on lowercase hex escapes. Normalize only
	# those escapes, retaining the case and script of the surrounding query.
	var chunks := PackedStringArray()
	var start := 0
	for part in RegEx.create_from_string("%[0-9A-Fa-f]{2}").search_all(value):
		chunks.append(value.substr(start, part.get_start() - start))
		chunks.append(part.get_string().to_upper())
		start = part.get_end()
	chunks.append(value.substr(start))
	return "".join(chunks).uri_decode()

static func page_query(url: String) -> String:
	if not safe_page(url) or not url.contains("?"): return ""
	for part in url.get_slice("?", 1).get_slice("#", 0).split("&"):
		if part.get_slice("=", 0) in ["query", "s", "q", "searchtext", "keys", "search"]:
			return decode_percent(part.substr(part.find("=") + 1).replace("+", " ")).left(200) if part.contains("=") else ""
	return ""

static func page_provider(url: String) -> String:
	if not safe_page(url): return ""
	if _booth_shop(url): return "booth"
	for source in PROVIDERS:
		if source.has("home") and _homepage_source_matches(source, url): return source.id
	var host := url.get_slice("/", 2)
	if host == "steamcommunity.com":
		for part in url.get_slice("?", 1).get_slice("#", 0).split("&"):
			if part == "appid=4000": return "steam_gmod"
			if part == "appid=1840": return "steam_sfm"
		return "" # A shared item URL alone does not establish its application.
	return {"polyhaven.com":"polyhaven", "sketchfab.com":"sketchfab", "bowlroll.net":"bowlroll", "sfmlab.com":"sfmlab", "booth.pm":"booth", "hub.vroid.com":"vroid", "github.khronos.org":"khronos", "github.com":"khronos", "3d.nicovideo.jp":"niconico", "www.deviantart.com":"deviantart", "kenney.nl":"kenney", "opengameart.org":"opengameart"}.get(host, "")

static func embedded_viewer(url: String) -> String:
	# Official public viewer route, derived only from a recognized model URL.
	# This is navigation in the visible browser, not the authenticated download API.
	var match_row := RegEx.create_from_string("^https://sketchfab\\.com/3d-models/[^/?#]+-([0-9a-f]{32})(?:[?#].*)?$").search(url)
	if match_row and safe_page(url): return "https://sketchfab.com/models/" + match_row.get_string(1) + "/embed"
	return ""

static func formats(text: String) -> Array:
	var value := normalize(text)
	var out: Array = []
	var patterns := {"MMD":"(^|[^a-z0-9])(mmd|pmx|pmd|mikumikudance)([^a-z0-9]|$)", "SFM":"(^|[^a-z0-9])(sfm|source filmmaker)([^a-z0-9]|$)", "GMod":"(^|[^a-z0-9])(gmod|garry.?s mod)([^a-z0-9]|$)", "VRM":"(^|[^a-z0-9])vrm([^a-z0-9]|$)", "glTF":"(^|[^a-z0-9])(glb|gltf)([^a-z0-9]|$)", "FBX":"(^|[^a-z0-9])fbx([^a-z0-9]|$)", "OBJ":"(^|[^a-z0-9])obj([^a-z0-9]|$)", "Blend":"(^|[^a-z0-9])blend([^a-z0-9]|$)"}
	for key in patterns:
		var regex := RegEx.create_from_string(patterns[key])
		if regex.search(value): out.append(key)
	if value.contains(".mdl"): out.append("Source MDL")
	return out

static func local_format(path: String) -> Array:
	match path.get_extension().to_lower():
		"pmx", "pmd": return ["MMD"]
		"vrm": return ["VRM"]
		"mdl": return ["Source MDL"] # Same extension serves different Source apps; do not guess.
		"glb", "gltf": return ["glTF"]
		"fbx": return ["FBX"]
		"obj": return ["OBJ"]
		"blend": return ["Blend"]
	return []

static func rank(row: Dictionary, query: String, variants: Array) -> int:
	var title := normalize(str(row.get("title", "")))
	var exact := normalize(query)
	if exact.is_empty(): return 0
	if title == exact: return 0
	if title.contains(exact): return 1
	for variant in variants:
		var normal := normalize(str(variant))
		if normal.contains(" ") and title.contains(normal): return 2
		if normal in ["初音ミク", "初音未来"] and title.contains(normal): return 2
	return 5

static func matches(row: Dictionary, query: String, variants: Array, format: String) -> bool:
	var types: Array = row.get("formats", [])
	if format == "Unknown" and not types.is_empty(): return false
	if format != "All" and format != "Unknown" and format not in types: return false
	if query.strip_edges().is_empty(): return true
	var text := normalize(str(row.get("title", "")) + " " + str(row.get("keywords", "")))
	for variant in variants:
		if text.contains(normalize(str(variant))): return true
	return false

static func identity(row: Dictionary) -> String:
	return str(row.get("provider", "")) + ":" + str(row.get("id", row.get("url", "")))

static func canonical_url(row: Dictionary) -> String:
	# Only used as a duplicate key, never to rewrite the source page being opened.
	return str(row.get("provider", "")) + ":" + str(row.get("url", "")).get_slice("?", 0).get_slice("#", 0).trim_suffix("/")
