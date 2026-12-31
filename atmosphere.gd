extends Node3D

var ribbon := ImmediateMesh.new()
var sheen := StandardMaterial3D.new()
var points: Array[Vector3] = []
var dust := CPUParticles3D.new()
var sparks := preload("res://sparks.gd").new(true)

func strike(at: Vector3):
	sparks.global_position = at + Vector3.UP*1.15
	sparks.restart()

var rng := RandomNumberGenerator.new()
var sounds := {}
var strides := 0.0
var previous := Vector3.ZERO
var last_phase := -1.0

func _ready():
	rng.seed = 421
	var strip := MeshInstance3D.new()
	strip.mesh = ribbon
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(strip)
	add_child(sparks)
	sheen.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sheen.cull_mode = BaseMaterial3D.CULL_DISABLED
	sheen.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sheen.vertex_color_use_as_albedo = true
	sheen.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var fleck := QuadMesh.new()
	fleck.size = Vector2(.042,.061)
	var ash := StandardMaterial3D.new()
	ash.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ash.albedo_color = Color("ffdb99")
	ash.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	ash.billboard_keep_scale = true
	ash.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ash.vertex_color_use_as_albedo = true
	dust.color_ramp = Gradient.new()
	dust.color_ramp.offsets = PackedFloat32Array([0,.18,.65,1])
	dust.color_ramp.colors = PackedColorArray([Color("ffdba100"),Color("fff1dacf"),Color("abbadfaa"),Color("78695600")])
	dust.angular_velocity_min = -120
	dust.angular_velocity_max = 120
	fleck.material = ash
	dust.mesh = fleck
	dust.amount = 180
	dust.lifetime = 6
	dust.preprocess = 5
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(12,3,12)
	dust.direction = Vector3(1,-.45,.2)
	dust.initial_velocity_min = .35
	dust.initial_velocity_max = 1.1
	dust.gravity = Vector3(.03,-.09,0)
	dust.scale_amount_min = .25
	dust.scale_amount_max = 1
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dust)
	for kind in ["wind","boot","blade","hit","roll"]:
		var a := AudioStreamPlayer.new()
		a.stream = sample(kind)
		add_child(a)
		sounds[kind] = a
	sounds.wind.play()

# Filtered noise for air and short transients for armour, gravel and steel.
func sample(kind:String) -> AudioStreamWAV:
	var clip := AudioStreamWAV.new()
	clip.mix_rate = 16000
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	var n := 96000 if kind=="wind" else 7200
	var data := PackedByteArray()
	data.resize(n*2)
	var low := 0.0
	var mid := 0.0
	for i in n:
		var t := i/16000.0
		var noise := rng.randf_range(-1,1)
		low += .037*(noise-low)
		mid += .32*(noise-mid)
		var y := 0.0
		match kind:
			"wind": y = low*(.21+.08*sin(t*TAU/3)+.07*sin(t*TAU/6))
			"boot": y = (.45*mid+.29*sin(530*t)*exp(-28*t))*exp(-25*t)+.05*noise*exp(-48*absf(t-.048))
			"blade": y = (mid-low)*.56*exp(-700*pow(t-.095,2))
			"roll": y = (low+.12*noise)*.65*sin(PI*i/n)
			"hit": y = (.6*mid+.44*sin(680*t))*exp(-26*t)+.17*sin(t*10940)*exp(-14*t)
		data.encode_s16(i*2,int(clampf(y,-1,1)*31000))
	clip.data = data
	if kind=="wind":
		clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
		clip.loop_end = n
	return clip

func play(kind:String):
	sounds[kind].pitch_scale = rng.randf_range(.91,1.06)
	sounds[kind].play()

func update(hero:Node3D,tip:Node3D,phase:float,rolling:bool,charged:bool):
	var pos := hero.position
	dust.position = pos+Vector3.UP*3
	var moved := pos.distance_to(previous)
	previous = pos
	if moved<.35 and not rolling:
		var contact := floorf(hero.get("_step")*2)
		if contact!=strides:
			strides = contact
			play("boot")
	if phase>=.33 and last_phase<.33: play("blade")
	last_phase = phase
	ribbon.clear_surfaces()
	if phase>=.31 and phase<.77 and not rolling:
		points.append(tip.global_position)
		if points.size()>6: points.pop_front()
	elif not points.is_empty():
		points.pop_front()
	if points.size()<2: return
	ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,sheen)
	var tint := Color("58edff") if charged else Color("ffe6b3")
	for i in points.size():
		ribbon.surface_set_color(Color(tint,.43*i/points.size()))
		ribbon.surface_add_vertex(points[i])
		ribbon.surface_set_color(Color(tint,0))
		ribbon.surface_add_vertex(points[i].lerp(pos+Vector3.UP*1.25,.57))
	ribbon.surface_end()

func _exit_tree():
	for player in sounds.values():
		player.stop()
