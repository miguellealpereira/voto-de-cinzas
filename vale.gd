extends Node3D
const ROCK := Color("2b3544")
const STONE := Color("495a65")
const EDGE := Color("889196")
const GOLD := Color("c08a57")
const DARK := Color("171d25")
const CLOTH := Color("881c30")
const UP := Vector3.UP
var rng := RandomNumberGenerator.new()
var st := SurfaceTool.new()
var surface := StandardMaterial3D.new()
var fire := StandardMaterial3D.new()
func tri(a: Vector3,b: Vector3,c: Vector3,col: Color):
	st.set_color(col)
	st.set_normal((b-a).cross(c-a).normalized())
	st.add_vertex(a)
	st.add_vertex(c)
	st.add_vertex(b)

func quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,col: Color):
	tri(a,b,c,col)
	tri(a,c,d,col)

func radial(r: float,a: float,y: float=0.0) -> Vector3:
	return Vector3(sin(a)*r,y,-cos(a)*r)

func course(p: Vector3,r: float,t: float,h: float,col: Color,n: int=8):
	for i in n:
		var a := TAU*i/n
		var b := TAU*(i+1)/n
		var u := p+UP*h
		quad(p+radial(r,a),u+radial(t,a),u+radial(t,b),p+radial(r,b),col)
		if t>0.0:
			tri(u,u+radial(t,b),u+radial(t,a),col)

func bake(parent: Node3D,mat: Material):
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	st.clear()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

var obstacles: Array[Vector3] = []
var secret := Node3D.new()
var trunks: Array[Node3D] = []
const WOOD := Color("35232d")
const ICE := Color("95fcff")
const HOT := Color("ff933f")
const X := Vector3.RIGHT
const Z := Vector3.BACK

func reveal(on: bool):
	secret.visible = on

func slab(p: Vector3, w: float, d: float, color: Color):
	quad(p,p+Z*d,p+X*w+Z*d,p+X*w,color)

func branch(a: Vector3,b: Vector3,r: float,t: float,col: Color):
	var axis := (b-a).normalized()
	var normal := axis.cross(Z).normalized()
	for i in 5:
		var u := normal.rotated(axis,TAU*i/5)
		var v := normal.rotated(axis,TAU*(i+1)/5)
		quad(a+r*u,a+r*v,b+t*v,b+t*u,col)

func grove(p: Vector3):
	var root := Node3D.new()
	add_child(root)
	root.position = p
	trunks.append(root)
	obstacles.append(Vector3(p.x,0.42,p.z))
	var h := rng.randf_range(3,7)
	var fork := radial(0.5,rng.randf()*TAU,h*0.53)
	branch(Vector3.ZERO,fork,0.41,0.24,WOOD)
	for j in 6:
		var a := j*2.39
		branch(radial(0.92,a),UP*0.65,0.05,0.23,WOOD)
		var end := fork+radial(rng.randf_range(0.3,1.8),a,h*rng.randf_range(0.14,0.39))
		branch(fork,end,0.19,0.075,WOOD)
		for signum in [-1,1]:
			branch(end,end+radial(0.78,a+signum,1.2),0.09,0.005,WOOD)
	bake(root,surface)

var weather := FastNoiseLite.new()
var detail := RandomNumberGenerator.new()

func loam(p: Vector3):
	var moss := clampf(0.42+weather.get_noise_2d(p.x,p.z)*1.2,0,1)
	var tint := Color("1b2230").lerp(Color("394937"),moss)
	st.set_color(tint.lightened(detail.randf()*0.038))
	st.set_normal(UP)
	st.add_vertex(p)

func ground():
	detail.seed = 204
	weather.seed = 371
	weather.frequency = 0.23
	weather.fractal_octaves = 3
	for x in range(-41,41):
		for z in range(-40,40):
			if x>=15 and x<23 and z>=12 and z<22:
				continue
			var a := Vector3(x,-0.02,z)
			loam(a)
			loam(a+X)
			loam(a+Z)
			loam(a+Z)
			loam(a+X)
			loam(a+Z+X)
	var r := Vector3(15,-0.02,12)
	for offset in [Vector3.ZERO,8*X+10*Z]:
		var a: Vector3 = r+offset
		var scale_dir := 1 if offset==Vector3.ZERO else -1
		for step in [8*X,10*Z]:
			var b: Vector3 = a+step*scale_dir
			quad(a,b,b-UP*12,a-UP*12,DARK)
			for i in 9:
				course(a.lerp(b,i/9.0)-UP*7,0.64,0.26,rng.randf_range(4.5,7.15),ROCK,5)
	slab(r-UP*12,8,10,Color.BLACK)
	# Continuous ridgelines with different frequencies and depths.
	for layer in 2:
		var last := Vector3.ZERO
		for i in 321:
			var angle := TAU*i/320
			var ridge := radial(11,angle)
			var height := 6.0+layer*6+weather.get_noise_2d(ridge.x+layer*30,ridge.z)*15
			height += weather.get_noise_2d(ridge.x*6,ridge.z*6)*4
			var summit := radial(61+layer*15+height*.55,angle,height)
			if i>0:
				quad(last-UP*(last.y+10),last,summit,summit-UP*(height+10),DARK)
			last = summit
	bake(self,surface)

# Worn slate, laid in broken runs with narrow seams and cleft faces.
func trail(a: Vector3,b: Vector3):
	var axis := (b-a).normalized()
	var side := axis.cross(UP)
	var n := ceili(a.distance_to(b)*1.62)
	for j in n:
		var spine := a.lerp(b,float(j)/n)+side*sin(j*0.68)*0.11
		for i in range(-1,2):
			if detail.randf() < 0.045+absf(i)*0.14:
				continue
			var p := spine+side*(i*0.65+detail.randf_range(-0.08,0.08))+axis*detail.randf_range(-0.12,0.12)
			var h := detail.randf_range(0.001,0.026)
			var radius := detail.randf_range(0.31,0.43)
			var tint := Color("344048").lerp(Color("686f70"),detail.randf())
			var start := detail.randf()
			var prev := p+radial(radius,start)
			for k in range(1,7):
				var curr := p+radial(radius*(1.0 if k==6 else detail.randf_range(0.72,1.18)),start+k*TAU/6)
				tri(p+UP*h,curr+UP*h,prev+UP*h,tint)
				quad(prev-UP*0.02,curr-UP*0.02,curr+UP*h,prev+UP*h,ROCK)
				prev = curr
			if detail.randf()<0.28:
				var edge := p+UP*(h+0.002)
				tri(edge,edge+axis*0.28,edge+side*0.034,DARK)
				tri(edge,edge+side*0.034,edge+side*0.16-axis*0.19,DARK)

func roadside(p: Vector3) -> bool:
	if absf(p.x)<1.25 and p.z>10 and p.z<31:
		return true
	if p.x>-13 and p.x<0 and absf(p.z-24-p.x/3.0)<1.3:
		return true
	if p.x>0 and p.x<14 and absf(p.z-21+p.x*0.308)<1.3:
		return true
	for road in ROUTES:
		if p.distance_squared_to(Geometry3D.get_closest_point_to_segment(p,road[0],road[1]))<1.55:
			return true
	return false

func tuft(p: Vector3):
	var h := detail.randf_range(0.15,0.52)
	var dry := detail.randf()<0.23
	var tint := Color("ac8f5a") if dry else Color("617953")
	for k in 6:
		var spread := radial(detail.randf_range(0.06,0.2),k*2.4)
		var base := p+spread
		var w := spread.cross(UP).normalized()*detail.randf_range(0.018,0.055)
		var tip := base+UP*h*detail.randf_range(0.45,1.1)+spread*0.8+X*0.06
		tri(base-w,base+w,tip,tint.darkened(detail.randf()*0.48))
		if k==0 and dry:
			tri(tip-w*0.5,tip+w*0.5,tip+UP*0.11,Color("cfb57b"))

func undergrowth():
	# Batches have independent bounds so distant ground cover can be culled.
	for x in range(-40,40,16):
		for z in range(-40,40,16):
			var populated := false
			for k in 102:
				var p := Vector3(x+detail.randf()*16,-0.018,z+detail.randf()*16)
				if p.length()<11.4 or (p.x>14.3 and p.x<24 and p.z>11 and p.z<23):
					continue
				if roadside(p):
					continue
				populated = true
				if k%4==0:
					var scale_r := detail.randf_range(0.06,0.24)
					course(p,scale_r,scale_r*0.35,scale_r*0.73,STONE.lerp(ROCK,detail.randf()),4)
				elif weather.get_noise_2d(p.x,p.z)>-0.22:
					tuft(p)
					tuft(p+radial(0.39,k))
					tuft(p+radial(0.59,k+1))
				for j in 3:
					var q := p+radial(0.5,j*2)
					var axis := radial(detail.randf_range(0.07,0.27),detail.randf()*TAU)
					tri(q,q+axis,q+axis.cross(UP)*0.54+UP*0.036,Color("665039") if j==0 else ROCK)
			if populated:
				bake(self,surface)
				var batch := get_child(-1) as MeshInstance3D
				batch.visibility_range_end = 36
				batch.visibility_range_end_margin = 3

# Swords left by the fallen, bound with strips of the keeper's banner.
func memorials():
	var lights: Array[Vector3] = []
	for origin in [Vector3(-2.8,0,21.1),Vector3(3.2,0,23),Vector3(-3,0,15),Vector3(2.8,0,13),Vector3(-5.4,0,-25),Vector3(5.7,0,-28)]:
		for i in 3:
			var p: Vector3 = origin+radial(i*0.45,i*2.3)
			var h := detail.randf_range(0.64,1.37)
			var guard := p+UP*h+X*detail.randf_range(-0.37,0.37)
			course(p,0.38,0.17,0.17,ROCK,5)
			branch(p,guard,0.055,0.086,EDGE)
			branch(guard-X*0.31,guard+X*0.31,0.047,0.047,GOLD)
			branch(guard,guard+UP*0.35,0.046,0.035,WOOD)
			course(guard+UP*0.35,0.077,0.043,0.11,GOLD,5)
			var end := guard+X*0.62-UP*0.45+Z*0.14
			quad(guard,guard+X*0.23,end,end-X*0.12,CLOTH)
			tri(end-X*0.12,end,end+X*0.32-UP*0.26,CLOTH)
			var wax := p+Z*0.38
			course(wax,0.052,0.046,0.25,Color("e2c090"),5)
			lights.append(wax+UP*0.25)
			for j in 9:
				tuft(p+radial(0.68,j*2.4))
	bake(self,surface)
	for p in lights:
		course(p,0.048,0,0.17,Color("ffd57a"),5)
	bake(self,fire)

func landmarks():
	var p := Vector3(-12,0,20)
	for s in [-1,1]:
		var q: Vector3 = p+X*s*1.44
		course(q,0.49,0.42,0.53,STONE)
		course(q+UP*0.53,0.29,0.22,3.6,ROCK)
		course(q+UP*4.13,0.44,0,1.09,GOLD)
		obstacles.append(Vector3(q.x,0.45,q.z))
	branch(p-X*1.85+UP*3.9,p+X*1.85+UP*3.9,0.23,0.23,WOOD)
	course(p+UP*1.22,0.18,0.14,0.8,GOLD)
	course(p+UP*1.53,1.01,0.95,0.19,GOLD,16)
	course(p+UP*1.72,0.95,0.66,0.41,Color("885031"),16)
	course(p+UP*2.13,0.66,0.57,1.08,GOLD,16)
	course(p+UP*3.21,0.57,0.15,0.31,Color("885031"),16)
	course(p+UP*3.52,0.15,0.15,0.42,GOLD)
	var brazier := Z*30
	course(brazier,1.17,0.92,0.27,STONE)
	course(brazier+UP*0.27,0.45,0.87,0.43,GOLD)
	var candle := Z*11
	course(candle,0.35,0.21,0.66,STONE)
	course(candle+UP*0.66,0.21,0.2,0.72,Color("f4dcba"))
	bake(self,surface)
	for i in 12:
		course(brazier+UP*0.69+radial(0.42,TAU*i/12),0.23,0,rng.randf_range(0.49,1.49),HOT,5)
	course(brazier+UP*0.69,0.46,0,1.32,Color("fff6a4"))
	course(candle+UP*1.38,0.13,0,0.47,HOT)
	course(p+UP*2.21,0.68,0.68,0.05,HOT,16)
	bake(self,fire)

func hidden_path():
	add_child(secret)
	for i in 12:
		slab(Vector3(15+i*2.0/3,0,15),0.63,4,Color("426d84"))
	var p := Vector3(28,0,17)
	course(p,1.35,1.22,0.23,STONE)
	course(p+UP*0.23,0.81,0.44,0.89,GOLD)
	course(p+UP*1.12,0.44,0.91,0.3,EDGE)
	bake(secret,surface)
	for z in [15.05,18.89]:
		slab(Vector3(15,0.01,z),8,0.06,ICE)
	for i in 12:
		slab(Vector3(15+i*2.0/3,0.01,16.7),0.04,0.6,ICE)
	course(p+UP*1.6,0.01,0.49,0.81,ICE,5)
	course(p+UP*2.41,0.49,0,0.61,Color("deffff"),5)
	bake(secret,fire)

func _ready():
	rng.seed = 751
	surface.vertex_color_use_as_albedo = true
	surface.metallic_specular = .09
	surface.roughness = .94
	surface.cull_mode = BaseMaterial3D.CULL_DISABLED
	fire.vertex_color_use_as_albedo = true
	fire.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	ground()
	trail(Z*11.6,Z*30)
	trail(Z*24,Vector3(-12,0,20))
	trail(Z*21,Vector3(13,0,17))
	trail(Vector3(23.5,0,17),Vector3(28,0,17))
	landmarks()
	northern_keep()
	hidden_path()
	reveal(false)
	for i in 46:
		var p := radial(rng.randf_range(17,39),rng.randf()*TAU)
		if protected_area(p):
			continue
		grove(p)
	for i in 86:
		var p := radial(rng.randf_range(16,39),rng.randf()*TAU)
		if protected_area(p):
			continue
		var r := rng.randf_range(0.52,1.43)
		obstacles.append(Vector3(p.x,r,p.z))
		course(p,r,r*0.58,rng.randf_range(0.55,1.5),ROCK,5)
		if i%4==0:
			course(p+UP*0.6,0.42,0.36,rng.randf_range(2,5.7),STONE)
	for side in [-1,1]:
		for i in 13:
			var p := Vector3(side*rng.randf_range(3,9),0,rng.randf_range(26.5,38))
			var top := p+Vector3(rng.randf_range(-0.29,0.29),rng.randf_range(0.87,1.65),0)
			branch(p,top,0.145,0.109,STONE)
			branch(top-UP*0.36-X*0.35,top-UP*0.36+X*0.35,0.12,0.12,STONE)
			course(p,0.55,0.37,0.21,ROCK)
			obstacles.append(Vector3(p.x,0.25,p.z))
	bake(self,surface)
	undergrowth()
	memorials()

func _process(_dt: float):
	var cam := get_viewport().get_camera_3d()
	if cam:
		for tree in trunks:
			var d := tree.global_position-cam.global_position
			tree.visible = d.x*d.x+d.z*d.z>8.0
		for turret in towers:
			var d := turret.global_position-cam.global_position
			turret.visible = d.x*d.x+d.z*d.z>32.0
		var tick := Time.get_ticks_msec()*0.001
		seal.position.y = 1.8+0.13*sin(2.4*tick)
		seal.rotation.y = tick*0.8
		ghost.light_energy = 2.6+0.5*sin(4*tick)

var towers: Array[Node3D] = []
var seal := Node3D.new()
var ghost := OmniLight3D.new()
const ROUTES = [
	[Vector3(0,0,-11.6),Vector3(0,0,-30)],
	[Vector3(-12,0,20),Vector3(-12,0,17)],
	[Vector3(-12,0,17),Vector3(-28,0,8)],
	[Vector3(-28,0,8),Vector3(-23,0,-18)],
	[Vector3(-23,0,-18),Vector3(-15,0,-25)],
	[Vector3(-15,0,-25),Vector3(-8,0,-24)],
	[Vector3(-8,0,-24),Vector3(0,0,-30)],
	[Vector3(0,0,-30),Vector3(9,0,-30)],
	[Vector3(9,0,-30),Vector3(21,0,-24)],
	[Vector3(21,0,-24),Vector3(16,0,-19)],
	[Vector3(16,0,-19),Vector3(14,0,0)],
	[Vector3(14,0,0),Vector3(13,0,17)]
]

func protected_area(p: Vector3) -> bool:
	if p.z>9 and p.z<33 and p.x>-16 and p.x<32:
		return true
	if absf(p.x)<15 and p.z<-14:
		return true
	for road in ROUTES:
		if p.distance_to(Geometry3D.get_closest_point_to_segment(p,road[0],road[1]))<3.6:
			return true
	return false

func turret_at(p: Vector3,h: float,ruined: bool):
	var tower := Node3D.new()
	tower.position = p
	add_child(tower)
	towers.append(tower)
	obstacles.append(Vector3(p.x,1.35,p.z))
	course(Vector3.ZERO,1.52,1.17,1.2,STONE)
	course(UP*1.2,1.18,1.02,h-1.2,ROCK)
	for y in [1.2,4.9,h-0.8,h-0.28]:
		course(UP*y,1.36,1.51,0.28,EDGE)
	for k in 8:
		var dir := radial(1,TAU*k/8)
		var anchor := dir*1.12
		course(anchor,0.29,0.18,h-0.2,STONE,5)
		var crenel_h := rng.randf_range(0.13,1.52) if ruined else 1.01
		course(anchor+UP*h,0.41,0.34,crenel_h,STONE,4)
		if not ruined:
			course(anchor+UP*(h+1.01),0.29,0,1.65,DARK,5)
	if not ruined:
		course(UP*h,1.19,0.05,6.6,DARK)
		course(UP*(h+6.2),0.14,0,1.86,GOLD)
		for j in 4:
			course(UP*(h+j*1.3),1.28-j*0.23,1.23-j*0.23,0.19,STONE)
	for j in 6:
		var foot := radial(1.34,rng.randf()*TAU)
		course(foot,0.41,0.23,rng.randf_range(0.19,0.82),ROCK,5)
	bake(tower,surface)
	for k in 8:
		var dir := radial(1,TAU*(k+0.5)/8)
		var tangent := dir.cross(UP)*0.12
		var bottom := dir*1.115+UP*2.01
		quad(bottom-tangent,bottom+tangent,bottom+tangent+UP*1.82,bottom-tangent+UP*1.82,ICE)
		tri(bottom-tangent+UP*1.82,bottom+tangent+UP*1.82,bottom+UP*2.38,ICE)
	bake(tower,fire)

func high_arch(a: Vector3,b: Vector3,broken: bool):
	var center := (a+b)*0.5
	for end in [a,b]:
		var ray: Vector3 = end-center
		var dir := ray.normalized()
		var depth := dir.cross(UP)*0.68
		var prev: Vector3 = end+UP*5
		for i in range(1,5 if broken else 11):
			var u := i/10.0
			var next := center+ray*(1-u*u)+UP*(5+u*5.7)
			var top := dir*0.74+UP*1.05
			quad(prev,next,next+top,prev+top,STONE if i%2 else ROCK)
			quad(prev,next,next+depth,prev+depth,EDGE)
			quad(prev+depth,next+depth,next+depth+top,prev+depth+top,STONE)
			quad(prev+top,next+top,next+top+depth,prev+top+depth,ROCK)
			prev = next

func northern_keep():
	for road in ROUTES:
		trail(road[0],road[1])
	var altar := Vector3(0,0,-30)
	for z in [-36,-21]:
		for i in 3:
			var a := Vector3(-12+i*8,0,z)
			high_arch(a,a+X*8,z==-21 and i==0)
	for s in [-1,1]:
		high_arch(Vector3(s*12,0,-36),Vector3(s*12,0,-21),s==1)
		var p := Vector3(s*2.28,0,-32.1)
		course(p,0.47,0.39,2.9,STONE)
		course(p+UP*2.9,0.46,0,1.41,GOLD)
		obstacles.append(Vector3(p.x,0.46,p.z))
		for k in 5:
			var light_pos := Vector3(s*2,0,-13.7-3*k)
			course(light_pos,0.32,0.21,0.69,STONE)
			course(light_pos+UP*0.69,0.21,0.44,0.24,GOLD)
			obstacles.append(Vector3(light_pos.x,0.24,light_pos.z))
	course(altar,1.57,1.49,0.18,EDGE,12)
	course(altar+UP*0.18,0.78,0.51,0.63,ROCK)
	course(altar+UP*0.81,0.57,1.05,0.24,GOLD)
	bake(self,surface)
	for s in [-1,1]:
		turret_at(Vector3(12*s,0,-36),13,s==1)
		turret_at(Vector3(4*s,0,-36),17.2,false)
		turret_at(Vector3(12*s,0,-21),8.3,s==-1)
		turret_at(Vector3(4*s,0,-21),11.1,false)
	for s in [-1,1]:
		for k in 5:
			var p := Vector3(s*2,0.92,-13.7-3*k)
			course(p,0.24,0.015,0.52,ICE)
	for j in 32:
		var a := j*TAU/32
		var b := a+0.15
		quad(altar+radial(2.35,a,0.083),altar+radial(2.35,b,0.083),altar+radial(2.44,b,0.083),altar+radial(2.44,a,0.083),ICE)
	bake(self,fire)
	add_child(seal)
	seal.position = altar+UP*1.8
	course(-UP*0.62,0.01,0.39,0.62,ICE,4)
	course(Vector3.ZERO,0.39,0,0.66,Color("f5faff"),4)
	for j in 18:
		var p := radial(0.68,TAU*j/18,rng.randf_range(-0.46,0.46))
		course(p,0.036,0,0.13,ICE,4)
	bake(seal,fire)
	add_child(ghost)
	ghost.position = altar+UP*2.6
	ghost.light_color = ICE
	ghost.omni_range = 7.5
	ghost.distance_fade_enabled = true
	ghost.distance_fade_begin = 22
