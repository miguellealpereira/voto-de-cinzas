extends RefCounted

static var shared: ORMMaterial3D

static func material() -> ORMMaterial3D:
	if not shared:
		shared = ORMMaterial3D.new()
		shared.vertex_color_use_as_albedo = true
		shared.vertex_color_is_srgb = true
		shared.cull_mode = BaseMaterial3D.CULL_DISABLED
		shared.albedo_texture = preload("res://pbr/cor.png")
		shared.orm_texture = preload("res://pbr/orm.png")
		shared.rim_enabled = true
		shared.rim = .18
		shared.rim_tint = .35
	return shared

# Project in bone-local coordinates before animation. Inset each atlas strip.
static func face(st: SurfaceTool, tile: int, a: Vector3, b: Vector3, c: Vector3):
	var axis := (b-a).cross(c-a).abs().max_axis_index()
	for p: Vector3 in [a,b,c]:
		var uv := Vector2(p.z,p.y) if axis==0 else Vector2(p.x,p.z if axis==1 else p.y)
		uv = uv*.39 + Vector2(.5,.3) if tile==2 else uv*.32+Vector2(.5,.5)
		uv = uv.clampf(.035,.965)
		st.set_uv(Vector2((tile+uv.x)*.2,uv.y))
		st.add_vertex(p)
