extends RefCounted
# Read-only evaluated triangles. The BVH and texture copies belong to one frame.
const Snapshot=preload("res://src/offline_scene_snapshot.gd")
const MAX_TRIANGLES=250000
const TEXTURE_SIZE=512
var error:=""
var triangles:=PackedFloat32Array()
var nodes:=PackedFloat32Array()
var materials:=PackedFloat32Array()
var lights:=PackedFloat32Array()
var textures: Array[PackedByteArray]=[]
var triangle_count:=0
var light_count:=0
var _rows: Array=[]
var _texture_ids: Dictionary={}
var _material_ids: Dictionary={}

func build(renderer: Node) -> String:
	var why:=prepare(renderer)
	return finish_bvh() if why.is_empty() else why

func prepare(renderer: Node) -> String:
	error="";triangles.clear();nodes.clear();materials.clear();lights.clear();textures.clear()
	_rows.clear();_texture_ids.clear();_material_ids.clear();triangle_count=0;light_count=0
	if renderer.camera.projection!=Camera3D.PROJECTION_PERSPECTIVE:return "Native tracing needs a perspective shot camera."
	var white:=Image.create(TEXTURE_SIZE,TEXTURE_SIZE,false,Image.FORMAT_RGBA8);white.fill(Color.WHITE);textures.append(white.get_data())
	collect(renderer.world,Snapshot.new(),renderer.camera.cull_mask)
	if not error.is_empty():return error
	if _rows.is_empty():return "No visible triangles to trace. Import a model or environment first."
	triangle_count=_rows.size()
	append_lights(renderer.world)
	if lights.is_empty():lights.resize(16)
	return error

func finish_bvh() -> String:
	# Only frame-owned CPU arrays are touched here; safe to run off the scene thread.
	if error.is_empty() and not _rows.is_empty():build_node(_rows)
	_rows.clear()
	return error

func collect(node: Node,snapshot: RefCounted,mask: int) -> void:
	if not error.is_empty():return
	if node is MultiMeshInstance3D and node.is_visible_in_tree():error="Native tracing needs ordinary meshes instead of MultiMesh instances. Export this asset as triangle meshes.";return
	if node is GPUParticles3D and node.is_visible_in_tree() and node.emitting:error="Native tracing cannot snapshot GPU particles. Disable them or render separately.";return
	if node is MeshInstance3D and node.is_visible_in_tree() and node.mesh and node.layers&mask and not node.layers&((1<<18)|(1<<19)):
		if node.material_overlay!=null:error="Native tracing cannot reproduce a material overlay. Use another renderer or an explicit combined material export.";return
		var mesh: ArrayMesh=snapshot.posed_mesh(node)
		if mesh==null:error=snapshot.error;return
		append_mesh(node,mesh)
	for child in node.get_children():collect(child,snapshot,mask)

func texture_id(texture: Texture2D) -> int:
	if texture==null:return 0
	var id:=texture.get_instance_id()
	if _texture_ids.has(id):return _texture_ids[id]
	if textures.size()>=128:error="Native tracing supports 127 texture maps per frame. Hide unused assets or use Cycles.";return 0
	var image:=texture.get_image()
	if image==null or image.is_empty():error="A material texture cannot be read. Reimport this asset before tracing.";return 0
	image=image.duplicate()
	if image.is_compressed() and image.decompress()!=OK:error="A compressed texture cannot be decoded. Use a readable PBR texture export.";return 0
	image.convert(Image.FORMAT_RGBA8);image.resize(TEXTURE_SIZE,TEXTURE_SIZE,Image.INTERPOLATE_LANCZOS)
	var index:=textures.size();textures.append(image.get_data());_texture_ids[id]=index;return index

func material_id(material: StandardMaterial3D) -> int:
	# Duplicated snapshot materials retain resource identity only within this frame.
	var id:=material.get_instance_id()
	if _material_ids.has(id):return _material_ids[id]
	if material.refraction_enabled or material.clearcoat_enabled or material.subsurf_scatter_enabled or material.detail_enabled or material.heightmap_enabled:
		error="This PBR material uses refraction, clearcoat, subsurface, detail or displacement. Use Cycles or an explicit supported material export; the original is unchanged.";return 0
	if material.uv1_triplanar or material.emission_on_uv2 or material.anisotropy_enabled or material.rim_enabled or material.backlight_enabled or material.ao_enabled:
		error="Native tracing cannot yet reproduce this material's triplanar/secondary UV, anisotropy, rim, backlight or baked AO effect. Use another renderer or an explicit supported material export; the original is unchanged.";return 0
	var index:=materials.size()/32
	# Hash/depth-prepass are raster techniques; trace their authored alpha as
	# stochastic coverage instead, without changing the original material mode.
	var alpha_mode:=2 if material.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR else 0 if material.transparency==BaseMaterial3D.TRANSPARENCY_DISABLED else 1
	var base:=material.albedo_color.srgb_to_linear();var emission:=material.emission.srgb_to_linear()*material.emission_energy_multiplier if material.emission_enabled else Color(0,0,0)
	materials.append_array(PackedFloat32Array([base.r,base.g,base.b,base.a,emission.r,emission.g,emission.b,float(material.texture_repeat),material.metallic,material.roughness,material.metallic_specular,material.normal_scale,texture_id(material.albedo_texture),texture_id(material.emission_texture) if material.emission_enabled else 0,texture_id(material.roughness_texture),texture_id(material.metallic_texture),alpha_mode,material.alpha_scissor_threshold,material.cull_mode,float(material.vertex_color_use_as_albedo),texture_id(material.normal_texture) if material.normal_enabled else 0,material.roughness_texture_channel,material.metallic_texture_channel,float(material.emission_operator),material.uv1_scale.x,material.uv1_scale.y,material.uv1_offset.x,material.uv1_offset.y,float(material.disable_receive_shadows),0,0,0]))
	_material_ids[id]=index;return index

func append_mesh(node: MeshInstance3D,mesh: ArrayMesh) -> void:
	var transform: Transform3D=node.global_transform;var normal_transform:=transform.basis.inverse().transposed()
	for surface in range(mesh.get_surface_count()):
		var material: StandardMaterial3D=mesh.surface_get_material(surface)
		var mat:=material_id(material)
		if not error.is_empty():return
		var arrays:=mesh.surface_get_arrays(surface)
		var points: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL]!=null else PackedVector3Array()
		var uvs: PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV]!=null else PackedVector2Array()
		var colors: PackedColorArray=arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR]!=null else PackedColorArray()
		var indices: PackedInt32Array=arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
		if indices.is_empty():indices.resize(points.size());for i in range(points.size()):indices[i]=i
		for face in range(0,indices.size(),3):
			if _rows.size()>=MAX_TRIANGLES:error="Native tracing is limited to 250,000 triangles per frame. Hide unused geometry or use Cycles.";return
			var p: Array[Vector3]=[];var n: Array[Vector3]=[];var uv: Array[Vector2]=[];var color: Array[Color]=[]
			for corner in range(3):
				var i:=indices[face+corner];p.append(transform*points[i]);n.append((normal_transform*normals[i]).normalized() if normals.size()>i else Vector3.ZERO)
				uv.append(uvs[i] if uvs.size()>i else Vector2.ZERO)
				color.append((colors[i].srgb_to_linear() if material.vertex_color_is_srgb else colors[i]) if colors.size()>i else Color.WHITE)
			# Godot's front faces use clockwise winding.
			var geometric: Vector3=(p[2]-p[0]).cross(p[1]-p[0]).normalized()
			if geometric.length_squared()<.5:continue
			var data:=PackedFloat32Array()
			for i in range(3):data.append_array(PackedFloat32Array([p[i].x,p[i].y,p[i].z,float(mat) if i==0 else float(node.cast_shadow) if i==1 else 0.]))
			for i in range(3):
				if n[i].length_squared()<.5:n[i]=geometric
				data.append_array(PackedFloat32Array([n[i].x,n[i].y,n[i].z,0]))
			data.append_array(PackedFloat32Array([uv[0].x,uv[0].y,uv[1].x,uv[1].y,uv[2].x,uv[2].y,0,0]))
			for c in color:data.append_array(PackedFloat32Array([c.r,c.g,c.b,c.a]))
			var lo: Vector3=p[0].min(p[1]).min(p[2]);var hi: Vector3=p[0].max(p[1]).max(p[2])
			_rows.append({"lo":lo,"hi":hi,"center":(lo+hi)*.5,"data":data})

func build_node(rows: Array) -> int:
	var index:=nodes.size()/8;nodes.resize(nodes.size()+8)
	var lo: Vector3=rows[0].lo;var hi: Vector3=rows[0].hi
	for row in rows:lo=lo.min(row.lo);hi=hi.max(row.hi)
	var left: int;var right: int
	if rows.size()<=6:
		left=-(triangles.size()/44+1);right=rows.size()
		for row in rows:triangles.append_array(row.data)
	else:
		var axis: int=(hi-lo).max_axis_index()
		rows.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:return a.center[axis]<b.center[axis])
		var middle:=rows.size()/2;left=build_node(rows.slice(0,middle));right=build_node(rows.slice(middle))
	var values:=PackedFloat32Array([lo.x,lo.y,lo.z,left,hi.x,hi.y,hi.z,right])
	for i in range(8):nodes[index*8+i]=values[i]
	return index

func append_lights(node: Node) -> void:
	if node is Light3D and node.is_visible_in_tree():
		if light_count>=32:error="Native tracing supports 32 visible lights. Hide unused lights or use Cycles.";return
		if node.light_negative or (node.light_cull_mask&1048575)!=1048575:error="Native tracing requires positive lights affecting all scene layers. Remove this light mask/negative setting or use realtime rendering.";return
		var position: Vector3=node.global_position;var direction: Vector3=-node.global_basis.z.normalized();var color: Color=node.light_color.srgb_to_linear()*node.light_energy
		var kind:=0 if node is DirectionalLight3D else 2 if node is SpotLight3D else 1
		lights.append_array(PackedFloat32Array([position.x,position.y,position.z,kind,direction.x,direction.y,direction.z,cos(deg_to_rad(node.spot_angle)) if kind==2 else 0,color.r,color.g,color.b,float(node.shadow_enabled),node.spot_range if kind==2 else node.omni_range if kind==1 else 0,node.spot_attenuation if kind==2 else 0,node.spot_angle_attenuation if kind==2 else 0,0]))
		light_count+=1
	for child in node.get_children():append_lights(child)
