extends Node3D
const Keys = preload("res://attack_keys.gd")

var hp: float
var home: Vector3
var ranged := false
var maximum := 60.0
var body := Node3D.new()
var arm := Node3D.new()
var legs: Array[Node3D] = []
var mark := Node3D.new()
var pulse := MeshInstance3D.new()
var bar := Label3D.new()
var audio := AudioStreamPlayer.new()
var warning := 0.0
var rest := 0.0
var duration := .84
var radius := 2.35
var clock := 0.0
var aim := Vector3.ZERO
var stride := 0.0
var geometry := SurfaceTool.new()
const BLACK = "17121e"
const BRASS = "e2a352"
const IRON = "6f6875"

static var shared_parts := {}

func bake(parent: Node3D):
	var key := Vector2i(int(ranged), 0 if parent == body else (1 if parent == arm else 2))
	var m := MeshInstance3D.new()
	if not shared_parts.has(key):
		geometry.generate_normals()
		var mesh := geometry.commit()
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.vertex_color_is_srgb = true
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh.surface_set_material(0, material)
		shared_parts[key] = mesh
	m.mesh = shared_parts[key]
	parent.add_child(m)
	geometry.clear()
	geometry.begin(Mesh.PRIMITIVE_TRIANGLES)
	geometry.set_smooth_group(-1)

func band(x: float,y: float,z: float,h: float,r: float,t: float,color: String,depth:=1.0,lean:=0.0):
	var p := Vector3(x,y,z)
	var q := p+Vector3(lean,h,0)
	geometry.set_color(Color(color))
	for i in 8:
		var a := TAU*i/8
		var b := TAU*(i+1)/8
		var u := Vector3(sin(a),0,-depth*cos(a))
		var v := Vector3(sin(b),0,-depth*cos(b))
		for point in [p,p+r*v,p+r*u,p+r*u,p+r*v,q+t*v,q+t*v,q+t*u,p+r*u,q,q+t*u,q+t*v]:
			geometry.add_vertex(point)

func build():
	geometry.begin(Mesh.PRIMITIVE_TRIANGLES)
	geometry.set_smooth_group(-1)
	add_child(body)
	body.add_child(arm)
	arm.position = Vector3(-.345,1.41,0)
	var fabric := "6f398e" if ranged else "903027"
	band(0,.15 if ranged else .61,0,.89 if ranged else .43,.46,.21,fabric,.85)
	band(0,.14 if ranged else .59,0,.058,.475,.45,BRASS,.85)
	band(0,.93,0,.55,.19,.355,BLACK,.77)
	for i in 4:
		band(0,1+i*.106,0,.09,.24+.03*i,.205+.03*i,fabric if ranged else IRON,.82)
	band(0,1.445,0,.11,.37,.27,BRASS,.77)
	band(0,1.53,0,.29,.18,.22,BLACK)
	band(0,1.68,-.17,.043,.14,.132,"ff5312",.44)
	band(0,1.72,0,.068,.236,.22,BRASS)
	if ranged:
		# Veiled bell-shaped hood, twin censers and a violet mantle.
		band(0,1.78,0,.48,.28,.019,fabric,1.0,.17)
		for s in [-1,1]:
			band(.2*s,1.76,.047,.29,.075,.008,BRASS,1.0,.18*s)
			band(.31*s,.39,.195,.998,.175,.068,BLACK,.6)
	else:
		band(0,1.78,0,.19,.224,.045,IRON)
		band(0,1.91,0,.25,.061,.012,fabric,2.5)
		band(0,1.52,-.21,.25,.012,.039,BRASS)
		for s in [-1,1]:
			band(.29*s,1.38,0,.27,.175,.016,IRON,1.2,.127*s)
	band(.354,.77,0,.65,.105,.15,BLACK)
	band(.354,.71,0,.29,.119,.12,BRASS)
	bake(body)
	if not ranged:
		for s in [-1,1]:
			var leg := Node3D.new()
			body.add_child(leg)
			leg.position = Vector3(s*.19,.79,0)
			legs.append(leg)
			band(0,-.78,0,.79,.11,.135,BLACK)
			band(0,-.68,0,.36,.1,.15,IRON)
			band(0,-.79,-.05,.14,.152,.11,BLACK,1.49)
			bake(leg)
	band(0,-.64,0,.66,.094,.123,BLACK)
	band(0,-.63,0,.29,.104,.129,IRON)
	band(0,-.6,-.07,1.73,.037,.041,BRASS)
	if ranged:
		band(0,.62,-.07,.15,.254,.18,BRASS)
		band(0,.77,-.07,.29,.18,.132,"aa5832")
		band(0,1.06,-.07,.087,.132,.04,BRASS)
		band(0,.525,-.07,.092,.055,.041,"ff7935")
	else:
		band(0,.6,-.07,.34,.15,.16,IRON)
		for s in [-1,1]:
			band(s*.11,.53,-.07,.49,.088,.125,IRON,.57,s*.102)
		band(0,.93,-.07,.36,.094,.004,BRASS)
	bake(arm)

func setup(is_ranged: bool):
	home = position
	ranged = is_ranged
	maximum = 44 if ranged else 64
	radius = 1.94 if ranged else 2.43
	duration = 1.17 if ranged else .84
	build()
	add_child(bar)
	bar.position.y = 2.72
	bar.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bar.pixel_size = .006
	bar.font_size = 27
	bar.modulate = Color("ff6b55")
	add_child(mark)
	for ring in [MeshInstance3D.new(),pulse]:
		var t := TorusMesh.new()
		t.inner_radius = radius-.095
		t.outer_radius = radius
		t.rings = 36
		t.ring_segments = 6
		ring.mesh = t
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color("ff3929" if ring!=pulse else "ff995f")
		ring.material_override = m
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mark.add_child(ring)
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = 16000
	var samples := PackedByteArray()
	samples.resize(12800)
	var frequency := 685 if ranged else 230
	for j in 6400:
		var t := j/16000.0
		var a := t*TAU*frequency
		samples.encode_s16(2*j,int(4800*(sin(a)+.46*sin(a*2.17))*exp(-10*t)))
	wave.data = samples
	audio.stream = wave
	add_child(audio)
	revive()

func revive():
	position = home
	hp = maximum
	rest = 0
	warning = 0
	visible = true
	mark.hide()
	bar.hide()
	audio.stop()

func safe(p: Vector3) -> bool:
	return p.length()>=11.15 and absf(p.x)<5000 and absf(p.z)<5000 and not (p.x>14.6 and p.x<23.4 and p.z>11.6 and p.z<22.4)

func tick(dt: float,target: Vector3,speed: float) -> int:
	if hp<=0: return 0
	var elapsed := dt*speed
	clock += elapsed
	var distance := position.distance_to(target)
	var damage := 0
	var moving := false
	var engaged := distance<9.0 and target.length()>10.9
	var charge := 0.0
	if warning>0:
		warning = maxf(0,warning-elapsed)
		charge = 1-warning/duration
		pulse.scale = Vector3.ONE*maxf(.03,1-charge)
		if warning<=0:
			if target.distance_to(aim)<=radius:
				damage = 21 if ranged else 17
			rest = 1.28
	elif rest>0:
		rest = maxf(0,rest-elapsed)
		pulse.scale = Vector3.ONE*(.97+2*(1.28-rest))
		if rest<1.13: mark.hide()
	else:
		var goal := target if engaged else home
		if position.distance_to(goal)>.01:
			rotation.y = atan2(position.x-goal.x,position.z-goal.z)
		if engaged and distance< (7.7 if ranged else 2.05):
			warning = duration
			aim = target if ranged else position
			mark.position = basis.inverse()*(aim-position)
			mark.position.y = .095
			mark.show()
			pulse.scale = Vector3.ONE
			audio.play()
		else:
			var dest := home+(goal-home).limit_length(6)
			var next := position.move_toward(dest,elapsed*(1.75 if ranged else 2.45))
			if safe(next) and next!=position:
				moving = true
				position = next
	if moving: stride += elapsed*8
	body.position.y = .18+.097*sin(clock*3) if ranged else .042*absf(sin(stride))
	var time := Keys.phase_at(warning,duration,1.28-rest)
	var key := Keys.sample(Keys.BELL if ranged else Keys.SENTINEL,time)
	body.rotation = Vector3(key.x,key.y,0)
	arm.rotation = Vector3(key.z,0,key.w)
	if not ranged:
		legs[0].rotation.x = .54*sin(stride) if moving else 0.0
		legs[1].rotation.x = -legs[0].rotation.x
	bar.visible = distance<11
	var filled := clampi(ceili(10*hp/maximum),0,10)
	var caption := ("Sineira" if ranged else "Sentinela")+"\n"+"█".repeat(filled)+"░".repeat(10-filled)
	if bar.text!=caption: bar.text = caption
	return damage
