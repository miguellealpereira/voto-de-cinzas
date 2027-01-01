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
	for kind in [0,2]:
		var zone := preload("res://domain.gd").new()
		zone.setup(4,kind)
		for key in ["wall_color","wall_normal","wall_arm"]:
			var tex: Texture2D = zone._mat.get_shader_parameter(key)
			ok = ok and tex.get_size()==Vector2(1024,1024)
		var tagged := 0
		for piece in zone.find_children("*","MeshInstance3D",true,false):
			if piece.material_override!=zone._mat: continue
			var data: Array = piece.mesh.surface_get_arrays(0)
			for color in data[Mesh.ARRAY_COLOR]:
				if absf(color.a-.5)<.01: tagged += 1
		ok = ok and tagged>0
		zone.free()
	print("STONE PASS" if ok else "STONE FAIL")
	quit(0 if ok else 1)
