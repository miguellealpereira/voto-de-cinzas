extends SceneTree
var path := "user://atlas_test_%d.cfg"%Time.get_ticks_usec()
func _initialize():
	call_deferred("run")
func load_game():
	var g = load("res://main.tscn").instantiate()
	g.save_path = path
	root.add_child(g)
	g.hud._start()
	g.set_physics_process(false)
	return g
func run():
	var g = load_game()
	g.travel(0)
	assert(g.checkpoint==4)
	g.atlas.opened=true
	g.hud.movement=Vector2.UP
	g._physics_process(.016)
	assert(g.hero.position.z==26)
	g.atlas.opened=false
	g._physics_process(.016)
	for i in 9:
		if i==4: continue
		g.hero.position=g.spawn_at(i)
		g.update_world(0)
		assert(g.district==i and g.site_index==i)
		g.interact()
		assert(i in g.visited)
		await process_frame
	assert(g.visited.size()==9 and g.souls==960)
	g.travel(0)
	assert(g.checkpoint==0 and g.district==0)
	g.hero.position=g.floor_point(Vector2(200,0))
	g.update_world(0)
	g.interact()
	g.interact()
	assert(g.souls==975)
	g.queue_free()
	await process_frame
	g = load_game()
	assert(g.district==0 and g.visited.size()==9 and g.looted.size()==1)
	g.travel(4)
	assert(g.hero.position==Vector3(0,0,26))
	for x in [-5000,5000]:
		for z in [-5000,5000]:
			g.hero.position=g.floor_point(Vector2(x,z))
			g.explore(Vector3(x,0,z))
			g.overworld()
			assert(g.hero.position.x==x and g.hero.position.z==z and g.hero.position.is_finite())
			await process_frame
	for x in range(-5000,5001,40):
		g.hero.position=g.floor_point(Vector2(x,400))
		g.overworld()
		assert(g.terrain._tiles.size()<=49 and g.ruins.size()<=4)
		await process_frame
	g.queue_free()
	await create_timer(.4).timeout
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("WORLD PASS")
	quit()
