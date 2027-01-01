extends Node3D
const Keys = preload("res://attack_keys.gd")

const COATS = ["829eb7","90603f","604e94","714437","297763","bf6938","527b45","40384b","572737"]
const EDGES = ["e5ffff","ffe4a1","e6aaff","e5c278","a8ed77","ffd87e","d1dd6c","bab6ce","ff621b"]
const CALLS = ["Presa glacial","Mergulho real","Teia de quartzo","Raízes antigas","Espiral verde","Ferrão solar","Poça de fel","Chuva de penas","Hálito de lava"]
const TIMES = [.74,.97,1.22,1.12,.92,.86,1.34,.93,1.23]
const RADII = [1.48,1.99,1.16,1.72,1.38,1.42,2.13,1.26,1.78]
const X = Vector3.RIGHT
const Y = Vector3.UP
const Z = Vector3.BACK
var hp: float
var maximum: float
var home: Vector3
var audio := AudioStreamPlayer.new()
var phase := 1
var warning := 0.0
var attack_name := ""
var id: int
var major: bool
var flesh: Color
var edge: Color
var shadow: Color
var body := Node3D.new()
var head := Node3D.new()
var tail := Node3D.new()
var legs: Array[Node3D] = []
var wings: Array[Node3D] = []
var bar: Label3D
var sigils: Array[Node3D] = []
var targets: Array[Vector3] = []
var fire := StandardMaterial3D.new()
const Detail = preload("res://detail.gd")
var level := 0
var wolf_meshes := {}
var parts := {}
var rods := []
var feathers := []
var variants := {}
var surfaces := {}
var clock := 0.0
var stride := 0.0
var duration := 0.0
var radius := 0.0
var recovery := 0.0
var flash := 0.0
var height := .86
var turn := 0
var previous := 0.0

func part(parent:Node3D,p:Vector3) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position = p
	return n

func tri(node:Node3D,c:Color,a:Vector3,b:Vector3,d:Vector3):
	if not surfaces.has(node):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_smooth_group(-1)
		surfaces[node] = tool
	var st:SurfaceTool = surfaces[node]
	st.set_color(c)
	preload("res://finish.gd").face(st,4,a,b,d)

func rod(node:Node3D,c:Color,p:Vector3,q:Vector3,r:float,t:float,n:=5):
	rods.append([node,c,p,q,r,t,n])
	_draw_rod(node,c,p,q,r,t,n)

func feather(node:Node3D,c:Color,a:Vector3,b:Vector3,d:Vector3):
	feathers.append([node,c,a,b,d])
	tri(node,c,a,b,d)

func update_detail(distance:float):
	var next := Detail.select(level,distance/(1.65 if major else 1.0),Detail.BEASTS)
	if next==level: return
	level = next
	for piece in wolf_meshes:
		piece.mesh = wolf_meshes[piece][1 if level >= 2 else 0]
	if not variants.has(level):
		for args in rods: _draw_rod.callv(args)
		for args in feathers: tri.callv(args)
		var meshes := {}
		for node in surfaces:
			var st:SurfaceTool = surfaces[node]
			st.generate_normals()
			meshes[node] = st.commit()
		variants[level] = meshes
		surfaces.clear()
	for node in parts:
		parts[node].mesh = variants[level][node]

func _draw_rod(node:Node3D,c:Color,p:Vector3,q:Vector3,r:float,t:float,n:int):
	n = Detail.sides(n,level)
	var axis := p.direction_to(q)
	var u := axis.cross(X if absf(axis.x)<.9 else Z).normalized()
	for i in n:
		var a := u.rotated(axis,TAU*i/n)
		var b := u.rotated(axis,TAU*(i+1)/n)
		if r>0:
			tri(node,c,p+a*r,q+b*t,p+b*r)
			if level<4: tri(node,c,p,p+a*r,p+b*r)
			elif i==1: tri(node,c,p+u*r,p+a*r,p+b*r)
		if t>0:
			tri(node,c,p+a*r,q+a*t,q+b*t)
			if level<4: tri(node,c,q,q+b*t,q+a*t)
			elif i==1: tri(node,c,q+u*t,q+b*t,q+a*t)

func model():
	add_child(body)
	body.scale = Vector3.ONE*(1.68 if major else .93)
	height = [.89,1.27,.57,1.15,.53,.54,.61,1.32,1.14][id]
	body.add_child(head)
	body.add_child(tail)
	head.position = -Z*.65
	tail.position = Z*.57
	var neck:float = [.28,.51,.04,.85,.78,.03,.08,.37,.61][id]
	var skull := Y*neck-Z*.35
	var wide := .54 if id==6 else .31
	if id==0:
		var wolf := preload("res://lobo.glb").instantiate()
		var coat := wolf.get_node("Torso").mesh.surface_get_material(0).duplicate() as StandardMaterial3D
		coat.albedo_color = flesh
		coat.albedo_texture = preload("res://pbr/pele.png")
		coat.roughness = 1.0
		coat.roughness_texture = preload("res://pbr/pele_orm.png")
		coat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		coat.metallic_texture = coat.roughness_texture
		coat.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
		coat.metallic = 1.0
		var far := preload("res://assets/characters/wolf_far.glb").instantiate()
		for piece in wolf.get_children():
			wolf_meshes[piece] = [piece.mesh, far.get_node(NodePath(piece.name)).mesh]
			piece.owner = null
			piece.position = Vector3.ZERO
			wolf.remove_child(piece)
			piece.material_override = coat
			if piece.name == &"Skull":
				head.add_child(piece)
			else:
				body.add_child(piece)
		far.free()
		wolf.free()
		rod(head,shadow,Vector3(0,.29,-.912),Vector3(0,.285,-.99),.111,.068,8)
		for side in [-1,1]:
			var fang := Vector3(side*.102,.212,-.784)
			rod(head,edge,fang,fang-Y*.145+Z*.025,.037,0,6)
	else:
		rod(body,flesh,-Z*.61,Z*.29,.42,.52,8)
		rod(body,shadow,Z*.29,Z*.81,.52,.21,8)
		rod(head,flesh,Vector3.ZERO,skull,.341,.228)
		rod(head,flesh,skull+Z*.21,skull-Z*.19,wide*.83,wide,8)
		rod(head,edge,skull-Z*.19,skull-Z*(.31 if id in [2,3,5,6] else .61),wide*.76,.073)
	var eyes := part(head,skull)
	for side in [-1.0,1.0]:
		var s:Vector3 = X*side
		var eye := s*wide*.72-Z*.16+Y*.105
		rod(eyes,Color.WHITE,eye-s*.093,eye+s*.081,.098,.054)
		if id in [0,3,8]:
			rod(head,edge,skull+s*.17+Y*.16,skull+s*.32+Y*.56+Z*.26,.14,0)
			for j in 4:
				rod(body,edge,s*.26+Z*(j*.18-.55),s*.51+Y*.39+Z*(j*.18-.37),.156,0)
		if id==3:
			var root := skull+s*.167+Y*.23
			rod(head,edge,root,root+s*.74+Y*.86,.08,.034)
			for j in 4:
				var k := root+(s*.174+Y*.206)*j
				rod(head,edge,k,k+Y*.45+s*.047-Z*.16,.065,0)
		if id in [1,7,8]:
			var wing := part(body,s*.26)
			wings.append(wing)
			var bend := s*1.19+Y*.61-Z*.28
			rod(wing,edge,Vector3.ZERO,bend,.136,.08)
			for j in 8:
				var a := bend*(1-j*.12)
				var tip := s*(2.27-.159*j)+Z*(.09+j*.167)+Y*(.87-.172*j)
				feather(wing,shadow,a,tip,a-X*side*.38+Z*.23)
				if id==8:
					feather(wing,edge,bend,tip,tip-s*.155+Z*.181-Y*.18)
				else:
					rod(wing,edge if j%3==0 else flesh,a,tip,.131,0)
		if id in [2,5]:
			var claw := s*.68-Z*.88
			rod(body,flesh,s*.21-Z*.39,claw,.093,.179)
			rod(body,edge,claw,claw-s*.26-Z*.42,.154,0)
			if id==5: rod(body,edge,claw,claw+s*.12-Z*.47,.146,0)
		if id==4:
			rod(head,edge,skull+s*.17,skull+s*.59-Y*.33+Z*.15,.17,0)
			rod(head,shadow,skull+s*.15-Z*.32,skull+s*.19-Y*.24-Z*.41,.048,0)
		if id==6:
			rod(head,edge,skull+s*.23+Y*.25,eye+skull+Y*.36,.18,.08)
		var pairs := 4 if id==2 else 3 if id==5 else 0 if id==4 else 1 if id==7 else 2
		for j in pairs:
			var leg := part(body,s*.277+Z*(j*.82/maxi(1,pairs-1)-.41))
			legs.append(leg)
			var knee := s*(.76 if pairs>2 else .32 if id==6 else .125)+Z*(.21 if j>0 else -.14)
			knee.y = .28 if pairs>2 else -height*.45
			var foot := knee+s*(.32 if pairs>2 else .039)+Z*(.23 if j==0 else -.15)
			foot.y = -height+.065
			rod(leg,flesh,Vector3.ZERO,knee,.249 if id==6 else .137,.103)
			rod(leg,shadow,knee,foot,.103,.04)
			rod(leg,edge,foot,foot-Z*.21,.079,.019)
	if id==5:
		var last := Vector3.ZERO
		for j in 7:
			var end := Y*(1-cos((j+1)*.41))*.82+Z*sin((j+1)*.41)*.82
			rod(tail,flesh,last,end,.155,.111)
			last = end
		rod(tail,edge,last,last-Z*.68-Y*.37,.193,0)
	elif id==4:
		for j in 10:
			var a := TAU*j/10
			var b := TAU*(j+1)/10
			rod(tail,flesh,Vector3(cos(a),-.22,sin(a)),Vector3(cos(b),-.22,sin(b)),.26,.24)
	else:
		rod(tail,flesh,Vector3.ZERO,Z*(1.66 if id==8 else .91)+Y*.21,.269,.016)
	if id in [2,8] or major:
		for i in 7:
			var p := Z*(i*.143-.46)+Y*.33
			rod(body,edge,p,p+Z*.26+Y*(.32+.38*sin(i*.51)),.141,0)
	if major:
		for i in 5:
			var x := (i-2)*.133
			rod(head,Color("ffda73"),skull+Y*.16+X*x,skull+Y*(.78-absf(x))+X*x*1.51,.078,0)
	var surface := preload("res://finish.gd").material()
	variants[0] = {}
	fire.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for node in surfaces:
		var st:SurfaceTool = surfaces[node]
		st.generate_normals()
		var m := MeshInstance3D.new()
		m.mesh = st.commit()
		parts[node] = m
		variants[0][node] = m.mesh
		m.material_override = fire if node==eyes else surface
		node.add_child(m)
	surfaces.clear()

func setup(region:int,boss:bool):
	id = region
	major = boss
	home = position
	maximum = 245+id*18 if major else 52+id*4
	flesh = Color(COATS[id])
	edge = Color(EDGES[id])
	shadow = flesh.darkened(.52)
	model()
	add_child(audio)
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = 12000
	var bytes := PackedByteArray()
	bytes.resize(12000)
	for j in 6000:
		var t := j/12000.0
		var a := TAU*t*(96+31*id)*(1.46-t)
		bytes.encode_s16(j*2,int(5200*(sin(a)+sin(a*1.53)*.62)*sin(PI*t*2)))
	wave.data = bytes
	audio.stream = wave
	if not major:
		bar = Label3D.new()
		add_child(bar)
		bar.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		bar.pixel_size = .006
		bar.font_size = 27
		bar.position.y = height+2
		bar.modulate = Color("ff845c")
	var ring := TorusMesh.new()
	ring.inner_radius = .93
	ring.outer_radius = 1
	ring.rings = 32
	ring.ring_segments = 5
	for i in (6 if major else 1):
		var root := part(self,Vector3.ZERO)
		sigils.append(root)
		for j in 2:
			var m := MeshInstance3D.new()
			m.mesh = ring
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_color = Color("ff2417") if j==0 else edge
			m.material_override = mat
			root.add_child(m)
	revive()

func revive():
	position = home
	hp = maximum
	previous = hp
	phase = 1
	turn = 0
	recovery = .35
	warning = 0
	flash = 0
	audio.stop()
	targets.clear()
	for m in sigils: m.hide()
	show()

func charge(target:Vector3):
	turn += 1
	attack_name = CALLS[id]
	duration = TIMES[id]*(.82 if phase==2 else 1.)
	warning = duration
	radius = RADII[id]*(1.07 if phase==2 else 1.)
	targets.clear()
	targets.append(target)
	var d := position.direction_to(target)
	if d.is_zero_approx(): d = Vector3.FORWARD
	var side := d.cross(Y)
	if major:
		for j in (5 if phase==2 else 2):
			var k := float(j+1)
			var s := 1. if (j+turn)%2==0 else -1.
			var p := target
			match id:
				0: p += d*radius*k*(1 if turn%2 else -1)
				1: p += side*s*radius*ceilf(k*.5)
				2: p += side.rotated(Y,k*TAU/5)*2.2
				3: p += (d+side*s)*ceilf(k*.5)*1.63
				4: p += d.rotated(Y,k*1.63+turn)*(.86+.62*k)
				5: p += d*k*.97+side*s*1.27
				6: p += side.rotated(Y,turn+k*2.4)*3.2
				7: p += side*s*ceilf(k*.5)*1.98-d*1.71
				8: p = position.lerp(target,k/6)
			targets.append(p)
	for i in targets.size():
		var m := sigils[i]
		m.position = basis.inverse()*(targets[i]-position+Y*.1)
		m.scale = Vector3.ONE*radius
		m.get_child(1).scale = Vector3.ONE
		m.show()
	audio.pitch_scale = .82 if major else 1.12
	audio.play()

func tick(dt:float,target:Vector3,speed:float) -> int:
	if hp<=0: return 0
	phase = 2 if major and hp<=maximum*.5 else 1
	var delta := dt*speed*(1.11 if phase==2 else 1.)
	clock += delta
	if hp<previous: flash = .18
	previous = hp
	flash = maxf(0,flash-dt)
	var aim := Vector3(target.x,position.y,target.z)
	var dist := position.distance_to(aim)
	var damage := 0
	var moving := false
	var pull := 0.
	if warning>0:
		warning = maxf(0,warning-delta)
		pull = 1-warning/duration
		for i in targets.size():
			sigils[i].get_child(1).scale = Vector3.ONE*maxf(.02,1-pull)
		if warning==0:
			for p in targets:
				if p.distance_to(aim)<=radius:
					damage = 24+id+phase*2 if major else 13+id
			recovery = 1.2
	elif recovery>0:
		recovery = maxf(0,recovery-delta)
		if recovery<1.02:
			for m in sigils: m.hide()
	else:
		var goal := aim if dist<(13 if major else 8) else home
		if position.distance_to(goal)>.01:
			rotation.y = atan2(position.x-goal.x,position.z-goal.z)
		if dist<=(10. if major and turn%2==0 else 7. if id in [2,6,7,8] else 2.8) or (major and dist<=10 and home.distance_to(position)>5.94):
			charge(aim)
		else:
			var dest := home+(goal-home).limit_length(6.)
			moving = position.distance_to(dest)>.1
			position = position.move_toward(dest,delta*3.48)
	if moving: stride += delta*9
	var key := Keys.sample(Keys.POUNCE,Keys.phase_at(warning,duration,1.2-recovery))
	body.position.y = body.scale.y*(height+.04*sin(clock*4)+key.x)
	body.rotation.x = key.y+flash
	head.rotation.x = key.z
	head.rotation.y = sin(clock*2)*.09
	tail.rotation.y = .28*sin(clock*3)
	for i in wings.size():
		wings[i].rotation.z = (.38*sin(clock*5)+key.w)*(1 if i==0 else -1)
	for i in legs.size():
		legs[i].rotation.x = .48*sin(stride+i*2.54) if moving else 0.
	fire.albedo_color = Color("ff321a") if phase==2 or warning>0 else edge
	if not major:
		bar.visible = dist<12
		var count := clampi(ceili(10*hp/maximum),0,10)
		bar.text = "█".repeat(count)+"░".repeat(10-count)
	return damage
