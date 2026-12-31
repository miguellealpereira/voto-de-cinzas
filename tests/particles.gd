extends SceneTree

func _initialize():
	call_deferred("check")

func check():
	var fire := preload("res://sparks.gd").new()
	var hit := preload("res://sparks.gd").new(true)
	root.add_child(fire)
	root.add_child(hit)
	var ok := fire.emitting and not hit.emitting and hit.one_shot and fire.mesh == hit.mesh
	hit.restart()
	ok = ok and hit.emitting and hit.lifetime < .6 and fire.amount <= 18
	print("PARTICLES PASS" if ok else "PARTICLES FAIL")
	quit(0 if ok else 1)
