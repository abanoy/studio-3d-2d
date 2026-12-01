extends SceneTree
const Renderer=preload("res://src/renderer.gd")
const Scene=preload("res://src/native_trace_scene.gd")
func _initialize() -> void:call_deferred("run")
func run() -> void:
	var args:=OS.get_cmdline_user_args();var file:=args[0];var folder:=args[1]
	DirAccess.make_dir_recursive_absolute(folder)
	var document:=GLTFDocument.new();var state:=GLTFState.new()
	if document.append_from_file(file,state)!=OK:push_error("Cannot read imported test scene");quit(1);return
	var imported:=document.generate_scene(state)
	var renderer:=Renderer.new();root.add_child(renderer);renderer.setup(320,180);renderer.world.add_child(imported)
	renderer.video_settings={"lighting_mode":"lit"};renderer.apply_lighting()
	var camera_nodes:=imported.find_children("*","Camera3D",true,false)
	if not camera_nodes.is_empty():
		var camera: Camera3D=camera_nodes[0];renderer.camera.global_transform=camera.global_transform;renderer.camera.fov=camera.fov;renderer.camera.keep_aspect=camera.keep_aspect
	var recipe=JSON.parse_string(FileAccess.get_file_as_string(file.get_base_dir().path_join("frame.json")))
	if recipe is Dictionary:
		var environment: Environment=renderer.world_environment.environment
		environment.ambient_light_color=Color(recipe.ambient[0],recipe.ambient[1],recipe.ambient[2]);environment.ambient_light_energy=recipe.ambient_energy
		for row in recipe.lights:
			var light: Light3D=DirectionalLight3D.new() if row.type=="sun" else SpotLight3D.new() if row.type=="spot" else OmniLight3D.new()
			renderer.world.add_child(light)
			var matrix: Array=row.matrix
			light.transform=Transform3D(Basis(Vector3(matrix[0][0],matrix[1][0],matrix[2][0]),Vector3(matrix[0][1],matrix[1][1],matrix[2][1]),Vector3(matrix[0][2],matrix[1][2],matrix[2][2])),Vector3(matrix[0][3],matrix[1][3],matrix[2][3]))
			light.light_color=Color(row.color[0],row.color[1],row.color[2]);light.light_energy=row.energy;light.shadow_enabled=true
			if light is OmniLight3D:light.omni_range=row.range
			if light is SpotLight3D:light.spot_range=row.range;light.spot_angle=row.angle
	await process_frame
	var scene:=Scene.new();var started:=Time.get_ticks_msec();var message:=scene.prepare(renderer)
	var prepare_ms:=Time.get_ticks_msec()-started;var ui_frames:=0
	if message.is_empty():
		var worker:=Thread.new()
		if worker.start(scene.finish_bvh)!=OK:message="Cannot start BVH worker"
		else:
			while worker.is_alive():await process_frame;ui_frames+=1
			message=worker.wait_to_finish()
	var result:={"error":message,"triangles":scene.triangle_count,"materials":scene.materials.size()/32,"texture_layers":scene.textures.size(),"bvh_nodes":scene.nodes.size()/8,"build_ms":Time.get_ticks_msec()-started,"prepare_ms":prepare_ms,"ui_frames_during_bvh":ui_frames,"source_sha256":FileAccess.get_sha256(file)}
	print(JSON.stringify(result))
	if "--graphics" in args and message.is_empty():
		var native:=preload("res://src/native_trace_runtime.gd").new()
		var image:=await native.render(renderer,{"samples":32,"bounces":4,"exposure":1.})
		result.render_error=native.error;result.rendered=image!=null
		if image:image.save_png(folder.path_join("native-import.png"))
		else:message=native.error
	var output:=FileAccess.open(folder.path_join("import-result.json"),FileAccess.WRITE);output.store_string(JSON.stringify(result));output.close()
	renderer.free();quit(0 if message.is_empty() and scene.triangle_count>1000 and scene.textures.size()>1 else 1)
