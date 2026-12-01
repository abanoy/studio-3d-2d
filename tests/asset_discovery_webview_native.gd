extends SceneTree
const Browser = preload("res://src/discovery/browser.gd")
const StudioTheme = preload("res://src/studio_theme.gd")
const DiscoveryWindow = preload("res://src/discovery/window.gd")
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

func native_click(view, relative := Vector2(35, 80)) -> bool:
	var transform: Transform2D = view.surface.get_viewport().get_screen_transform() * view.surface.get_global_transform_with_canvas()
	var point: Vector2 = transform.origin + relative
	var extent: Vector2 = view.surface.size * transform.get_scale()
	var output: Array = []
	var result := OS.execute(OS.get_environment("HYBRID_WEBVIEW_TEST_PYTHON"), PackedStringArray([ProjectSettings.globalize_path("res://tests/discovery_webview_pointer.py"), str(DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE, view.native_window_id())), str(OS.get_process_id()), str(int(point.x)), str(int(point.y)), str(int(transform.origin.x)), str(int(transform.origin.y)), str(int(extent.x)), str(int(extent.y))]), output, true, false)
	observations["native_pointer_" + str(checks)] = "".join(output)
	return result == 0

func click(control: Control) -> void:
	var point := control.get_global_rect().get_center()
	for pressed in [true, false]:
		var event := InputEventMouseButton.new(); event.button_index = MOUSE_BUTTON_LEFT; event.pressed = pressed; event.position = point; event.global_position = point
		root.push_input(event, true); await process_frame
	await settle()

func capture(name: String) -> void:
	var portable := OS.get_environment("HYBRID_WEBVIEW_PORTABLE_ONLY") == "1"
	var capture_name := name + ("-%d" % OS.get_process_id() if portable else "") + ".png"
	browser.web_view.send("capture\t" + capture_name)
	var path := ProjectSettings.globalize_path("res://output").path_join(capture_name) if portable else folder.path_join(capture_name)
	var end := Time.get_ticks_msec() + 10000
	var bytes := PackedByteArray()
	# CapturePreview creates the file before releasing its exclusive write stream.
	# Wait for readable, complete PNG data rather than a fixed delay after creation.
	while Time.get_ticks_msec() < end:
		var stream := FileAccess.open(path, FileAccess.READ)
		if stream != null:
			bytes = stream.get_buffer(stream.get_length()); stream.close()
			if bytes.size() > 12 and bytes.slice(bytes.size() - 12).hex_encode() == "0000000049454e44ae426082": break
		await process_frame
	var image := Image.new()
	check(not bytes.is_empty() and image.load_png_from_buffer(bytes) == OK, "real WebView2 capture " + name)
	if not image.is_empty():
		if portable: image.save_png(folder.path_join(name + ".png"))
		check(image.get_width() > 250 and image.get_height() >= 150, "native website has usable pixel area " + name)
		var transform: Transform2D = browser.web_view.surface.get_viewport().get_screen_transform() * browser.web_view.surface.get_global_transform_with_canvas()
		var physical_size: Vector2 = browser.web_view.surface.size * transform.get_scale()
		check(abs(image.get_width() - int(physical_size.x)) <= 1 and abs(image.get_height() - int(physical_size.y)) <= 1, "native capture matches scaled pane bounds " + name)
		var color := image.get_pixel(image.get_width() - 8, image.get_height() - 8)
		var expected := Color("12263b")
		check(absf(color.r - expected.r) + absf(color.g - expected.g) + absf(color.b - expected.b) < 0.06, "original website pixels actually rendered " + name)
	await RenderingServer.frame_post_draw
	var ui_image := root.get_texture().get_image()
	ui_image.save_png(folder.path_join(name + "-godot.png"))
	# A labelled review composite, not a claim that a Godot texture contains HWNDs.
	if not image.is_empty():
		var native_transform: Transform2D = browser.web_view.surface.get_viewport().get_screen_transform() * browser.web_view.surface.get_global_transform_with_canvas()
		var root_transform := root.get_screen_transform()
		var local_position := native_transform.origin - root_transform.origin
		var composite := ui_image.duplicate()
		image.convert(composite.get_format())
		composite.blit_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), Vector2i(local_position))
		composite.save_png(folder.path_join(name + "-composite.png"))

func run() -> void:
	if DisplayServer.get_name() != "Windows": printerr("Requires private Windows graphics"); quit(2); return
	folder = ProjectSettings.globalize_path("res://output/discovery-webview-native-%d" % OS.get_process_id()); DirAccess.make_dir_recursive_absolute(folder)
	origin = OS.get_environment("HYBRID_WEBVIEW_FIXTURE")
	root.size = Vector2i(1240, 860); StudioTheme.set_style("neon"); root.theme = StudioTheme.make_theme()
	var background := Panel.new(); background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); background.add_theme_stylebox_override("panel", StudioTheme.surface("f4f7fb", "dce5ee")); root.add_child(background)
	var margin := MarginContainer.new(); margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); root.add_child(margin)
	browser = Browser.new(); browser.preferences_path = ""; margin.add_child(browser); await settle()
	browser.tabs.current_tab = 1; browser.website.select(browser._site_ids.find("sfmlab")); browser.network.button_pressed = true; await settle()
	var view = browser.web_view; view.test_origin = origin
	if OS.get_environment("HYBRID_WEBVIEW_PORTABLE_ONLY") != "1": view.profile_override = folder.path_join("profile")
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
	if OS.get_environment("HYBRID_WEBVIEW_PORTABLE_ONLY") == "1":
		await portable_reopen(view); return
	if OS.get_environment("HYBRID_WEBVIEW_NAVIGATION_ONLY") == "1":
		await navigation_popups(view); return
	if OS.get_environment("HYBRID_WEBVIEW_VIEWER_ONLY") == "1":
		await viewer_play(view); return
	check(native_click(view), "targeted pointer reaches Chromium child on private desktop")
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
		var project_page := "https://sfmlab.com/project/40653ee7-7a96-4c7a-8a82-23570000607b/"
		view.send("navigate\t" + project_page)
		var project_loaded := await wait_page(project_page, 15)
		observations.sfmlab_project = {"url":view.current_url, "title":view.current_title, "loaded":project_loaded, "message":view.message, "scope":"Known public Portal 2 project page, normal visible navigation; no catalogue extraction."}
		if project_loaded:
			var prior: int = browser.kept_pages.size()
			await click(view.use_button); await create_timer(0.2).timeout
			check(browser.kept_pages.size() == prior + 1 and browser.kept_pages[-1].url == project_page, "real SFMLab project URL retained by explicit Use")
		var model_page := OS.get_environment("HYBRID_WEBVIEW_SKETCHFAB_URL")
		var embed_url: String = browser.Catalog.embedded_viewer(model_page)
		if not embed_url.is_empty():
			view.send("navigate\t" + model_page)
			var source_deadline := Time.get_ticks_msec() + 15000
			while Time.get_ticks_msec() < source_deadline:
				await process_frame
				if not view.loading and browser.Catalog.embedded_viewer(view.current_url) == embed_url: break
			var canonical_source: String = view.current_url # Sketchfab replaces API's "none" slug.
			await click(view.focus_button)
			var focused := await wait_page(embed_url, 15)
			observations.sketchfab_focus = {"api_source":model_page, "canonical_source":canonical_source, "viewer":view.current_url, "title":view.current_title, "focused_route_loaded":focused, "message":view.message}
			check(focused, "real Sketchfab Focus uses its official embedded viewer")
			await create_timer(2).timeout
			view.send("capture\tsketchfab-viewer.png"); await create_timer(0.5).timeout
			await click(view.focus_button)
			check(await wait_page(canonical_source, 15), "real Sketchfab Focus off returns to canonical source")
		else: observations.sketchfab_focus = {"limitation":OS.get_environment("HYBRID_WEBVIEW_SKETCHFAB_LIMIT")}
	var pid: int = view.process_id
	view.send("navigate\t" + origin + "/slow"); browser.cancel(); await settle()
	var deadline := Time.get_ticks_msec() + 5000
	while OS.is_process_running(pid) and Time.get_ticks_msec() < deadline: await process_frame
	check(not OS.is_process_running(pid), "Cancel reaps native host during pending request")
	check(not view.running and not view.visible, "Cancel restores native preview controls")
	# Exercise the real Studio wrapper, both native and embedded Godot windows.
	var first_browser = browser
	first_browser.visible = false
	for embedded in [false, true]:
		root.gui_embed_subwindows = embedded
		var window := DiscoveryWindow.open(root, Callable(), {"preferences_path":""})
		browser = window.get_meta("discovery_panel"); await settle()
		browser.tabs.current_tab = 1; browser.network.button_pressed = true; await settle()
		var child_view = browser.web_view; child_view.test_origin = origin; child_view.profile_override = folder.path_join("wrapper-profile-" + str(embedded))
		check(child_view.open_url(origin + "/"), "start real DiscoveryWindow browser embedded=" + str(embedded))
		browser._schedule_refresh()
		var child_loaded := await wait_page(origin + "/")
		check(child_loaded, "DiscoveryWindow native browser loads embedded=" + str(embedded))
		if child_loaded:
			check(native_click(child_view), "DiscoveryWindow native bounds/click embedded=" + str(embedded))
			check(await wait_page(origin + "/model"), "DiscoveryWindow real link navigation embedded=" + str(embedded))
		var child_pid: int = child_view.process_id
		window.close_requested.emit(); await settle()
		var close_deadline := Time.get_ticks_msec() + 4000
		while OS.is_process_running(child_pid) and Time.get_ticks_msec() < close_deadline: await process_frame
		check(not OS.is_process_running(child_pid), "DiscoveryWindow close reaps browser embedded=" + str(embedded))
		check(not is_instance_valid(window), "DiscoveryWindow closes without changing the scene embedded=" + str(embedded))
	browser = first_browser
	await finish()

func viewer_play(view) -> void:
	var source := OS.get_environment("HYBRID_WEBVIEW_SKETCHFAB_URL")
	var embed_url: String = browser.Catalog.embedded_viewer(source)
	check(not embed_url.is_empty(), "real provider metadata supplies recognized model viewer")
	if embed_url.is_empty(): await finish(); return
	view.send("navigate\t" + embed_url)
	check(await wait_page(embed_url, 20), "public provider viewer loads normally")
	await create_timer(2).timeout
	var transform: Transform2D = view.surface.get_viewport().get_screen_transform() * view.surface.get_global_transform_with_canvas()
	check(native_click(view, view.surface.size * transform.get_scale() * 0.5), "native click on provider Play")
	await create_timer(8).timeout
	view.send("capture\tsketchfab-play.png")
	var path := folder.path_join("sketchfab-play.png")
	var deadline := Time.get_ticks_msec() + 5000
	while not FileAccess.file_exists(path) and Time.get_ticks_msec() < deadline: await process_frame
	await create_timer(0.2).timeout
	var image := Image.new(); check(image.load(path) == OK and not image.is_empty(), "native provider render captured after Play")
	observations.sketchfab_play = {"source":source, "url":view.current_url, "title":view.current_title, "capture":path, "scope":"Normal provider Play clicked through the native child; rendered pixels require visual inspection. No model-file download, account, DOM extraction or challenge bypass."}
	var pid: int = view.process_id; browser.cancel(); await settle()
	var end := Time.get_ticks_msec() + 5000
	while OS.is_process_running(pid) and Time.get_ticks_msec() < end: await process_frame
	check(not OS.is_process_running(pid), "provider viewer closes cleanly")
	await finish()

func wait_visibility(view, expected: bool) -> bool:
	var deadline := Time.get_ticks_msec() + 2000
	while Time.get_ticks_msec() < deadline:
		await process_frame
		if view.native_visible == expected: return true
	return false

func wait_website(view, site: String, query: String) -> bool:
	var deadline := Time.get_ticks_msec() + 15000
	while Time.get_ticks_msec() < deadline:
		await process_frame
		if not view.loading and browser.Catalog.page_provider(view.current_url) == site and browser.Catalog.page_query(view.current_url) == query: return true
	return false

func navigation_popups(view) -> void:
	check(await wait_visibility(view, true), "native child starts actually visible")
	root.gui_embed_subwindows = true
	for control in [browser.search, view.address]:
		var point: Vector2 = control.get_global_rect().get_center()
		for pressed in [true, false]:
			var event := InputEventMouseButton.new(); event.button_index = MOUSE_BUTTON_RIGHT; event.position = point; event.global_position = point; event.pressed = pressed
			root.push_input(event, true); await process_frame
		await settle()
		check(control.get_menu().visible, "real right-click menu is open")
		check(await wait_visibility(view, false), "Win32 native child hides beneath context menu")
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(folder.path_join("popup-" + str(checks) + ".png"))
		control.get_menu().hide(); await settle()
		check(await wait_visibility(view, true), "native website returns after context menu")
		check(view.current_url == origin + "/", "popup did not navigate/reload source")
	browser.website.get_popup().popup(); await settle()
	check(await wait_visibility(view, false), "Win32 native child also hides for site dropdown")
	browser.website.get_popup().hide(); await settle()
	check(await wait_visibility(view, true), "website returns after site dropdown")
	if OS.get_environment("HYBRID_WEBVIEW_LIVE") == "1":
		await click(browser.listings)
		check(not browser.listings.button_pressed and not browser.results_pane.visible, "actual Show listings control expands website mode")
		var sfm := "https://sfmlab.com/?query=touhou&furry=2&nsfw=2"
		browser.search.text = sfm; await click(browser.search_button)
		check(await wait_website(view, "sfmlab", "touhou"), "native pasted SFMLab query opens actual website search")
		check(view.current_url.contains("furry=2") and view.current_url.contains("nsfw=2"), "explicit pasted source filter choices retained")
		observations.sfmlab_search = {"url":view.current_url, "title":view.current_title, "message":view.message}
		var index: int = browser._site_ids.find("polyhaven")
		browser.website.select(index); browser.website.item_selected.emit(index)
		check(await wait_website(view, "polyhaven", "touhou"), "native active browser follows chosen website with existing query")
		observations.polyhaven_search = {"url":view.current_url, "title":view.current_title, "message":view.message}
		browser.search.text = "wood chair"; browser.search.text_submitted.emit("wood chair")
		check(await wait_website(view, "polyhaven", "wood chair"), "Enter submits ordinary words into active website search")
		check(browser.online.rows.is_empty() and not browser.online.loading, "website-only mode did not start model metadata requests")
		var native_transform: Transform2D = view.surface.get_viewport().get_screen_transform() * view.surface.get_global_transform_with_canvas()
		check(view.surface.size.x * native_transform.get_scale().x > root.size.x * 0.85, "website uses almost full width when list is off")
		check(native_click(view), "expanded website stays aligned inside actual parent")
	var pid: int = view.process_id
	browser.network.button_pressed = false; await settle()
	var deadline := Time.get_ticks_msec() + 5000
	while OS.is_process_running(pid) and Time.get_ticks_msec() < deadline: await process_frame
	check(not OS.is_process_running(pid) and not view.running, "network opt-out closes native website after navigation")
	await finish()

func portable_reopen(view) -> void:
	var profile := ProjectSettings.globalize_path("res://output/discovery-web-profile")
	observations.profile = profile
	observations.host_configuration = OS.get_environment("HYBRID_WEBVIEW_HOST")
	check(DirAccess.dir_exists_absolute(profile), "default profile created under current project output")
	check(view.profile_override.is_empty() and OS.get_environment("HYBRID_WEBVIEW_PROFILE").is_empty(), "no profile override masks production default")
	check(OS.get_environment("HYBRID_WEBVIEW_HOST").is_empty(), "prepared runtime starts without a host environment override")
	check(not DirAccess.get_directories_at(profile).is_empty(), "real WebView2 populated project-local profile")
	check(native_click(view), "default-path host accepts private native pointer")
	check(await wait_page(origin + "/model"), "default-path browser follows original model link")
	var old_pid: int = view.process_id
	view.close()
	var end := Time.get_ticks_msec() + 5000
	while OS.is_process_running(old_pid) and Time.get_ticks_msec() < end: await process_frame
	check(not OS.is_process_running(old_pid), "first real host exits before profile reopen")
	check(view.open_url(origin + "/"), "closed project-local browser reopens without setup")
	browser._schedule_refresh()
	check(await wait_page(origin + "/"), "same project-local profile reloads real original page")
	check(view.current_title == "Original catalogue", "reopened native document returns title")
	await finish()

func finish() -> void:
	browser.queue_free(); await settle()
	var report := {"checks":checks, "failures":failures, "observations":observations, "captures":folder, "scope":"Real installed Windows WebView2 child, private desktop rendering/clicks. Original localhost fixture plus public viewer Play only when explicitly requested."}
	var file := FileAccess.open("res://output/asset-discovery-webview-native.json", FileAccess.WRITE); file.store_string(JSON.stringify(report, "  ")); file.close()
	print(JSON.stringify(report)); quit(0 if failures.is_empty() else 1)
