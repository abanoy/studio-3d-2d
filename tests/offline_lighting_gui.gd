extends "res://tests/scene_indirect_smoke.gd"

func find_button(parent: Node,text: String) -> BaseButton:
	for control in parent.find_children("*","BaseButton",true,false):
		if control.text==text:return control
	return null

func click_visible(editor: Node,control: Control) -> void:
	var scroll: ScrollContainer=editor.dialog.find_children("*","ScrollContainer",true,false)[0]
	scroll.ensure_control_visible(control);await settled();await press(control)

func run() -> void:
	folder=OS.get_cmdline_user_args()[0];graphics=true;root.size=Vector2i(1600,1000);root.gui_embed_subwindows=true
	fixtures()
	for theme in ["neon","light"]:
		var app=await make_app(theme)
		check(app.load_scene(folder.path_join("room.glb")).is_empty(),"GUI room imports "+theme)
		var room=app.renderer.world_runtime.instance(app.last_import_id);room.data.position=[0,0,0];room.data.rotation_xyzw=[0,0,0,1];room.data.scale=1.
		app.video.width=960;app.video.height=540;app.sync_canvas_size();app.sync_output_size();app.change_lighting(1)
		app.renderer.camera.position=Vector3(2,1.5,3.5);app.renderer.camera.look_at(Vector3(0,.8,0));app.keys=[Timeline.key(0,app.renderer.camera.position,app.renderer.camera.quaternion,55.)];app.set_frame(0)
		var editor: Node=app.scene_lighting_editor;editor.open();editor.add_light("directional")
		var before: Image=await app.renderer.capture(app.keys,[],0,true)
		check(before!=null,"Native raster capture before offline render")
		await click_visible(editor,find_button(editor.dialog,"Offline CPU path tracing (slow)"))
		var offline=editor.offline_editor
		await click_visible(editor,offline.enabled)
		offline.samples.get_line_edit().text="8";offline.samples.get_line_edit().text_changed.emit("8")
		offline.bounces.get_line_edit().text="4";offline.bounces.get_line_edit().text_changed.emit("4")
		await click_visible(editor,find_button(editor.dialog,"Apply offline settings"))
		check(app.video.scene_lighting.offline.enabled and app.video.scene_lighting.offline.samples==8,"Routed Apply stores actual visible controls")
		root.get_texture().get_image().save_png(folder.path_join(theme+"-offline-panel.png"))
		await click_visible(editor,find_button(editor.dialog,"Render current frame…"))
		while app.exporting:await process_frame
		check(offline.preview!=null and offline.preview.visible and app.renderer.offline_lighting.error.is_empty(),"Routed current-frame button displays actual CPU result")
		if offline.preview:
			await settled();root.get_texture().get_image().save_png(folder.path_join(theme+"-offline-preview.png"))
			await press(offline.preview.get_ok_button())
		await click_visible(editor,offline.enabled)
		await click_visible(editor,find_button(editor.dialog,"Apply offline settings"))
		var after: Image=await app.renderer.capture(app.keys,[],0,true)
		check(not app.video.scene_lighting.offline.enabled and after!=null and before.get_data()==after.get_data(),"Returning to native raster preserves exact original frame")
		app.free();await process_frame
	finish("gui")
