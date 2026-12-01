extends RefCounted
# Read-only evaluated scene -> a temporary static glTF, never the imported asset.
const Bounds=preload("res://src/pose_bounds.gd")
var error:=""
var meshes:=0
var vertices:=0

func write(renderer: Node,folder: String,config: Dictionary) -> String:
	error="";meshes=0;vertices=0
	if renderer.camera.projection!=Camera3D.PROJECTION_PERSPECTIVE:return "Offline lighting currently supports perspective shot cameras. Use a perspective camera for this render."
	var snapshot:=Node3D.new();snapshot.name="OfflineFrame"
	# A temporary tree gives GLTFDocument ordinary node ownership/transforms.
	renderer.add_child(snapshot)
	collect(renderer.world,snapshot,renderer.camera.cull_mask)
	var camera:=Camera3D.new();snapshot.add_child(camera);camera.owner=snapshot
	camera.transform=renderer.camera.get_camera_transform();camera.fov=renderer.camera.fov
	if renderer.camera.keep_aspect==Camera3D.KEEP_WIDTH:camera.fov=rad_to_deg(2.*atan(tan(deg_to_rad(camera.fov)*.5)*float(renderer.viewport.size.y)/renderer.viewport.size.x))
	camera.keep_aspect=Camera3D.KEEP_HEIGHT;camera.projection=renderer.camera.projection
	camera.size=renderer.camera.size;camera.near=renderer.camera.near;camera.far=renderer.camera.far
	if error.is_empty() and meshes==0:error="Offline lighting found no visible scene meshes. Import a model or environment first."
	if error.is_empty():
		var document:=GLTFDocument.new();var state:=GLTFState.new()
		if document.append_from_scene(snapshot,state)!=OK or document.write_to_filesystem(state,folder.path_join("scene.glb"))!=OK:error="Cannot write the evaluated offline scene. Check disk space and output permissions."
	var lights: Array=[]
	collect_lights(renderer.world,lights)
	var environment: Environment=renderer.world_environment.environment
	var recipe={"format":"studio_offline_frame_1","width":renderer.viewport.size.x,"height":renderer.viewport.size.y,"settings":config,"lights":lights,"ambient":[environment.ambient_light_color.r,environment.ambient_light_color.g,environment.ambient_light_color.b],"ambient_energy":environment.ambient_light_energy,"transparent":renderer.viewport.transparent_bg,"camera_fov":renderer.camera.fov,"camera_keep_aspect":renderer.camera.keep_aspect}
	if error.is_empty():
		var file:=FileAccess.open(folder.path_join("frame.json"),FileAccess.WRITE)
		if file:file.store_string(JSON.stringify(recipe));file.close()
		else:error="Cannot write offline render settings."
	snapshot.free()
	return error

func collect(node: Node,destination: Node3D,mask: int) -> void:
	if node is MultiMeshInstance3D and node.is_visible_in_tree():error="Offline rendering cannot yet snapshot MultiMesh instances. Export this asset as ordinary triangle meshes first.";return
	if node is GPUParticles3D and node.is_visible_in_tree() and node.emitting:error="Offline rendering cannot translate GPU particles. Disable them or render them separately before CPU export.";return
	if node is MeshInstance3D and node.is_visible_in_tree() and node.mesh and node.layers&mask and not node.layers&((1<<18)|(1<<19)):
		var copy:=MeshInstance3D.new();copy.name="Surface_%d"%meshes
		copy.mesh=posed_mesh(node)
		if copy.mesh:
			destination.add_child(copy);copy.owner=destination;copy.transform=node.global_transform;meshes+=1
		else:copy.free()
	for child in node.get_children():collect(child,destination,mask)

func posed_mesh(node: MeshInstance3D) -> ArrayMesh:
	var result:=ArrayMesh.new();var context:={"palettes":{},"updated":{},"error":""}
	var palette:=Bounds.palette(node,context)
	if not context.error.is_empty():error=context.error;return null
	for surface in range(node.mesh.get_surface_count()):
		if node.mesh is ArrayMesh and node.mesh.surface_get_primitive_type(surface)!=Mesh.PRIMITIVE_TRIANGLES:error="Offline rendering requires triangle geometry: "+str(node.name);return null
		var material:=node.get_active_material(surface)
		if material!=null and not material is StandardMaterial3D:error="Offline lighting cannot translate the shader on %s. Use an explicit StandardMaterial3D/PBR export of this asset; the original was not changed."%node.name;return null
		if material is BaseMaterial3D and material.shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED:error="The material on %s is Unshaded. Choose Lit, or provide a PBR material that receives light; no material was replaced."%node.name;return null
		var arrays: Array=node.mesh.surface_get_arrays(surface).duplicate(true)
		var points: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];vertices+=points.size()
		if vertices>2000000:error="Offline frame exceeds two million vertices. Hide unused geometry or render a smaller scene.";return null
		var normals: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL]!=null else PackedVector3Array()
		if node.mesh is ArrayMesh and node.mesh.get_blend_shape_count()>0:
			var shapes:=node.mesh.surface_get_blend_shape_arrays(surface)
			for shape in range(shapes.size()):
				var weight:=node.get_blend_shape_value(shape)
				if weight==0.:continue
				var positions: PackedVector3Array=shapes[shape][Mesh.ARRAY_VERTEX]
				var shape_normals=shapes[shape][Mesh.ARRAY_NORMAL]
				for i in range(points.size()):
					points[i]+=(positions[i]-arrays[Mesh.ARRAY_VERTEX][i] if node.mesh.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_NORMALIZED else positions[i])*weight
					if normals.size()>i and shape_normals!=null:normals[i]+=(shape_normals[i]-arrays[Mesh.ARRAY_NORMAL][i] if node.mesh.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_NORMALIZED else shape_normals[i])*weight
		var bones=arrays[Mesh.ARRAY_BONES];var weights=arrays[Mesh.ARRAY_WEIGHTS]
		if bones!=null and bones.size()>0:
			var stride:=int(bones.size()/points.size())
			if palette.is_empty() or stride not in [4,8]:error="Offline rendering cannot resolve this mesh's skin: "+str(node.name);return null
			for i in range(points.size()):
				var point:=Vector3.ZERO;var normal:=Vector3.ZERO
				for slot in range(stride):
					var index: int=i*stride+slot;var weight: float=weights[index]
					if weight==0.:continue
					if bones[index]<0 or bones[index]>=palette.size():error="Offline skin contains an invalid joint.";return null
					var transform: Transform3D=palette[bones[index]];point+=(transform*points[i])*weight
					if normals.size()>i:normal+=(transform.basis.inverse().transposed()*normals[i])*weight
				points[i]=point
				if normals.size()>i:normals[i]=normal.normalized()
		arrays[Mesh.ARRAY_VERTEX]=points;arrays[Mesh.ARRAY_NORMAL]=normals if not normals.is_empty() else null
		# Let the consumer regenerate tangents from the evaluated vertices/UVs.
		arrays[Mesh.ARRAY_TANGENT]=null
		arrays[Mesh.ARRAY_BONES]=null;arrays[Mesh.ARRAY_WEIGHTS]=null
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		result.surface_set_material(surface,material.duplicate() if material else StandardMaterial3D.new())
	return result

func collect_lights(node: Node,rows: Array) -> void:
	if node is Light3D and node.is_visible_in_tree():
		var t: Transform3D=node.global_transform
		rows.append({"type":"sun" if node is DirectionalLight3D else "spot" if node is SpotLight3D else "point","matrix":[[t.basis.x.x,t.basis.y.x,t.basis.z.x,t.origin.x],[t.basis.x.y,t.basis.y.y,t.basis.z.y,t.origin.y],[t.basis.x.z,t.basis.y.z,t.basis.z.z,t.origin.z],[0,0,0,1]],"color":[node.light_color.r,node.light_color.g,node.light_color.b],"energy":node.light_energy,"angle":node.spot_angle if node is SpotLight3D else 0.,"range":node.spot_range if node is SpotLight3D else node.omni_range if node is OmniLight3D else 0.})
	for child in node.get_children():collect_lights(child,rows)
