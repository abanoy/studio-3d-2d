extends SceneTree
const Renderer=preload("res://src/renderer.gd")
const Snapshot=preload("res://src/offline_scene_snapshot.gd")
const Settings=preload("res://src/offline_lighting_document.gd")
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
	var folder:=OS.get_cmdline_user_args()[0];DirAccess.make_dir_recursive_absolute(folder)
	var renderer:=Renderer.new();root.add_child(renderer);renderer.setup(192,144)
	renderer.video_settings={"lighting_mode":"lit"};renderer.apply_lighting()
	box(renderer.world,Vector3(8,.1,8),Vector3(0,-.05,0),Color(.7,.7,.7))
	box(renderer.world,Vector3(.1,4,8),Vector3(-3,2,0),Color(.8,.025,.025))
	box(renderer.world,Vector3(6,4,.1),Vector3(0,2,-3),Color(.7,.7,.7))
	var block:=box(renderer.world,Vector3(1,1,1),Vector3(0,.5,0),Color(.55,.55,.55))
	var original_mesh:=block.mesh;var original_material:=block.material_override
	var lamp:=OmniLight3D.new();renderer.world.add_child(lamp);lamp.position=Vector3(-1.8,2.8,-.5);lamp.light_energy=.15
	renderer.camera.position=Vector3(5,3.6,7);renderer.camera.look_at(Vector3(0,.8,0))
	await process_frame
	var snapshot:=Snapshot.new()
	var config={"enabled":true,"samples":32,"bounces":4,"exposure":0.}
	check(Settings.error(config).is_empty(),"Valid CPU settings")
	for invalid in [NAN,INF,-1,33,1.5]:
		var value:=config.duplicate();value.bounces=invalid;check(not Settings.error(value).is_empty(),"Reject invalid bounce setting "+str(invalid))
	check(snapshot.write(renderer,folder,config).is_empty(),"Snapshot evaluated scene and authored lights: "+snapshot.error)
	check(snapshot.meshes==4,"Snapshot excludes editor grid")
	check(block.mesh==original_mesh and block.material_override==original_material,"Snapshot preserves original mesh and material")
	var recipe=JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("frame.json")))
	check(recipe is Dictionary and recipe.lights.size()==1 and recipe.lights[0].type=="point","Hidden studio light excluded, scene point light retained")
	var shader:=ShaderMaterial.new();block.material_override=shader
	check(not snapshot.write(renderer,folder.path_join("unsupported"),config).is_empty(),"Custom shader receives actionable refusal")
	block.material_override=original_material
	var rig=preload("res://tests/posed_bounds_fixture.gd").scene(null,true);renderer.world.add_child(rig)
	var sk: Skeleton3D=rig.get_node("Rig");var panel: MeshInstance3D=rig.get_node("Panel");panel.material_override=original_material
	sk.set_bone_pose_position(0,Vector3(.4,.1,0));sk.set_bone_pose_rotation(0,Quaternion(Vector3.UP,.3));sk.force_update_all_bone_transforms();panel.set_blend_shape_value(0,.5)
	var source: Array=panel.mesh.surface_get_arrays(0);var old: PackedVector3Array=source[Mesh.ARRAY_VERTEX]
	var baked:=snapshot.posed_mesh(panel)
	check(baked!=null,"Snapshot supports combined shape and skeleton pose")
	if baked:
		var points: PackedVector3Array=baked.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var expected: Vector3=Transform3D(Basis(Quaternion(Vector3.UP,.3)),Vector3(.4,.1,0))*(old[0]+Vector3(old[0].x*.5,0,0))
		check(points[0].distance_to(expected)<.00001,"Baked vertex matches independently calculated shape plus joint transform")
		check(panel.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]==old and panel.skin!=null,"Pose snapshot preserves original weighted geometry and skin")
	renderer.camera.keep_aspect=Camera3D.KEEP_WIDTH;var wide_folder:=folder.path_join("width-locked");DirAccess.make_dir_recursive_absolute(wide_folder)
	check(snapshot.write(renderer,wide_folder,config).is_empty(),"Width-locked camera exports a vertical glTF FOV")
	var glb:=FileAccess.open(wide_folder.path_join("scene.glb"),FileAccess.READ);glb.seek(12);var size:=glb.get_32();glb.get_32();var data=JSON.parse_string(glb.get_buffer(size).get_string_from_utf8());glb.close()
	var expected_fov:=2.*atan(tan(deg_to_rad(renderer.camera.fov)*.5)*144./192.)
	check(absf(data.cameras[0].perspective.yfov-expected_fov)<.00001,"Width-locked FOV preserves shot geometry and cel registration")
	var report:=FileAccess.open(folder.path_join("snapshot-result.json"),FileAccess.WRITE);report.store_string(JSON.stringify({"checks":checks,"failures":failures}));report.close()
	renderer.free();quit(1 if failures else 0)
