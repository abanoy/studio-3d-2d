extends RefCounted
const Document=preload("res://src/offline_lighting_document.gd")
var editor: Node
var enabled: CheckBox
var backend: OptionButton
var samples: SpinBox
var bounces: SpinBox
var exposure: SpinBox
var preview: AcceptDialog

func _init(owner_editor: Node,parent: Control) -> void:
	editor=owner_editor
	var toggle:=CheckButton.new();toggle.text="Offline path tracing (slow)";parent.add_child(toggle)
	var box:=VBoxContainer.new();parent.add_child(box);box.hide();toggle.toggled.connect(box.set_visible)
	enabled=CheckBox.new();enabled.text="Use path tracing for final preview and export";box.add_child(enabled)
	backend=OptionButton.new();backend.add_item("Cycles CPU (existing Blender)");backend.add_item("Godot native (Forward+, experimental)");box.add_child(backend)
	var row:=HBoxContainer.new();box.add_child(row)
	samples=editor.number(row,"Samples / pixel",1,4096,1)
	bounces=editor.number(row,"Maximum light bounces",0,32,1)
	exposure=editor.number(row,"Exposure (stops)",-16,16,.25)
	editor.app.button(box,"Apply offline settings",apply)
	editor.app.button(box,"Render current frame…",render_frame)
	var note: Label=editor.app.label(box,"Both backends trace reflected light paths without RTX hardware. Godot native needs Forward+; it supports PBR triangles, textures, hard shadows and diffuse/glossy bounces, with a 250,000-triangle limit and 512-pixel texture copies. Unsupported materials receive a specific message. Cycles CPU uses your existing Blender installation (HYBRID_BLENDER). Realtime playback stays interactive; use Render current frame to inspect final lighting. More samples reduce noise; more bounces illuminate indirect surfaces. Rendering can take minutes per frame.")
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART

func refresh() -> void:
	var value:=Document.settings(editor.app.video)
	enabled.set_pressed_no_signal(value.enabled)
	backend.select(1 if value.get("backend","cycles")=="godot" else 0)
	editor.load_number(samples,value.samples);editor.load_number(bounces,value.bounces);editor.load_number(exposure,value.exposure)

func apply() -> void:
	var value: Dictionary=editor.current()
	if value.is_empty():return
	value.offline={"enabled":enabled.button_pressed,"backend":"godot" if backend.selected==1 else "cycles","samples":editor.typed(samples),"bounces":editor.typed(bounces),"exposure":editor.typed(exposure)}
	editor.commit(value,"Offline lighting settings saved. Render current frame to check the result before exporting a movie.")

func render_frame() -> void:
	var app=editor.app
	if editor.blocked():return
	if not Document.settings(app.video).enabled:app.message("Enable path tracing and Apply offline settings first.");return
	app.stop_local_wind("Offline preview")
	if not app.physics_editor.freeze_all():return
	app.finish_stroke();app.pose_editor.finish_drag();app.release_mouse()
	var view: Dictionary=app.renderer.view_state()
	app.stop();app.exporting=true;app.cancel_export=false;app.export_controls(app,true);app.cancel_button.show()
	app.message("Path tracing current frame… Cancel export stops this render.")
	var progress:=func(message: String) -> void:app.message(message)
	var native=app.renderer.offline_lighting.native
	native.progress.connect(progress)
	var image: Image=await app.renderer.capture(app.keys,app.layers,app.frame,true)
	native.progress.disconnect(progress)
	app.renderer.restore_view(view)
	app.exporting=false;app.export_controls(app,false);app.cancel_button.hide();app.pose_editor.sync_enabled()
	if image==null:app.message(app.renderer.last_capture_error);return
	if preview:preview.queue_free()
	preview=AcceptDialog.new();preview.title="Path-traced final frame";preview.ok_button_text="Close";app.add_child(preview)
	var texture:=TextureRect.new();texture.texture=ImageTexture.create_from_image(image);texture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;texture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;texture.custom_minimum_size=Vector2(800,450);preview.add_child(texture)
	preview.popup_centered();app.message("Path-traced frame ready. Realtime playback remains the interactive renderer.")
