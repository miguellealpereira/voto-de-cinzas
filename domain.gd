extends Node3D

# Cada quarteirão pode desaparecer por inteiro entre a câmera e o herói.
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const STONE := ["8ca6b9","696673","635883","544139","817765","bc7948","436364","534d54","412f3a"]
const METAL := ["e6f6ff","c48247","cab3ff","b09c66","cfb16f","ffe39d","88b394","cfbaa6","a45434"]
const LIGHT := ["8ce7ff","ff9938","e99fff","bdee59","ffd97e","ffed75","56ffb7","fffad9","ff520c"]
var solids: Array[Vector3] = []
var _blocks: Array[Node3D] = []
var _occluders: Array[Vector3] = []
var _rng := RandomNumberGenerator.new()
var _geo := SurfaceTool.new()
var _lit := SurfaceTool.new()
var _mat := ShaderMaterial.new()
var _glow := StandardMaterial3D.new()
var _counts := [0,0]
var stone: Color
var trim: Color
var pulse: Color
var slate: Color
var zone: int
var _building := false

func _vec(a: float,r: float) -> Vector3:
	return X*(cos(a)*r)+Z*(sin(a)*r)

func _tri(a: Vector3,b: Vector3,c: Vector3,color: Color):
	var hot := color==pulse
	var tool := _lit if hot else _geo
	_counts[int(hot)] += 1
	var normal := (b-a).cross(c-a).normalized()
	var masonry := color==stone or color==stone.darkened(.13)
	var dressed := masonry and _building and absf(normal.y)<.1
	tool.set_color(Color(color,.5 if dressed else 0.0 if masonry else 1.0))
	tool.set_normal(normal)
	var across := normal.cross(Y).normalized()
	if dressed and (across.x < -.001 or (absf(across.x)<=.001 and across.z<0)):
		across = -across
	tool.set_tangent(Plane(across if not across.is_zero_approx() else X,-1.0 if dressed and normal.cross(across).y>0 else 1.0))
	for p in [a,c,b]:
		var uv := Vector2(p.dot(across),p.y) if absf(normal.y)<.9 else Vector2(p.x,p.z)
		tool.set_uv(uv*Vector2(.5,-.5) if dressed else uv/2.8)
		tool.add_vertex(p)

func _quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,color: Color):
	_tri(a,b,c,color)
	_tri(a,c,d,color)

func _rod(p: Vector3,q: Vector3,r: float,t: float,col: Color,n:=5):
	var axis := p.direction_to(q)
	var u := axis.cross(X if absf(axis.x)<0.9 else Z).normalized()
	for j in n:
		var v := u.rotated(axis,TAU/n)
		if r>0: _tri(p+u*r,p+v*r,q+v*t,col)
		if t>0:
			_tri(p+u*r,q+v*t,q+u*t,col)
			if axis.y>0.9: _tri(q,q+u*t,q+v*t,col)
		u=v

func _box(p: Vector3,ax: Vector3,az: Vector3,h: float,col: Color):
	_building = true
	var top := Y*h
	var corners := [p-ax-az,p+ax-az,p+ax+az,p-ax+az]
	for i in 4:
		var a: Vector3 = corners[i]
		var b: Vector3 = corners[(i+1)%4]
		_quad(a,a+top,b+top,b,col if i%2==0 else col.darkened(0.13))
	_quad(corners[0]+top,corners[3]+top,corners[2]+top,corners[1]+top,col)
	_building = false

func _gem(p: Vector3,r: float):
	_rod(p-Y*r*1.72,p,0,r,pulse)
	_rod(p,p+Y*r*1.72,r,0,pulse)

func _batch(p:=Vector3.ZERO,r:=0.0):
	var holder: Node3D = self
	if r>0:
		holder = Node3D.new()
		add_child(holder)
		_blocks.append(holder)
		_occluders.append(Vector3(p.x,r,p.z))
		solids.append(Vector3(p.x,r,p.z))
	for i in 2:
		if _counts[i]==0: continue
		var tool := _geo if i==0 else _lit
		var instance := MeshInstance3D.new()
		instance.mesh = tool.commit()
		instance.material_override = _mat if i==0 else _glow
		if i==1: instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(instance)
		tool.clear()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		_counts[i] = 0

# Coroamentos recorrentes identificam cada cultura nas três classes de lugar.
func _crest(p: Vector3,r: float):
	match zone:
		0:
			for i in 3:
				_rod(p+Y*i*r,p+Y*(i+1.65)*r,r*(1.26-0.24*i),0,trim,6)
			for i in 6:
				var v := p+_vec(TAU*i/6,r)
				_rod(v,v-Y*r*(0.46+i%3*0.26),0.13*r,0,trim,4)
		1:
			for j in 3:
				var y := p+Y*j*r
				_rod(y,y+Y*r*0.87,r*(1.75-0.27*j),r*0.42,slate,4)
				_rod(y+Y*r*0.79,y+Y*r*1.03,r*0.48,r*0.47,trim,4)
		2:
			for j in 5:
				var v := _vec(j*TAU/5,r*0.89)
				var tip := p+v*1.53+Y*r*(1.5+j*0.36)
				_rod(p+v*0.61,tip,r*0.31,r*0.24,trim,4)
				_rod(tip,tip+Y*r*0.76,0.24*r,0,pulse,4)
		3:
			for j in 4:
				var q := p+_vec(j*1.57,r*1.16)+Y*r*(1+j*0.33)
				_rod(p,q,r*0.31,0.11*r,slate)
				_rod(q-Y*r*0.49,q+Y*r*0.77,r,0.41*r,Color("41604a"))
		4:
			_rod(p,p+Y*r*3.7,r*1.28,0,slate,8)
			for i in 4:
				var v := p+_vec(TAU*i/4,r)
				_rod(v,v+Y*r*1.8,r*0.22,0,trim)
			_gem(p+Y*r*3.7,r*0.2)
		5:
			_rod(p,p+Y*r*0.52,r*1.23,r*1.23,trim,4)
			_rod(p+Y*r*0.52,p+Y*r*2.16,r*1.2,0,stone,4)
			_gem(p+Y*r*2.36,r*0.34)
		6:
			for side in [-1,1]:
				var base: Vector3 = p+X*r*side*0.8
				_rod(base,base+Y*r*2.47,r*0.14,r*0.09,slate)
			_rod(p+Y*r*2.4,p+Y*r*3.2,r*1.6,0,slate,6)
			_gem(p+Y*r*1.22,0.57*r)
		7,8:
			for s in [-1,1]:
				var v: Vector3 = p+X*s*r*1.25+Y*r*1.33
				_rod(p+X*r*s*0.62,v,r*0.47,r*0.28,slate)
				_rod(v,v+Y*r*1.62-X*s*r*0.48,r*0.29,0,trim if zone==7 else pulse)
			_rod(p,p+Y*r*2.1,r*0.55,0,trim if zone==7 else slate)

func _house(p: Vector3,front: Vector3,h: float,ruin: bool):
	var side := front.cross(Y)
	var eaves := p+Y*h
	_box(p-Y*5,side*1.94,front*1.78,5.4,slate)
	_box(p+Y*0.4,side*1.78,front*1.64,h-0.4,stone)
	_box(eaves,side*1.96,front*1.82,0.18,trim)
	var entrance := p+front*1.67
	_box(entrance,side*0.54,front*0.04,2.2,slate)
	for s in [-1,1]:
		var v: Vector3 = entrance+side*s*1.28
		_box(v+Y*1.18,side*0.29,front*0.06,0.83,slate)
		_quad(v+front*0.08+Y*1.24,v+front*0.08+Y*1.95,v+front*0.08+Y*1.95+side*0.08,v+front*0.08+Y*1.24+side*0.08,pulse)
		var corner: Vector3 = entrance+side*s*1.74
		_rod(corner,corner+Y*h,0.16,0.12,slate,4)
		_rod(corner+Y*2.1,entrance+Y*3.1,0.1,0.12,slate,4)
		if not ruin:
			var peak := eaves+Y*2.32
			_quad(eaves+side*s*2.08-front*2,peak-front*2,peak+front*2,eaves+side*s*2.08+front*2,trim if zone==0 else slate)
			_building = true
			_tri(eaves+front*s*1.86-side*1.92,eaves+front*s*1.86+side*1.92,peak+front*s*1.86,stone)
			_building = false
		else:
			_rod(eaves+side*s*1.34,eaves+Y*_rng.randf_range(1.2,2.72)+side*s*0.64,0.18,0.13,slate,4)
	if not ruin:
		_box(eaves+side*1.18,side*0.32,front*0.28,2.7,stone)
	if h>=5.0:
		_crest(eaves+Y*(0.2 if ruin else 2.3),0.84)
	_batch(p,2.26)

func _city():
	# Duas avenidas e vielas perpendiculares entre as casas.
	for i in 4:
		var out := _vec(PI*0.5*i,1)
		var side := out.cross(Y)
		var shift := 0.64*sin(zone*2.13+i)
		for j in 3:
			var p := out*(5.0+shift)+side*5.0
			if j==1: p+=side*6.49
			if j==2: p+=out*6.49
			if j>0 and (i*3+j+zone)%5==0: continue
			var h := 3.43+float((zone+i+j)%3)*1.46
			_house(p,-out if j<2 else -side,h,(zone+i+j)%4==1)
		var a := out*4.85+side*3.23+Y*3.28
		var b := out*4.85-side*3.23+Y*3.28
		_rod(a,b,0.038,0.038,slate,4)
		for k in 7:
			var point := a.lerp(b,(k+1)/8.0)
			_tri(point-side*0.27,point+side*0.27,point-Y*(0.55+0.22*(k%2)),trim if k%2 else stone)
		_batch()
	for i in 14:
		for s in [-1,1]:
			var v := (i-7)*2.12
			_box(X*v+Z*s*2.4,X*0.96,Z*0.11,0.087,stone)
			_box(Z*v+X*s*2.4,Z*0.96,X*0.11,0.087,stone)
	_batch()

func _cave():
	# Um anel de rocha separado do teto mantém as quatro bocas abertas.
	var cols := 4+zone%3
	for quarter in 4:
		for j in cols:
			var a := quarter*PI*0.5+0.365+j*(PI*0.5-0.73)/(cols-1)
			var p := _vec(a,13.4+0.5*sin(zone+a*5))
			var r := 2.13+0.39*cos(zone+a*3)
			var shoulder := p*1.02+Y*_rng.randf_range(2.3,4.0)
			_rod(p-Y*6,shoulder,r*1.23,r,stone,6)
			_rod(shoulder,p*0.9+Y*8.84,r,r*1.57,slate,6)
			if j==0:
				var pillar := p*0.84+Y*0.91
				_rod(pillar-Y*1.4,pillar,0.63,0.48,trim)
				_gem(pillar+Y*0.72,0.44)
			_batch(p,r)
		var a := PI*0.5*quarter+0.785+0.12*sin(zone+quarter*3.3)
		var p := _vec(a,6.9+cos(zone+quarter)*1.13)
		_rod(p-Y*4,p+Y*1.44,1.72,1.25,stone,7)
		_crest(p+Y*1.44,1.18)
		for j in 6:
			var gem := p+_vec(j*TAU/6,1.26)
			_rod(gem-Y*0.23,gem*1.09+Y*_rng.randf_range(0.71,2.14),0.34,0,trim)
		_batch(p,1.74)
	var vault := Y*7.72
	for i in 32:
		var a := TAU*i/32
		var b := TAU*(i+1)/32
		var u := _vec(a,1)
		var v := _vec(b,1)
		var p := u*15.68+Y*7
		var q := v*15.68+Y*7
		var peak := u*10.1+Y*(10.3+2.64*sin(a*5+zone))
		var next := v*10.1+Y*(10.3+2.64*sin(b*5+zone))
		_tri(vault,p,q,slate)
		_quad(p,q,next,peak,stone)
		_tri(peak,next,Y*12.6,stone.darkened(0.13))
		var tip := u*_rng.randf_range(3.8,14.0)+Y*7.7
		_rod(tip,tip-Y*_rng.randf_range(1.2,2.53),0.68,0,slate)
		if i%4==0:
			_rod(tip,tip-Y*2.84,0.29,0,pulse)
	_batch()
	var light := OmniLight3D.new()
	light.position = Y*4.9
	light.omni_range = 13
	light.light_color = pulse
	light.light_energy = 1.82
	light.distance_fade_enabled = true
	light.distance_fade_begin = 26
	add_child(light)

func _tower(p: Vector3,h: float,r: float):
	var top := p+Y*h
	var n := 6+zone%3
	_rod(p-Y*8,top,r*1.21,r*0.9,stone,n)
	for y in [0.89,3.8,h-0.69,h]:
		var q: Vector3 = p+Y*y
		_rod(q,q+Y*0.35,r*1.09,r*1.19,trim if y==h else slate,n)
	for j in n:
		var a := TAU*j/n
		var u := _vec(a,r)
		var v := u.cross(Y).normalized()
		_box(top+u,v*0.27,u*0.14,1.06,stone)
		var q := p+u*1.17
		_rod(q+Y*1.92,q+Y*3.36,0.065,0.045,pulse,4)
		_rod(q+Y*4.46,q+Y*(h-0.78),0.096,0.052,trim,4)
	_crest(top+Y*0.35,r)
	_batch(p,r*1.15)

func _castle():
	_court()
	for i in 4:
		var out := _vec(PI*0.5*i,1)
		var side := out.cross(Y)
		var span := 4.2+0.53*cos(i*1.23+zone)
		var gate := out*13.18
		for s in [-1,1]:
			var p: Vector3 = gate+side*s*span
			var h := 8.0+((zone+i*2)%5)*1.42
			_tower(p,h,1.49)
			var wall: Vector3 = gate*0.935+side*s*8.7
			var cap := 4.5+sin(zone+i)*1.12
			_box(wall-Y*6,side*3.57,out*0.69,cap+6,stone)
			_box(wall+Y*cap,side*3.69,out*0.86,0.38,slate)
			for j in 6:
				var b := wall+side*(j-2.5)*1.19+Y*cap
				_box(b,side*0.32,out*0.63,1.11,stone)
			var banner := wall-out*0.91+Y*cap
			_quad(banner-side,banner+side,banner+side-Y*2.8,banner-side-Y*2.8,slate)
			_tri(banner+side-Y*2.8,banner-side-Y*2.8,banner-Y*3.71,slate)
			var mark := banner-Y*1.7-out*0.1
			_quad(mark+Y*0.89,mark+side*0.41,mark-Y*0.89,mark-side*0.41,trim)
			_batch(wall,1.15)
			_occluders[-1].y = 3.59
			for j in [-1,1]:
				var solid: Vector3 = wall+side*j*2.17
				solids.append(Vector3(solid.x,1.23,solid.z))
		_tower((out+side)*12.35,12.1+((i+zone)%4)*1.93,2.07)
	for i in 4:
		var out := _vec(PI*0.5*i,1)
		var side := out.cross(Y)
		var span := 4.2+0.53*cos(i*1.23+zone)
		var gate := out*13.18
		var arch := gate+Y*(8.12+zone%3*0.88)
		for s in [-1,1]:
			var p: Vector3 = gate+side*s*span
			var start := p+Y*4.8
			var mid: Vector3 = start-side*s*0.94+Y*2.31
			_rod(start,mid,0.57,0.42,stone,6)
			_rod(mid,arch,0.42,0.52,trim,6)
		_gem(arch-Y*0.64,0.44)
	for j in 64:
		var a := TAU*j/64
		var b := TAU*(j+1)/64
		_quad(_vec(a,9.71)+Y*0.033,_vec(b,9.71)+Y*0.033,_vec(b,9.92)+Y*0.033,_vec(a,9.92)+Y*0.033,trim)

func setup(region: int,kind: int):
	zone = clampi(region,0,8)
	_rng.seed = hash(position)+zone*29+kind
	stone = Color(STONE[zone])
	trim = Color(METAL[zone])
	pulse = Color(LIGHT[zone])
	slate = stone.darkened(0.52)
	_mat.shader = preload("res://shaders/masonry.gdshader")
	_mat.set_shader_parameter("blocks",preload("res://pbr/muralha.png"))
	_mat.set_shader_parameter("wall_color",preload("res://pbr/stone_wall_02_diff.jpg"))
	_mat.set_shader_parameter("wall_normal",preload("res://pbr/stone_wall_02_nor_gl.jpg"))
	_mat.set_shader_parameter("wall_arm",preload("res://pbr/stone_wall_02_arm.jpg"))
	_glow.vertex_color_use_as_albedo = true
	_glow.vertex_color_is_srgb = true
	_glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_geo.begin(Mesh.PRIMITIVE_TRIANGLES)
	_lit.begin(Mesh.PRIMITIVE_TRIANGLES)
	match kind:
		0: _city()
		1: _cave()
		2: _castle()
	# Marcação baixa que não impede a interação nem os golpes.
	for i in 12:
		var v := _vec(TAU*i/12,1.09)+Y*0.036
		var r := v.cross(Y)*0.13
		_tri(v-r,v+r,v*1.34,pulse)
	_batch()

func _process(_dt: float):
	var cam := get_viewport().get_camera_3d()
	if not cam: return
	var eye := to_local(cam.global_position)
	var from := Vector2(eye.x,eye.z)
	if from.length_squared()>26*26:
		if not _near: return
		_near = false
		for block in _blocks: block.visible = true
		return
	_near = true
	var fwd := -cam.global_basis.z
	var target := from+Vector2(fwd.x,fwd.z).normalized()*3.72
	for i in _blocks.size():
		var obstacle := _occluders[i]
		var center := Vector2(obstacle.x,obstacle.z)
		var projection := Geometry2D.get_closest_point_to_segment(center,from,target)
		_blocks[i].visible = center.distance_squared_to(projection)>pow(obstacle.y+0.63,2)

var _near := false

# A silhueta de cada fortaleza conta parte da história de seu guardião.
func _court():
	for i in 4:
		var n := _vec(i*PI*.5,1)
		var t := n.cross(Y)
		var a := n*11.42
		var b := a+Y*5.8
		match zone:
			0: # Dentes de gelo sobre os portões e montes de neve.
				for j in 15:
					var p := a+t*(j-7)*.46+Y*(7.95-.44*absf(j-7))
					_rod(p,p-Y*(.7+.61*absf(sin(j*5.0))),.29,0,trim,5)
				for j in 10:
					var p := a+t*(4+j*.82)
					_rod(p-Y*.2,p+Y*(.64+sin(j*4.0)*.32),1.26,.24,trim,6)
			1: # Travessias de corda partidas nos quatro vãos.
				for s in [-1,1]:
					for j in 11:
						var p:Vector3 = b+t*s*(2+j*.84)+Y*(.21*j)
						_box(p,t*.36,n*1.45,.13,stone)
						_rod(p+Y,p+Y*1.21+t*s*.84,.057,.06,trim)
						_rod(p,p+Y,.068,.05,slate)
			2: # Rosáceas cortadas em quartzo.
				for j in 16:
					var r := t*cos(j*PI/8)+Y*sin(j*PI/8)
					_rod(b+Y+r*1.1,b+Y+r*3,.31,0,pulse if j%2==0 else trim,5)
				_gem(b+Y,.52)
			3: # Raízes atravessando a alvenaria.
				for j in 10:
					var p := a+t*(j+2)
					var q := p+Y*(3.5+sin(j)*2)-n*.55
					_rod(p-Y,q,.63,.28,Color("44301e"))
					_rod(q,q+Y*1.4-t*2,.36,.08,Color("51391c"))
					_rod(q+Y,q+Y*2.75,1.6,.12,Color("36533d"))
			4: # Aqueduto rompido, fonte e canais azuis.
				for j in 7:
					var p := a+t*(4.9+j*.92)
					_rod(p,p+Y*3.32,.33,.29,trim)
					_rod(p+Y*3.32,p+Y*3.32+t*.94,.42,.42,stone)
					if j%2==0: _rod(p-n*.5,p-n*.5+Y*3.32,.065,.15,pulse)
				_quad(a+t*4,a+t*10,a+t*10-n,a+t*4-n,trim)
			5: # Pirâmides nos cantos.
				for j in 6:
					var p := a+t*9+Y*(j*.75)
					_box(p,n*(1.8-.25*j),t*(2.5-.31*j),.76,stone if j%2 else trim)
				_gem(a+t*9+Y*5,.6)
			6: # Bosque de fungos luminosos.
				for j in 12:
					var p := a+t*(j*.65+3.5)
					var q := p+Y*(1.1+1.3*sin(j)*sin(j))
					_rod(p,q,.18,.09,trim)
					_rod(q,q+Y*.48,.63,0,pulse,7)
			7: # Páginas suspensas nos fios do correio.
				for j in 3:
					var p := b+Y*j*.55-n*.5
					_rod(p-t*6,p+t*6,.035,.035,trim)
					for k in 13:
						var q := p+t*(k-6)*.92
						_quad(q,q+t*.37,q+t*.41-Y*.52-n*.15,q-Y*.48-n*.15,trim)
			8: # Fornalhas com correntes de metal fundido.
				for j in 4:
					var p := a+t*(4+j*2.1)
					_rod(p-Y,p+Y*1.9,1,.65,slate)
					_rod(p+Y*1.91,p+Y*(3.18+sin(j)*.6),.51,0,pulse)
					for k in 4:
						var q := p+Y*1.9+_vec(k*PI/2,.38)
						_rod(q,q+Y*1.07,.09,.06,trim)
		_batch()
