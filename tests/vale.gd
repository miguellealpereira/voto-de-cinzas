extends SceneTree
func _initialize():
	call_deferred("run")
func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.hud._start()
	g.hud.movement = Vector2.UP
	for i in 134: g._physics_process(1./60)
	g.command("interact")
	assert(g.candle)
	g.hud.movement = Vector2.ZERO
	g.hero.position=Vector3(14.95,0,17)
	g.explore(Vector3(.1,0,0))
	assert(g.hero.position.x<15)
	g.command("candle")
	g.update_world(.1)
	assert(g.bottles==2 and g.vale.secret.visible)
	g.explore(Vector3(.1,0,0))
	assert(g.hero.position.x>15)
	g.update_world(20)
	assert(g.hero.position.x<15 and not g.vale.secret.visible)
	g.command("candle")
	for i in 130: g.explore(Vector3(.1,0,0))
	g.command("interact")
	assert(g.relic)
	g.hero.position=Vector3(-12,0,20)
	g.command("interact")
	assert(g.curse)
	g.hero.position=Vector3(0,0,-1)
	g.explore(Vector3.ZERO)
	g.wind=.11
	g.command("parry")
	for i in 16: g._physics_process(1./60)
	assert(g.echo and g.life==100)
	g.command("heavy")
	for i in 53: g._physics_process(1./60)
	assert(not g.echo and g.guard==150)
	g.guard=20
	g.command("attack")
	for i in 35: g._physics_process(1./60)
	assert(g.won and g.souls==200)
	g.hud._start()
	assert(g.active and not g.fighting)
	g.audio.stop()
	g.fx.sounds.wind.stop()
	for player in g.fx.sounds.values(): player.stop()
	for foe in g.foes: foe.audio.stop()
	await create_timer(.55).timeout
	g.queue_free()
	await process_frame
	await process_frame
	print("TESTS PASS")
	quit()
