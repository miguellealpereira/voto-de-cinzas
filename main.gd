extends Node3D

const Actor = preload("res://actor.gd")
var hero := Actor.new()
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
var wind := 0.0
var duration := 1.0
var direction := Vector3.ZERO
var shake := 0.0
var flash := OmniLight3D.new()

func _ready():
	add_child(camera)
	add_child(preload("res://arena.gd").new())
	for actor in [hero,enemy]:
		add_child(actor)
		actor.setup(actor == enemy)
		var shadow := MeshInstance3D.new()
		var disk := CylinderMesh.new()
		disk.height = .01
		disk.top_radius = .82 if actor == enemy else .53
		disk.bottom_radius = disk.top_radius
		var ink := StandardMaterial3D.new()
		ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ink.albedo_color = Color(0.03,0.01,0.07,0.52)
		shadow.mesh = disk
		shadow.material_override = ink
		shadow.position.y = .035
		actor.add_child(shadow)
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
	hud.action.connect(command)
	reset()

func reset():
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
	hero.position = Vector3(0,0,4)
	enemy.position = Vector3(0,0,-3)
	hero.look_at(enemy.position)
	enemy.look_at(hero.position)
	follow()

func camera_right(back:Vector3) -> Vector3:
	return Vector3.UP.cross(back)

func follow():
	var back := enemy.position.direction_to(hero.position)
	camera.position = hero.position + back*4.65 + camera_right(back)*.85 + Vector3.UP*(3.4+shake*sin(shake*108))
	camera.look_at(hero.position-back*2.5+Vector3.UP*1.38)

func movement() -> Vector3:
	return (camera.basis.x*hud.movement.x + camera.basis.z.slide(Vector3.UP).normalized()*hud.movement.y).limit_length()

func command(kind:String):
	if kind == "start":
		reset()
		active = true
		return
	if not active or roll>0 or heal>0:
		return
	if kind == "dodge" and energy>=24 and attack<0.23:
		roll = .44
		energy -= 24
		direction = movement().normalized()
		if direction.is_zero_approx():
			direction = enemy.position.direction_to(hero.position)
	elif kind == "attack" and attack<=0 and energy>=18:
		energy -= 18
		attack = .5
	elif kind == "heal" and life<100 and bottles>0 and attack<=0:
		bottles -= 1
		heal = .75

func _physics_process(dt:float):
	if not active:
		hero.pose(0,-1,-1,false)
		enemy.pose(0,-1,-1,false)
		return
	var rage := guard<=120
	var motion := movement()
	var forward := hero.position.direction_to(enemy.position)
	var walking := false
	shake = maxf(0,shake-dt)
	roll -= dt
	attack -= dt
	heal -= dt
	cooldown -= dt
	if heal<=0 and heal+dt>0:
		life = minf(100,life+48)
	if roll>0:
		hero.position += direction*dt*7.5
		hero.look_at(hero.position+direction)
	else:
		hero.look_at(enemy.position)
		hero.position += motion*dt*(1.3 if heal>0 or attack>0 else 4.6)
		if attack<=0:
			energy = minf(100,energy+dt*30)
	hero.position = hero.position.limit_length(9.45)
	var dist := hero.position.distance_to(enemy.position)
	if dist<1.45:
		hero.position = (enemy.position-forward*1.45).limit_length(9.45)
	if attack<=.25 and attack+dt>.25 and dist<3.05:
		guard -= 20
		shake = .08
	if wind>0:
		wind -= dt
		if wind<=0:
			cooldown = .97 if rage else 1.4
			if dist<3.65 and roll<=0 and guard>0:
				life -= 39 if rage else 32
				shake = .22
				hero.position = (hero.position-forward*.8).limit_length(9.45)
	elif cooldown<=0 and dist<3:
		duration = .72 if rage else 1.02
		wind = duration
	elif cooldown<.5 and dist>2:
		walking = true
		enemy.position = (enemy.position-forward*dt*(3.6 if rage else 2.55)).limit_length(8)
	enemy.look_at(hero.position)
	ring.visible = wind>0
	ring.position = enemy.position + Vector3.UP*.09
	var warning := "FÚRIA" if rage else ""
	if heal>0:
		warning = "Curando…"
	if wind>0:
		warning = "ESQUIVE!" if wind<.4 else "Golpe do eclipse"
	hero.pose(motion.length(),1-attack/.5 if attack>0 else -1,1-roll/.44 if roll>0 else -1,false)
	var swing := .5*(1-wind/duration) if wind>0 else clampf(.5+(-wind)*1.6,0,1)
	enemy.pose(float(walking),swing if wind>0 or cooldown>.55 else -1,-1,rage)
	if wind<=0:
		wind -= dt
	flash.position = (enemy.position if wind>0 and heal<=0 else hero.position) + Vector3.UP*1.65 + forward*.65
	flash.light_color = Color("8fffc5") if heal>0 else Color("ff4422") if wind>0 or shake>.1 else Color("ffcf83")
	flash.light_energy = 4 if heal>0 else maxf(shake*40,3*(1-wind/duration) if wind>0 else 0)
	follow()
	hud.stats(life/100,energy/100,guard/240,bottles,warning)
	if life<=0 or guard<=0:
		active = false
		ring.hide()
		hud.menu("Você caiu" if life<=0 else "Voto cumprido")
