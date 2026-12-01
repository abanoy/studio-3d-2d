extends RefCounted
const Document=preload("res://src/offline_lighting_document.gd")
const Snapshot=preload("res://src/offline_scene_snapshot.gd")
const Native=preload("res://src/native_trace_runtime.gd")
var native:=Native.new()
var pid:=-1
var cancelled:=false
var error:=""
var folder:=""

func cancel() -> void:
	cancelled=true
	native.cancel()
	if pid>0 and OS.is_process_running(pid):OS.kill(pid)

func render(renderer: Node) -> Image:
	if pid>0 or native.busy:error="An offline frame is already rendering. Cancel it before starting another.";return null
	error="";cancelled=false
	var config:=Document.settings(renderer.video_settings)
	error=Document.error(config)
	if not error.is_empty():return null
	if config.get("backend","cycles")=="godot":
		var image: Image=await native.render(renderer,config)
		error=native.error
		return image
	var blender:=OS.get_environment("HYBRID_BLENDER")
	if blender.is_empty():blender="C:/Program Files/Blender Foundation/Blender 5.1/blender.exe"
	if not FileAccess.file_exists(blender):error="CPU path tracing needs an existing Blender installation. Set HYBRID_BLENDER to blender.exe; Studio does not install tools.";return null
	folder=OS.get_user_data_dir().path_join("offline-render/frame_%d_%d"%[Time.get_unix_time_from_system(),Time.get_ticks_usec()])
	if DirAccess.make_dir_recursive_absolute(folder)!=OK:error="Cannot create the offline frame folder.";return null
	error=Snapshot.new().write(renderer,folder,config)
	if not error.is_empty():return null
	var args:=PackedStringArray(["--background","--factory-startup","--disable-autoexec","--python-exit-code","1","--python",ProjectSettings.globalize_path("res://tools/offline_cycles.py"),"--",folder])
	var process:=OS.execute_with_pipe(blender,args,false)
	if process.is_empty():error="Could not start Blender CPU rendering. Check HYBRID_BLENDER. Snapshot preserved in "+folder;return null
	pid=process.pid
	var log:=""
	var tree:=renderer.get_tree()
	while not cancelled and OS.is_process_running(pid):
		log+=process.stdio.get_buffer(65536).get_string_from_utf8()+process.stderr.get_buffer(65536).get_string_from_utf8()
		await tree.process_frame
	log+=process.stdio.get_buffer(65536).get_string_from_utf8()+process.stderr.get_buffer(65536).get_string_from_utf8()
	var code: int=-1 if cancelled else OS.get_process_exit_code(pid);pid=-1
	var file:=FileAccess.open(folder.path_join("render.log"),FileAccess.WRITE)
	if file:file.store_string(log);file.close()
	if cancelled:error="Offline render cancelled. Snapshot and log preserved in "+folder;return null
	if code!=0 or not FileAccess.file_exists(folder.path_join("result.json")):error="CPU path tracing failed (exit %d). See %s"%[code,folder.path_join("render.log")];return null
	var image:=Image.load_from_file(folder.path_join("traced.png"))
	if image==null or image.is_empty():error="CPU renderer produced no image. See "+folder;return null
	return image
