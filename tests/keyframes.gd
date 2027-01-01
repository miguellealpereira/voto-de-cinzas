extends SceneTree
const Keys = preload("res://attack_keys.gd")

func _initialize(): call_deferred("run")

func run():
	var ok := true
	for track in [Keys.CLEAVE,Keys.SWEEP,Keys.BELL,Keys.SENTINEL,Keys.POUNCE]:
		ok = ok and track.size()==Keys.TIMES.size() and track.front()==track.back()
		for i in track.size():
			ok = ok and Keys.sample(track,Keys.TIMES[i]).is_equal_approx(track[i])
	for ranged in [false,true]:
		var foe := preload("res://foe.gd").new()
		root.add_child(foe)
		foe.position = Vector3(20,0,0)
		foe.setup(ranged)
		var p := foe.position+Vector3.FORWARD
		foe.tick(.01,p,1)
		ok = ok and foe.tick(foe.duration-.01,p,1)==0
		var damage := foe.tick(.02,p,1)
		var key := Keys.sample(Keys.BELL if ranged else Keys.SENTINEL,.5)
		ok = ok and damage>0 and is_equal_approx(foe.arm.rotation.x,key.z)
		ok = ok and foe.tick(.05,p,1)==0
		foe.free()
	for region in 9:
		var beast := preload("res://beast.gd").new()
		root.add_child(beast)
		beast.setup(region,true)
		var target := Vector3.FORWARD*2
		beast.charge(target)
		ok = ok and beast.tick(beast.duration-.01,target,1)==0
		var hit := beast.tick(.02,target,1)
		ok = ok and hit>0 and is_equal_approx(beast.head.rotation.x,Keys.POUNCE[5].z)
		beast.audio.stop()
		beast.free()
	var game = load("res://main.tscn").instantiate()
	game.save_path=""
	root.add_child(game)
	game.set_physics_process(false)
	for rage in [false,true]:
		for defense in 3:
			game.guard = 100 if rage else 240
			game.life = 100
			game.hero.position = Vector3(0,0,2)
			game.enemy.position = Vector3.ZERO
			game.wind = -1
			game.cooldown = 0
			game.combat(.01)
			game.combat(game.duration-.01)
			ok = ok and game.life==100
			game.parry = .1 if defense==1 else 0.0
			game.roll = .1 if defense==2 else 0.0
			game.combat(.02)
			ok = ok and (game.life==100)==(defense!=0) and game.wind==0
			var hit := Keys.sample(Keys.SWEEP if rage else Keys.CLEAVE,.5)
			ok = ok and is_equal_approx(game.enemy._arm.rotation.x,hit.z)
	game.queue_free()
	await create_timer(.55).timeout
	print("KEYFRAMES PASS" if ok else "KEYFRAMES FAIL")
	quit(0 if ok else 1)
