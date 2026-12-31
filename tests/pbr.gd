extends SceneTree

func _initialize():
	var mat := preload("res://finish.gd").material()
	var mask := Image.new()
	var ok := mask.load("res://pbr/orm.png")==OK and mat.orm_texture != null and mat.albedo_texture != null
	for tile in 5:
		var avg := Vector2.ZERO
		for x in range(0,256,8):
			for y in range(0,256,8):
				var pixel := mask.get_pixel(tile*256+x,y)
				avg += Vector2(pixel.g,pixel.b)/1024
		ok = ok and (avg.y>.75 if tile<3 else avg.y==0)
		ok = ok and (avg.x<.6 if tile<3 else avg.x>.65)
	print("PBR PASS" if ok else "PBR FAIL")
	quit(0 if ok else 1)
