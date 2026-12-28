extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path=""
	root.add_child(g)
	g.hud._start()
	g.set_physics_process(false)
	g.hero.position=Vector3(0,0,38)
	for i in 13000:
		g.hud.movement=Vector2.DOWN
		g._physics_process(1./60)
		if i%60==0: await process_frame
		if g.site_index==7 or not g.active: break
	assert(g.active and g.site_index==7 and g.hero.position.z>=3196)
	print(g.hero.position," life ",g.life," region ",g.site_index)
	g.queue_free()
	await create_timer(.55).timeout
	quit()
