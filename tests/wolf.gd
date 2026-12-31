extends SceneTree
func _initialize():
	call_deferred("check")
func check():
	for major in [false,true]:
		var wolf := preload("res://beast.gd").new()
		root.add_child(wolf)
		wolf.setup(0,major)
		var skull := wolf.head.get_node_or_null("Skull") as MeshInstance3D
		var torso := wolf.body.get_node_or_null("Torso") as MeshInstance3D
		if not skull or not torso or skull.mesh.get_faces().size()+torso.mesh.get_faces().size()>7800:
			quit(1)
			return
		wolf.tick(.05,Vector3(0,0,-4),1)
		var before := skull.global_transform
		wolf.charge(Vector3(0,0,-2))
		for i in 10: wolf.tick(.04,Vector3(0,0,-2),1)
		if before == skull.global_transform or not skull.global_transform.is_finite():
			quit(1)
			return
		wolf.free()
	print("WOLF PASS")
	quit()
