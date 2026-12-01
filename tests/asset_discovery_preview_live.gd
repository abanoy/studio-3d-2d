extends SceneTree
const Browser = preload("res://src/discovery/browser.gd")
var browser
var report := {"scope":"Actual provider metadata, one explicitly fetched public GLB and source images; browser opener intercepted. No model saved/imported/executed or credentials used.", "failures":[]}
var opened: Array = []

func _initialize() -> void:
	create_timer(75).timeout.connect(func(): printerr("Live preview deadline"); quit(2))
	call_deferred("run")

func idle() -> void:
	await process_frame; await process_frame
	while browser.online.loading or browser.model_fetch.loading or browser.thumbnail.loading: await process_frame
	await process_frame; await process_frame

func run() -> void:
	root.size = Vector2i(1240, 860)
	browser = Browser.new(); browser.preferences_path = ""; root.add_child(browser); browser.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	browser.page_opener = func(url): opened.append(url); return OK
	await process_frame
	report.cold_start_offline = not browser.online.network_enabled and not browser.model_fetch.loading
	browser.tabs.current_tab = 1; browser.website.select(browser._site_ids.find("khronos")); browser.expand.set_pressed_no_signal(false)
	browser.search.text = "Box"; browser.network.button_pressed = true; browser.thumbnails.button_pressed = true; browser.run_search(); await idle()
	report.khronos = {"rows":browser.visible_rows.size(), "status":browser.online.statuses.get("khronos", ""), "model_loaded":false}
	var item: TreeItem = browser.tree.get_root().get_first_child() if browser.tree.get_root() else null
	while item and item.get_metadata(0).id != "Box": item = item.get_next()
	if item:
		item.select(0); browser.tree.item_selected.emit(); await idle()
		report.khronos.image_loaded = browser.preview.texture != null
		report.khronos.image_message = browser.thumbnail.message
		report.khronos.no_model_before_action = not is_instance_valid(browser.model_view) and not browser.model_fetch.loading
		browser.model_button.pressed.emit(); await idle()
		report.khronos.model_loaded = is_instance_valid(browser.model_view)
		report.khronos.message = browser.preview_note.text
		report.khronos.source = browser.selected.url
		browser.open_button.pressed.emit()
	else: report.failures.append("Live Khronos Box listing missing.")
	if not report.khronos.model_loaded: report.failures.append("Live public GLB was not fetched and mounted.")
	browser.website.select(2); browser.search.text = "touhou"; browser.run_search(); await idle()
	report.sketchfab = {"rows":browser.visible_rows.size(), "status":browser.online.statuses.get("sketchfab", ""), "image_loaded":false}
	for index in browser.visible_rows.size():
		if not str(browser.visible_rows[index].get("thumbnail_url", "")).is_empty():
			browser.tree.get_root().get_child(index).select(0); browser.tree.item_selected.emit(); await idle()
			report.sketchfab.image_loaded = browser.preview.texture != null
			report.sketchfab.image_message = browser.thumbnail.message
			report.sketchfab.image_size = str(browser.preview.texture.get_size()) if browser.preview.texture else "none"
			browser.model_button.pressed.emit(); await idle()
			report.sketchfab.fallback = browser.preview_note.text
			report.sketchfab.model_not_requested = not is_instance_valid(browser.model_fetch._http) and not is_instance_valid(browser.model_view)
			break
	report.source_opens_intercepted = opened
	browser.network.button_pressed = false; await idle()
	report.opt_out_clears_preview = browser.preview.texture == null and not is_instance_valid(browser.model_view)
	browser.queue_free(); await process_frame; await process_frame
	var file := FileAccess.open("res://output/asset-discovery-preview-live.json", FileAccess.WRITE); file.store_string(JSON.stringify(report, "  ")); file.close()
	print(JSON.stringify(report)); quit(0 if report.failures.is_empty() else 1)
