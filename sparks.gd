extends CPUParticles3D

static var sprite: QuadMesh

func _init(burst := false):
	if not sprite:
		var glow := GradientTexture2D.new()
		glow.width = 32
		glow.height = 32
		glow.fill = GradientTexture2D.FILL_RADIAL
		glow.fill_from = Vector2(.5,.5)
		glow.fill_to = Vector2(1,.5)
		glow.gradient = Gradient.new()
		glow.gradient.offsets = PackedFloat32Array([0,.25,.55,1])
		glow.gradient.colors = PackedColorArray([Color.WHITE,Color.WHITE,Color(1,.65,.35,.26),Color(1,.3,.1,0)])
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = glow
		mat.vertex_color_use_as_albedo = true
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.billboard_keep_scale = true
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		sprite = QuadMesh.new()
		sprite.size = Vector2(.105,.18)
		sprite.material = mat
	mesh = sprite
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	emitting = false
	one_shot = burst
	amount = (18 if burst else 10) if OS.has_feature("mobile") else (30 if burst else 18)
	lifetime = .48 if burst else 1.85
	explosiveness = 1.0 if burst else 0.0
	preprocess = 0 if burst else 1.5
	emission_shape = EMISSION_SHAPE_SPHERE
	emission_sphere_radius = .13 if burst else .25
	direction = Vector3.UP
	spread = 98 if burst else 22
	initial_velocity_min = 1.8 if burst else .75
	initial_velocity_max = 4.6 if burst else 1.65
	gravity = Vector3(0,-10,0) if burst else Vector3(.38,-.22,.08)
	scale_amount_min = .4
	scale_amount_max = 1.2
	randomness = .28
	color_ramp = Gradient.new()
	color_ramp.offsets = PackedFloat32Array([0,.2,.65,1])
	color_ramp.colors = PackedColorArray([Color("fffad0"),Color("ffdb77"),Color("ff732acc"),Color("b5230900")])

func _ready():
	emitting = not one_shot
