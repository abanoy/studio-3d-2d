extends SceneTree
const Browser = preload("res://src/discovery/browser.gd")
const Catalog = preload("res://src/discovery/catalog.gd")
var browser
var peer := StreamPeerTCP.new()
var checks := 0
var failures: Array = []
var starts := 0
var metadata_requests := 0
var arguments := PackedStringArray()
var commands := ""

func _initialize() -> void:
	create_timer(30).timeout.connect(func(): printerr("Navigation fixture deadline"); quit(2))
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures.append(label); printerr("FAIL: " + label)

func settle() -> void:
	for i in 5: await process_frame
	peer.poll()
	if peer.get_status() == StreamPeerTCP.STATUS_CONNECTED and peer.get_available_bytes() > 0:
		commands += peer.get_utf8_string(peer.get_available_bytes())

func launch(_host: String, args: PackedStringArray) -> int:
	starts += 1; arguments = args; return 999999

func metadata(_source: String, _url: String, _generation: int) -> Dictionary:
	metadata_requests += 1; await process_frame
	return {"status":200, "body":"{}".to_utf8_buffer()}

func choose(source: String) -> void:
	var index: int = browser._site_ids.find(source)
	browser.website.select(index); browser.website.item_selected.emit(index); await settle()

func right_click(control: Control) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new(); event.position = control.get_global_rect().get_center(); event.global_position = event.position
		event.button_index = MOUSE_BUTTON_RIGHT; event.pressed = pressed; root.push_input(event, true); await process_frame
	await settle()

func run() -> void:
	root.size = Vector2i(1240, 860); root.gui_embed_subwindows = true
	var margin := MarginContainer.new(); margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); root.add_child(margin)
	browser = Browser.new(); browser.preferences_path = ""; margin.add_child(browser); await settle()
	browser.web_view.launcher = launch; browser.online.transport = metadata
	var view = browser.web_view
	var sfm := "https://sfmlab.com/?query=touhou&furry=2&nsfw=2"
	var poly := "https://polyhaven.com/all?s=touhou"
	check(Catalog.website_url("sfmlab", "touhou") == "https://sfmlab.com/?query=touhou", "SFMLab normal website query builder")
	check(Catalog.website_url("polyhaven", "touhou") == poly, "Poly Haven normal website search uses s")
	check(Catalog.page_query(sfm) == "touhou" and Catalog.page_query(poly) == "touhou", "provided URLs yield search words")
	check(Catalog.website_url("sfmlab", sfm) == sfm, "same-site URL preserves supplied content filters")
	check(Catalog.website_url("polyhaven", sfm) == poly, "cross-site link transfers words rather than an encoded hyperlink")
	check(Catalog.website_url("sfmlab", "初音ミク").contains("query=%"), "multilingual site query is encoded")
	for unsafe in ["https://sfmlab.com/\tbad", "https://sfmlab.com/\nbad", "https://sfmlab.com/\\bad", "https://sfmlab.com.evil.invalid/", "file:///C:/private.glb"]:
		check(not Catalog.safe_page(unsafe), "reject unsupported page " + unsafe)
	for shop in ["https://yoyogi-mori.booth.pm/", "https://original-fixture.booth.pm/items/12345?query=%E5%88%9D%E9%9F%B3", "https://a.booth.pm", "https://SHOP.booth.pm/", "https://shop.booth.pm?query=miku#model", "https://" + "a".repeat(63) + ".booth.pm/"]:
		check(Catalog.safe_page(shop) and Catalog.page_provider(shop) == "booth", "known platform creator-shop authority " + shop)
		check(Catalog.website_url("booth", shop) == shop, "creator shop link preserved without keyword encoding")
	for unsafe in ["http://shop.booth.pm/", "https://shop.booth.pm.evil.invalid/", "https://a.b.booth.pm/", "https://.booth.pm/", "https://-shop.booth.pm/", "https://shop-.booth.pm/", "https://shop.booth.pm:443/", "https://user@shop.booth.pm/", "https://shop.booth.pm@evil.invalid/", "https://%73hop.booth.pm/", "https://" + "a".repeat(64) + ".booth.pm/", "https://shop.booth.pm/\\bad", "https://shop.booth.pm/\nbad"]:
		check(not Catalog.safe_page(unsafe) and Catalog.page_provider(unsafe).is_empty(), "reject malformed/spoofed creator-shop authority " + unsafe)
	browser.tabs.current_tab = 1; browser.search.text = sfm; browser.run_search(); await settle()
	check(starts == 0 and metadata_requests == 0, "pasted URL cannot opt into networking or reach metadata API")
	browser.network.button_pressed = true; await settle()
	check(starts == 0, "network toggle alone does not navigate")
	browser.run_search(); await settle()
	check(starts == 1 and arguments[6] == "about:blank", "Search starts website with deferred first navigation")
	check(browser._site_ids[browser.website.selected] == "sfmlab", "pasted source URL selects its actual website")
	check(view._pending_url == sfm and metadata_requests == 0, "full supplied URL stays intact, not sent to model search")
	await choose("polyhaven")
	check(view._pending_url == poly and browser.search.text == "touhou", "changing site during startup queues latest site query")
	check(starts == 1, "site switching reuses the existing browser process")
	peer.connect_to_host("127.0.0.1", int(arguments[2])); await settle()
	peer.put_data(("hello\t" + arguments[3] + "\nready\n").to_utf8_buffer()); await settle()
	check(commands.contains("navigate\t" + poly) and not commands.contains("navigate\t" + sfm), "only latest startup destination is navigated after readiness")
	commands = ""
	browser.search.text = sfm; var before := metadata_requests; browser.search.text_submitted.emit(sfm); await settle()
	check(commands.contains("navigate\t" + sfm) and not commands.contains("https%3A"), "Enter navigates pasted SFMLab URL exactly")
	check(metadata_requests == before and browser.online.rows.is_empty(), "URL submission sends no URL-shaped API query")
	commands = ""; await choose("polyhaven")
	check(commands.contains("navigate\t" + poly) and browser.search.text == "touhou", "active website selection redirects using current search words")
	commands = ""; browser.listings.button_pressed = false; await settle()
	check(not browser.results_pane.visible and view.running, "list off keeps website on and collapses results pane")
	before = metadata_requests; browser.search.text = "初音ミク"; browser.search_button.pressed.emit(); await settle()
	check(metadata_requests == before and commands.contains("https://polyhaven.com/all?s=%"), "website-only Search navigates without metadata calls")
	commands = ""; browser.search.text = poly; browser.run_search(); await settle()
	check(commands.contains("navigate\t" + poly), "pasted Poly Haven URL is not URL-encoded as words")
	commands = ""; browser.search.text = "https://unlisted.invalid/?query=touhou"; browser.run_search(); await settle()
	check(not commands.contains("navigate\t") and browser._open_error.contains("not a supported"), "unsupported pasted URLs neither navigate nor become site keywords")
	var shop := "https://original-fixture.booth.pm/items/12345"
	commands = ""; before = metadata_requests; browser.search.text = shop; browser.search.text_submitted.emit(shop); await settle()
	check(commands.contains("navigate\t" + shop) and browser._site_ids[browser.website.selected] == "booth", "pasted creator shop opens as BOOTH rather than rejected/encoded query")
	peer.put_data(("page\t" + shop + "\tOriginal creator fixture\nloading\t0\n").to_utf8_buffer()); await settle()
	check(not view.use_button.disabled, "Use this page available on a recognized creator-shop page")
	commands = ""; view.use_button.pressed.emit(); await settle()
	check(commands.contains("use"), "real Use this page control requests current creator page")
	peer.put_data(("used\t" + shop + "\tOriginal creator fixture\n").to_utf8_buffer()); await settle()
	check(browser.kept_pages.size() == 1 and browser.kept_pages[0].url == shop and browser.kept_pages[0].access == ["Unknown"], "creator-shop bookmark retains exact URL and Unknown access")
	check(metadata_requests == before and browser.online.rows.is_empty(), "creator-shop browsing does not request metadata or invent model listings")
	for control in [browser.search, view.address]:
		await right_click(control)
		check(control.get_menu().visible, "actual right click opens LineEdit context menu")
		check(view.has_open_popup() and view._last_bounds.ends_with("\t0"), "native browser hides for context menu")
		control.get_menu().hide(); await settle()
		check(not view.has_open_popup() and view._last_bounds.ends_with("\t1"), "browser resumes when context menu closes")
	browser.website.get_popup().popup(); await settle()
	check(view.has_open_popup() and view._last_bounds.ends_with("\t0"), "website dropdown also hides native child")
	browser.website.get_popup().hide(); await settle()
	await choose("All")
	check(browser.listings.button_pressed and browser.results_pane.visible and not view.running, "All websites returns to mixed list mode")
	browser.network.button_pressed = false; await choose("sfmlab")
	check(not view.running, "site changes remain offline after opt-out")
	browser.listings.button_pressed = false; await settle()
	check(not view.running, "list-off choice cannot bypass network opt-out")
	browser.network.button_pressed = true; await settle()
	check(view.running, "enabling networking honors previously explicit website-only choice")
	browser.network.button_pressed = false; await settle()
	peer.disconnect_from_host(); browser.queue_free(); await settle()
	var report := {"checks":checks, "failures":failures, "metadata_requests":metadata_requests, "display_driver":DisplayServer.get_name(), "scope":"Production search/site/list/context-menu controls and authenticated host protocol fixture; native visibility requires separate private Windows check."}
	var file := FileAccess.open("res://output/asset-discovery-navigation.json", FileAccess.WRITE); file.store_string(JSON.stringify(report, "  ")); file.close()
	print(JSON.stringify(report)); quit(0 if failures.is_empty() else 1)
