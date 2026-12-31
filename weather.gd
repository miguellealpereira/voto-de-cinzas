extends RefCounted

static var field: ImageTexture

static func texture() -> ImageTexture:
	if not field:
		var noise := FastNoiseLite.new()
		noise.seed = 8039
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noise.frequency = .029
		noise.fractal_type = FastNoiseLite.FRACTAL_FBM
		noise.fractal_octaves = 5
		var image := noise.get_seamless_image(256,256,false,false,.18)
		image.generate_mipmaps()
		field = ImageTexture.create_from_image(image)
	return field

static func surface(amount:float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/stone.gdshader")
	mat.set_shader_parameter("field",texture())
	mat.set_shader_parameter("strength",amount)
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
