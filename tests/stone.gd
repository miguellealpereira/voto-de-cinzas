extends SceneTree

func _initialize():
	var blocks := Image.new()
	var ok := blocks.load("res://pbr/muralha.png")==OK and blocks.get_size()==Vector2i(512,512)
	for row in 8:
		var joints := 0
		for y in range(row*64,row*64+64,2):
			for x in range(0,512,2):
				if blocks.get_pixel(x,y).b>.5: joints += 1
		ok = ok and joints>350 and joints<2000
	var road := preload("res://weather.gd").surface(1)
	ok = ok and road.get_shader_parameter("slate").get_width()==512
	print("STONE PASS" if ok else "STONE FAIL")
	quit(0 if ok else 1)
