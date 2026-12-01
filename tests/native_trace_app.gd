extends "res://tests/scene_indirect_smoke.gd"
const Offline=preload("res://src/offline_lighting_document.gd")
const Drawing=preload("res://src/drawing.gd")
var cancel_done:=false
var cancel_image: Image
func cancelled_capture(app: Node) -> void:
	cancel_image=await app.renderer.capture(app.keys,[],0,true);cancel_done=true

func run() -> void:
	var args:=OS.get_cmdline_user_args();folder=args[0];graphics=true
	root.size=Vector2i(1400,900);root.gui_embed_subwindows=true
	if "--read" in args:await read_native();return
	fixtures()
	for theme in ["neon","light"]:
		var app=await make_app(theme)
		check(app.load_scene(folder.path_join("room.glb")).is_empty(),"Native real environment import "+theme)
		var room_id: String=app.last_import_id
		check(app.pose_editor.add_model(folder.path_join("actor.glb")).is_empty(),"Native real skinned model import")
		var actor_id: String=app.last_import_id
		for id in [room_id,actor_id]:
			var instance=app.renderer.world_runtime.instance(id);instance.data.position=[0,0,0];instance.data.rotation_xyzw=[0,0,0,1];instance.data.scale=1.
		var actor=app.renderer.world_runtime.instance(actor_id)
		actor.data.pose_keys=[{"frame":0,"pose":{},"interpolation":"hold","transform":{"position":[0,.8,0],"rotation_xyzw":[0,0,0,1],"scale":1.}},{"frame":1,"pose":{},"interpolation":"hold","transform":{"position":[.4,.8,0],"rotation_xyzw":[0,.1986693,0,.9800666],"scale":1.}}]
		app.video.width=960;app.video.height=540;app.video.duration_frames=2;app.sync_canvas_size();app.sync_output_size()
		app.renderer.camera.position=Vector3(2,1.5,3.5);app.renderer.camera.look_at(Vector3(0,.8,0))
		app.keys=[Timeline.key(0,app.renderer.camera.position,app.renderer.camera.quaternion,55.)];app.set_frame(0);app.change_lighting(1)
		var editor: Node=app.scene_lighting_editor;editor.open();editor.add_light("point")
		var lightdoc:=Document.document(app.video).duplicate(true);lightdoc.lights[0].position=[.2,2.,1.];lightdoc.lights[0].energy=.25;editor.commit(lightdoc,"Native fixture point light")
		editor.refresh();var offline=editor.offline_editor
		offline.enabled.set_pressed_no_signal(true);offline.backend.select(1);offline.samples.get_line_edit().text="2";offline.bounces.get_line_edit().text="2";offline.exposure.get_line_edit().text="0";offline.apply()
		check(Offline.settings(app.video).get("backend")=="godot","Native controls select backend")
		var world: Dictionary=app.renderer.world_state().duplicate(true)
		var cel:=Drawing.blank(960,540);cel.fill_rect(Rect2i(10,10,24,24),Color.MAGENTA);Drawing.insert(app.layers[0],0,2,cel)
		var expected: Array[Image]=[]
		for frame in [0,1]:
			var image: Image=await app.renderer.capture(app.keys,app.layers,frame,true)
			check(image!=null,"Actual native capture frame %d: %s"%[frame,app.renderer.last_capture_error])
			if image==null:app.free();finish("writer");return
			image.save_png(folder.path_join(theme+"-frame-%d.png"%frame));expected.append(image)
			check(image.get_pixel(20,20)==Color.MAGENTA,"Independent cel composites above native trace")
		check(difference(expected[0],expected[1])>1.,"Animated model changes native frame")
		check(app.renderer.world_state()==world,"Native capture preserves saved world/model state")
		app.set_frame(0)
		var old_camera: Transform3D=app.renderer.camera.transform
		var move_camera:=func(message: String) -> void:
			if message.begins_with("Building"):app.renderer.camera.position+=Vector3(20,0,0)
		app.renderer.offline_lighting.native.progress.connect(move_camera)
		var frozen_image: Image=await app.renderer.capture(app.keys,app.layers,0,true)
		app.renderer.offline_lighting.native.progress.disconnect(move_camera);app.renderer.camera.transform=old_camera
		check(frozen_image!=null and frozen_image.get_data()==expected[0].get_data(),"Camera movement during preparation cannot alter the frozen authored shot")
		app.set_frame(0);var view: Dictionary=app.renderer.view_state();await offline.render_frame()
		check(offline.preview!=null and offline.preview.visible and not app.exporting and app.renderer.view_state()==view,"Native final preview restores editor camera/state")
		if offline.preview:offline.preview.hide()
		app.set_frame(0);app.has_project.save_file(folder.path_join(theme+".has"),"packed");await wait_job(app.has_project)
		check(FileAccess.file_exists(folder.path_join(theme+".has")),"Portable native project saved")
		var why: String=await app.export_movie(folder);check(why.is_empty(),"Actual native movie export: "+why)
		if why.is_empty():
			for frame in [0,1]:
				var exported:=Image.load_from_file(app.last_export_folder.path_join("frame_%06d.png"%(frame+1)))
				check(expected[frame].get_data()==exported.get_data(),"Native preview pixels equal movie source frame "+str(frame))
			measurements[theme+"_movie"]=app.last_export_folder.path_join("movie.mp4")
		var config:=Document.document(app.video).duplicate(true);config.offline.samples=4096;editor.commit(config,"Cancel fixture")
		cancel_done=false;cancelled_capture(app)
		while not cancel_done and app.renderer.offline_lighting.native.rd==null:await process_frame
		app.cancel_button.pressed.emit()
		while not cancel_done:await process_frame
		check(cancel_image==null and not app.renderer.offline_lighting.native.busy and app.renderer.offline_lighting.native.owned.is_empty() and app.renderer.last_capture_error.contains("cancelled"),"Cancel releases native GPU resources")
		app.free();await process_frame
	finish("writer")

func read_native() -> void:
	for theme in ["neon","light"]:
		var app=await make_app(theme);app.has_project.open_file(folder.path_join(theme+".has"));await wait_job(app.has_project)
		check(Offline.settings(app.video).get("backend")=="godot" and Offline.settings(app.video).samples==2,"Cold native settings reopen "+theme)
		for frame in [0,1]:
			var image: Image=await app.renderer.capture(app.keys,app.layers,frame,true)
			var expected:=Image.load_from_file(folder.path_join(theme+"-frame-%d.png"%frame))
			check(image!=null and image.get_data()==expected.get_data(),"Cold native frame matches original preview "+str(frame))
		app.free();await process_frame
	finish("reader")
