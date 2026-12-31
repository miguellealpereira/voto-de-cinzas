extends SceneTree

const Weather = preload("res://weather.gd")

func _initialize():
	var camera := Camera3D.new()
	var clouds := Weather.clouds(camera)
	var ground := Weather.surface(.5)
	var field := Weather.texture()
	var ok := field.get_width() == 256 and field.get_height() == 256
	ok = ok and clouds.get_shader_parameter("field") == field and ground.get_shader_parameter("field") == field
	var relief: ImageTexture = ground.get_shader_parameter("relief")
	ok = ok and relief != null and relief != field and relief.get_size() == field.get_size()
	ok = ok and relief == Weather.surface(.8).get_shader_parameter("relief")
	camera.free()
	print("NOISE PASS" if ok else "NOISE FAIL")
	quit(0 if ok else 1)
