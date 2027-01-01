extends Node3D

const Actor = preload("res://actor.gd")
const Knight = preload("res://assets/characters/knight.gd")
var hero := preload("res://assets/characters/knight.tscn").instantiate() as Knight
var enemy := Actor.new()
var hud := preload("res://hud.gd").new()
var camera := Camera3D.new()
var ring := MeshInstance3D.new()
var active := false
var life := 100.0
var energy := 100.0
var guard := 240.0
var bottles := 3
var attack := 0.0
var roll := 0.0
var heal := 0.0
var cooldown := 0.0
var sweep := false
var wind := 0.0
var duration := 1.0
var direction := Vector3.ZERO
var shake := 0.0
var flash := OmniLight3D.new()

var vale := preload("res://vale.gd").new()
var yaw := 0.0
var fighting := false
var won := false
var candle := false
var light := 0.0
var curse := false
var souls := 0
var relic := false
var echo := false
var heavy := false
var parry := 0.0
var notice := ""
var timer := 0.0
var audio := AudioStreamPlayer.new()
var memories := {}
var markers := {}

var foes := []
var grave := Label3D.new()
var lost := 0
var level := 0
var dawn := false
var save_path := "user://vespera.cfg"

var fx := preload("res://atmosphere.gd").new()
var velocity := Vector3.ZERO
var camera_yaw := 0.0
var running := 0.0
var hint_time := 5.0

var terrain := preload("res://terrain.gd").new()
var atlas := preload("res://atlas.gd").new()
var regions := ["Coroa de Neve","Picos do Exílio","Vidro Celeste","Mata dos Mortos","Véspera","Dunas de Ossos","Charco das Vozes","Campos de Cinza","Boca de Fogo"]
var sites := []
var visited := [4]
var route := -1
var checkpoint := 4
var district := 4
const MISTS := ["8798aa","465367","594b77","2b5045","355565","af784a","30594d","594d54","802f24"]
var ruins := {}
var looted := {}
var defeated := {}
var closest := Vector2.ZERO
var site_index := -1
var started := false
var sprint := 0.0
var slope := 0.0
var last_scan := Vector2.INF
var arena := preload("res://arena.gd").new()

var locations := []
var records := {}
var mission := -1
var current := -1
var duel = null
var region_count := 0
const Beast = preload("res://beast.gd")
const Domain = preload("res://domain.gd")

var clouds: ShaderMaterial
func _ready():
	add_child(fx)
	add_child(camera)
	add_child(vale)
	add_child(audio)
	add_child(arena)
	add_child(terrain)
	hero.floor_height = terrain.height
	add_child(hero)
	add_child(enemy)
	enemy.setup(true)
	Knight.add_target(enemy,.72,2.9)
	add_child(flash)
	flash.omni_range = 5
	flash.light_energy = 0
	var torus := TorusMesh.new()
	torus.inner_radius = 3.55
	torus.outer_radius = 3.7
	torus.ring_segments = 8
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("ff462c")
	torus.material = mat
	ring.mesh = torus
	add_child(ring)
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	for z in [-3200,0,3200]:
		for x in [-3200,0,3200]:
			sites.append(Vector2(x,z) if x!=0 or z!=0 else Vector2(0,30))
	# Cities, caves and castles are placed at level road junctions.
	for r in 9:
		var origin:Vector2 = sites[r] if r!=4 else Vector2.ZERO
		var axis := Vector2(-200,0).rotated((r%4)*PI/2).round()
		var side := Vector2(-axis.y,axis.x)
		locations.append_array([origin+axis,origin-axis-side,origin+side*2])
	atlas.locations = locations
	atlas.quest.connect(track_chapter)
	atlas.names = regions
	atlas.sites = sites
	atlas.allowed = false
	layer.add_child(atlas)
	atlas.travel.connect(travel)
	atlas.waypoint.connect(track_site)
	camera.far = 270
	clouds = preload("res://weather.gd").clouds(camera)
	hud.action.connect(command)
	reset()

	hud.turn.connect(func(delta): 
		if active and not fighting and duel==null: yaw -= delta*.005)
	for point in [Vector3(-23,0,-18),Vector3(21,0,-24),Vector3(-28,0,8)]:
		var orb := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = .27
		mesh.height = .54
		var orb_mat := StandardMaterial3D.new()
		orb_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		orb_mat.albedo_color = Color("a3ffff")
		mesh.material = orb_mat
		orb.mesh = mesh
		add_child(orb)
		orb.position = point+Vector3.UP*1.5
		memories[point] = orb
	for point in [Vector3(0,0,11),Vector3(-12,0,20),Vector3(0,0,30),Vector3(28,0,17)]:
		var marker := Label3D.new()
		marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		marker.font_size = 64
		marker.pixel_size = .009
		marker.modulate = Color("ffe0a2")
		add_child(marker)
		marker.position = point+Vector3.UP*3.8
		markers[point] = marker
	for point in [Vector3(-19,0,15),Vector3(16,0,-19),Vector3(-8,0,-24),Vector3(9,0,-30)]:
		var f := preload("res://foe.gd").new()
		add_child(f)
		f.position = point
		f.setup(foes.size()%2==1)
		Knight.add_target(f)
		foes.append(f)
	add_child(grave)
	grave.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	grave.modulate = Color("ffbd58")
	grave.font_size = 62
	grave.pixel_size = .009
	grave.hide()
	load_progress()
	atlas.visited = visited
	atlas.records = records
	refresh_count()
	terrain.stream(hero.position)
	update_world(0)

func sound(freq:float):
	var stream := AudioStreamWAV.new()
	stream.mix_rate = 16000
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	var bytes := PackedByteArray()
	bytes.resize(22400)
	for i in 11200:
		var t := i/16000.0
		var a := TAU*freq*t
		bytes.encode_s16(i*2,int((sin(a)+.45*sin(a*2.71)+.24*sin(a*4.1))*14000*exp(-7*t)))
	stream.data = bytes
	audio.stream = stream
	audio.play()

func reset():
	hero.animate(0,0,0,false,0,true)
	duel = null
	current = -1
	life = 100
	energy = 100
	guard = 240
	bottles = 3
	attack = 0
	roll = 0
	heal = 0
	wind = -1
	flash.light_energy = 0
	shake = 0
	cooldown = 1
	ring.hide()
	fighting = false
	echo = false
	parry = 0
	timer = 0
	light = 0
	vale.reveal(false)
	yaw = 0
	camera_yaw = 0
	velocity = Vector3.ZERO
	running = 0
	hint_time = 5
	sprint = 0
	slope = 0
	reset_enemies()
	hero.position = spawn_at(checkpoint)
	terrain.stream(hero.position)
	enemy.position = Vector3(0,0,-3)
	hero.rotation = Vector3.ZERO
	enemy.rotation.y = PI
	follow()

func follow():
	var dt := get_physics_process_delta_time()
	var offset:Vector3 = hero.position-(duel.position if duel!=null else enemy.position)
	var goal := atan2(offset.x,offset.z) if fighting or duel!=null else yaw
	camera_yaw = lerp_angle(camera_yaw,goal,1-exp(-dt*14))
	var back := Vector3.BACK.rotated(Vector3.UP,camera_yaw)
	var right := Vector3.UP.cross(back)
	var orbit := 4.65 if fighting or duel!=null else 3.92
	var height := 3.38 if fighting or duel!=null else 2.38 + sprint*.65
	camera.fov = 71.0+running*3.0 if not fighting else 74.0
	camera.position = hero.position + back*orbit + right*.82 - velocity*.045
	camera.position.y += height + shake*.42*sin(shake*108)
	if hero.position.length()>50:
		camera.position.y = maxf(camera.position.y,terrain.height(camera.position.x,camera.position.z)+1.45)
	var ahead := hero.position-back*7
	var rise := terrain.height(ahead.x,ahead.z)-hero.position.y
	slope = lerpf(slope,clampf(rise*.37,-.64,1.35),1-exp(-dt*6))
	for material in [terrain._mat,vale.surface,arena.surface]:
		material.set_shader_parameter("feet",hero.position)
	camera.look_at(hero.position-back*2.5+Vector3.UP*(1.38 if fighting else 1.5+slope)+right*.20)

func face(direction_to_face:Vector3,dt:float):
	if direction_to_face.length_squared()>.0001:
		hero.rotation.y = lerp_angle(hero.rotation.y,atan2(-direction_to_face.x,-direction_to_face.z),1-exp(-dt*22))

func tell(message:String):
	notice = message
	timer = 3.5

func near(x:float,z:float) -> bool:
	return hero.position.distance_to(Vector3(x,0,z))<3.2

func interact():
	if fighting or duel!=null: return
	if current>=0 and in_center():
		examine()
		return
	if site_index>=0:
		attune(site_index)
		return
	if closest!=Vector2.ZERO and not looted.has(closest):
		looted[closest] = true
		var reward := 30 if curse else 15
		souls += reward
		sound(660)
		tell("Fragmento de "+regions[district]+" • +%d almas"%reward)
		save_progress()
		return
	if near(0,11) and not candle:
		candle = true
		tell("Vela de Luto • Ilumine a fenda a leste")
		sound(628)
	elif near(-12,20):
		curse = not curse
		tell("Dívida • inimigo +15% veloz, almas em dobro" if curse else "O sino se cala")
		sound(142)
	elif near(0,30):
		checkpoint = 4
		reset_enemies()
		life = 100
		bottles = 3
		tell("A brasa restaurou sua vida e poções")
		sound(350)
	elif near(28,17) and light>0 and not relic:
		relic = true
		tell("Anel da vigília • +10 de dano pesado")
		sound(770)
	elif near(0,-30):
		if memory_count()==3 and won and not dawn:
			dawn = true
			awaken()
			tell("O sino se cala. Seu irmão enfim se lembra de você.")
			sound(720)
		elif souls>=80 and level<5:
			level += 1
			souls -= 80
			tell("Lâmina +%d • Dano aumentado"%level)
			sound(490)
		else:
			tell("Altar • Reúna as memórias e liberte o Guardião")
	else:
		return
	save_progress()

func abyss(p:Vector3) -> bool:
	return p.x>=15 and p.x<=23 and p.z>=12 and p.z<=22

func explore(step:Vector3):
	var p := (hero.position+step).clamp(Vector3(-5000,0,-5000),Vector3(5000,0,5000))
	for ob in (vale.obstacles if p.length()<61 else []):
		var center := Vector3(ob.x,0,ob.z)
		if p.distance_to(center)<ob.y+.32:
			p = center + center.direction_to(p)*(ob.y+.32)
	if abyss(p) and (light<=0 or p.z<15 or p.z>19):
		return
	if p.length()>45: p = terrain.slide_around(p)
	if current>=0:
		var point:Vector2 = locations[current]
		var base := Vector3(point.x,0,point.y)
		if duel!=null:
			p = base+(p-base).limit_length(9.6)
			var other := Vector3(duel.position.x,0,duel.position.z)
			if p.distance_to(other)<1.55:
				p = other + (p-other).normalized()*1.55
		for obstacle in ruins[point].mesh.solids:
			var center := base+Vector3(obstacle.x,0,obstacle.z)
			if p.distance_to(center)<obstacle.y+.3:
				p = center+center.direction_to(p)*(obstacle.y+.3)
	p.y = terrain.height(p.x,p.z)
	hero.position = p
	if not won and p.length()<8.8:
		fighting = true
		timer = 0
		cooldown = .6
		wind = -1

func update_world(dt:float):
	timer -= dt
	light = maxf(0,light-dt)
	if light==0 and abyss(hero.position):
		hero.position.x = 14.6 if hero.position.x<19 else 23.4
	vale.reveal(light>0)
	var hint := "Catedral ao norte • Arraste a tela para girar"
	if candle: hint = "Sino a oeste • Fenda a leste • Brasa ao sul"
	if relic: hint = "Procure três memórias azuis entre as ruínas" if memories.values().any(func(orb): return orb.visible) else "As três memórias foram reunidas"
	if candle and hero.position.z < -12: hint = "Fortaleza • %d/3 memórias • Forje sua espada no altar"%memory_count()
	if won and memory_count()==3: hint = "Volte ao altar para romper o eclipse"
	if dawn: hint = "O sol voltou a Véspera • Explore o vale livremente"
	if lost>0: hint = "Recupere %d almas antes de cair de novo"%lost
	if fighting: hint = "Apare no último instante • Use Pesado para liberar o Eco"
	if not fighting:
		for point in memories:
			var orb = memories[point]
			if orb.visible and hero.position.distance_to(point)<2:
				orb.hide()
				souls += 50*(2 if curse else 1)
				tell("Memória • "+("Eu toquei o sino." if point.x>0 else "O Guardião era meu irmão." if point.z>0 else "Nossos nomes ainda estão no bronze."))
				save_progress()
				sound(525)
	for point in markers:
		var m = markers[point]
		m.visible = not (point.z==11 and not candle) and not fighting and point.distance_to(hero.position)<27 and camera.position.distance_to(m.position)>7 and not camera.is_position_behind(m.position)
		if point.z==11: m.text = "Catedral" if candle else "Vela de Luto"
		if point.z==20: m.text = "Sino"
		if point.z==30: m.text = "Brasa"
		if point.z==17: m.text = "Relicário" if light>0 and not relic else ""
	hud.context = ""
	if not fighting:
		if near(0,11) and not candle: hud.context = "Pegar vela"
		if near(-12,20):
			hud.context = "Silenciar" if curse else "Tocar sino"
			hint = "Dívida do Sino • 2× almas, inimigo 15% mais rápido"
		if near(0,30): hud.context = "Descansar"
		if near(28,17) and light>0 and not relic: hud.context = "Abrir"
		if near(14,17): hint = "Acenda a vela • Uma poção por 20 segundos de visão"
	if not fighting and near(0,-30):
		hint = "Memórias %d/3 • Cada reforço acrescenta 4 de dano"%memory_count()
		hud.context = "Amanhecer" if won and memory_count()==3 and not dawn else "Forjar • 80 almas" if level<5 and souls>=80 else "Ler altar"
	if lost>0 and hero.position.distance_to(grave.position-Vector3.UP)<2:
		souls += lost
		lost = 0
		grave.hide()
		save_progress()
		tell("Almas recuperadas")
	overworld()
	if site_index>=0: hud.context = "Descansar" if site_index in visited else "Acender farol"
	elif closest!=Vector2.ZERO and not looted.has(closest): hud.context = "Recolher"
	if hero.position.length()>60:
		hint = regions[district]+" • Siga as estradas para correr"
	if current>=0:
		hint = atlas.TITLES[current]
		if duel!=null: hint = ""
		elif in_center():
			if records.has(current): hud.context = "Ler crônica"
			elif current%3==2: hud.context = "Desafiar"
			elif ruins[locations[current]].foe.hp<=0: hud.context = "Investigar"
			else:
				hint = "Derrote a criatura que protege este lugar"
				hint_time = 1
	guide()
	hint_time -= dt
	hud.hint = notice if timer>0 else hint if hint_time>0 or not hud.context.is_empty() or near(14,17) else ""
	hud.can_light = candle and not fighting and duel==null and light<=0
	hud.fighting = fighting or duel!=null
	hud.boss_name = atlas.BOSSES[current/3] if duel!=null else "Guardião do Eclipse"
	hud.info = "%d almas • +%d"%[souls,level] + (" • Dívida" if curse else "") + (" • Eco" if echo else "") + (" • Vela %ds"%ceili(light) if light>0 else "") + (" • Anel" if relic else "")
func movement() -> Vector3:
	return Vector3(hud.movement.x,0,hud.movement.y).rotated(Vector3.UP,camera_yaw).limit_length()

func command(kind:String):
	if kind=="start":
		if not won or life<=0 or not started: reset()
		started = true
		overworld()
		active = true
		atlas.allowed = not fighting
		return
	if atlas.opened or not active or roll>0 or heal>0 or parry>0: return
	if kind=="dodge" and energy>=24 and attack<.23:
		fx.play("roll")
		roll = .44
		energy -= 24
		direction = movement().normalized()
		if direction.is_zero_approx(): direction = hero.basis.z
	elif attack<=0:
		match kind:
			"interact": interact()
			"candle":
				if candle and not fighting and duel==null and light<=0 and bottles>0:
					bottles -= 1
					light = 20
					sound(840)
					tell("A ponte desperta • Procure o relicário a leste")
				elif bottles==0: tell("Sem poções • Retorne à brasa ao sul")
			"attack","heavy":
				heavy = kind=="heavy"
				var cost := 32 if heavy else 18
				if energy>=cost:
					attack = .86 if heavy else .5
					energy -= cost
			"parry":
				if energy>=14 and parry<-.4:
					energy -= 14
					parry = .24
			"heal":
				if life<100 and bottles>0:
					bottles -= 1
					heal = .75

func _physics_process(dt:float):
	atlas.allowed = active and not fighting and duel==null
	if atlas.opened:
		hud._clear_input()
		hud.process_mode = Node.PROCESS_MODE_DISABLED
		hud.hide()
		return
	if not hud.visible:
		hud.process_mode = Node.PROCESS_MODE_INHERIT
		hud.show()
	if not active:
		hero.animate(0,0,0,false,dt,true)
		hero.effects(false,false,false)
		enemy.pose(0,-1,-1,false)
		return
	var motion := movement()
	var old_life := life
	shake = maxf(0,shake-dt)
	roll -= dt
	attack -= dt
	heal -= dt
	parry -= dt
	if heal<=0 and heal+dt>0: life = minf(100,life+48)
	var pace := 1.3 if heal>0 or attack>0 else 4.6 if fighting else 6.5
	var pos := hero.position
	var road := minf(absf(wrapf(pos.x,-100,100)),absf(wrapf(pos.z,-100,100)))<4.5
	var rushing := duel==null and current<0 and pos.length()>64 and motion.length()>.87 and pace>6 and roll<=0 and parry<=0
	sprint = move_toward(sprint,1.0 if rushing else 0.0,dt*1.4)
	if rushing: pace += sprint*(13 if road else 4)
	velocity = velocity.move_toward(motion*pace,dt*(85 if velocity.length()>8 else 42 if motion.is_zero_approx() else 38))
	running = lerpf(running,velocity.length()/6.5,1-exp(-dt*6))
	var step := velocity*dt
	if roll>0:
		step = direction*dt*7.5
		velocity = Vector3.ZERO
		hero.look_at(hero.position+direction)
	elif fighting: face(enemy.position-hero.position,dt)
	elif duel!=null: face(duel.position-hero.position,dt)
	elif motion.length()>.01 and attack<=0: face(motion,dt)
	if attack<=0 and roll<=0 and parry<=0: energy = minf(100,energy+dt*30)
	if fighting: hero.position = (hero.position+step).limit_length(9.45)
	else: explore(step)
	update_world(dt)
	hero.animate(motion.length()*pace,attack,roll,heavy,dt)
	hero.effects(echo,parry>0,heavy and attack>0)
	var warning := ""
	if fighting: warning = combat(dt)
	else:
		enemy.pose(0,-1,-1,false)
		patrol(dt)
		if duel!=null and duel.warning>0:
			warning = "APARE!" if duel.warning<=.24*(1.11 if duel.phase==2 else 1.0)*(1.15 if curse else 1.0) else duel.attack_name
	if life<old_life:
		if not heavy: attack = 0
		hero.stagger()
		fx.strike(hero.position)
		fx.play("hit")
	fx.update(hero,hero.blade_tip,1-attack/(.86 if heavy else .5) if attack>0 else -1,roll>0,echo)
	flash.position = (enemy.position if wind>0 and heal<=0 else hero.position) + Vector3.UP*1.65
	flash.light_color = Color("8fffc5") if heal>0 else Color("ff4422") if wind>0 or shake>.1 else Color("99edff")
	flash.light_energy = 4 if heal>0 else maxf(shake*40,3*(1-wind/duration) if wind>0 else 1 if light>0 else 0)
	follow()
	hud.stats(life/100,energy/100,duel.hp/duel.maximum if duel!=null else guard/240,bottles,warning)

func combat(dt:float) -> String:
	var rage := guard<=120
	var speed := 1.15 if curse else 1.0
	var walking := false
	var forward := hero.position.direction_to(enemy.position)
	var dist := hero.position.distance_to(enemy.position)
	if dist<1.45: hero.position = (enemy.position-forward*1.45).limit_length(9.45)
	var impact := .37 if heavy else .25
	if hero.striking and attack<=impact and attack+dt>impact and dist<3.05:
		guard -= damage()
		enemy.hurt = 1
		if heavy: echo = false
		fx.strike(enemy.position)
		fx.play("hit")
		shake = .08
	cooldown -= dt*speed
	if wind>0:
		wind -= dt*speed
		if wind<=0:
			wind = 0
			cooldown = .97 if rage else 1.4
			if dist<3.65 and roll<=0 and guard>0:
				if parry>0:
					echo = true
					sound(940)
					tell("Eco de Ferro • Ataque pesado carregado")
				else:
					life -= 39 if rage else 32
					shake = .22
					hero.position = (hero.position-forward*.8).limit_length(9.45)
	elif cooldown<=0 and dist<3:
		sweep = rage
		duration = .72 if rage else 1.02
		wind = duration
		sound(105 if rage else 80)
	else:
		wind -= dt*speed
		if cooldown<.5 and dist>2:
			walking = true
			enemy.position = (enemy.position-forward*dt*speed*(3.6 if rage else 2.55)).limit_length(8)
	enemy.look_at(hero.position)
	ring.visible = wind>0
	ring.position = enemy.position + Vector3.UP*.09
	var swing := preload("res://attack_keys.gd").phase_at(wind,duration,-wind)
	enemy.pose(float(walking),swing if wind>-.4 else -1,-1,sweep if wind>-.4 else rage)
	if life<=0 or guard<=0:
		active = false
		ring.hide()
		if guard<=0:
			won = true
			souls += 200 if curse else 100
			enemy.hide()
			fighting = false
			wind = -1
			yaw = camera.rotation.y
			tell("O Guardião descansa • %d almas"%souls)
			save_progress()
		else: death()
		hud.menu("Você caiu" if life<=0 else "Voto cumprido")
	if wind>0: return "APARE!" if wind/speed<.24 else ("Varredura" if sweep else "Golpe do eclipse")
	return "FÚRIA" if rage else ""

func damage() -> int:
	return level*4 + region_count*2 + ((42+(10 if relic else 0)+(38 if echo else 0)) if heavy else 20)

func patrol(dt:float):
	var target = null
	var nearest := 3.1
	var contacts := hero.contact_targets()
	for f in foes:
		if f.hp<=0 or (f.has_meta("lord") and f!=duel): continue
		var dist := hero.position.distance_to(f.position)
		var priority: bool = f in contacts and target not in contacts
		var closer: bool = (f in contacts) == (target in contacts) and dist < nearest
		if dist < 3.1 and (priority or closer):
			nearest = dist
			target = f
		if dist>32: continue
		var hit:int = f.tick(dt,hero.position,1.15 if curse else 1.0)
		if f.has_meta("ruin"): f.position.y = terrain.height(f.position.x,f.position.z)
		if hit>0 and roll<=0:
			if parry>0:
				echo = true
				sound(940)
				tell("Eco de Ferro • Golpe pesado carregado")
			else:
				life -= hit
				shake = .18
				if life<=0:
					death()
					return
	if target==null: return
	if (attack>0 or parry>0) and nearest>.05:
		face(target.position-hero.position,dt)
	var impact := .37 if heavy else .25
	if hero.striking and attack<=impact and attack+dt>impact:
		target.hp -= damage()
		if heavy: echo = false
		fx.strike(target.position)
		fx.play("hit")
		shake = .08
		if target.hp<=0:
			target.hide()
			if target==duel:
				yaw = camera_yaw
				duel = null
				complete_chapter(current)
				return
			if target.has_meta("ruin"): defeated[target.get_meta("ruin")] = true
			var reward := 70 if curse else 35
			souls += reward
			tell("Investigue o centro para revelar a crônica" if current>=0 and not records.has(current) else "+%d almas • Descanse na brasa para renovar o vale"%reward)
			save_progress()
			sound(380)

func death():
	active = false
	lost = souls
	souls = 0
	grave.position = hero.position+Vector3.UP
	if abyss(hero.position): grave.position.x = 14
	grave.visible = lost>0
	grave.text = "◆ %d almas"%lost
	save_progress()
	hud.menu("Você caiu")

func memory_count() -> int:
	var count := 0
	for orb in memories.values():
		if not orb.visible: count+=1
	return count

func guide():
	hud.heading = camera.rotation.y
	var dest := Vector3(0,0,11)
	var name_label := "Vela"
	if lost>0:
		dest = grave.position
		name_label = "Almas"
	elif candle:
		dest = Vector3(0,0,-30)
		name_label = "Altar"
		if souls<80 or level==5 or (won and memory_count()==3 and not dawn):
			var best := INF
			for point in memories:
				var d := hero.position.distance_to(point)
				if memories[point].visible and d<best:
					dest = point
					best = d
					name_label = "Memória"
			if memory_count()==3 and not won:
				dest = Vector3.ZERO
				name_label = "Guardião"
			elif dawn:
				dest = Vector3(0,0,30)
				name_label = "Brasa"
	if mission>=0 and not fighting:
		var dest2:Vector2 = locations[mission]
		dest = Vector3(dest2.x,0,dest2.y)
		name_label = atlas.TITLES[mission]
	elif route>=0 and not fighting:
		var site:Vector2 = sites[route]
		dest = Vector3(site.x,0,site.y)
		name_label = regions[route]
	elif hero.position.length()>80 and lost==0:
		dest = Vector3(closest_road.x,0,closest_road.y)
		name_label = regions[district] if sites.has(closest_road) else "Ruínas"
	hud.destination = "" if fighting and lost==0 else name_label
	hud.objective = Vector2(dest.x-hero.position.x,dest.z-hero.position.z)

func awaken():
	clouds.set_shader_parameter("dawn",1.0)
	var env := get_viewport().world_3d.environment
	if env:
		preload("res://grade.gd").apply(env,true)
		env.fog_light_color = Color("c79e80")
		env.fog_density = .012
		env.ambient_light_energy = .79
		env.sky.sky_material.set_shader_parameter("dawn",1.0)

func save_progress():
	if save_path.is_empty(): return
	var cfg := ConfigFile.new()
	for key in ["souls","level","won","relic","curse","candle","lost","dawn"]:
		cfg.set_value("vale",key,get(key))
	cfg.set_value("vale","grave",grave.position)
	cfg.set_value("world","visited",visited)
	cfg.set_value("world","checkpoint",checkpoint)
	cfg.set_value("world","looted",looted)
	cfg.set_value("world","records",records)
	for point in memories:
		cfg.set_value("memories",str(int(point.x)),memories[point].visible)
	if cfg.save(save_path+".tmp")!=OK or DirAccess.rename_absolute(ProjectSettings.globalize_path(save_path+".tmp"),ProjectSettings.globalize_path(save_path))!=OK:
		tell("Falha ao salvar progresso")

func load_progress():
	var cfg := ConfigFile.new()
	if save_path.is_empty() or cfg.load(save_path)!=OK: return
	for key in ["souls","level","won","relic","curse","candle","lost","dawn"]:
		set(key,cfg.get_value("vale",key,get(key)))
	for point in memories:
		memories[point].visible = cfg.get_value("memories",str(int(point.x)),true)
	visited = cfg.get_value("world","visited",[4])
	checkpoint = cfg.get_value("world","checkpoint",4)
	looted = cfg.get_value("world","looted",{})
	records = cfg.get_value("world","records",{})
	grave.position = cfg.get_value("vale","grave",Vector3.ZERO)
	grave.text = "◆ %d almas"%lost
	grave.visible = lost>0
	enemy.visible = not won
	hud.saved = true
	if dawn: awaken()

var closest_road := Vector2.ZERO

func reset_enemies():
	defeated.clear()
	for f in foes:
		if f.has_meta("chapter") and records.has(f.get_meta("chapter")): continue
		f.revive()

func floor_point(point:Vector2) -> Vector3:
	return Vector3(point.x,terrain.height(point.x,point.y),point.y)

func spawn_at(index:int) -> Vector3:
	if index==4: return Vector3(0,0,26)
	return floor_point(sites[index]+Vector2(0,3))

func attune(index:int):
	if index not in visited:
		visited.append(index)
		souls += 120
		tell("Farol de "+regions[index]+" • +120 almas • %d/9"%visited.size())
	else:
		tell("Santuário • Vida e poções restauradas")
	checkpoint = index
	mission = -1
	route = -1
	life = 100
	bottles = 3
	reset_enemies()
	sound(440)
	save_progress()

func travel(index:int):
	if not active or fighting or duel!=null or index not in visited: return
	if foes.any(func(f): return not f.has_meta("lord") and f.hp>0 and f.position.distance_to(hero.position)<9):
		tell("Afaste-se dos inimigos antes de viajar")
		return
	checkpoint = index
	mission = -1
	route = -1
	hud._clear_input()
	var boss_health := guard
	reset()
	if won: guard = boss_health
	overworld()
	follow()
	save_progress()
	tell(regions[index]+" • Viagem concluída")

func populate(point:Vector2):
	for key in ruins.keys():
		if key.distance_to(point)>160:
			var old = ruins[key]
			if old.foe:
				foes.erase(old.foe)
				old.foe.queue_free()
			old.mesh.queue_free()
			ruins.erase(key)
	var grid := point.snapped(Vector2(200,200))
	for i in range(-1,2):
		for j in range(-1,2):
			var key := grid+Vector2(i,j)*200
			if key==Vector2.ZERO or absf(key.x)>4800 or absf(key.y)>4800: continue
			if key.distance_to(point)>137 or ruins.has(key): continue
			var major := sites.has(key)
			var region:int = terrain.biome(key.x,key.y)
			var chapter := locations.find(key)
			if chapter>=0:
				build_chapter(key,chapter)
				continue
			var mesh := preload("res://landmark.gd").new()
			add_child(mesh)
			mesh.position = floor_point(key)
			mesh.setup(region,not major,key.distance_to(point))
			var foe = null
			if not major:
				var wild := posmod(int(key.x/200)*3+int(key.y/200)*7,5)<2
				foe = Beast.new() if wild else preload("res://foe.gd").new()
				add_child(foe)
				foe.position = floor_point(key+Vector2(0,4))
				if wild: foe.setup(region,false)
				else: foe.setup((int(key.x/200)+int(key.y/200))%2==0)
				Knight.add_target(foe)
				foe.set_meta("ruin",key)
				if defeated.has(key):
					foe.hp = 0
					foe.hide()
				foes.append(foe)
			ruins[key] = {"mesh":mesh,"foe":foe}

func overworld():
	var p := hero.position
	var point := Vector2(p.x,p.z)
	for foe in foes:
		if foe is Beast and foe.visible: foe.update_detail(p.distance_to(foe.position))
	atlas.player = point
	atlas.allowed = active and not fighting and duel==null
	terrain.stream(p)
	var region:int = terrain.biome(p.x,p.z)
	var env := get_viewport().world_3d.environment
	if env:
		env.fog_height = p.y+.27
		var tone := Color(MISTS[region])
		if dawn: tone = tone.lerp(Color("c79e80"),.72)
		env.fog_light_color = env.fog_light_color.lerp(tone,.035)
		env.fog_density = lerpf(env.fog_density,.012 if dawn else .019 if p.length()<75 else .012,.04)
	if district!=region:
		district = region
		tell(regions[region]+" • "+str(visited.size())+"/9 santuários")
	if point.distance_squared_to(last_scan)>36:
		last_scan = point
		populate(point)
		vale.visible = point.length()<205
		arena.visible = point.length()<165
	closest = Vector2.ZERO
	site_index = -1
	var previous := current
	current = -1
	var best := INF
	for key in ruins:
		var dist := point.distance_to(key)
		if not ruins[key].has("chapter"): ruins[key].mesh.update_detail(dist)
		if dist<best and not looted.has(key):
			best = dist
			closest_road = key
		if dist<24 and ruins[key].has("chapter"):
			current = ruins[key].chapter
			if previous!=current:
				tell(atlas.TITLES[current])
			continue
		if dist<4:
			if sites.has(key): site_index = sites.find(key)
			else: closest = key
	if best==INF:
		closest_road = point.snapped(Vector2(200,200)).clamp(Vector2(-4800,-4800),Vector2(4800,4800))
		if looted.has(closest_road): closest_road = sites[district]
		if closest_road==Vector2.ZERO: closest_road = Vector2(0,30)
	if route==4 and near(0,30): route = -1
	if site_index>=0 and route==site_index and site_index in visited: route = -1
	if maxf(absf(p.x),absf(p.z))>=4999 and timer<=0:
		tell("Limite das terras conhecidas")

func track_site(index:int):
	mission = -1
	route = index

func track_chapter(index:int):
	if index<0 or index>=locations.size(): return
	route = -1
	mission = index
	tell("Destino • "+atlas.TITLES[index])

func refresh_count():
	region_count = 0
	for r in 9:
		if records.has(r*3) and records.has(r*3+1) and records.has(r*3+2):
			region_count += 1

func build_chapter(key:Vector2,index:int):
	var biome := floori(index/3.0)
	var kind := index%3
	var place := Domain.new()
	add_child(place)
	place.position = floor_point(key)
	place.setup(biome,kind)
	var monster := Beast.new()
	add_child(monster)
	monster.position = place.position + Vector3.FORWARD*(4.8 if kind==2 else 1.8)
	monster.setup(biome,kind==2)
	Knight.add_target(monster,.9 if kind==2 else .55,2.5 if kind==2 else 1.8)
	monster.set_meta("ruin",key)
	if kind==2: monster.set_meta("lord",index)
	if defeated.has(key) or records.has(index):
		monster.hp = 0
		monster.hide()
	monster.set_meta("chapter",index)
	foes.append(monster)
	ruins[key] = {"mesh":place,"foe":monster,"chapter":index}

func in_center() -> bool:
	return current>=0 and Vector2(hero.position.x,hero.position.z).distance_to(locations[current])<4.8

func examine():
	if records.has(current):
		atlas.read_chapter(current)
		return
	var beast = ruins[locations[current]].foe
	if current%3==2:
		duel = beast
		velocity = Vector3.ZERO
		sprint = 0
		timer = 0
		duel.revive()
		if hero.position.distance_to(duel.position)<2: hero.position = duel.position+Vector3.BACK*2.4
		camera_yaw = atan2(hero.position.x-duel.position.x,hero.position.z-duel.position.z)
		atlas.allowed = false
		sound(128)
	elif beast.hp<=0:
		complete_chapter(current)
	else:
		tell("Derrote a criatura para investigar")

func complete_chapter(index:int):
	if records.has(index): return
	records[index] = true
	var reward := (160 if index%3==2 else 40)*(2 if curse else 1)
	souls += reward
	var previous := region_count
	refresh_count()
	if mission==index: mission = -1
	var message := "Crônica • +%d almas"%reward
	if previous<region_count:
		message = "Crônica completa • +2 de dano permanente"
		life = 100
		bottles = 3
	if records.size()==27: message = "As nove crônicas • +18 de dano total"
	tell(message)
	sound(710)
	save_progress()
	atlas.allowed = true
	atlas.read_chapter(index)
