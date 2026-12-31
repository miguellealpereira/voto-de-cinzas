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
	var sample := Image.create(8,8,false,Image.FORMAT_L8)
	sample.fill(Color.BLACK)
	sample.fill_rect(Rect2i(4,0,4,8),Color.WHITE)
	var packed := Weather.pack_surface(sample)
	ok = ok and packed.has_mipmaps() and packed.get_pixel(1,2).a > .8 and packed.get_pixel(6,2).a < .4
	sample.fill(Color.WHITE)
	sample.set_pixel(0,0,Color.BLACK)
	var ao := Weather.pack_visibility(sample)
	ok = ok and ao.has_mipmaps() and ao.get_pixel(0,0).g < .4 and ao.get_pixel(3,3).g == 1.0
	camera.free()
	print("NOISE PASS" if ok else "NOISE FAIL")
	quit(0 if ok else 1)
