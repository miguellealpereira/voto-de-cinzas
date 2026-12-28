extends SceneTree
var path := "user://qa_%d.cfg"%Time.get_ticks_usec()
func _initialize():
	call_deferred("run")
func game():
	var g = load("res://main.tscn").instantiate()
	g.save_path = path
	root.add_child(g)
	g.hud._start()
	g.set_physics_process(false)
	return g
func run():
	var g = game()
	var f = g.foes[0]
	g.hero.position = f.home+Vector3.RIGHT
	for i in 60: g._physics_process(1./60)
	assert(g.life==83)
	for hit in 2:
		g.command("heavy")
		for i in 54: g._physics_process(1./60)
	assert(g.souls==35 and not f.visible)
	g.hero.position = Vector3(0,0,30)
	g.interact()
	assert(f.visible and g.life==100)
	g.hero.position = g.foes[1].home+Vector3.RIGHT
	for i in 75: g._physics_process(1./60)
	assert(g.life==79)
	g.life = 1
	for i in 165: g._physics_process(1./60)
	assert(not g.active and g.lost==35 and g.souls==0)
	g.fx.sounds.wind.stop()
	await create_timer(.08).timeout
	g.queue_free()
	await process_frame
	g = game()
	assert(g.lost==35 and g.grave.visible)
	g.hero.position = g.grave.position-Vector3.UP
	g.update_world(0)
	g.update_world(0)
	assert(g.souls==35 and g.lost==0)
	for p in g.memories:
		g.hero.position=p
		g.update_world(0)
	assert(g.memory_count()==3 and g.souls==185)
	g.hero.position=Vector3(0,0,-30)
	g.interact()
	assert(g.level==1 and g.souls==105)
	g.won = true
	g.interact()
	assert(g.dawn)
	g.fx.sounds.wind.stop()
	await create_timer(.08).timeout
	g.queue_free()
	await process_frame
	g = game()
	assert(g.dawn and g.won and g.memory_count()==3 and g.level==1 and g.souls==105 and not g.enemy.visible)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	g.fx.sounds.wind.stop()
	await create_timer(.08).timeout
	g.queue_free()
	await create_timer(.25).timeout
	print("PROGRESS PASS")
	quit()
