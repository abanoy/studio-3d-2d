extends SceneTree
const Browser = preload("res://src/discovery/browser.gd")
const Providers = preload("res://src/discovery/providers.gd")
const Fetch = preload("res://src/discovery/model_preview_fetch.gd")
const SceneIO = preload("res://src/scene3d.gd")
const StudioTheme = preload("res://src/studio_theme.gd")
var browser
var checks := 0
var failures: Array = []
var metadata_requests := 0
var image_requests := 0
var model_requests := 0
var opened: Array = []
var used: Array = []
var mode := "normal"
var model_bytes: PackedByteArray
var image_bytes: PackedByteArray
var folder: String

func _initialize() -> void:
	create_timer(45).timeout.connect(func(): printerr("Preview interaction deadline"); quit(2))
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures.append(label); printerr("FAIL: " + label)

func settle() -> void: await process_frame; await process_frame; await process_frame

func idle() -> void:
	await process_frame; await process_frame
	while browser.online.loading or browser.model_fetch.loading or browser.thumbnail.loading: await process_frame
	await settle()

func catalogue(_source: String, _url: String, _token: int) -> Dictionary:
	metadata_requests += 1; await process_frame
	var records: Array = []
	for i in 210:
		var name := "Fixture%03d" % i
		records.append({"name":name, "label":"Sample model %03d" % i, "screenshot":"screenshot/screenshot.png", "variants":{"glTF-Binary":name + ".glb"}})
	return {"status":200, "body":JSON.stringify(records).to_utf8_buffer()}

func image_reply(_url: String) -> Dictionary:
	image_requests += 1; await process_frame
	return {"status":200, "body":image_bytes}

func model_reply(_url: String) -> Dictionary:
	model_requests += 1
	var captured := mode
	if captured == "slow": await create_timer(0.2).timeout
	else: await process_frame
	if captured == "invalid": return {"status":200, "body":"<html>not GLB</html>".to_utf8_buffer()}
	if captured == "outage": return {"status":503}
	if captured == "rate": return {"status":429}
	if captured == "oversize":
		var bytes := PackedByteArray(); bytes.resize(8 * 1024 * 1024 + 1)
		return {"status":200, "body":bytes}
	return {"status":200, "body":model_bytes}

func select_index(index: int) -> void:
	var item: TreeItem = browser.tree.get_root().get_child(index)
	item.select(0); browser.tree.item_selected.emit(); await settle()

func click(control: Control) -> void:
	var point := control.get_global_rect().get_center()
	var move := InputEventMouseMotion.new(); move.position = point; move.global_position = point; root.push_input(move, true)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new(); event.button_index = MOUSE_BUTTON_LEFT; event.pressed = pressed; event.position = point; event.global_position = point
		root.push_input(event, true); await process_frame
	await settle()

func capture(label: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(folder.path_join(label + ".png")) == OK, "capture " + label)

func run() -> void:
	folder = ProjectSettings.globalize_path("res://output/discovery-preview-browser-%d" % OS.get_process_id()); DirAccess.make_dir_recursive_absolute(folder)
	var path := folder.path_join("original.glb")
	check(SceneIO.make_fixture(path) == OK, "generate original GLB fixture")
	model_bytes = FileAccess.get_file_as_bytes(path)
	var image := Image.create(800, 450, false, Image.FORMAT_RGB8); image.fill(Color.CORNFLOWER_BLUE); image_bytes = image.save_png_to_buffer()
	root.size = Vector2i(1240, 860); StudioTheme.set_style("neon"); root.theme = StudioTheme.make_theme()
	var background := Panel.new(); background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); background.add_theme_stylebox_override("panel", StudioTheme.surface("f4f7fb", "dce5ee")); root.add_child(background)
	var margin := MarginContainer.new(); margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); root.add_child(margin)
	browser = Browser.new(); browser.preferences_path = ""; margin.add_child(browser)
	browser.online.transport = catalogue; browser.thumbnail.transport = image_reply; browser.model_fetch.transport = model_reply
	browser.page_opener = func(url): opened.append(url); return OK
	browser.local_file_selected.connect(func(value): used.append(value))
	await settle()
	check(metadata_requests == 0 and image_requests == 0 and model_requests == 0, "cold start remains offline")
	check(browser._site_ids.has("deviantart") and browser._site_ids.has("niconico") and browser._site_ids.has("kenney") and browser._site_ids.has("opengameart"), "additional distribution directories available")
	browser.tabs.current_tab = 1; browser.website.select(browser._site_ids.find("khronos")); browser.run_search(); await idle()
	check(metadata_requests == 0, "search does not bypass network opt-in")
	browser.network.button_pressed = true; browser.run_search(); await idle()
	check(browser.visible_rows.size() == 100 and metadata_requests == 1, "real provider adapter paginates catalogue fixture to100")
	browser.more_button.pressed.emit(); await idle()
	check(browser.visible_rows.size() == 200 and metadata_requests == 1, "next catalogue batch uses existing metadata pool")
	await select_index(0)
	check(not browser.tree.get_root().get_child(0).get_text(2).contains("inferred"), "declared glTF variants are not labelled inferred")
	check(opened.is_empty() and model_requests == 0 and image_requests == 0, "selection does not open website or fetch a model/image without opt-in")
	check(browser.preview_pane.global_position.x > browser.tree.global_position.x and browser.preview_pane.size.x >= browser.content_split.size.x * 0.4, "large preview pane occupies the right side")
	browser.thumbnails.button_pressed = true; await idle()
	check(browser.preview.texture != null and browser.preview.texture.get_size() == Vector2(768, 432), "source snapshot retains resolution and aspect ratio")
	check(model_requests == 0, "thumbnail opt-in still does not fetch models")
	await capture("neon-image")
	if DisplayServer.get_name() == "headless": browser.model_button.pressed.emit()
	else: await click(browser.model_button)
	await idle()
	check(model_requests == 1 and is_instance_valid(browser.model_view), "explicit Try3D mounts fetched geometry in the right pane")
	check(not browser.preview.visible and browser.model_view.get_meta("preview_viewport").own_world_3d, "model preview has a separate world and replaces source image")
	check(used.is_empty(), "online preview never emits local-import action")
	await capture("neon-geometry")
	if DisplayServer.get_name() == "headless": browser.open_button.pressed.emit()
	else: await click(browser.open_button)
	check(opened.size() == 1 and opened[0] == browser.selected.url, "explicit source button opens selected page once")
	mode = "invalid"; browser.model_button.pressed.emit(); await idle()
	check(not is_instance_valid(browser.model_view) and browser.preview.visible and browser.preview.texture != null and browser.preview_note.text.contains("Invalid GLB"), "malformed model falls back to source image")
	mode = "outage"; browser.model_button.pressed.emit(); await idle()
	check(browser.preview.texture != null and browser.preview_note.text.contains("unavailable"), "unavailable model preserves source snapshot")
	mode = "oversize"; browser.model_button.pressed.emit(); await idle()
	check(not is_instance_valid(browser.model_view) and browser.preview_note.text.contains("8 MiB"), "oversized model refused before parsing")
	mode = "slow"; browser.model_button.pressed.emit(); await settle()
	check(browser.model_fetch.loading and not browser.cancel_button.disabled and browser.activity.visible, "model loading exposes progress and cancellation")
	browser.cancel_button.pressed.emit(); await create_timer(0.25).timeout; await settle()
	check(not browser.model_fetch.loading and not is_instance_valid(browser.model_view), "Cancel discards late model completion")
	browser.model_button.pressed.emit(); await settle(); await select_index(1); await create_timer(0.25).timeout; await idle()
	check(not browser.model_fetch.loading and not is_instance_valid(browser.model_view), "changing selection cancels stale model preview")
	browser.model_button.pressed.emit(); await settle(); browser.network.button_pressed = false; await create_timer(0.25).timeout; await settle()
	check(not browser.model_fetch.loading and not is_instance_valid(browser.model_view) and browser.preview.texture == null, "network opt-out rejects pending model and image")
	browser.network.button_pressed = true; await idle()
	mode = "rate"; browser.model_button.pressed.emit(); await idle(); var before := model_requests
	browser.model_button.pressed.emit(); await idle()
	check(model_requests == before and browser.preview_note.text.contains("paused"), "rate-limited model provider is not retried")
	for url in ["file:///x.glb", Fetch.BASE + "../bad/glTF-Binary/bad.glb", Fetch.BASE + "Box/glTF-Binary/Box.glb?x=1", Fetch.BASE + "Box/glTF-Binary/Box.glb#x", "https://raw.githubusercontent.com.evil.invalid/Box.glb"]:
		check(not Fetch.safe_url(url), "reject unsupported model endpoint " + url)
	var parsed := Providers.parse("khronos", JSON.stringify([{"name":"../bad", "variants":{}}]).to_utf8_buffer())
	check(parsed.rows.is_empty(), "malformed catalogue path is skipped")
	check(Providers.parse("khronos", "{}".to_utf8_buffer()).has("error"), "malformed catalogue response rejected")
	for style in ["light", "dark"]:
		StudioTheme.set_style(style); root.theme = StudioTheme.make_theme()
		background.add_theme_stylebox_override("panel", StudioTheme.surface("f4f7fb", "dce5ee"))
		await settle(); await capture(style + "-image")
		check(browser.preview_pane.is_visible_in_tree() and browser.tree.is_visible_in_tree(), "both panes remain visible in " + style)
	check(FileAccess.get_file_as_bytes(path) == model_bytes, "original GLB bytes remain unchanged")
	browser.queue_free(); await settle()
	var report := {"checks":checks, "failures":failures, "display_driver":DisplayServer.get_name(), "metadata_requests":metadata_requests, "image_requests":image_requests, "model_requests":model_requests, "captures":folder, "scope":"Production catalogue/preview controls, generated GLB/image transport, cancellation/errors; native pointer/capture checks only when graphical. No live provider claim."}
	var file := FileAccess.open("res://output/asset-discovery-preview-browser.json", FileAccess.WRITE); file.store_string(JSON.stringify(report, "  ")); file.close()
	print(JSON.stringify(report)); quit(0 if failures.is_empty() else 1)
