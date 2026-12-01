extends VBoxContainer
## Explicit Windows website view. Web content never gets a Studio/import bridge.
signal page_used(url: String, title: String)
signal closed
const Catalog = preload("res://src/discovery/catalog.gd")
var current_url := ""
var current_title := ""
var message := ""
var browser_ready := false
var loading := false
var running := false
var process_id := -1
var launcher: Callable # Focused fixtures can replace process creation.
var test_origin := "" # Local native test fixture only; never restored from preferences.
var profile_override := ""
var address: LineEdit
var surface: Control
var note: Label
var use_button: Button
var focus_button: CheckButton
var _server := TCPServer.new()
var _peer: StreamPeerTCP
var _token := ""
var _input := PackedByteArray()
var _authenticated := false
var _started := 0
var _last_bounds := ""
var _focus_requested := false
var _focus_source := ""
var _navigation_error := false
var _pending_url := ""
var native_visible := false

func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var controls := HFlowContainer.new(); add_child(controls)
	for entry in [["Back", "back"], ["Forward", "forward"], ["Reload", "reload"], ["Stop", "stop"]]:
		var button := Button.new(); button.text = entry[0]; controls.add_child(button)
		button.pressed.connect(send.bind(entry[1]))
	use_button = Button.new(); use_button.text = "Use this page"; controls.add_child(use_button)
	use_button.pressed.connect(func(): if browser_ready and not loading: send("use"))
	var close_button := Button.new(); close_button.text = "Close website"; controls.add_child(close_button)
	close_button.pressed.connect(close)
	focus_button = CheckButton.new(); focus_button.text = "Focus preview"; controls.add_child(focus_button)
	focus_button.tooltip_text = "Open Sketchfab's official public embedded viewer, or enlarge a recognized Sketchfab iframe. Other websites keep their normal layout and access checks."
	focus_button.toggled.connect(_set_focus)
	address = LineEdit.new(); address.editable = false; address.placeholder_text = "Current website address"; add_child(address)
	_style_address()
	surface = Control.new(); surface.custom_minimum_size = Vector2(260, 240); surface.size_flags_vertical = Control.SIZE_EXPAND_FILL; add_child(surface)
	note = Label.new(); note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; note.add_theme_font_size_override("font_size", 12); add_child(note)
	visible = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED and is_instance_valid(address): _style_address()

func _style_address() -> void:
	address.add_theme_color_override("font_uneditable_color", get_theme_color("font_color", "LineEdit"))
	address.add_theme_stylebox_override("read_only", get_theme_stylebox("normal", "LineEdit"))

func open_url(url: String) -> bool:
	if not _supported_page(url):
		message = "Choose a supported source website."; return false
	if running:
		visible = true; _queue_navigation(url); return true
	if DisplayServer.get_name() != "Windows" and not launcher.is_valid():
		message = "Embedded websites require Windows and WebView2. Open the source in your default browser."; return false
	var host := OS.get_environment("HYBRID_WEBVIEW_HOST")
	if host.is_empty(): host = ProjectSettings.globalize_path("res://output/webview2-sdk/has_webview_host.exe")
	var loader := host.get_base_dir().path_join("WebView2Loader.dll")
	if not launcher.is_valid() and (not FileAccess.file_exists(host) or not FileAccess.file_exists(loader)):
		message = "Embedded website support has not been prepared. Run tools/build_discovery_webview.py, or open the source in your default browser."; return false
	if _server.listen(0, "127.0.0.1") != OK:
		message = "Could not create the local browser connection."; return false
	_token = Crypto.new().generate_random_bytes(32).hex_encode()
	var profile := profile_override if not profile_override.is_empty() else ProjectSettings.globalize_path("user://discovery-web-profile")
	var window_id := native_window_id()
	var handle := DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE, window_id)
	# Wait for the handshake before navigating so rapid site changes during startup
	# visit only the most recent requested destination.
	# Godot/Windows can omit an empty process argument; use a nonempty marker so
	# optional fixture/runtime arguments cannot shift into the initial URL slot.
	var arguments := PackedStringArray([str(handle), str(OS.get_process_id()), str(_server.get_local_port()), _token, loader, profile, "about:blank"])
	if not test_origin.is_empty(): arguments.append(test_origin)
	process_id = launcher.call(host, arguments) if launcher.is_valid() else OS.create_process(host, arguments, false)
	if process_id < 0:
		_server.stop(); message = "The embedded browser could not start. Open the source in your default browser."; return false
	running = true; visible = true; browser_ready = false; loading = true
	_authenticated = false; _started = Time.get_ticks_msec(); _input.clear(); _last_bounds = ""
	current_url = ""; current_title = ""; address.text = url
	_pending_url = url
	message = "Starting the website browser. Site login and access checks remain with the source."
	return true

func _queue_navigation(url: String) -> void:
	_focus_source = ""; _focus_requested = false; focus_button.set_pressed_no_signal(false)
	_pending_url = url; loading = true; address.text = url
	if browser_ready:
		send("navigate\t" + _pending_url); _pending_url = ""

func send(command: String) -> void:
	if not _authenticated or not is_instance_valid(_peer): return
	if command.contains("\n") or command.contains("\r"): return
	_peer.put_data((command + "\n").to_utf8_buffer())

func native_window_id() -> int:
	var window := get_window()
	while window.is_embedded() and window.get_parent() != null:
		window = window.get_parent().get_window()
	return window.get_window_id()

func _set_focus(value: bool) -> void:
	_focus_requested = value
	var viewer := Catalog.embedded_viewer(current_url)
	if value and not viewer.is_empty():
		_focus_source = current_url; send("navigate\t" + viewer)
		message = "Opening this model's official public embedded viewer. Normal source-site access checks apply."
	elif not value and not _focus_source.is_empty():
		var source := _focus_source; _focus_source = ""; send("navigate\t" + source)
	else: send("focus\t" + str(int(value)))

func _process(_delta: float) -> void:
	if running:
		if not is_instance_valid(_peer) and _server.is_connection_available(): _peer = _server.take_connection()
		if is_instance_valid(_peer):
			_peer.poll()
			if _peer.get_status() == StreamPeerTCP.STATUS_CONNECTED:
				var count := _peer.get_available_bytes()
				if count > 0:
					var packet := _peer.get_data(mini(count, 65536))
					if packet[0] == OK: _input.append_array(packet[1])
				if _input.size() > 65536: close(); message = "Browser connection exceeded its message limit."
				else:
					while _input.has(10):
						var end := _input.find(10); var line := _input.slice(0, end).get_string_from_utf8(); _input = _input.slice(end + 1)
						_receive(line)
			elif _authenticated:
				close(); message = "Website browser closed. You can reopen it or use your default browser."
		if running and not browser_ready and Time.get_ticks_msec() - _started > 20000:
			close(); message = "Website browser did not start in time. Check WebView2 or use your default browser."
		if browser_ready: _update_bounds()
	if is_instance_valid(note): note.text = message
	if is_instance_valid(use_button): use_button.disabled = not browser_ready or loading or not _supported_page(current_url)

func _supported_page(url: String) -> bool:
	if Catalog.safe_page(url): return true
	# An original localhost fixture is enabled only by a test script, never by a
	# saved preference or website message. It is not a production provider.
	return RegEx.create_from_string("^http://127\\.0\\.0\\.1:[0-9]{1,5}$").search(test_origin) != null and url.begins_with(test_origin + "/") and not url.contains("\n") and not url.contains("\r")

func _receive(line: String) -> void:
	var parts := line.split("\t")
	if not _authenticated:
		if line == "hello\t" + _token: _authenticated = true; _server.stop()
		else:
			_peer.disconnect_from_host(); _peer = null; _input.clear()
		return
	match parts[0]:
		"ready":
			browser_ready = true; message = "Browse normally, then choose Use this page. This keeps a link, not a verified model download."
			if not _pending_url.is_empty(): send("navigate\t" + _pending_url); _pending_url = ""
		"visibility": native_visible = parts.size() > 1 and parts[1] == "1"
		"loading":
			loading = parts.size() > 1 and parts[1] == "1"
			if loading: _navigation_error = false; message = "Loading website… Normal source-site access checks apply."
			elif not _navigation_error: message = "Browse normally, then choose Use this page. This keeps a link with Unknown access."
			if not loading and _focus_requested and _focus_source.is_empty(): send("focus\t1")
		"page":
			if parts.size() >= 3:
				current_url = parts[1]; current_title = parts[2]; address.text = current_url
		"used":
			if parts.size() >= 3 and not loading and _supported_page(parts[1]) and parts[1] == current_url:
				page_used.emit(parts[1], parts[2].left(512))
		"error":
			if parts.size() > 1: _navigation_error = true; message = parts[1]
		"focus":
			if parts.size() > 1: message = parts[1]

func _update_bounds() -> void:
	# CanvasItem.get_screen_transform omits root stretch for embedded windows.
	# Match the viewport-to-native transform used by Studio's other native UI.
	var transform := surface.get_viewport().get_screen_transform() * surface.get_global_transform_with_canvas()
	var extent := surface.size * transform.get_scale()
	var show_native := is_visible_in_tree() and get_window().visible and not has_open_popup()
	# Native child windows sit above Godot-drawn popups. Hide while a dialog is up.
	for node in get_tree().get_nodes_in_group("discovery_native_overlay"):
		if is_instance_valid(node) and node.visible: show_native = false
	var bounds := "bounds\t%d\t%d\t%d\t%d\t%d" % [transform.origin.x, transform.origin.y, extent.x, extent.y, int(show_native)]
	if bounds != _last_bounds:
		_last_bounds = bounds; send(bounds)

func has_open_popup() -> bool:
	# Context menus are PopupMenu windows, including those created by LineEdit.
	# They are not members of our explicit dialog group. Check both the discovery
	# viewport and the containing native window for Godot-embedded popups.
	var windows: Array = [get_tree().root, get_window()]
	for window in windows:
		for popup in window.get_embedded_subwindows():
			if popup != get_window() and popup.visible and (popup is Popup or popup is AcceptDialog): return true
	return false

func close() -> void:
	var was_running := running
	send("close")
	if is_instance_valid(_peer): _peer.disconnect_from_host()
	_peer = null; _server.stop(); browser_ready = false; loading = false; running = false; visible = false
	_authenticated = false; _input.clear(); _token = ""; process_id = -1
	_focus_requested = false
	_focus_source = ""
	_pending_url = ""; native_visible = false
	if is_instance_valid(focus_button): focus_button.set_pressed_no_signal(false)
	if was_running: closed.emit()

func _exit_tree() -> void:
	close()
