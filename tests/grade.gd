extends SceneTree

func _initialize():
	var env := Environment.new()
	var previous := Color.BLACK
	for dawn in [false,true]:
		preload("res://grade.gd").apply(env,dawn)
		var lut := env.adjustment_color_correction as GradientTexture1D
		var last := Color.BLACK
		for i in 256:
			var c := lut.gradient.sample(i/255.0)
			if c.r < last.r or c.g < last.g or c.b < last.b:
				quit(1)
				return
			last = c
		var mid := lut.gradient.sample(.5)
		if not env.adjustment_enabled or mid == previous:
			quit(1)
			return
		previous = mid
	print("GRADE PASS")
	quit()
