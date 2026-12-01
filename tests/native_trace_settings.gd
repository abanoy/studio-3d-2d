extends "res://tests/scene_indirect_smoke.gd"
const Offline=preload("res://src/offline_lighting_document.gd")
const Native=preload("res://src/native_trace_runtime.gd")

func run() -> void:
	var args:=OS.get_cmdline_user_args();folder=args[0];graphics=false
	root.size=Vector2i(1400,900);root.gui_embed_subwindows=true
	for theme in ["neon","light"]:
		var app=await make_app(theme)
		if "--read" in args:
			app.has_project.open_file(folder.path_join(theme+".has"));await wait_job(app.has_project)
			var value:=Offline.settings(app.video)
			check(value.get("backend")=="godot" and value.enabled and value.samples==19 and value.bounces==7 and value.exposure==1.25,"Cold portable reopen retains native settings "+theme)
		else:
			var editor: Node=app.scene_lighting_editor;editor.open();editor.refresh();var offline=editor.offline_editor
			offline.enabled.set_pressed_no_signal(true);offline.backend.select(1)
			offline.samples.get_line_edit().text="19";offline.bounces.get_line_edit().text="7";offline.exposure.get_line_edit().text="1.25";offline.apply()
			var value:=Offline.settings(app.video)
			check(value.get("backend")=="godot" and value.samples==19 and value.bounces==7,"Native controls Apply "+theme)
			app.undo();check(not Offline.settings(app.video).enabled,"Undo native selection "+theme)
			app.redo();check(Offline.settings(app.video).get("backend")=="godot","Redo native selection "+theme)
			var invalid:=value.duplicate();invalid.backend="unknown"
			check(not Offline.error(invalid).is_empty(),"Unknown renderer refuses instead of silently falling back")
			app.has_project.save_file(folder.path_join(theme+".has"),"packed");await wait_job(app.has_project)
			check(FileAccess.file_exists(folder.path_join(theme+".has")),"Portable project saves native settings "+theme)
		var native:=Native.new();var image:=await native.render(app.renderer,Offline.settings(app.video))
		check(image==null and not native.error.is_empty() and not native.busy,"Headless device gives actionable refusal, no fallback")
		app.free();await process_frame
	finish("reader" if "--read" in args else "writer")
