extends Node3D

# Masonry and luminous inlays are batched separately.
const STONES = ["849fb4","574857","4e456d","453032","71695c","b47344","33414a","4e454c","332733"]
const TRIMS = ["efffff","c69266","bd95ff","a97948","e2cb90","ffcb78","8c9578","ada09a","9e4932"]
const FIRES = ["82eaff","ffac51","e581ff","c1ff71","ffe482","ffdf69","51ffb1","fff7db","ff480d"]
const Y = Vector3.UP
const X = Vector3.RIGHT
const Z = Vector3.BACK
var stone: Color
var trim: Color
var magic: Color
var dark: Color
var mesh := SurfaceTool.new()
var lights := SurfaceTool.new()
const Detail = preload("res://detail.gd")
var level := -1
var variants := {}
var region_id: int
var small: bool
var seed_value: int
var rng := RandomNumberGenerator.new()

func radial(a: float,r: float,h:=0.0) -> Vector3:
	return Vector3(cos(a)*r,h,sin(a)*r)

func face(a: Vector3,b: Vector3,c: Vector3,tint: Color):
	var st := lights if tint == magic else mesh
	st.set_color(tint)
	st.add_vertex(a)
	st.add_vertex(c)
	st.add_vertex(b)

func rod(p: Vector3,q: Vector3,r: float,t: float,tint: Color,n:=5):
	n = Detail.sides(n,level)
	var axis := p.direction_to(q)
	var ref := Z if absf(axis.z)<.9 else X
	var u := axis.cross(ref).normalized()
	for j in n:
		var a := u.rotated(axis,TAU*j/n)
		var b := u.rotated(axis,TAU*(j+1)/n)
		if r>0:
			face(p+r*a,p+r*b,q+t*b,tint)
			if level<4: face(p,p+r*b,p+r*a,tint)
			elif j==1: face(p+r*u,p+r*b,p+r*a,tint)
		if t>0:
			face(p+r*a,q+t*b,q+t*a,tint)
			if level<4: face(q,q+t*a,q+t*b,tint)
			elif j==1: face(q+t*u,q+t*a,q+t*b,tint)

func ring(p: Vector3,r: float,w: float,tint: Color,vertical:=true):
	var v := Y if vertical else Z
	var steps: int = Detail.RING_STEPS[level]
	for j in steps:
		var a := TAU*j/steps
		var b := TAU*(j+1)/steps
		rod(p+r*(X*cos(a)+v*sin(a)),p+r*(X*cos(b)+v*sin(b)),w,w,tint,4)

func foundation(p: Vector3,r: float,h: float):
	rod(p-Y*7,p+Y*h,r*1.25,r,stone,8)
	rod(p+Y*(h-.24),p+Y*h,r*1.13,r*1.13,trim,8)

func jewel(p: Vector3,r: float):
	rod(p-Y*1.85*r,p,0,r,magic)
	rod(p,p+Y*1.85*r,r,0,magic)

func cache(id: int):
	var style := rng.randi_range(0,3)
	for s in [-1,1]:
		var p: Vector3 = X*s*2.4-Z*1.1
		var h := rng.randf_range(1.7,3.6)
		foundation(p,.54,h)
		if style==0:
			rod(p+Y*h,p+Y*(h+1.8)-X*s*.57,.42,0,trim)
		elif style==1:
			rod(p+Y*h,p+Y*(h+1.4),.23,.23,dark)
			jewel(p+Y*(h+1.42),.23)
		elif style==2:
			rod(p+Y*h,p+Y*4.8,.23,.32,stone)
			rod(p+Y*4.8,Y*5-Z*1.1,.32,.27,trim,4)
		else:
			rod(p+Y*h,p+Y*(h+2.3),.52,0,dark,4)
			face(p+Y*h,p+Y*(h-1.6),p+Y*h-X*s*.8,magic)
	var altar := -Z*2.12
	foundation(altar,.8,.78)
	rod(altar+Y*.78,altar+Y*1.23,.56,.69,dark,6)
	rod(altar+Y*1.23,altar+Y*1.31,.72,.69,trim,6)
	jewel(altar+Y*1.93,.28)
	if id%3==0: ring(altar+Y*1.93,.69,.057,trim)
	for i in 5:
		var p := radial(rng.randf_range(0,TAU),rng.randf_range(3.6,5.3))
		rod(p-Y*2,p+Y*rng.randf_range(.4,1.3),.54,.19,stone,4)

func monument(id: int):
	match id:
		0: # Frost crown
			for i in 12:
				var p := radial(TAU*i/12,6)
				var h := 16.0 if i%2==0 else 8.0
				rod(p-Y*7,p+Y*h,1.19,.34,stone,6)
				rod(p+Y*h,p*1.27+Y*(h+5),.45,0,trim,6)
				rod(p*.85+Y*2,p*.94+Y*h,.11,.06,magic)
			ring(Y*10,6,.45,trim,false)
		1: # Hanging monastery
			for s in [-1,1]:
				var p: Vector3 = X*s*6
				foundation(p,1.7,14)
				rod(p+Y*14,p+Y*21,2.7,0,dark,4)
				face(p+Y*13-Z*1.8,p+Y*4-Z*1.8,p-X*s*2.65+Y*13-Z*1.8,Color("b82936"))
			for j in 3:
				var p := Y*(7+j*2.65)
				rod(p-X*7,p+X*7,.43,.43,trim,4)
				for i in 7:
					rod(p+X*(i-3),p+X*(i-3)+Y*2.46,.23,.17,dark)
				rod(p+Y*2.45,p+Y*4.17,5.8,1.3,stone,4)
		2: # Prism observatory
			for i in 7:
				var p := radial(TAU*i/7,6)
				var q := p*1.4+Y*rng.randf_range(7,15)
				rod(p-Y*8,q,1.1,1.57,stone)
				rod(q,q*1.39,1.57,0,trim)
				rod(q*.89,q*1.25,.46,0,magic)
			for i in 3: ring(Y*(9+3*i),5-i,.17,magic if i==1 else trim,false)
		3: # Intertwined ancient trees
			for i in 5:
				var p := radial(TAU*i/5,6)
				var q := p.rotated(Y,.45)+Y*8
				rod(p-Y*6,q,2,.97,stone,7)
				for j in 4:
					var b := q+radial(j*1.57,5,5+j)
					rod(q,b,.8,.16,trim)
					rod(b-Y,b+Y*3,3.3,.63,Color("315544"),6)
					rod(b-Y,b-Y*(3+j*.72),.065,.025,dark)
					jewel(b-Y*(3+j*.72),.18)
		4: # Open basilica
			for i in 10:
				var p := radial(TAU*i/10,7)
				var q := radial(TAU*(i+.5)/10,6.6,12)
				foundation(p,.76,8.5)
				rod(p+Y*8.5,q,.53,.32,trim)
				rod(radial(TAU*(i+1)/10,7,8.5),q,.53,.32,trim)
				if i%2==0: rod(p+Y*8,p+Y*18,1.04,0,dark)
			ring(Y*12.1,6.6,.34,stone,false)
		5: # Solar gate
			for s in [-1,1]:
				var p: Vector3 = X*s*7
				for j in 5:
					rod(p+Y*(j*2.5-6),p+Y*(j*2.5+2.5),4.64-.53*j,4.39-.53*j,stone,4)
				rod(p+Y*12.5,p+Y*19,2.48,0,trim,4)
				rod(p+Y*4-Z*3,p+Y*13-Z*3,.13,.12,magic,4)
			ring(Y*13,4.26,.53,trim)
			ring(Y*13,3.52,.11,magic)
		6: # Stilted lantern belfries
			for i in 5:
				var p := radial(TAU*i/5,7)
				var h := 6+i*1.72
				for j in 4:
					var a := p+radial(TAU*j/4,1.52)
					rod(a-Y*6,a+Y*(h+3),.26,.16,dark)
				rod(p+Y*h,p+Y*(h+.47),2.32,2.25,trim,6)
				rod(p+Y*(h+3),p+Y*(h+7),2.9,0,stone,6)
				jewel(p+Y*(h+1.73),.66)
		7: # Rib vault
			for j in 7:
				for s in [-1,1]:
					var p: Vector3 = X*s*5+Z*(j-3)*2.5
					var q: Vector3 = p+X*s*1.82+Y*(6+sin(j*.62)*5)
					rod(p-Y*6,q,.93,.6,stone)
					rod(q,q-X*s*5+Y*3,.62,0,trim)
					rod(p+Y*3,p+Y*3-X*s*1.47,.16,.14,trim)
					jewel(p+Y*2.3-X*s*1.47,.31)
		8: # Split caldera
			for i in 10:
				var p := radial(TAU*i/10,7.4)
				var q := p*1.17+Y*rng.randf_range(6,17)
				rod(p-Y*7,q,2.1,1.25,dark,6)
				rod(q,q-p*.62+Y*5,1.27,0,stone,6)
				rod(p*.76-Y*1.3,q*.86,.24,.13,magic,4)
				rod(q+Y*2,q+Y*4-p*.22,.26,0,magic)
	# Suspended beacon above the interaction zone.
	jewel(Y*5.6,.89)
	rod(Y*6.4,Y*44,.16,.045,magic,6)
	ring(Y*5.6,1.51,.14,trim,false)

func setup(region: int,minor: bool,distance:=0.0):
	region_id = region
	small = minor
	seed_value = hash(position)+region
	update_detail(distance)

func update_detail(distance:float):
	var next := Detail.select(level,distance,Detail.SITES)
	if next==level: return
	level = next
	if not variants.has(level):
		_build(region_id,small)
	for i in 2:
		get_child(i).mesh = variants[level][i]

func _build(region:int,minor:bool):
	rng.seed = seed_value
	var pair: Array[ArrayMesh] = []
	stone = Color(STONES[region])
	trim = Color(TRIMS[region])
	magic = Color(FIRES[region])
	dark = stone.darkened(.43)
	for st in [mesh,lights]:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(-1)
	if minor: cache(region)
	else: monument(region)
	for st in [mesh,lights]:
		st.generate_normals()
		pair.append(st.commit())
		st.clear()
		if not variants.is_empty(): continue
		var m := MeshInstance3D.new()
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		if st==lights:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.material_override = mat
		add_child(m)
	variants[level] = pair
