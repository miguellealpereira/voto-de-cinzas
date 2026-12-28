extends SceneTree
var path := "user://chronicles_%d.cfg"%Time.get_ticks_usec()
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
	var checked := {}
	for index in 27:
		g.reset()
		g.atlas.quest.emit(index)
		var key:Vector2 = g.locations[index]
		assert(not checked.has(key) and not g.sites.has(key))
		checked[key] = true
		g.hero.position = g.floor_point(key)
		g.update_world(0)
		assert(g.current==index and g.mission==index)
		var f = g.ruins[key].foe
		if index==2:
			g.interact()
			g.life=1
			for n in 180:
				g._physics_process(1.0/60)
				if not g.active: break
			assert(not g.active and not g.records.has(index))
			g.hud._start()
			g.hero.position=g.floor_point(key)
			g.update_world(0)
			f = g.ruins[key].foe
		assert(f.hp==f.maximum)
		g.command("interact")
		assert(not g.records.has(index))
		if index%3==2:
			assert(g.duel==f)
			g.travel(4)
			assert(g.duel==f)
		var enraged := false
		for frame in 3000:
			var delta = f.position-g.hero.position
			var direction = Vector2(delta.x,delta.z).normalized().rotated(g.camera_yaw)
			g.hud.movement = direction if delta.length()>2 else Vector2.ZERO
			if f.warning>0 and f.warning<.20 and g.parry<-.4:
				g.command("parry")
			elif delta.length()<2.8 and g.energy>=32 and (f.warning<=0 or f.warning>.56):
				g.command("attack")
			g._physics_process(1./60)
			if f.phase==2: enraged=true
			if f.hp<=0 or not g.active: break
		print(index," hp=",g.life," enemy=",f.hp)
		assert(g.active and f.hp<=0)
		if index%3!=2:
			g.hero.position=g.floor_point(key)
			g.interact()
		else:
			assert(enraged and g.duel==null)
		assert(g.records.has(index) and g.atlas.opened)
		g.atlas.opened = false
		var balance = g.souls
		g.complete_chapter(index)
		assert(g.souls==balance)
		await process_frame
	assert(g.region_count==9)
	g.queue_free()
	await process_frame
	g=game()
	assert(g.records.size()==27 and g.region_count==9)
	for index in 27:
		g.hero.position=g.floor_point(g.locations[index])
		g.update_world(0)
		g.reset_enemies()
		assert(g.ruins[g.locations[index]].foe.hp<=0)
		await process_frame
	g.queue_free()
	await create_timer(.6).timeout
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("CHRONICLES PASS")
	quit()
