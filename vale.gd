extends Node3D
const ROCK := Color("393647")
const STONE := Color("57505e")
const EDGE := Color("8a7980")
const GOLD := Color("c08a57")
const DARK := Color("201d2a")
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

func ground():
	for x in range(-41,41,2):
		for z in range(-40,40,2):
			if x>=15 and x<23 and z>=12 and z<22:
				continue
			var c := Color("312936").lerp(Color("473842"),rng.randf()*0.52)
			slab(Vector3(x,-0.02,z),2,2,c)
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
	for i in 45:
		var p := radial(rng.randf_range(59,78),TAU*i/45,-12)
		course(p,17,0.1,rng.randf_range(21,52),ROCK,6)
	for i in 1400:
		var p := Vector3(rng.randf_range(-40,40),-0.018,rng.randf_range(-40,40))
		if p.length()<12 or (p.x>14 and p.x<24 and p.z>11 and p.z<23):
			continue
		for k in 3:
			var f := p+radial(0.09,k*2)
			tri(f,f+X*0.055,f+UP*rng.randf_range(0.09,0.43)+Z*0.1,Color("8a5550"))
	bake(self,surface)

func trail(a: Vector3,b: Vector3):
	var n := ceili(a.distance_to(b)*1.65)
	for j in n:
		for i in 3:
			var p := a.lerp(b,float(j)/n)+(b-a).normalized().cross(UP)*(i-1)*0.67
			course(p-UP*0.03,0.41,0.39,rng.randf_range(0.035,0.064),STONE.lerp(EDGE,rng.randf()*0.55),6)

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
	hidden_path()
	reveal(false)
	for i in 46:
		var p := radial(rng.randf_range(17,39),rng.randf()*TAU)
		if p.z>9 and p.z<33 and p.x>-16 and p.x<32:
			continue
		grove(p)
	for i in 86:
		var p := radial(rng.randf_range(16,39),rng.randf()*TAU)
		if p.z>9 and p.z<33 and p.x>-16 and p.x<32:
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

func _process(_dt: float):
	var cam := get_viewport().get_camera_3d()
	if cam:
		for tree in trunks:
			var d := tree.global_position-cam.global_position
			tree.visible = d.x*d.x+d.z*d.z>8.0
