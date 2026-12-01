extends SceneTree
const Renderer=preload("res://src/renderer.gd")
const NativeScene=preload("res://src/native_trace_scene.gd")
const Native=preload("res://src/native_trace_runtime.gd")
var failures:=0
var checks:=0
func check(value: bool,label: String) -> void:
	checks+=1
	if not value:failures+=1
	print(("PASS " if value else "FAIL ")+label)
func _initialize() -> void:call_deferred("run")
func box(parent: Node,size: Vector3,position: Vector3,color: Color) -> MeshInstance3D:
	var node:=MeshInstance3D.new();var mesh:=BoxMesh.new();mesh.size=size;node.mesh=mesh
	var material:=StandardMaterial3D.new();material.albedo_color=color;material.roughness=.8;node.material_override=material
	parent.add_child(node);node.position=position;return node
func run() -> void:
	var args:=OS.get_cmdline_user_args();var folder:=args[0];DirAccess.make_dir_recursive_absolute(folder)
	var renderer:=Renderer.new();root.add_child(renderer);renderer.setup(192,144)
	renderer.video_settings={"lighting_mode":"lit"};renderer.apply_lighting()
	box(renderer.world,Vector3(8,.1,8),Vector3(0,-.05,0),Color(.7,.7,.7))
	box(renderer.world,Vector3(.1,4,8),Vector3(-3,2,0),Color(.8,.025,.025))
	box(renderer.world,Vector3(6,4,.1),Vector3(0,2,-3),Color(.7,.7,.7))
	var block:=box(renderer.world,Vector3(1,1,1),Vector3(0,.5,0),Color(.55,.55,.55))
	var mesh:=block.mesh;var material:=block.material_override
	var lamp:=OmniLight3D.new();renderer.world.add_child(lamp);lamp.position=Vector3(-1.8,2.8,-.5);lamp.light_energy=.15;lamp.shadow_enabled=true
	renderer.camera.position=Vector3(5,3.6,7);renderer.camera.look_at(Vector3(0,.8,0))
	await process_frame
	var scene:=NativeScene.new();check(scene.build(renderer).is_empty(),"Build evaluated native BVH: "+scene.error)
	check(scene.triangle_count==48,"All box triangles included, guides excluded")
	check(scene.triangles.size()==48*44,"Triangle storage layout matches kernel")
	check(scene.nodes.size()>=8 and scene.nodes.size()%8==0,"BVH storage layout")
	check(scene.light_count==1,"Only visible authored light included")
	check(block.mesh==mesh and block.material_override==material,"Original resources preserved")
	var threaded:=NativeScene.new();var prepare_error:=threaded.prepare(renderer);var worker:=Thread.new()
	var start_error:=worker.start(threaded.finish_bvh)
	while worker.is_alive():await process_frame
	var finish_error: String=worker.wait_to_finish()
	check(prepare_error.is_empty() and start_error==OK and finish_error.is_empty() and threaded.triangles==scene.triangles and threaded.nodes==scene.nodes,"Worker-thread BVH equals synchronous geometry without scene-thread reads")
	var leaf_total:=0
	for i in range(0,scene.nodes.size(),8):
		if scene.nodes[i+3]<0:
			var begin: int=-int(scene.nodes[i+3])-1;var count: int=int(scene.nodes[i+7]);leaf_total+=count
			for face in range(begin,begin+count):
				for corner in range(3):
					var offset:=face*44+corner*4;var point:=Vector3(scene.triangles[offset],scene.triangles[offset+1],scene.triangles[offset+2])
					if point.x<scene.nodes[i]-.0001 or point.y<scene.nodes[i+1]-.0001 or point.z<scene.nodes[i+2]-.0001 or point.x>scene.nodes[i+4]+.0001 or point.y>scene.nodes[i+5]+.0001 or point.z>scene.nodes[i+6]+.0001:failures+=1
	check(leaf_total==48,"BVH leaves cover each triangle and bound their vertices")
	block.material_override=ShaderMaterial.new()
	check(not NativeScene.new().build(renderer).is_empty(),"Unsupported shader refuses without replacement")
	block.material_override=material
	var rig=preload("res://tests/posed_bounds_fixture.gd").scene(null,true);renderer.world.add_child(rig)
	var panel: MeshInstance3D=rig.get_node("Panel");panel.material_override=material;panel.set_blend_shape_value(0,.5)
	var skeleton: Skeleton3D=rig.get_node("Rig");skeleton.set_bone_pose_position(0,Vector3(.4,.1,0));skeleton.force_update_all_bone_transforms()
	var posed:=NativeScene.new();check(posed.build(renderer).is_empty() and posed.triangle_count>48,"Native builder includes combined skin and blend-shape geometry")
	rig.free()
	if "--cycles" in args and failures==0:
		renderer.video_settings.scene_lighting={"offline":{"enabled":true,"backend":"cycles","samples":2,"bounces":2,"exposure":1.5}}
		var cpu_image: Image=await renderer.offline_lighting.render(renderer)
		check(cpu_image!=null,"Existing Cycles backend still renders through shared dispatch: "+renderer.offline_lighting.error)
		if cpu_image:cpu_image.save_png(folder.path_join("cycles-regression.png"))
	if "--graphics" in args and failures==0:
		var native:=Native.new()
		for bounces in [0,4]:
			var started:=Time.get_ticks_msec()
			var image:=await native.render(renderer,{"samples":32,"bounces":bounces,"exposure":1.5})
			check(image!=null,"Render native %d-bounce frame: %s"%[bounces,native.error])
			if image:image.save_png(folder.path_join("bounces-%d.png"%bounces))
			print("NATIVE_MS ",bounces," ",Time.get_ticks_msec()-started)
	var report:=FileAccess.open(folder.path_join("result.json"),FileAccess.WRITE);report.store_string(JSON.stringify({"checks":checks,"failures":failures}));report.close()
	renderer.free();quit(1 if failures else 0)
