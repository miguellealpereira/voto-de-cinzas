extends SceneTree

func _initialize():
	call_deferred("check")

func check():
	var hero := preload("res://actor.gd").new()
	root.add_child(hero)
	hero.setup(false)
	var rig := hero.joints
	var mesh := rig.fabric.mesh
	var ok := rig.get_bone_count()==28 and rig.fabric.skin.get_bind_count()==28
	ok = ok and mesh.get_faces().size()==576*3 and rig.fabric.get_node(rig.fabric.skeleton)==rig
	for action in 4:
		hero._weight = 1.0 if action==2 else 0.0
		for frame in 61:
			var t := frame/60.0
			if action==0: hero.position.z -= .06
			hero.pose(1,t if action in [1,2] else -1,t if action==3 else -1,false)
			for joint in 4:
				var center := hero._shins[joint].position if joint<2 else hero._body.transform*(hero._arm if joint==2 else hero._off).position
				var first := joint*rig.LOOPS
				ok = ok and rig.get_bone_pose(first+3).origin.is_equal_approx(center)
				for row in rig.LOOPS:
					var pose := rig.get_bone_pose(first+row)
					ok = ok and pose.is_finite() and is_equal_approx(pose.basis.determinant(),1.0)
					if row>0:
						var gap := pose.origin.distance_to(rig.get_bone_pose(first+row-1).origin)
						ok = ok and gap>.04 and gap<.15
	hero.free()
	print("JOINTS PASS" if ok else "JOINTS FAIL")
	quit(0 if ok else 1)
