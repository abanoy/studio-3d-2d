extends "res://tests/scene_indirect_smoke.gd"
const Offline=preload("res://src/offline_lighting_document.gd")
const Drawing=preload("res://src/drawing.gd")
var cancel_done:=false
var cancel_image: Image
func cancelled_capture(app: Node) -> void:
	cancel_image=await app.renderer.capture(app.keys,[],0,true);cancel_done=true

func run() -> void:
	var args:=OS.get_cmdline_user_args();folder=args[0];graphics=false
	root.size=Vector2i(1400,900);root.gui_embed_subwindows=true
	if "--read" in args:await read_offline();return
	fixtures()
	for theme in ["neon","light"]:
		var app=await make_app(theme)
		check(app.load_scene(folder.path_join("room.glb")).is_empty(),"Real environment import "+theme)
		var room_id: String=app.last_import_id
		check(app.pose_editor.add_model(folder.path_join("actor.glb")).is_empty(),"Real skinned model import")
		var actor_id: String=app.last_import_id
		for id in [room_id,actor_id]:
			var instance=app.renderer.world_runtime.instance(id);instance.data.position=[0,0,0];instance.data.rotation_xyzw=[0,0,0,1];instance.data.scale=1.
		var actor=app.renderer.world_runtime.instance(actor_id)
		actor.data.pose_keys=[{"frame":0,"pose":{},"interpolation":"hold","transform":{"position":[0,.8,0],"rotation_xyzw":[0,0,0,1],"scale":1.}},{"frame":1,"pose":{},"interpolation":"hold","transform":{"position":[.4,.8,0],"rotation_xyzw":[0,.1986693,0,.9800666],"scale":1.}}]
		app.video.width=960;app.video.height=540;app.video.duration_frames=2;app.sync_canvas_size();app.sync_output_size()
		app.renderer.camera.position=Vector3(2,1.5,3.5);app.renderer.camera.look_at(Vector3(0,.8,0))
		app.keys=[Timeline.key(0,app.renderer.camera.position,app.renderer.camera.quaternion,55.)];app.set_frame(0);app.change_lighting(1)
		var editor: Node=app.scene_lighting_editor;editor.open();editor.add_light("point")
		var lightdoc:=Document.document(app.video).duplicate(true);lightdoc.lights[0].position=[.2,2.,1.];lightdoc.lights[0].energy=.25;editor.commit(lightdoc,"Fixture point light")
		editor.refresh();var offline=editor.offline_editor
		offline.enabled.set_pressed_no_signal(true);offline.samples.get_line_edit().text="8";offline.bounces.get_line_edit().text="4";offline.exposure.get_line_edit().text="0"
		offline.apply();await settled()
		check(Offline.settings(app.video).enabled and Offline.settings(app.video).bounces==4,"Actual offline controls apply saved settings")
		app.undo();check(not Offline.settings(app.video).enabled,"Undo restores interactive rendering")
		app.redo();check(Offline.settings(app.video).enabled,"Redo restores CPU rendering")
		editor.refresh();offline.bounces.get_line_edit().text="1.5";offline.apply()
		check(Offline.settings(app.video).bounces==4,"Fractional bounce entry refuses Apply without truncation")
		editor.refresh()
		var world: Dictionary=app.renderer.world_state().duplicate(true)
		var image:=Drawing.blank(960,540);image.fill_rect(Rect2i(10,10,24,24),Color.MAGENTA);Drawing.insert(app.layers[0],0,2,image)
		var expected:=[]
		for frame in [0,1]:
			var rendered: Image=await app.renderer.capture(app.keys,app.layers,frame,true)
			check(rendered!=null,"Actual CPU final capture frame %d: %s"%[frame,app.renderer.last_capture_error])
			if rendered==null:app.free();finish("writer");return
			rendered.save_png(folder.path_join(theme+"-frame-%d.png"%frame));expected.append(rendered)
			check(rendered.get_pixel(20,20)==Color.MAGENTA,"Independent cel composites above path-traced frame")
		check(difference(expected[0],expected[1])>1.,"Animated model produces different path-traced frames")
		check(app.renderer.world_state()==world,"CPU captures preserve authored model/world state")
		app.set_frame(0);var view: Dictionary=app.renderer.view_state()
		await offline.render_frame()
		check(offline.preview!=null and offline.preview.visible and not app.exporting and app.renderer.view_state()==view,"Render current frame opens final preview and restores editor state")
		offline.preview.hide()
		app.set_frame(0);app.has_project.save_file(folder.path_join(theme+".has"),"packed");await wait_job(app.has_project)
		check(FileAccess.file_exists(folder.path_join(theme+".has")),"Portable project saved with CPU recipe and assets")
		var why: String=await app.export_movie(folder)
		check(why.is_empty(),"Actual CPU movie export: "+why)
		if why.is_empty():
			for frame in [0,1]:
				var exported:=Image.load_from_file(app.last_export_folder.path_join("frame_%06d.png"%(frame+1)))
				check(expected[frame].get_data()==exported.get_data(),"Final preview pixels equal CPU movie source frame "+str(frame))
			measurements[theme+"_movie"]=app.last_export_folder.path_join("movie.mp4")
		cancel_done=false;cancelled_capture(app)
		while app.renderer.offline_lighting.pid<=0 and not cancel_done:await process_frame
		var cancel_pid: int=app.renderer.offline_lighting.pid
		app.cancel_button.pressed.emit()
		while not cancel_done:await process_frame
		check(cancel_image==null and app.renderer.offline_lighting.pid==-1 and not OS.is_process_running(cancel_pid) and app.renderer.last_capture_error.contains("cancelled"),"Cancel button stops owned CPU render and reports cancellation")
		var blender_path:=OS.get_environment("HYBRID_BLENDER");OS.set_environment("HYBRID_BLENDER",folder.path_join("missing-blender.exe"))
		var missing: Image=await app.renderer.capture(app.keys,[],0,true)
		check(missing==null and app.renderer.last_capture_error.contains("HYBRID_BLENDER"),"Missing renderer gives actionable error without fallback")
		OS.set_environment("HYBRID_BLENDER",blender_path)
		app.free();await process_frame
	finish("writer")

func read_offline() -> void:
	for theme in ["neon","light"]:
		var app=await make_app(theme)
		app.has_project.open_file(folder.path_join(theme+".has"));await wait_job(app.has_project)
		check(Offline.settings(app.video).enabled and Offline.settings(app.video).samples==8 and Offline.settings(app.video).bounces==4,"Fresh process reopens CPU settings "+theme)
		for frame in [0,1]:
			var image: Image=await app.renderer.capture(app.keys,app.layers,frame,true)
			var before:=Image.load_from_file(folder.path_join(theme+"-frame-%d.png"%frame))
			check(image!=null and image.get_data()==before.get_data(),"Cold portable project regenerates exact CPU frame "+str(frame))
		app.scene_lighting_editor.open();var editor=app.scene_lighting_editor
		editor.offline_editor.bounces.get_line_edit().text="6";editor.offline_editor.apply();app.undo()
		check(Offline.settings(app.video).bounces==4,"Reopened offline controls remain editable and undoable")
		app.free();await process_frame
	finish("reader")
