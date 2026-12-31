extends SceneTree

const Weather = preload("res://weather.gd")

func _initialize():
	var camera := Camera3D.new()
	var clouds := Weather.clouds(camera)
	var ground := Weather.surface(.5)
	var field := Weather.texture()
	var ok := field.get_width() == 256 and field.get_height() == 256
	ok = ok and clouds.get_shader_parameter("field") == field and ground.get_shader_parameter("field") == field
	camera.free()
	print("NOISE PASS" if ok else "NOISE FAIL")
	quit(0 if ok else 1)
