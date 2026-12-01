extends SceneTree
const Browser = preload("res://src/discovery/browser.gd")
const StudioTheme = preload("res://src/studio_theme.gd")
var browser
var peer := StreamPeerTCP.new()
var checks := 0
var failures: Array = []
var starts := 0
var arguments := PackedStringArray()
var used: Array = []
var imported: Array = []

func _initialize() -> void:
	create_timer(25).timeout.connect(func(): printerr("Embedded browser fixture deadline"); quit(2))
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures.append(label); printerr("FAIL: " + label)

func settle() -> void:
	for i in 5: await process_frame

func launch(_host: String, args: PackedStringArray) -> int:
	starts += 1; arguments = args
	return 999999

func send_line(line: String) -> void:
	peer.put_data((line + "\n").to_utf8_buffer()); await settle()

func run() -> void:
	root.size = Vector2i(1240, 860)
	var margin := MarginContainer.new(); margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); root.add_child(margin)
	browser = Browser.new(); browser.preferences_path = ""; margin.add_child(browser)
	browser.website_page_kept.connect(func(url, title): used.append([url, title]))
	browser.local_file_selected.connect(func(path): imported.append(path))
	await settle()
	var view = browser.web_view
	view.launcher = launch
	check(starts == 0 and not view.running, "cold start never creates a web process")
	browser.tabs.current_tab = 1; browser.website.select(browser._site_ids.find("sfmlab"))
	await settle()
	browser.web_button.pressed.emit(); await settle()
	check(starts == 0, "website view requires explicit online access")
	browser.network.button_pressed = true; await settle()
	check(starts == 0, "online opt-in alone does not create a browser")
	browser.web_button.pressed.emit(); await settle()
	check(starts == 1 and view.running and view.visible, "explicit Browse website here launches the child host")
	check(arguments[6] == "about:blank" and view._pending_url == "https://sfmlab.com/" and arguments[3].length() == 64, "host waits for authenticated latest destination with unpredictable handshake")
	check(not arguments[5].contains("Edge/User Data") and arguments[5].ends_with("discovery-web-profile"), "app profile is independent of owner browser")
	check(browser.preview.visible == false, "website replaces the native image in the right pane")
	check(view.use_button.disabled, "Use this page unavailable before handshake and readiness")
	peer.connect_to_host("127.0.0.1", int(arguments[2])); await settle(); peer.poll()
	await send_line("hello\twrong-token")
	check(not view._authenticated and not view.browser_ready, "wrong handshake cannot command Studio")
	peer.disconnect_from_host(); peer = StreamPeerTCP.new()
	peer.connect_to_host("127.0.0.1", int(arguments[2])); await settle(); peer.poll()
	await send_line("hello\t" + arguments[3]); await send_line("ready")
	check(view.browser_ready and view._authenticated, "correct host handshake enables browser controls")
	check(not view._server.is_listening(), "authenticated connection stops accepting other peers")
	await send_line("page\thttps://sfmlab.com/project/test/\tFixture model")
	await send_line("loading\t1")
	view.use_button.pressed.emit(); await settle()
	check(used.is_empty(), "pending navigation cannot keep a stale page")
	await send_line("loading\t0")
	check(not view.use_button.disabled, "completed known HTTPS page enables Use this page")
	# A UTF-8 character split across TCP packets must survive intact.
	var bytes := "page\thttps://sfmlab.com/project/test/\t初音ミク\n".to_utf8_buffer()
	var offset := bytes.find(0xe5) + 1
	peer.put_data(bytes.slice(0, offset)); await settle(); peer.put_data(bytes.slice(offset)); await settle()
	check(view.current_title == "初音ミク", "fragmented multilingual page title preserved")
	await send_line("used\thttps://sfmlab.com/project/test/\t初音ミク")
	check(used.size() == 1 and browser.kept_pages.size() == 1, "Use event retains the selected current page")
	check(browser.kept_pages[0].access == ["Unknown"] and browser.online.rows.is_empty(), "kept link is separate from fetched model results with Unknown access")
	check(imported.is_empty(), "kept online page never invokes local import")
	await send_line("used\thttps://sfmlab.com/project/test/\t初音ミク")
	check(used.size() == 1, "duplicate kept links suppressed")
	await send_line("used\thttps://sfmlab.com/project/stale/\tStale")
	check(used.size() == 1, "stale page event rejected")
	await send_line("page\thttps://unlisted.invalid/model\tOther")
	await send_line("used\thttps://unlisted.invalid/model\tOther")
	check(used.size() == 1 and view.use_button.disabled, "unrecognized sites cannot become trusted provider links")
	await send_line("page\tfile:///C:/private.glb\tUnsafe")
	check(view.use_button.disabled, "file URLs cannot be retained")
	await send_line("error\tSite unavailable; use default browser")
	check(view.note.text.contains("unavailable"), "provider failures remain visible")
	var source := "https://sketchfab.com/3d-models/original-fixture-0123456789abcdef0123456789abcdef"
	await send_line("page\t" + source + "\tOriginal viewer fixture")
	peer.poll()
	if peer.get_available_bytes() > 0: peer.get_data(peer.get_available_bytes())
	view.focus_button.button_pressed = true; await settle(); peer.poll()
	var sent := peer.get_utf8_string(peer.get_available_bytes())
	check(sent.contains("navigate\thttps://sketchfab.com/models/0123456789abcdef0123456789abcdef/embed"), "Focus preview uses the official public model viewer route")
	view.focus_button.button_pressed = false; await settle(); peer.poll()
	sent = peer.get_utf8_string(peer.get_available_bytes())
	check(sent.contains("navigate\t" + source), "Focus preview off restores the original model page")
	for unsafe in ["https://sketchfab.com.evil.invalid/3d-models/x-0123456789abcdef0123456789abcdef", "https://sfmlab.com/project/0123456789abcdef0123456789abcdef/", "https://sketchfab.com/login", "https://sketchfab.com/3d-models/unknown"]:
		check(browser.Catalog.embedded_viewer(unsafe).is_empty(), "no invented viewer route for " + unsafe)
	for style in ["neon", "light", "dark"]:
		StudioTheme.set_style(style); root.theme = StudioTheme.make_theme(); root.size = Vector2i(960, 700); await settle()
		var canvas_size := root.get_visible_rect().size # Canvas stretch differs from physical window pixels.
		check(view.surface.get_global_rect().end.y < canvas_size.y and view.surface.size.y >= 240, "website area fits 960x700 " + style)
		check(view.use_button.get_global_rect().end.y < canvas_size.y and view.use_button.get_global_rect().has_area(), "Use this page remains within small " + style + " window")
	browser.network.button_pressed = false; await settle()
	check(not view.running and not view.visible and not view.browser_ready, "network opt-out closes the embedded browser")
	check(not view._server.is_listening(), "opt-out releases local listener")
	check(browser.preview.visible, "closing website restores source image area")
	browser.network.button_pressed = true; browser.web_button.pressed.emit(); await settle()
	browser.cancel(); await settle()
	check(not view.running and not view._server.is_listening(), "Cancel closes a starting website host")
	browser.web_button.pressed.emit(); await settle()
	browser.tabs.current_tab = 0; await settle()
	check(not view.running, "Local tab closes the website browser")
	check(browser.kept_pages.size() == 1, "kept session links survive view closure")
	peer.disconnect_from_host()
	browser.queue_free(); await settle()
	var report := {"checks":checks, "failures":failures, "display_driver":DisplayServer.get_name(), "scope":"Production embedded-pane controls with authenticated loopback fixture; no native WebView or live provider claim."}
	var file := FileAccess.open("res://output/asset-discovery-embedded.json", FileAccess.WRITE); file.store_string(JSON.stringify(report, "  ")); file.close()
	print(JSON.stringify(report)); quit(1 if not failures.is_empty() else 0)
