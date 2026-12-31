extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var hero := preload("res://actor.gd").new()
	root.add_child(hero)
	hero.setup(false)
	hero.floor_height = func(x,z): return x*.12+z*.04
	var ok := true
	var worst := 0.0
	var frames := 0
	for heavy in [false,true]:
		hero._weight = float(heavy)
		for i in 101:
			hero.pose(0,i*.01,-1,false)
			for arm in hero._forearms:
				ok = ok and arm.global_transform.is_finite()
			var foot := hero._boots[1].global_position
			ok = ok and absf(foot.y-.12-hero.floor_height.call(foot.x,foot.z))<.001
			if not heavy:
				ok = ok and hero._lock==0
			elif i>=30 and i<=74:
				var target := hero._blade.to_global(Vector3.DOWN*.188)
				worst = maxf(worst,target.distance_to(hero._support.global_position))
				frames += 1
	ok = ok and worst<.001 and frames==45
	hero.free()
	print("IK ",ok," error ",worst," frames ",frames)
	quit(0 if ok else 1)
