extends SceneTree
func _initialize() -> void:
	var folder:=OS.get_cmdline_user_args()[0]
	var values:={}
	for count in [0,1,4]:
		var image:=Image.load_from_file(folder.path_join("bounces-%d/traced.png"%count))
		if image==null:quit(1);return
		var total:=Vector3.ZERO;var pixels:=0
		# Shadowed front of the gray box in the fixed original room fixture.
		for y in range(77,82):
			for x in range(92,98):
				var c:=image.get_pixel(x,y);total+=Vector3(c.r,c.g,c.b);pixels+=1
		values[str(count)]=[total.x/pixels,total.y/pixels,total.z/pixels]
	print("BOUNCE_PIXELS "+JSON.stringify(values))
	var success: bool=values["4"][0]>values["0"][0]+.025
	var light_pixels:={}
	for kind in ["sun","spot"]:
		var image:=Image.load_from_file(folder.path_join(kind+"/traced.png"));var total:=0.
		if image:
			for y in range(image.get_height()):
				for x in range(image.get_width()):
					var color:=image.get_pixel(x,y);total+=color.r+color.g+color.b
		light_pixels[kind]=total;success=success and total>1.
	print("LIGHT_PIXELS "+JSON.stringify(light_pixels))
	var file:=FileAccess.open(folder.path_join("bounce-pixels.json"),FileAccess.WRITE);file.store_string(JSON.stringify({"gray_box_shadowed_face":values,"indirect_red_gain":values["4"][0]-values["0"][0],"light_pixels":light_pixels,"pass":success}));file.close()
	quit(0 if success else 1)
