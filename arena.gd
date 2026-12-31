extends Node3D

# Each bay is a baked surface so an entire buttress can be hidden at once.
const ROCK := Color("273742")
const STONE := Color("50616a")
const EDGE := Color("829196")
const GOLD := Color("947245")
const DARK := Color("0b131b")
const CLOTH := Color("721724")
const UP := Vector3.UP
var rng := RandomNumberGenerator.new()
var st := SurfaceTool.new()
var surface := preload("res://weather.gd").surface(.78)
var fire := StandardMaterial3D.new()
var bays: Array[Node3D] = []

var halo := QuadMesh.new()
var fires: Array[CPUParticles3D] = []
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
	if parent==self or mat==fire:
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
			var col := STONE.lerp(ROCK,0.18+0.74*rng.randf())
			if rng.randf()<0.18:
				var fissure := a+(b-a)*rng.randf_range(0.25,0.73)
				var v := radial(r+0.49,fissure+0.052/(r+0.6),0.003)
				tri(radial(r,fissure,0.003),v,v+Vector3(0.024,0,0.021),DARK)
				tri(v,v+Vector3(0.024,0,0.021),radial(r+0.77,fissure,0.003),DARK)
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
			var trim := Vector3(0.08*s,0.14,0)
			var lip := Vector3.BACK*0.31
			quad(prev+lip,v+lip,v+lip+trim,prev+lip+trim,EDGE)
			quad(prev+lip+trim,v+lip+trim,v+lip+edge,prev+lip+edge,ROCK)
			quad(prev+edge,v+edge,v+edge+lip,prev+edge+lip,STONE)
			prev = v
	if not ruined:
		for i in 16:
			var a := TAU*i/16
			var b := TAU*(i+1)/16
			var center := UP*6.23+Vector3.BACK*0.16
			var d := Vector3(cos(a),sin(a),0)
			var e := Vector3(cos(b),sin(b),0)
			quad(center+d*0.73,center+e*0.73,center+e*0.88,center+d*0.88,EDGE)
			if i%2==0:
				tri(center+e*0.17,center+d*0.73,center+d*0.73+e*0.12,STONE)
		course(UP*8.1,0.42,0.27,0.49,STONE)
		course(UP*8.59,0.29,0,1.87,DARK,6)
	if index%2==1 and index!=7 and not ruined:
		for s in [-1.0,1.0]:
			quad(Vector3(0,5.4,0),Vector3(0.72*s,5.4,0),Vector3(0.81*s,2.3,0),Vector3(0,1.4,0.12),CLOTH)
			tri(Vector3(0,5.2,0.16),Vector3(0.32*s,4.6,0.16),Vector3(0,2.8,0.16),GOLD)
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
	var embers := preload("res://sparks.gd").new()
	embers.position = bowl+UP*1.92
	root.add_child(embers)
	fires.append(embers)
	for i in 7:
		course(radial(0.19,i*TAU/7),0.14,0,rng.randf_range(0.3,0.84),Color("ff6021"),5)
	course(Vector3.ZERO,0.18,0,1.04,Color("ffdf7b"),6)
	bake(flame,fire)
	var shine := MeshInstance3D.new()
	shine.mesh = halo
	shine.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shine.position.y = 0.42
	flame.add_child(shine)
	if index%2==0:
		var torch := OmniLight3D.new()
		torch.position = bowl+UP*2.12
		torch.omni_range = 5.9
		torch.light_color = Color("ff853b")
		torch.light_energy = 5.1
		torch.distance_fade_enabled = true
		torch.distance_fade_begin = 15
		torch.distance_fade_length = 5
		root.add_child(torch)

func atmosphere():
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.radiance_size = Sky.RADIANCE_SIZE_128
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """
shader_type sky;
uniform float dawn = 0.0;
uniform sampler2D panorama : repeat_enable, filter_linear;
void sky(){
	vec3 d = EYEDIR;
	vec2 uv = vec2(0.5+atan(d.x,-d.z)/TAU,0.5-asin(clamp(d.y,-1.0,1.0))/PI);
	vec3 radiance = texture(panorama,uv).rgb;
	float r = distance(d,normalize(vec3(0.23,0.32,-1.0)));
	float rim = abs(r-0.106);
	vec3 morning = mix(vec3(1.22,0.52,0.19),vec3(0.055,0.24,0.58),smoothstep(0.0,0.62,d.y));
	radiance = mix(radiance*vec3(.75,.84,.98),radiance*.62+morning*.75,dawn);
	vec3 gold = mix(vec3(1.0,0.44,0.115),vec3(1.0,0.85,0.56),dawn);
	vec3 disk = mix(vec3(0.002,0.003,0.009),gold*12.0,dawn);
	radiance += gold*(8.0*exp(-rim*160.0)+0.8*exp(-rim*22.0));
	radiance = mix(disk,radiance,smoothstep(0.100,0.106,r));
	// Keep the linear sky for lighting, compress the visible highlights on GLES.
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		if (!AT_CUBEMAP_PASS) {
			radiance = pow(radiance/(radiance+vec3(0.82)),vec3(0.48));
		}
	#endif
	COLOR = radiance;
}
"""
	mat.set_shader_parameter("panorama",preload("res://sky/vespera.hdr"))
	env.sky.sky_material = mat
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = .4
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_color = Color("99b8ce")
	env.ambient_light_energy = 0.42
	env.fog_enabled = true
	env.fog_light_color = Color("355565")
	env.fog_height = 0.27
	env.fog_height_density = 0.043
	env.fog_density = 0.019
	env.fog_sky_affect = 0.08
	preload("res://grade.gd").apply(env,false)
	world.environment = env
	add_child(world)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-31,146,0)
	rim.light_color = Color("a7dcff")
	rim.light_energy = 1.68
	rim.shadow_enabled = true
	rim.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	rim.directional_shadow_max_distance = 25
	rim.shadow_bias = 0.085
	rim.shadow_normal_bias = 1.1
	rim.shadow_opacity = 0.76
	rim.shadow_blur = 1.55 if OS.has_feature("mobile") else 2.6
	rim.directional_shadow_fade_start = 0.75
	add_child(rim)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-48,-37,0)
	moon.light_color = Color("ffdda9")
	moon.light_energy = 0.42
	add_child(moon)

func _ready():
	rng.seed = 459
	var gradient := GradientTexture2D.new()
	gradient.gradient = Gradient.new()
	gradient.gradient.colors = PackedColorArray([Color("ffa34ce0"),Color("fb561329"),Color("fc250000")])
	gradient.gradient.offsets = PackedFloat32Array([0,0.34,1])
	gradient.fill = GradientTexture2D.FILL_RADIAL
	gradient.fill_from = Vector2(0.5,0.5)
	gradient.fill_to = Vector2(1,0.5)
	var glow := StandardMaterial3D.new()
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	glow.albedo_texture = gradient
	halo.size = Vector2(3.2,3.2)
	halo.material = glow
	fire.vertex_color_use_as_albedo = true
	fire.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	atmosphere()
	pavement()
	for i in 14:
		bay(i)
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
		fires[i].emitting = bays[i].visible and pos.length_squared()<900
		flames[i].scale.y = 0.92+0.17*sin(tick+i*3.6)+0.12*cos(tick*2.87+i)
