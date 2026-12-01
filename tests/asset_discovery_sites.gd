extends SceneTree
const Catalog = preload("res://src/discovery/catalog.gd")
const Browser = preload("res://src/discovery/browser.gd")
const Preferences = preload("res://src/discovery/preferences.gd")
const StudioTheme = preload("res://src/studio_theme.gd")
const HOMES := {
	"aplaybox":"https://www.aplaybox.com/", "vpvp":"https://w.atwiki.jp/vpvpwiki/", "misanyan":"https://3d-arts.misanyan.jp/",
	"hololive_mmd":"https://www.mmd.hololive.tv/", "zunko":"https://zunko.jp/", "kizunaai":"https://kizunaai.com/",
	"mahiro":"https://mahirounder.hatenablog.com/", "kroon":"https://niko-kroon.cafeblog.jp/", "cgmodel":"https://www.cgmodel.com/",
	"aigei":"https://www.aigei.com/", "acon":"https://www.acon3d.com/ko", "3d66":"https://www.3d66.com/",
	"justeasy":"https://www.justeasy.cn/", "om":"https://www.om.cn/", "3ddd":"https://3ddd.ru/", "3dbaza":"https://3d-baza.com/ru",
	"3d1":"https://3d1.com.br/", "c4dzone":"https://www.c4dzone.com/it/", "archinoah":"https://www.archinoah.de/", "plateau":"https://www.mlit.go.jp/plateau/",
	"baekseo":"https://mmd-baekseo.vercel.app/resources", "mmdybk":"https://mmdybk.vercel.app/", "sizu":"https://www.eonet.ne.jp/~ayame/mmd/"
}
var browser
var peer := StreamPeerTCP.new()
var arguments := PackedStringArray()
var commands := ""
var checks := 0
var failures: Array = []
var starts := 0
var requests := 0
var used: Array = []

func _initialize() -> void:
	create_timer(35).timeout.connect(func(): printerr("Website directory fixture deadline"); quit(2))
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures.append(label); printerr("FAIL: " + label)

func settle() -> void:
	for i in 4: await process_frame
	peer.poll()
	if peer.get_status() == StreamPeerTCP.STATUS_CONNECTED and peer.get_available_bytes() > 0: commands += peer.get_utf8_string(peer.get_available_bytes())

func launch(_host: String, args: PackedStringArray) -> int:
	starts += 1; arguments = args; return 999999

func metadata(_source: String, _url: String, _generation: int) -> Dictionary:
	requests += 1; await process_frame; return {"status":503}

func choose(id: String) -> void:
	var index: int = browser._site_ids.find(id)
	browser.website.select(index); browser.website.item_selected.emit(index); await settle()

func run() -> void:
	check(Catalog.PROVIDERS.size() == 36, "original13 providers plus requested20 and three researched source directories")
	var ids: Array = []
	for row in Catalog.PROVIDERS: ids.append(row.id)
	check(ids.slice(0, 8) == ["polyhaven", "sketchfab", "bowlroll", "steam_sfm", "steam_gmod", "sfmlab", "booth", "vroid"], "original provider order and saved IDs preserved")
	for id in HOMES:
		var source := Catalog.provider(id)
		check(source.get("home") == HOMES[id] and source.get("mode") == "Website only", id + " is an honest homepage-only source")
		check(Catalog.website_url(id, "Hatsune Miku 東方") == HOMES[id], id + " does not invent a keyword search URL")
		check(Catalog.safe_page(HOMES[id]) and Catalog.page_provider(HOMES[id]) == id, id + " homepage supported by provider-link boundary")
	for unsafe in ["https://www.aplaybox.com.evil.invalid/", "https://www.aplaybox.com@evil.invalid/", "https://www.aplaybox.com/\tbad", "https://www.aplaybox.com/\\bad", "https://w.atwiki.jp/anotherwiki/", "https://www.mlit.go.jp/unrelated/", "https://unknown.aplaybox.com/"]:
		check(not Catalog.safe_page(unsafe), "no blanket host/subdomain/path trust " + unsafe)
	check(Catalog.safe_page("https://shop.zunko.jp/products/original-fixture") and Catalog.page_provider("https://shop.zunko.jp/products/original-fixture") == "zunko", "verified official-shop alias maps to source")
	check(Catalog.provider("mahiro").note.contains("MMD/MME") and Catalog.provider("kroon").note.contains("restrict"), "creator-specific usage restrictions disclosed")
	for bad in ["https://www.eonet.ne.jp/~other/mmd/", "https://www.eonet.ne.jp/~ayame/mmd/../unrelated/", "https://www.eonet.ne.jp/~ayame/mmd/%2e%2e/unrelated/", "https://w.atwiki.jp/vpvpwiki/%2e%2e/otherwiki/", "https://www.mlit.go.jp/plateau/../unrelated/", "https://mmd-baekseo.vercel.app.evil.invalid/resources", "https://unrelated.vercel.app/resources"]:
		check(not Catalog.safe_page(bad) and Catalog.page_provider(bad).is_empty(), "shared host/provider boundary rejects " + bad)
	check(Catalog.safe_page(HOMES.sizu + "author-model.html") and Catalog.page_provider(HOMES.sizu + "author-model.html") == "sizu", "creator subpage remains recognized")
	check(Catalog.provider("baekseo").note.contains("Not a file host") and Catalog.provider("mmdybk").note.contains("not a model file host"), "source indices are visibly distinguished from model hosts")
	check(Catalog.page_query("https://sfmlab.com/?query=Hatsune+Miku+%e5%88%9d%e9%9f%b3%e3%83%9f%e3%82%af") == "Hatsune Miku 初音ミク", "lowercase encoded Japanese query preserves script and surrounding case")
	root.size = Vector2i(960, 700); root.gui_embed_subwindows = true
	var margin := MarginContainer.new(); margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); root.add_child(margin)
	browser = Browser.new(); browser.preferences_path = ""; margin.add_child(browser); await settle()
	browser.web_view.launcher = launch; browser.online.transport = metadata
	browser.local_file_selected.connect(func(value): used.append(value))
	check(browser.website.item_count == 37 and browser.link_row.get_child_count() == 36, "all sites are in website selector and source directory")
	browser.tabs.current_tab = 1; browser.search.text = "東方"
	for id in HOMES: await choose(id)
	check(starts == 0 and requests == 0, "all new choices remain offline without opt-in")
	await choose("aplaybox"); browser.network.button_pressed = true
	browser.run_search(); await settle()
	check(starts == 1 and browser.web_view._pending_url == HOMES.aplaybox, "explicit online search opens Aplaybox homepage")
	peer.connect_to_host("127.0.0.1", int(arguments[2])); await settle()
	peer.put_data(("hello\t" + arguments[3] + "\nready\n").to_utf8_buffer()); await settle()
	for id in HOMES:
		commands = ""; await choose(id)
		check(commands.contains("navigate\t" + HOMES[id]), "real provider-selection handler navigates " + id + " homepage")
		check(browser.online.rows.is_empty() and not browser.online.has_more, id + " is not fabricated as fetched model listings")
	check(requests == 0 and starts == 1, "homepage providers make no metadata calls and reuse one browser")
	check(browser.disclosure.text.contains("Homepage only"), "homepage fallback is visible in normal UI")
	var model_page := "https://www.aplaybox.com/details/model/OriginalFixture123"
	commands = ""; browser.search.text = model_page; browser.search.text_submitted.emit(model_page); await settle()
	check(commands.contains("navigate\t" + model_page) and browser._site_ids[browser.website.selected] == "aplaybox", "pasted Aplaybox model page keeps exact source URL")
	peer.put_data(("page\t" + model_page + "\tOriginal model fixture\nloading\t0\nused\t" + model_page + "\tOriginal model fixture\n").to_utf8_buffer()); await settle()
	check(browser.kept_pages.size() == 1 and browser.kept_pages[0].url == model_page and browser.kept_pages[0].access == ["Unknown"], "Use this page keeps Aplaybox permalink without invented access")
	check(used.is_empty() and requests == 0, "no import/model/metadata action from kept website page")
	for id in ["baekseo", "mmdybk", "sizu"]:
		browser.search.text = HOMES[id]; browser.search.text_submitted.emit(HOMES[id]); await settle()
		check(browser._site_ids[browser.website.selected] == id, id + " pasted source address selects its provider")
		peer.put_data(("page\t" + HOMES[id] + "\tOriginal source fixture\nloading\t0\nused\t" + HOMES[id] + "\tOriginal source fixture\n").to_utf8_buffer()); await settle()
		check(browser.kept_pages[-1].url == HOMES[id] and browser.kept_pages[-1].access == ["Unknown"], id + " kept source remains a link with Unknown access")
	browser.listings.set_pressed_no_signal(false)
	browser.search.text = "https://sfmlab.com/?query=Hatsune+Miku+%e5%88%9d%e9%9f%b3%e3%83%9f%e3%82%af"
	commands = ""; await choose("polyhaven")
	check(browser.search.text == "Hatsune Miku 初音ミク" and commands.contains("navigate\t" + Catalog.website_url("polyhaven", "Hatsune Miku 初音ミク")), "actual site switch preserves lowercase-escaped multilingual query")
	check(requests == 0 and used.is_empty(), "source links and query transfer never invoke import or metadata in website mode")
	browser.listings.set_pressed_no_signal(true)
	var prefs := Preferences.defaults(); prefs.website = "aplaybox"; prefs.tab = 1
	var folder := "res://output/discovery-sites-%d" % OS.get_process_id(); DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var path := folder.path_join("preferences.json")
	check(Preferences.write_file(path, prefs).is_empty() and Preferences.read_file(path).data.website == "aplaybox", "new website selection survives safe preference write/read")
	for id in ["baekseo", "mmdybk", "sizu"]:
		prefs.website = id
		check(Preferences.write_file(path, prefs).is_empty(), id + " preference writes safely")
		var reopened = Browser.new(); reopened.preferences_path = path; reopened.visible = false; root.add_child(reopened); await settle()
		check(reopened._site_ids[reopened.website.selected] == id and not reopened.network.button_pressed and not reopened.web_view.running, id + " restores actual browser selection offline")
		reopened.queue_free(); await settle()
	for style in ["neon", "light", "dark"]:
		StudioTheme.set_style(style); root.theme = StudioTheme.make_theme(); await settle()
		browser.website.get_popup().popup(); await settle()
		var menu: PopupMenu = browser.website.get_popup()
		check(menu.max_size.y == 480 and menu.min_size.y <= 480, "long website menu requests bounded scrolling in " + style)
		check(menu.size.y <= 480, "website list fits bound in " + style)
		browser.website.get_popup().hide()
		check(browser.website.get_global_rect().end.x <= root.get_visible_rect().end.x, "website selector fits small " + style + " window")
	browser.network.button_pressed = false; peer.disconnect_from_host(); browser.queue_free(); await settle()
	var report := {"checks":checks, "failures":failures, "providers_added":HOMES.size(), "metadata_requests":requests, "display_driver":DisplayServer.get_name(), "scope":"Production36-site directory/controls with authenticated native-host fixture, all23 exact homepage routes, permalink/Unknown labels, real browser preference reopen and three theme layouts. No live website availability or native-render claim."}
	var file := FileAccess.open("res://output/asset-discovery-sites.json", FileAccess.WRITE); file.store_string(JSON.stringify(report, "  ")); file.close()
	print(JSON.stringify(report)); quit(0 if failures.is_empty() else 1)
