extends SceneTree
const Scene = preload("res://assets/characters/knight.tscn")

func _initialize(): call_deferred("run")

func run():
	var k = Scene.instantiate()
	root.add_child(k)
	var ok := true
	for test in [["Idle",0,0,0,false,false],["Walk",2,0,0,false,false],["Run",6,0,0,false,false],
			["LightAttack",0,.43,0,false,false],["LightAttack",0,.25,0,false,true],
			["LightAttack",0,.12,0,false,false],["HeavyAttack",0,.37,0,true,true],
			["DodgeRoll",0,.12,.25,true,false],["HitStagger",0,0,0,false,false]]:
		if test[0]=="HitStagger": k.stagger()
		k.animate(test[1],test[2],test[3],test[4],.016)
		await physics_frame
		await physics_frame
		print(k.playback.get_current_node()," ",k.phase," ",k.hitbox.monitoring)
		ok = ok and k.playback.get_current_node()==test[0] and k.hitbox.monitoring==test[5]
		ok = ok and k.hitbox.get_child(0).disabled!=test[5]
		ok = ok and k.weapon.global_transform.is_equal_approx(k._blade.global_transform)
		ok = ok and k.hurtbox.global_transform.is_equal_approx(k._body.global_transform)
	k.animate(0,.25,0,false,.016)
	await physics_frame
	await physics_frame
	var dummy := Node3D.new()
	root.add_child(dummy)
	dummy.position = k.hitbox.get_child(0).global_position - Vector3.UP
	k.add_target(dummy)
	await physics_frame
	await physics_frame
	ok = ok and dummy in k.contact_targets()
	k.stagger()
	ok = ok and not k.hitbox.monitoring and k.contact_targets().is_empty()
	dummy.free()
	var item := PackedScene.new()
	var node := Node3D.new()
	item.pack(node)
	node.free()
	k.equip_weapon(item,1.2)
	k.equip_shield(item)
	ok = ok and k.sword.get_parent()==k.weapon and k.shield.get_parent().bone_idx==1
	var other = Scene.instantiate()
	root.add_child(other)
	ok = ok and is_equal_approx(other.hitbox.get_child(0).shape.size.y,1.39)
	k.equip_weapon(null)
	k.equip_shield(null)
	other.free()
	k.free()
	print("KNIGHT PASS" if ok else "KNIGHT FAIL")
	quit(0 if ok else 1)
