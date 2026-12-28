extends Node3D

# Indices globais de vértice evitam emendas e independem dos chunks carregados.
const SIZE := 80
const CELLS := 10
const EDGE := 5000
const REACH := 3
const UP := Vector3.UP
const SOIL := [Color("c2d7e4"),Color("6d7583"),Color("584969"),Color("314d41"),Color("526d45"),Color("c89255"),Color("3b554f"),Color("59565c"),Color("442e34")]
const LEAF := [Color("435e63"),Color("3b494a"),Color("7f65aa"),Color("244937"),Color("647c3e"),Color("82793d"),Color("586440"),Color("443d42"),Color("762f28")]
const ROCK := [Color("8ca9be"),Color("848489"),Color("96f9ed"),Color("666c64"),Color("7e8275"),Color("ad6341"),Color("556963"),Color("8e7b74"),Color("f16228")]
const AMPLITUDE := [38.0,92.0,44.0,28.0,22.0,29.0,7.0,40.0,72.0]
var _land := FastNoiseLite.new()
var _detail := FastNoiseLite.new()
var _mat := StandardMaterial3D.new()
var _tiles := {}
var solids := {}
var _queue: Array[Vector2i] = []
var _last := Vector2i(10000,10000)
var _random := RandomNumberGenerator.new()
var _mesh := SurfaceTool.new()

func _init():
	_land.seed = 51721
	_land.frequency = 0.0033
	_land.fractal_octaves = 3
	_detail.seed = 909
	_detail.frequency = 0.019
	_detail.fractal_octaves = 2
	_mat.vertex_color_use_as_albedo = true
	_mat.roughness = 0.92
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

func biome(x: float,z: float) -> int:
	return int(x>=-1666.67)+int(x>=1666.67)+3*(int(z>=-1666.67)+int(z>=1666.67))

# Os dois vértices vizinhos a cada eixo viário definem um caminho de 5 m.
func _coord(i: int) -> float:
	match posmod(i,25):
		1: return i*8.0-5.5
		24: return i*8.0+5.5
	return i*8.0

func _cell(t: float) -> int:
	var i := floori(t/8.0)
	if t<_coord(i): return i-1
	if t>=_coord(i+1): return i+1
	return i

func _sample(x: float,z: float) -> float:
	var radius := maxf(absf(x),absf(z))
	if radius<=56.0: return 0.0
	# Interpola o ganho entre biomas, inclusive nos cruzamentos de quatro regiões.
	var col := int(x>=0)
	var row := int(z>=0)
	var idx := col+row*3
	var a := smoothstep(-190.0,190.0,x+(1666.67 if col==0 else -1666.67))
	var b := smoothstep(-190.0,190.0,z+(1666.67 if row==0 else -1666.67))
	var gain := lerpf(lerpf(AMPLITUDE[idx],AMPLITUDE[idx+1],a),lerpf(AMPLITUDE[idx+3],AMPLITUDE[idx+4],a),b)
	var hills := _land.get_noise_2d(x,z)*gain
	var ridges := _detail.get_noise_2d(x,z)*minf(gain*0.082,3.1)
	# Patamares nas encruzilhadas mantêm as bases dos faróis niveladas.
	var cx := snappedf(x,200.0)
	var cz := snappedf(z,200.0)
	var dx := absf(x-cx)
	var dz := absf(z-cz)
	if maxf(dx,dz)<56.0:
		var t := smoothstep(16.0,56.0,maxf(dx,dz))
		var square: float = _land.get_noise_2d(cx,cz)*AMPLITUDE[biome(cx,cz)]
		hills = lerpf(square,hills,t)
		ridges *= t
	var road := minf(dx,dz)
	return (hills+ridges*smoothstep(0,19,road))*smoothstep(56,190,radius)

func height(x: float,z: float) -> float:
	if maxf(absf(x),absf(z))<=55.0: return 0
	var i := _cell(x)
	var j := _cell(z)
	var x0 := _coord(i)
	var x1 := _coord(i+1)
	var z0 := _coord(j)
	var z1 := _coord(j+1)
	var u := (x-x0)/(x1-x0)
	var v := (z-z0)/(z1-z0)
	# A diagonal vai de (0,0) até (1,1), como em _build.
	var base := _sample(x0,z0)*(1.0-maxf(u,v))+_sample(x1,z1)*minf(u,v)
	if u>v: return base+(u-v)*_sample(x1,z0)
	return base+(v-u)*_sample(x0,z1)

func _face(a: Vector3,b: Vector3,c: Vector3,tint: Color):
	_mesh.set_normal((b-a).cross(c-a).normalized())
	_mesh.set_color(tint)
	_mesh.add_vertex(a)
	_mesh.add_vertex(c)
	_mesh.add_vertex(b)

func _spire(base: Vector3,r: float,h: float,tint: Color,lean: Vector3=Vector3.ZERO,n: int=5):
	var tip := base+UP*h+lean
	var dir := Vector3.RIGHT*r
	for i in n:
		var next := dir.rotated(UP,TAU/n)
		_face(base+dir,base+next,tip,tint)
		dir = next

func _outcrop(origin: Vector3,foot: float,rim: float,h: float,tint: Color,lean: Vector3,peak: float):
	var center := origin+UP*h+lean
	var v := Vector3.RIGHT
	for i in 6:
		var u := v.rotated(UP,TAU/6.0)
		var a := origin+v*foot
		var b := origin+u*foot
		var c := center+u*rim
		var d := center+v*rim
		_face(a,b,c,tint)
		_face(a,c,d,tint)
		_face(d,c,center+UP*peak,tint.lightened(0.08))
		v = u

func _decorate(key: Vector2i):
	_random.seed = 83667+key.x*85127+key.y*732517
	var origin := Vector3(key.x*SIZE,0,key.y*SIZE)
	for i in 62:
		var p := origin+Vector3(_random.randf()*SIZE,0,_random.randf()*SIZE)
		if maxf(absf(p.x),absf(p.z))<48 or maxf(absf(p.x),absf(p.z))>EDGE: continue
		var gap := minf(absf(p.x-snappedf(p.x,200.0)),absf(p.z-snappedf(p.z,200.0)))
		if gap<5.0 or maxf(absf(p.x-snappedf(p.x,200.0)),absf(p.z-snappedf(p.z,200.0)))<16.0: continue
		p.y = height(p.x,p.z)
		var id := biome(p.x,p.z)
		var s := _random.randf_range(0.63,1.58)
		var lean := Vector3(_random.randf_range(-0.55,0.55),0,_random.randf_range(-0.55,0.55))
		var leaf: Color = LEAF[id].lightened(_random.randf()*0.11)
		var rock: Color = ROCK[id]
		if i<8 or (i<30 and id in [0,3,4,6]):
			var width := .33 if id in [0,3,4,6,7] else 1.0 if id in [2,8] else 2.45
			solids[key].append(Vector3(p.x,width*s+.31,p.z))
			match id:
				0,3,4:
					_spire(p-UP*0.38,s*0.39,5.7*s,Color("382823"))
					if id!=0 and i%3==0:
						_outcrop(p+UP*s*2.2,0.4*s,2.1*s,1.86*s,leaf,lean,1.34*s)
						_spire(p+UP*s*3.5-lean*2,1.59*s,s*2.2,leaf.lightened(0.07))
						continue
					for layer in 3:
						var tint := leaf.lightened(layer*0.07)
						if id==0 and layer>0: tint = SOIL[id]
						_spire(p+UP*(1.65+layer*1.18)*s,(1.67-0.32*layer)*s,3.16*s,tint,lean*0.24,6)
				2,8:
					_outcrop(p-UP*0.65,1.17*s,0.81*s,s*4.3,rock.darkened(0.18),lean*2.2,s*1.81)
					_spire(p+Vector3.RIGHT*s-UP*0.4,0.64*s,s*3.8,rock.darkened(0.25),-lean*3)
				6,7:
					_spire(p-UP*0.24,0.29*s,s*5,Color("3a3232"),lean)
					for k in 4:
						_spire(p+lean*0.48+UP*2.2*s,0.17*s,1.5*s,Color("443635"),Vector3.RIGHT.rotated(UP,k*1.57)*1.7)
				5:
					_outcrop(p-UP*1.4,3.4*s,2.1*s,5.2*s,rock,lean,0.15)
					_outcrop(p+Vector3.RIGHT*1.5-UP*0.65,2.3*s,2.0*s,2.5*s,rock.darkened(0.19),lean,0.1)
				_:
					_outcrop(p-UP*1.4,3.04*s,1.31*s,6.2*s,rock,lean*3,4.64*s)
					_spire(p+Vector3.RIGHT*2-UP*0.8,1.65*s,3.2*s,rock.darkened(0.24),lean)
		elif i<37:
			if i%3==0:
				_outcrop(p-UP*0.45,1.31*s,0.78*s,s,rock.darkened(0.15),lean,s*0.64)
			else:
				_spire(p-UP*0.45,1.15*s,1.81*s,rock.darkened(0.19),lean)
		else:
			for j in 4:
				var root := p+Vector3.RIGHT.rotated(UP,j*1.57)*0.29
				_face(root-UP*0.12,root+UP*s*0.67+lean,root+Vector3(0.25,-0.11,0.16),leaf)

func _build(key: Vector2i):
	solids[key] = []
	_mesh.clear()
	_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points := PackedVector3Array()
	for i in CELLS+1:
		var x := _coord(key.x*CELLS+i)
		for j in CELLS+1:
			var z := _coord(key.y*CELLS+j)
			points.append(Vector3(x,_sample(x,z),z))
	for i in CELLS:
		for j in CELLS:
			var k := i*(CELLS+1)+j
			var a := points[k]
			var b := points[k+1]
			var c := points[k+CELLS+2]
			var d := points[k+CELLS+1]
			var mid := (a+c)*0.5
			var radius := maxf(absf(mid.x),absf(mid.z))
			if radius<40 or radius>EDGE: continue
			var id := biome(mid.x,mid.z)
			var west := int(mid.x>=0)
			var north := int(mid.z>=0)
			var base := west+north*3
			var fx := smoothstep(-78,78,mid.x+(1666.67 if west==0 else -1666.67))
			var fz := smoothstep(-78,78,mid.z+(1666.67 if north==0 else -1666.67))
			var tint: Color = SOIL[base].lerp(SOIL[base+1],fx).lerp(SOIL[base+3].lerp(SOIL[base+4],fx),fz)
			var shade := _detail.get_noise_2d(mid.x,mid.z)*0.18
			if minf(absf(mid.x-snappedf(mid.x,200.0)),absf(mid.z-snappedf(mid.z,200.0)))<2.5:
				tint = tint.lerp(Color("967c60"),0.79)
			elif id==8 and shade>0.086:
				tint = Color("923926")
			elif id==6 and shade<0:
				tint = Color("23424c")
			tint = Color("312936").lerp(tint,smoothstep(40,73,radius))
			tint = tint.lightened(shade) if shade>0 else tint.darkened(-shade)
			_face(a,b,c,tint)
			_face(a,c,d,tint)
	_decorate(key)
	var instance := MeshInstance3D.new()
	instance.mesh = _mesh.commit()
	instance.material_override = _mat
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
	_tiles[key] = instance

func stream(p: Vector3):
	var center := Vector2i(floori(p.x/SIZE),floori(p.z/SIZE)).clamp(Vector2i(-63,-63),Vector2i(62,62))
	if center!=_last:
		_last = center
		for old: Vector2i in _tiles.keys():
			var dist := (old-center).abs()
			if maxi(dist.x,dist.y)>REACH:
				_tiles[old].queue_free()
				_tiles.erase(old)
				solids.erase(old)
		_queue.clear()
		for x in range(-REACH,REACH+1):
			for z in range(-REACH,REACH+1):
				var key := center+Vector2i(x,z)
				if key.x< -63 or key.y< -63 or key.x>62 or key.y>62 or _tiles.has(key): continue
				if maxi(absi(x),absi(z))<=1:
					_build(key)
				else:
					_queue.append(key)
		_queue.sort_custom(func(a: Vector2i,b: Vector2i): return a.distance_squared_to(center)>b.distance_squared_to(center))
	if not _queue.is_empty(): _build(_queue.pop_back())

func slide_around(p:Vector3) -> Vector3:
	for x in range(floori((p.x-5)/SIZE),floori((p.x+5)/SIZE)+1):
		for z in range(floori((p.z-5)/SIZE),floori((p.z+5)/SIZE)+1):
			for ob:Vector3 in solids.get(Vector2i(x,z),[]):
				var center := Vector3(ob.x,0,ob.z)
				if p.distance_squared_to(center)<ob.y*ob.y:
					p = center + center.direction_to(p)*ob.y
	return p.clamp(Vector3(-EDGE,0,-EDGE),Vector3(EDGE,0,EDGE))
