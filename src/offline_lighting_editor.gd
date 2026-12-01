extends RefCounted
const Document=preload("res://src/offline_lighting_document.gd")
var editor: Node
var enabled: CheckBox
var samples: SpinBox
var bounces: SpinBox
var exposure: SpinBox
var preview: AcceptDialog

func _init(owner_editor: Node,parent: Control) -> void:
	editor=owner_editor
	var toggle:=CheckButton.new();toggle.text="Offline CPU path tracing (slow)";parent.add_child(toggle)
	var box:=VBoxContainer.new();parent.add_child(box);box.hide();toggle.toggled.connect(box.set_visible)
	enabled=CheckBox.new();enabled.text="Use Cycles CPU for final preview and export";box.add_child(enabled)
	var row:=HBoxContainer.new();box.add_child(row)
	samples=editor.number(row,"Samples / pixel",1,4096,1)
	bounces=editor.number(row,"Maximum light bounces",0,32,1)
	exposure=editor.number(row,"Exposure (stops)",-16,16,.25)
	editor.app.button(box,"Apply offline settings",apply)
	editor.app.button(box,"Render current frame…",render_frame)
	var note: Label=editor.app.label(box,"Actual Cycles CPU path tracing through your existing Blender installation. Realtime playback stays fast; use Render current frame to see the final lighting. More samples reduce noise; more bounces allow light to reach indirect surfaces. Black materials still absorb light. All lights cast physical shadows; realtime range/shadow-off tricks and custom shaders are not reproduced. No RTX required. Rendering can take minutes per frame. Set HYBRID_BLENDER if Blender is elsewhere.")
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART

func refresh() -> void:
	var value:=Document.settings(editor.app.video)
	enabled.set_pressed_no_signal(value.enabled)
	editor.load_number(samples,value.samples);editor.load_number(bounces,value.bounces);editor.load_number(exposure,value.exposure)

func apply() -> void:
	var value: Dictionary=editor.current()
	if value.is_empty():return
	value.offline={"enabled":enabled.button_pressed,"samples":editor.typed(samples),"bounces":editor.typed(bounces),"exposure":editor.typed(exposure)}
	editor.commit(value,"Offline CPU lighting settings saved. Render current frame to check the result before exporting a movie.")

func render_frame() -> void:
	var app=editor.app
	if editor.blocked():return
	if not Document.settings(app.video).enabled:app.message("Enable CPU path tracing and Apply offline settings first.");return
	app.stop_local_wind("Offline preview")
	if not app.physics_editor.freeze_all():return
	app.finish_stroke();app.pose_editor.finish_drag();app.release_mouse()
	var view: Dictionary=app.renderer.view_state()
	app.stop();app.exporting=true;app.cancel_export=false;app.export_controls(app,true);app.cancel_button.show()
	app.message("Path tracing current frame on CPU… Cancel export stops this render.")
	var image: Image=await app.renderer.capture(app.keys,app.layers,app.frame,true)
	app.renderer.restore_view(view)
	app.exporting=false;app.export_controls(app,false);app.cancel_button.hide();app.pose_editor.sync_enabled()
	if image==null:app.message(app.renderer.last_capture_error);return
	if preview:preview.queue_free()
	preview=AcceptDialog.new();preview.title="CPU path-traced final frame";preview.ok_button_text="Close";app.add_child(preview)
	var texture:=TextureRect.new();texture.texture=ImageTexture.create_from_image(image);texture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;texture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;texture.custom_minimum_size=Vector2(800,450);preview.add_child(texture)
	preview.popup_centered();app.message("CPU path-traced frame ready. Realtime playback remains the interactive renderer.")
