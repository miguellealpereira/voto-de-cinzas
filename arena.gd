extends Node3D

# Each bay is a baked surface so an entire buttress can be hidden at once.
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
var bays: Array[Node3D] = []
var flames: Array[Node3D] = []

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

func pavement():
	course(Vector3(0,-0.42,0),11.5,11.5,0.398,DARK,96)
	for i in 13:
		var r := 0.8*i+0.012
		var count := 8+4*i
		var offset := rng.randf()
		for j in count:
			var a := TAU*(j+offset)/count
			var b := a+TAU/count-0.017/(r+0.5)
			var col := STONE.lerp(ROCK,rng.randf())
			quad(radial(r,a),radial(r,b),radial(r+0.776,b),radial(r+0.776,a),col)
	for r in [1.6,3.12,3.2,8.82,9.52,9.62,10.0]:
		for j in 96:
			var a := j*TAU/96
			var b := (j+1)*TAU/96
			quad(radial(r,a,0.009),radial(r,b,0.009),radial(r+0.04,b,0.009),radial(r+0.04,a,0.009),GOLD)
	for j in 48:
		var a := j*TAU/48
		quad(radial(8.87,a,0.01),radial(9.2,a+0.021,0.01),radial(9.46,a,0.01),radial(9.2,a-0.021,0.01),GOLD)
		if j%4==0:
			quad(radial(1.65,a,0.01),radial(3.22,a+0.063,0.01),radial(6.5,a,0.01),radial(3.22,a-0.063,0.01),GOLD)
	bake(self,surface)

func bay(index: int):
	var root := Node3D.new()
	root.rotation.y = TAU*index/14.0
	root.position = root.basis*Vector3(0,0,-12)
	add_child(root)
	bays.append(root)
	var base := Vector3(-2.74,0,0)
	var ruined := index in [2,5,8,12]
	var h := 3.4 if ruined else rng.randf_range(7.0,11.0)
	course(base,0.76,0.63,0.8,ROCK)
	course(base+UP*0.8,0.5,0.43,h,STONE)
	for k in 5:
		var p := base+radial(0.44,k*TAU/5)
		course(p,0.14,0.09,h+0.9,EDGE,5)
		course(p+UP*(h+0.9),0.16,0,1.3,STONE,5)
	for y in [0.7,1.0,3.7,h+0.8]:
		course(base+UP*y,0.64,0.71,0.2,EDGE)
	course(base+UP*(h+1),0.6,0,3.7,DARK)
	for s in [-1.0,1.0]:
		var prev := Vector3(2.74*s,4,0)
		for i in range(1,4 if ruined else 10):
			var f := i/9.0
			var v := Vector3(2.74*s*(1.0-f*f),4+3.8*f,0)
			var edge := Vector3(0.43*s,0.58,0)
			quad(prev,v,v+edge,prev+edge,ROCK if i%2 else STONE)
			quad(prev,v,v+Vector3.BACK*0.31,prev+Vector3.BACK*0.31,EDGE)
			prev = v
	if index%2==1 and index!=7 and not ruined:
		for s in [-1.0,1.0]:
			quad(Vector3(0,7,0),Vector3(0.81*s,7,0),Vector3(0.81*s,2.3,0),Vector3(0,1.4,0.12),CLOTH)
			tri(Vector3(0,5.7,0.16),Vector3(0.32*s,4.6,0.16),Vector3(0,2.8,0.16),GOLD)
	for i in 18:
		var x := rng.randf_range(-2.6,2.6)
		if index in [0,7] and absf(x)<1.75:
			continue
		if index==7 and absf(x)<1.6: x=2.1
		course(Vector3(x,-0.15,rng.randf_range(-0.8,0.7)),rng.randf_range(0.3,0.72),0.14,rng.randf_range(0.3,0.95),ROCK,5)
	var bowl := base+Vector3(0,0,1.12)
	course(bowl,0.24,0.16,1.12,DARK)
	course(bowl+UP*1.12,0.16,0.48,0.38,GOLD)
	bake(root,surface)
	var flame := Node3D.new()
	root.add_child(flame)
	flame.position = bowl+UP*1.48
	flames.append(flame)
	for i in 7:
		course(radial(0.19,i*TAU/7),0.14,0,rng.randf_range(0.3,0.84),Color("ff6021"),5)
	course(Vector3.ZERO,0.18,0,1.04,Color("ffdf7b"),6)
	bake(flame,fire)

func atmosphere():
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.radiance_size = Sky.RADIANCE_SIZE_32
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """
shader_type sky;
uniform float dawn = 0.0;
void sky(){
	vec3 d = EYEDIR;
	float r = distance(d, normalize(vec3(0.0,0.155,-1.0)));
	vec3 skycol = mix(vec3(0.56,0.23,0.16),vec3(0.037,0.028,0.081),smoothstep(-0.16,0.51,d.y));
	float veil = sin(10.0*d.x + 7.0*d.z + 2.8*sin(7.0*d.z) + 2.0*d.y);
	skycol += vec3(0.045,0.21,0.24) * smoothstep(-0.05,0.8,-d.z) * exp(-abs(d.y-0.38-veil*0.08)*6.0);
	skycol += vec3(1.0,0.27,0.09)*(exp(-r*7.0)+1.6*exp(-abs(r-0.108)*110.0));
	COLOR = mix(vec3(0.046,0.021,0.045),skycol,smoothstep(0.1,0.108,r));
	COLOR = mix(COLOR,mix(vec3(1.0,0.69,0.35),vec3(0.13,0.38,0.61),smoothstep(0.0,0.63,d.y))+vec3(1.0,0.89,0.52)*exp(-r*13.0),dawn);
}
"""
	env.sky.sky_material = mat
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b3b6df")
	env.ambient_light_energy = 0.68
	env.fog_enabled = true
	env.fog_light_color = Color("806179")
	env.fog_height = 0.27
	env.fog_height_density = 0.075
	env.fog_density = 0.019
	env.fog_sky_affect = 0.08
	world.environment = env
	add_child(world)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-34,168,0)
	rim.light_color = Color("ffab76")
	rim.light_energy = 1.85
	add_child(rim)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-48,-37,0)
	moon.light_color = Color("c1dfff")
	moon.light_energy = 0.94
	add_child(moon)

func _ready():
	rng.seed = 459
	surface.vertex_color_use_as_albedo = true
	surface.cull_mode = BaseMaterial3D.CULL_DISABLED
	fire.vertex_color_use_as_albedo = true
	fire.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	atmosphere()
	pavement()
	for i in 14:
		bay(i)
	for i in 110:
		var p := radial(rng.randf_range(60,78),rng.randf()*TAU,-13)
		var h := rng.randf_range(9,20)
		course(p,2.6,1.3,h,DARK,6)
		course(p+UP*h,1.36,0,rng.randf_range(2,7),DARK,6)
	bake(self,surface)

func _process(_delta: float):
	var cam := get_viewport().get_camera_3d()
	if not cam:
		return
	var tick := Time.get_ticks_msec()*0.009
	for i in bays.size():
		var pos := bays[i].global_position-cam.global_position
		pos.y = 0
		bays[i].visible = pos.length_squared()>40.0
		flames[i].scale.y = 0.92+0.17*sin(tick+i*3.6)+0.12*cos(tick*2.87+i)
