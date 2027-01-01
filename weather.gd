extends RefCounted

static var field: ImageTexture
static var relief: ImageTexture

# Store linear roughness alongside the normal to share filtering and sampling.
static func pack_surface(image: Image) -> Image:
	var normals := image.duplicate() as Image
	normals.bump_map_to_normal_map(5.0)
	normals.convert(Image.FORMAT_RGBA8)
	for y in image.get_height():
		for x in image.get_width():
			var pixel := normals.get_pixel(x,y)
			var polish := smoothstep(.28,.72,image.get_pixel(x,y).r)
			pixel.a = clampf(.87 - .53 * polish + (1.0 - pixel.b)*.75,.34,.96)
			normals.set_pixel(x,y,pixel)
	normals.generate_mipmaps()
	return normals

# R stores height, G stores ambient visibility. Wrap samples across tile edges.
static func pack_visibility(image: Image) -> Image:
	var w := image.get_width()
	var h := image.get_height()
	var result := Image.create(w,h,false,Image.FORMAT_RG8)
	for y in h:
		for x in w:
			var level := image.get_pixel(x,y).r
			var blocked := 0.0
			for dir in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
				var near := image.get_pixel(posmod(x+dir.x,w),posmod(y+dir.y,h)).r
				var far := image.get_pixel(posmod(x+4*dir.x,w),posmod(y+4*dir.y,h)).r
				blocked += clampf(maxf((near-level)*5.0,(far-level)*2.5),0.0,1.0)
			result.set_pixel(x,y,Color(level,1.0-blocked*.17,0))
	result.generate_mipmaps()
	return result

static func texture() -> ImageTexture:
	if not field:
		var noise := FastNoiseLite.new()
		noise.seed = 8039
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noise.frequency = .029
		noise.fractal_type = FastNoiseLite.FRACTAL_FBM
		noise.fractal_octaves = 5
		var image := noise.get_seamless_image(256,256,false,false,.18)
		relief = ImageTexture.create_from_image(pack_surface(image))
		field = ImageTexture.create_from_image(pack_visibility(image))
	return field

static func surface(amount:float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/stone.gdshader")
	mat.set_shader_parameter("field",texture())
	mat.set_shader_parameter("relief",relief)
	mat.set_shader_parameter("strength",amount)
	mat.set_shader_parameter("slate",preload("res://pbr/ardosia.png"))
	return mat

# Animate clouds separately to avoid rebuilding the HDR reflection map every frame.
static func clouds(cam:Camera3D) -> ShaderMaterial:
	var dome := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 258
	sphere.height = 516
	sphere.radial_segments = 32
	sphere.rings = 16
	dome.mesh = sphere
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/mist.gdshader")
	mat.set_shader_parameter("field",texture())
	mat.render_priority = -100
	dome.material_override = mat
	cam.add_child(dome)
	dome.rotation = Vector3.ZERO
	return mat
