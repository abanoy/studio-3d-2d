extends SceneTree
const Browser = preload("res://src/discovery/browser.gd")
const StudioTheme = preload("res://src/studio_theme.gd")
var browser
var checks := 0
var failures: Array = []
var used: Array = []
var observations := {}
var folder := ""
var origin := ""

func _initialize() -> void:
	create_timer(120).timeout.connect(func(): printerr("Native website fixture deadline"); quit(2))
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures.append(label); printerr("FAIL: " + label)

func settle() -> void:
	for i in 5: await process_frame

func wait_page(expected: String, seconds := 20.0) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < end:
		await process_frame
		if browser.web_view.browser_ready and not browser.web_view.loading and browser.web_view.current_url == expected: return true
	return false

func click(control: Control) -> void:
	var point := control.get_global_rect().get_center()
	for pressed in [true, false]:
		var event := InputEventMouseButton.new(); event.button_index = MOUSE_BUTTON_LEFT; event.pressed = pressed; event.position = point; event.global_position = point
		root.push_input(event, true); await process_frame
	await settle()

func capture(name: String) -> void:
	browser.web_view.send("capture\t" + name + ".png")
	var path := folder.path_join(name + ".png")
	var end := Time.get_ticks_msec() + 5000
	while not FileAccess.file_exists(path) and Time.get_ticks_msec() < end: await process_frame
	await create_timer(0.15).timeout
	var image := Image.new()
	check(image.load(path) == OK, "real WebView2 capture " + name)
	if not image.is_empty():
		check(image.get_width() > 250 and image.get_height() >= 230, "native website has usable pixel area " + name)
		var color := image.get_pixel(image.get_width() - 8, image.get_height() - 8)
		var expected := Color("12263b")
		check(absf(color.r - expected.r) + absf(color.g - expected.g) + absf(color.b - expected.b) < 0.06, "original website pixels actually rendered " + name)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder.path_join(name + "-godot.png"))

func run() -> void:
	if DisplayServer.get_name() != "Windows": printerr("Requires private Windows graphics"); quit(2); return
	folder = ProjectSettings.globalize_path("res://output/discovery-webview-native-%d" % OS.get_process_id()); DirAccess.make_dir_recursive_absolute(folder)
	origin = OS.get_environment("HYBRID_WEBVIEW_FIXTURE")
	root.size = Vector2i(1240, 860); StudioTheme.set_style("neon"); root.theme = StudioTheme.make_theme()
	var background := Panel.new(); background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); background.add_theme_stylebox_override("panel", StudioTheme.surface("f4f7fb", "dce5ee")); root.add_child(background)
	var margin := MarginContainer.new(); margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); root.add_child(margin)
	browser = Browser.new(); browser.preferences_path = ""; margin.add_child(browser); await settle()
	browser.tabs.current_tab = 1; browser.website.select(browser._site_ids.find("sfmlab")); browser.network.button_pressed = true; await settle()
	var view = browser.web_view; view.test_origin = origin; view.profile_override = folder.path_join("profile")
	view.page_used.connect(func(url, title): used.append([url, title]))
	check(not view.running, "no browser before explicit open")
	check(view.open_url(origin + "/"), "start real installed WebView2 host")
	browser._schedule_refresh()
	var loaded := await wait_page(origin + "/")
	check(loaded, "native browser opens original local page")
	observations.start_message = view.message; observations.host_pid = view.process_id
	if not loaded: await finish(); return
	check(view.current_title == "Original catalogue", "native document title returned")
	await capture("neon-catalogue")
	var point: Vector2 = view.surface.get_screen_transform().origin + Vector2(35, 80) * view.surface.get_screen_transform().get_scale()
	var output: Array = []
	var result := OS.execute(OS.get_environment("HYBRID_WEBVIEW_TEST_PYTHON"), PackedStringArray([ProjectSettings.globalize_path("res://tests/discovery_webview_pointer.py"), str(DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE)), str(OS.get_process_id()), str(int(point.x)), str(int(point.y))]), output, true, false)
	observations.native_pointer = "".join(output)
	check(result == 0, "targeted pointer reaches Chromium child on private desktop")
	check(await wait_page(origin + "/model"), "actual website link click navigates the model page")
	check(view.current_title == "Original model 日本語", "native multilingual title preserved")
	await click(view.use_button)
	var end := Time.get_ticks_msec() + 3000
	while used.is_empty() and Time.get_ticks_msec() < end: await process_frame
	check(used.size() == 1 and used[0][0] == origin + "/model", "real Use this page button captures current native URL")
	check(browser.kept_pages.is_empty(), "localhost test content is not treated as a production provider")
	view.send("back"); check(await wait_page(origin + "/"), "real native Back")
	view.send("forward"); check(await wait_page(origin + "/model"), "real native Forward")
	view.send("navigate\t" + origin + "/download")
	await create_timer(1).timeout
	check(view.message.contains("Downloads are disabled"), "native attachment download is cancelled")
	check(not FileAccess.file_exists(folder.path_join("blocked-model.glb")), "download does not create a model file")
	view.send("navigate\tfile:///C:/private.glb"); await create_timer(0.15).timeout
	check(view.message.contains("HTTPS"), "non-website navigation blocked")
	view.send("navigate\t" + origin + "/model"); await wait_page(origin + "/model")
	for style in ["light", "dark"]:
		StudioTheme.set_style(style); root.theme = StudioTheme.make_theme(); root.size = Vector2i(960, 700); await settle()
		background.add_theme_stylebox_override("panel", StudioTheme.surface("f4f7fb", "dce5ee"))
		check(view.surface.get_global_rect().end.y < root.get_visible_rect().size.y, "website fits smaller " + style + " window")
		await capture(style)
	if OS.get_environment("HYBRID_WEBVIEW_LIVE") == "1":
		view.send("navigate\thttps://sfmlab.com/")
		await create_timer(12).timeout
		observations.sfmlab = {"url":view.current_url, "title":view.current_title, "loading":view.loading, "message":view.message, "scope":"Visible normal website navigation only. No automated challenge solving, DOM extraction, login or download."}
		if view.current_url.begins_with("https://sfmlab.com/") and not view.loading:
			await click(view.use_button); await create_timer(0.3).timeout
			check(browser.kept_pages.size() == 1 and browser.kept_pages[0].access == ["Unknown"], "live source page kept honestly as Unknown link")
	var pid: int = view.process_id
	view.send("navigate\t" + origin + "/slow"); browser.cancel(); await settle()
	var deadline := Time.get_ticks_msec() + 5000
	while OS.is_process_running(pid) and Time.get_ticks_msec() < deadline: await process_frame
	check(not OS.is_process_running(pid), "Cancel reaps native host during pending request")
	check(not view.running and not view.visible, "Cancel restores native preview controls")
	await finish()

func finish() -> void:
	browser.queue_free(); await settle()
	var report := {"checks":checks, "failures":failures, "observations":observations, "captures":folder, "scope":"Real installed Windows WebView2 child, private desktop rendering/clicks, original localhost fixture. Live site only if explicitly requested."}
	var file := FileAccess.open("res://output/asset-discovery-webview-native.json", FileAccess.WRITE); file.store_string(JSON.stringify(report, "  ")); file.close()
	print(JSON.stringify(report)); quit(0 if failures.is_empty() else 1)
