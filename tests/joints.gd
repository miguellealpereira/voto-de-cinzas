extends SceneTree

func _initialize():
	call_deferred("check")

func check():
	var hero := preload("res://actor.gd").new()
	root.add_child(hero)
	hero.setup(false)
	var rig := hero.joints
	var mesh := rig.fabric.mesh
	var ok := rig.get_bone_count()==72 and rig.fabric.skin.get_bind_count()==72
	ok = ok and mesh.get_faces().size()==1344*3 and rig.fabric.get_node(rig.fabric.skeleton)==rig
	var arrays := mesh.surface_get_arrays(0)
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var blended := 0
	for v in range(0,weights.size(),4):
		var total := 0.0
		for k in 4: total += weights[v+k]
		ok = ok and absf(total-1.0)<.0001
		if weights[v+1]>0: blended += 1
	ok = ok and blended==480
	for action in 5:
		hero._weight = 1.0 if action==2 else 0.0
		for frame in 61:
			var t := frame/60.0
			if action==0: hero.position.z -= .06
			hero.pose(1,t if action in [1,2] else -1,t if action==3 else -1,false)
			if action==4:
				hero.effects(false,true,false)
			for digit in 10:
				var start := rig.FIRST_DIGIT+digit*3
				for k in 2:
					var d := rig.get_bone_pose(start+k).origin.distance_to(rig.get_bone_pose(start+k+1).origin)
					ok = ok and absf(d-(.055 if digit%5==4 else .077))<.0001
			for joint in 6:
				var center := hero._shins[joint].position if joint<2 else hero._body.transform*(hero._arm if joint==2 else hero._off).position
				if joint>=4: center = hero._legs[joint-4].position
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
