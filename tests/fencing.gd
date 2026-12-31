extends SceneTree
func _initialize(): call_deferred("run")

func run():
	var hero := preload("res://actor.gd").new()
	root.add_child(hero)
	hero.setup(false)
	var ok := true
	for weight in [0.0,1.0]:
		hero._weight = weight
		hero.pose(0,0,-1,false)
		var support := hero._boots[1].global_position
		var lead := hero._boots[0].global_position
		var hit := 50 if weight==0 else 57
		for frame in 101:
			hero.pose(0,frame*.01,-1,false)
			var foot := hero._boots[0].global_position
			ok = ok and support.distance_to(hero._boots[1].global_position)<.001
			ok = ok and hero.position==Vector3.ZERO and foot.y>=.119
			if frame==30: ok = ok and foot.y>.16
			if frame==hit:
				var chest := hero._body.to_global(Vector3.UP*.45)
				print(weight," lead ",lead.z-foot.z," chest ",chest.z," hips ",hero._pivot.position.z)
				ok = ok and foot.z<-.42 and absf(foot.y-.12)<.001
				ok = ok and chest.z<hero._pivot.position.z and hero._pivot.position.z<-.20
			if frame==100: ok = ok and lead.distance_to(foot)<.001
	hero.free()
	print("FENCING PASS" if ok else "FENCING FAIL")
	quit(0 if ok else 1)
