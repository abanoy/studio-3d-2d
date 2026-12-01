extends RefCounted
signal progress(message: String)
const Scene=preload("res://src/native_trace_scene.gd")
var error:=""
var cancelled:=false
var busy:=false
var completed_samples:=0
var rd: RenderingDevice
var owned: Array[RID]=[]

func cancel() -> void:cancelled=true

func keep(id: RID) -> RID:
	if id.is_valid():owned.append(id)
	else:error="Godot could not allocate native tracing resources. Reduce the frame size or close other GPU applications."
	return id

func release() -> void:
	if rd:
		for i in range(owned.size()-1,-1,-1):
			if owned[i].is_valid():rd.free_rid(owned[i])
		owned.clear();rd.free();rd=null
	busy=false

func storage(values: PackedFloat32Array) -> RID:
	return keep(rd.storage_buffer_create(values.size()*4,values.to_byte_array()))

func binding(index: int,type: int,ids: Array[RID]) -> RDUniform:
	var uniform:=RDUniform.new();uniform.binding=index;uniform.uniform_type=type
	for id in ids:uniform.add_id(id)
	return uniform

func render(renderer: Node,config: Dictionary) -> Image:
	if busy:error="A native traced frame is already running. Cancel it before starting another.";return null
	error="";cancelled=false;completed_samples=0;busy=true
	if RenderingServer.get_current_rendering_method()!="forward_plus":error="Native path tracing needs Forward+. Relaunch Studio with --forward-plus, or select Cycles CPU.";busy=false;return null
	if RenderingServer.get_rendering_device()==null:error="No compute rendering device is available. Use Forward+ with a supported graphics driver, or select Cycles CPU.";busy=false;return null
	# Freeze shot/settings before the first asynchronous wait. Later UI frames must
	# not combine a newly moved camera with geometry from an earlier authored frame.
	config=config.duplicate(true)
	var tree:=renderer.get_tree()
	var size: Vector2i=renderer.viewport.size
	if size.x<1 or size.y<1 or size.x*size.y>8294400:error="Native tracing supports frames up to 8.3 million pixels. Choose a smaller export size.";busy=false;return null
	var camera: Transform3D=renderer.camera.get_camera_transform();var fov: float=renderer.camera.fov
	if renderer.camera.keep_aspect==Camera3D.KEEP_WIDTH:fov=rad_to_deg(2.*atan(tan(deg_to_rad(fov)*.5)*float(size.y)/size.x))
	var environment: Environment=renderer.world_environment.environment
	var ambient: Color=environment.ambient_light_color.srgb_to_linear()*environment.ambient_light_energy
	var origin:=camera.origin;var right:=camera.basis.x.normalized();var up:=camera.basis.y.normalized();var forward:=-camera.basis.z.normalized()
	var params:=PackedFloat32Array([origin.x,origin.y,origin.z,tan(deg_to_rad(fov)*.5),right.x,right.y,right.z,float(size.x)/size.y,up.x,up.y,up.z,renderer.camera.near,forward.x,forward.y,forward.z,renderer.camera.far,size.x,size.y,0,config.exposure,ambient.r,ambient.g,ambient.b,float(renderer.viewport.transparent_bg)])
	progress.emit("Preparing evaluated meshes and textures…")
	var scene:=Scene.new();error=scene.prepare(renderer)
	if not error.is_empty():busy=false;return null
	params[18]=scene.light_count
	progress.emit("Building the triangle acceleration structure… Cancellation waits for this preparation to finish.")
	var worker:=Thread.new()
	if worker.start(scene.finish_bvh)!=OK:error="Cannot start native scene preparation. Close unused applications and retry.";busy=false;return null
	while worker.is_alive():await tree.process_frame
	error=worker.wait_to_finish()
	if cancelled:error="Native path tracing cancelled.";busy=false;return null
	if not error.is_empty():busy=false;return null
	rd=RenderingServer.create_local_rendering_device()
	if rd==null:error="Cannot create Godot's compute device. Use Cycles CPU or update the graphics driver outside Studio.";busy=false;return null
	var source:=RDShaderSource.new();source.source_compute=FileAccess.get_file_as_string("res://src/native_trace.glsl").replace("#[compute]","")
	var spirv:=rd.shader_compile_spirv_from_source(source)
	if not spirv.compile_error_compute.is_empty():error="Native trace shader failed to compile: "+spirv.compile_error_compute;release();return null
	var shader:=keep(rd.shader_create_from_spirv(spirv));var pipeline:=keep(rd.compute_pipeline_create(shader))
	var uniforms: Array[RDUniform]=[]
	for pair in [[0,scene.triangles],[1,scene.nodes],[2,scene.materials],[3,scene.lights],[4,params]]:
		uniforms.append(binding(pair[0],RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER,[storage(pair[1])]))
	var texture_format:=RDTextureFormat.new();texture_format.texture_type=RenderingDevice.TEXTURE_TYPE_2D_ARRAY
	texture_format.width=Scene.TEXTURE_SIZE;texture_format.height=Scene.TEXTURE_SIZE;texture_format.array_layers=scene.textures.size()
	texture_format.format=RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM;texture_format.usage_bits=RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT
	var texture:=keep(rd.texture_create(texture_format,RDTextureView.new(),scene.textures))
	var state:=RDSamplerState.new();state.mag_filter=RenderingDevice.SAMPLER_FILTER_LINEAR;state.min_filter=RenderingDevice.SAMPLER_FILTER_LINEAR
	var sampler:=keep(rd.sampler_create(state));uniforms.append(binding(5,RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE,[sampler,texture]))
	var accumulation:=keep(rd.storage_buffer_create(size.x*size.y*16));var pixels:=keep(rd.storage_buffer_create(size.x*size.y*4))
	uniforms.append(binding(6,RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER,[accumulation]));uniforms.append(binding(7,RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER,[pixels]))
	if not error.is_empty():release();return null
	var set:=keep(rd.uniform_set_create(uniforms,shader,0))
	if not error.is_empty():release();return null
	# Bounded dispatches avoid sending an entire high-sample frame as one GPU job.
	# Each sync also provides an explicit cancellation boundary; no TDR edits.
	var last_yield:=Time.get_ticks_msec()
	var last_progress:=last_yield
	for sample in range(int(config.samples)):
		for row in range(0,size.y,8):
			for column in range(0,size.x,128):
				if cancelled:error="Native path tracing cancelled.";release();return null
				var list:=rd.compute_list_begin();rd.compute_list_bind_compute_pipeline(list,pipeline);rd.compute_list_bind_uniform_set(list,set,0)
				var push:=PackedInt32Array([sample,int(config.bounces),column,row,128,8,0,0]).to_byte_array()
				rd.compute_list_set_push_constant(list,push,push.size());rd.compute_list_dispatch(list,16,1,1);rd.compute_list_end();rd.submit();rd.sync()
				if Time.get_ticks_msec()-last_yield>=16:
					await tree.process_frame
					last_yield=Time.get_ticks_msec()
		completed_samples=sample+1
		if Time.get_ticks_msec()-last_progress>=500 or completed_samples==int(config.samples):
			progress.emit("Native path tracing: %d / %d samples. Cancel export stops this render."%[completed_samples,int(config.samples)])
			last_progress=Time.get_ticks_msec()
	var data:=rd.buffer_get_data(pixels);release()
	if data.size()!=size.x*size.y*4:error="Native tracing returned an incomplete image.";return null
	return Image.create_from_data(size.x,size.y,false,Image.FORMAT_RGBA8,data)
