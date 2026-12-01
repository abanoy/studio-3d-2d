extends RefCounted
## Optional prepared runtime discovery. Never builds, downloads or installs tools.

static func resolve_host(configured: String, root: String, require_files := true) -> Dictionary:
	var candidates: Array = []
	if not configured.is_empty():
		if not _absolute_file_path(configured):
			return {"error":"The configured website host must be an absolute local file path."}
		candidates.append(configured)
	else:
		for folder in ["webview2-sdk", "webview2-navigation"]:
			candidates.append(root.path_join("output").path_join(folder).path_join("has_webview_host.exe"))
	for host in candidates:
		var loader: String = host.get_base_dir().path_join("WebView2Loader.dll")
		if not require_files or (FileAccess.file_exists(host) and FileAccess.file_exists(loader)):
			return {"host":host, "loader":loader, "error":""}
	return {"error":"Embedded website support has not been prepared. Run tools/build_discovery_webview.py, or open the source in your default browser."}

static func prepare_profile(override: String, configured: String, root: String) -> Dictionary:
	var path := override if not override.is_empty() else configured
	if path.is_empty(): path = root.path_join("output/discovery-web-profile")
	if not _absolute_file_path(path):
		return {"error":"The website profile must be an absolute local directory path."}
	var parent := path
	while not DirAccess.dir_exists_absolute(parent):
		if FileAccess.file_exists(parent):
			return {"error":"The website profile directory is unavailable. Choose a writable project directory."}
		var next := parent.get_base_dir()
		if next.is_empty() or next == parent: break
		parent = next
	if FileAccess.file_exists(path) or DirAccess.make_dir_recursive_absolute(path) != OK:
		return {"error":"The website profile directory is unavailable. Choose a writable project directory."}
	# Fail before creating a listener or child when this directory is read-only.
	var probe := path.path_join(".has-write-check-" + Crypto.new().generate_random_bytes(12).hex_encode())
	var file := FileAccess.open(probe, FileAccess.WRITE)
	if file == null:
		return {"error":"The website profile directory is not writable. Choose another project directory."}
	file.close()
	if DirAccess.remove_absolute(probe) != OK:
		return {"error":"Could not finish checking the website profile directory. Choose another project directory."}
	return {"path":path, "error":""}

static func _absolute_file_path(path: String) -> bool:
	return path.length() <= 4096 and path.is_absolute_path() and not path.begins_with("res://") and not path.begins_with("user://") and not path.contains("://") and not path.to_utf8_buffer().has(0) and not path.contains("\r") and not path.contains("\n")
