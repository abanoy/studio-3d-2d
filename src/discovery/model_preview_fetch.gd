extends Node
## Explicit public-GLB preview fetch. No cookies, credentials, redirects or disk writes.
signal changed
signal completed(identity: String, bytes: PackedByteArray)
const Catalog = preload("res://src/discovery/catalog.gd")
const LocalPreview = preload("res://src/discovery/local_preview.gd")
const BASE := "https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Assets/main/Models/"
var loading := false
var message := ""
var transport: Callable
var _generation := 0
var _http: HTTPRequest
var _last_request := -100000
var _paused := false

static func safe_url(url: String) -> bool:
	if not url.begins_with(BASE) or url.contains("?") or url.contains("#") or url.contains("%") or url.contains("\\") or url.contains("\n") or url.contains("\r"): return false
	var parts := url.trim_prefix(BASE).split("/")
	return parts.size() == 3 and RegEx.create_from_string("^[A-Za-z0-9_-]+$").search(parts[0]) != null and parts[1] == "glTF-Binary" and parts[2] == parts[0] + ".glb"

func cancel() -> void:
	_generation += 1
	if is_instance_valid(_http): _http.cancel_request()
	if loading: loading = false; message = "Model preview cancelled. Source image remains available."; changed.emit()

func load_model(row: Dictionary) -> void:
	cancel()
	var url := str(row.get("model_url", ""))
	if url.is_empty():
		message = "Sketchfab model retrieval requires OAuth sign-in. Using source-image fallback." if row.get("provider") == "sketchfab" else "No public self-contained GLB supplied by this source. Using source-image fallback."
		changed.emit(); return
	var expected := BASE + str(row.get("id", "")) + "/glTF-Binary/" + str(row.get("id", "")) + ".glb"
	if row.get("provider") != "khronos" or not safe_url(url) or url != expected: message = "Unsupported model endpoint. Showing its source image instead."; changed.emit(); return
	if _paused: message = "Model previews paused after a rate limit. Source image remains available."; changed.emit(); return
	var token := _generation; var identity := Catalog.identity(row)
	loading = true; message = "Loading public model for geometry preview… (up to 8 MiB)"; changed.emit()
	while Time.get_ticks_msec() - _last_request < 600:
		await get_tree().process_frame
		if token != _generation: return
	_last_request = Time.get_ticks_msec()
	var response: Dictionary
	if transport.is_valid(): response = await transport.call(url)
	else:
		var request := HTTPRequest.new(); request.timeout = 12; request.max_redirects = 0; request.body_size_limit = LocalPreview.MAX_BYTES; request.use_threads = true
		add_child(request); _http = request; response = {"done":false}
		request.request_completed.connect(func(result, status, _headers, body): response.done = true; response.result = result; response.status = status; response.body = body)
		var error := request.request(url, ["User-Agent: " + preload("res://src/discovery/providers.gd").USER_AGENT, "Accept: model/gltf-binary"])
		if error != OK: response.done = true; response.status = 0
		while not response.done and token == _generation: await get_tree().process_frame
		if is_instance_valid(request): request.cancel_request(); request.queue_free()
		if _http == request: _http = null
	if token != _generation: return
	loading = false
	if response.get("status") == 429: _paused = true
	if response.get("status") != 200 or response.get("result", HTTPRequest.RESULT_SUCCESS) != HTTPRequest.RESULT_SUCCESS or not response.get("body") is PackedByteArray:
		message = "Model retrieval unavailable or over its limit. Showing the source image; no automatic retry."; changed.emit(); return
	if response.body.size() > LocalPreview.MAX_BYTES:
		message = "Model exceeds 8 MiB. Showing the source image instead."; changed.emit(); return
	completed.emit(identity, response.body)
	changed.emit()

func _exit_tree() -> void: cancel()
