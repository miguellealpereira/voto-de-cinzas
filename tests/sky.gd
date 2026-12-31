extends SceneTree

func _initialize():
	var sky_image := preload("res://sky/vespera.hdr").get_image()
	assert(sky_image.get_size()==Vector2i(2048,1024))
	var peak := 0.0
	for y in range(0,1024,4):
		for x in range(0,2048,4):
			peak = maxf(peak,sky_image.get_pixel(x,y).r)
	print("Sky peak ",peak)
	assert(peak>1.0)
	quit()
