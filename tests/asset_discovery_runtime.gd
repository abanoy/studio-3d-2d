extends SceneTree
const Paths = preload("res://src/discovery/web_runtime_paths.gd")
const Web = preload("res://src/discovery/embedded_web.gd")
var checks := 0
var failures: Array = []
var starts := 0
var arguments := PackedStringArray()
var launched_host := ""

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures.append(label); printerr("FAIL: " + label)

func write(path: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE); file.store_string("Original non-executable runtime path fixture"); file.close()

func launch(host: String, args: PackedStringArray) -> int:
	starts += 1; launched_host = host; arguments = args; return 999999

func run() -> void:
	var folder := ProjectSettings.globalize_path("res://output/runtime-paths-%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(folder)
	check(not Paths.resolve_host("", folder).error.is_empty(), "missing prepared runtime gives a useful error")
	var nav := folder.path_join("output/webview2-navigation/has_webview_host.exe")
	var sdk := folder.path_join("output/webview2-sdk/has_webview_host.exe")
	write(nav)
	check(not Paths.resolve_host("", folder).error.is_empty(), "host without adjacent loader is unavailable")
	write(nav.get_base_dir().path_join("WebView2Loader.dll"))
	check(Paths.resolve_host("", folder).host == nav, "migrated qualified navigation host is discovered")
	write(sdk)
	check(Paths.resolve_host("", folder).host == nav, "incomplete default SDK does not hide complete prepared host")
	write(sdk.get_base_dir().path_join("WebView2Loader.dll"))
	check(Paths.resolve_host("", folder).host == sdk, "complete normal build retains priority")
	check(Paths.resolve_host(nav, folder).host == nav, "explicit prepared host overrides default")
	check(not Paths.resolve_host(folder.path_join("missing.exe"), folder).error.is_empty(), "explicit missing runtime never silently falls back")
	for bad in ["relative.exe", "user://host.exe", "res://host.exe", "https://example.invalid/tool.exe", folder + "\nwrong.exe"]:
		check(not Paths.resolve_host(bad, folder, false).error.is_empty(), "malformed configured executable refused " + bad)
	var normal := Paths.prepare_profile("", "", folder)
	check(normal.error.is_empty() and normal.path == folder.path_join("output/discovery-web-profile"), "default profile stays with project outputs")
	check(DirAccess.dir_exists_absolute(normal.path) and DirAccess.get_files_at(normal.path).is_empty(), "writable profile created without residual probes")
	var marker: String = normal.path.path_join("original-session-fixture.txt"); write(marker)
	check(Paths.prepare_profile("", "", folder).path == normal.path and FileAccess.file_exists(marker), "reopening preserves existing profile contents")
	var custom := folder.path_join("profile 初音 with spaces")
	check(Paths.prepare_profile("", custom, folder).path == custom, "explicit environment profile supports multilingual path and spaces")
	var override := folder.path_join("override-profile")
	check(Paths.prepare_profile(override, custom, folder).path == override, "per-view profile override retains priority")
	check(not Paths.prepare_profile(marker, "", folder).error.is_empty(), "profile path cannot be an existing file")
	check(not Paths.prepare_profile(marker.path_join("child"), "", folder).error.is_empty(), "unavailable parent gives useful error")
	for bad in ["relative", "user://profile", "res://profile", "https://example.invalid/profile", folder + "\rwrong"]:
		check(not Paths.prepare_profile("", bad, folder).error.is_empty(), "malformed profile refused " + bad)
	var saved_host := OS.get_environment("HYBRID_WEBVIEW_HOST")
	var saved_profile := OS.get_environment("HYBRID_WEBVIEW_PROFILE")
	OS.set_environment("HYBRID_WEBVIEW_HOST", "")
	OS.set_environment("HYBRID_WEBVIEW_PROFILE", custom)
	var view := Web.new(); root.add_child(view); view.launcher = launch
	check(starts == 0 and not view._server.is_listening(), "cold view does not prepare or start a browser")
	check(view.open_url("https://www.aplaybox.com/"), "explicit supported page starts browser")
	check(starts == 1 and arguments[5] == custom, "production child arguments use D-local environment profile")
	view.close()
	check(not view._server.is_listening() and not view.running, "view closure releases listener")
	view.profile_override = override
	check(view.open_url("https://sfmlab.com/") and arguments[5] == override, "production override survives close/reopen")
	view.close(); view.profile_override = ""
	OS.set_environment("HYBRID_WEBVIEW_PROFILE", "relative")
	var before := starts
	check(not view.open_url("https://sfmlab.com/") and view.message.contains("absolute"), "invalid profile fails visibly before child start")
	check(starts == before and not view._server.is_listening(), "profile failure leaves no process/listener")
	OS.set_environment("HYBRID_WEBVIEW_PROFILE", custom)
	OS.set_environment("HYBRID_WEBVIEW_HOST", "relative.exe")
	check(not view.open_url("https://sfmlab.com/") and starts == before and not view._server.is_listening(), "invalid runtime fails without child/listener")
	OS.set_environment("HYBRID_WEBVIEW_HOST", saved_host); OS.set_environment("HYBRID_WEBVIEW_PROFILE", saved_profile)
	view.queue_free()
	for i in 3: await process_frame
	var report := {"checks":checks,"failures":failures,"display_driver":DisplayServer.get_name(),"scope":"Production runtime/profile resolution and real filesystem failure/reopen controls with intercepted process launch; no native rendering, network or executable fixture execution."}
	var file := FileAccess.open("res://output/asset-discovery-runtime.json", FileAccess.WRITE); file.store_string(JSON.stringify(report,"  ")); file.close()
	print(JSON.stringify(report)); quit(0 if failures.is_empty() else 1)
