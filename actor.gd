extends Node3D

# Bone-local mesh builder. One opaque draw per rigid segment.
var _surfaces: Dictionary = {}
var _glow: StandardMaterial3D
var _boss := false
var _clock := 0.0
var _step := 0.0
var _pivot: Node3D
var _body: Node3D
var _cloak: Node3D
var _arm: Node3D
var _off: Node3D
var _legs: Array[Node3D] = []
var _crown: Node3D
var _edge: Node3D
var _seal: Node3D
var _guard := 0.0
var _weight := 0.0
var _attack_phase := -1.0

const INK = "101322"
const DARK = "242738"
const LIGHT = "e1eaf0"
const FIRE = "ffffff"

func _bone(parent: Node3D, at: Vector3) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position = at
	return n

func _tri(n: Node3D, tint: String, a: Vector3, b: Vector3, c: Vector3):
	if not _surfaces.has(n):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(-1)
		_surfaces[n] = st
	var tool: SurfaceTool = _surfaces[n]
	tool.set_color(Color(tint))
	tool.add_vertex(a)
	tool.add_vertex(b)
	tool.add_vertex(c)

# Faceted tapered armour. Arguments are lower centre, height and lower/upper radii.
func _plate(n: Node3D, tint: String, x: float, y: float, z: float, h: float, lo: float, hi: float, depth := 1.0, sides := 8, lean := 0.0):
	var start := Vector3(x,y,z)
	var end := start + Vector3(lean,h,0)
	for j in sides:
		var angle := TAU*j/sides
		var next := TAU*(j+1)/sides
		var u := Vector3(sin(angle),0,-depth*cos(angle))
		var v := Vector3(sin(next),0,-depth*cos(next))
		var a := start+u*lo
		var b := start+v*lo
		var c := end+v*hi
		var d := end+u*hi
		if lo > 0:
			_tri(n,tint,a,b,c)
			_tri(n,tint,start,b,a)
		if hi > 0:
			_tri(n,tint,a,c,d)
			_tri(n,tint,end,d,c)

func setup(boss: bool):
	_boss = boss
	_pivot = _bone(self,Vector3.UP)
	_pivot.scale = Vector3.ONE * (1.5 if boss else 1.0)
	_pivot.position.y = _pivot.scale.y
	_body = _bone(_pivot,Vector3.ZERO)
	_cloak = _bone(_body,Vector3(0,.51,.18))
	_arm = _bone(_body,Vector3(-.345,.465,0))
	_off = _bone(_body,Vector3(.345,.465,0))
	_crown = _bone(_body,Vector3(0,.72,.29))
	var glow := _bone(_body,Vector3.ZERO)
	var blade_light := _bone(_arm,Vector3.ZERO)
	var trim := "e5a650" if boss else "caac77"
	var steel := "514051" if boss else "71889f"
	var cloth := "99152b" if boss else "18546b"
	var lining := "5e0b24" if boss else "103247"
	var width := .39 if boss else .32
	_plate(_body,DARK,0,-.23,0,.31,.33,.22,.7)
	_plate(_body,trim,0,-.23,0,.025,.34,.33,.7)
	_plate(_body,INK,0,.02,0,.5,.2,width,.72)
	for i in 3:
		_plate(_body,steel,0,.06+.09*i,0,.088,.245+.025*i,.22+.025*i,.77)
	_plate(_body,steel,0,.285,0,.21,.25,width,.79)
	_plate(_body,trim,0,.495,0,.028,width,width,.79)
	_plate(_body,cloth,0,.52,0,.098,.28,.228,.93)
	_plate(_body,INK,0,-.02,0,.09,.26,.255,.86)
	_plate(_body,trim,0,-.025,-.22,.106,.062,.062,.49,4)
	# Sallet with a slit of fire beneath its brow.
	_plate(_body,DARK,0,.55,0,.17,.118,.193,1.1)
	_plate(glow,FIRE,0,.715,0,.037,.188,.19,1.19)
	_plate(_body,steel,0,.75,0,.125,.205,.17,1.18)
	_plate(_body,steel,0,.875,0,.085,.17,0,1.18)
	_plate(_body,trim,0,.749,0,.022,.21,.21,1.18)
	_plate(_body,trim,0,.6,-.207,.22,0,.04,.8,4)
	_plate(_body,trim,0,.78,0,.21,.068,.009,3.4,4)
	for side in [-1,1]:
		var leg := _bone(_pivot,Vector3(.159*side,-.075,0))
		_legs.append(leg)
		_plate(leg,INK,0,-.81,0,.81,.096,.134)
		_plate(leg,steel,0,-.79,0,.34,.094,.134,.98,6)
		_plate(leg,trim,0,-.5,0,.023,.14,.14)
		_plate(leg,steel,0,-.5,-.075,.154,.103,.128,.95,5)
		_plate(leg,DARK,0,-.925,-.066,.151,.128,.106,1.65)
		_plate(leg,trim,0,-.912,-.069,.015,.132,.132,1.65)
		var arm := _arm if side < 0 else _off
		_plate(arm,INK,0,-.68,0,.68,.092,.12)
		_plate(arm,steel,0,-.57,0,.255,.089,.13)
		_plate(arm,trim,0,-.572,0,.039,.099,.1)
		for j in 2:
			_plate(arm,steel,side*.03*j,-.19+.126*j,0,.18,.173+j*.02,.134-j*.05,1,6)
			_plate(arm,trim,side*.03*j,-.19+.126*j,0,.024,.176+j*.02,.174+j*.02,1,6)
		if boss:
			_plate(arm,trim,.073*side,.06,0,.259,.088,0,.85,5,.153*side)
			_plate(_body,trim,.119*side,.81,0,.185,.079,.055,1,5,.179*side)
			_plate(_body,trim,.298*side,.995,0,.214,.055,0,1,5,-.036*side)
	# Torn, pleated mantle with an embroidered spine.
	for j in 12:
		var points: Array[Vector3] = []
		for k in [j,j+1]:
			var f: float = (k-6)/6.0
			points.append(Vector3(f*.27,0,.025*(k%2)))
			points.append(Vector3(f*.51,-1.34+.22*absf(f)+.095*(k%2),.18+.089*(k%2)))
		var tint := cloth if j%2 else lining
		_tri(_cloak,tint,points[0],points[2],points[1])
		_tri(_cloak,tint,points[1],points[2],points[3])
	_tri(_cloak,trim,Vector3(-.055,-.05,.039),Vector3(.055,-.05,.039),Vector3(0,-.98,.226))
	if boss:
		for i in 36:
			var a := TAU*i/36
			var u := Vector3(sin(a),cos(a),0)
			var v := Vector3(cos(a),-sin(a),0)
			_tri(_crown,trim,u*.417-v*.031,u*.417+v*.031,u*(.53 if i%3==0 else .438))
	else:
		_plate(_off,INK,.079,-.75,-.11,.64,.105,.132,1.91,6)
		for s in [-1,1]:
			_tri(_off,steel,Vector3(.20,-.12,-.11),Vector3(.20,-.25,-.11+.275*s),Vector3(.20,-.88,-.11))
			_tri(_off,trim,Vector3(.21,-.15,-.11),Vector3(.21,-.28,-.11+.04*s),Vector3(.21,-.79,-.11))
	# Greatsword with diamond cross section, runic channel and swept guard.
	var blade := _bone(_arm,Vector3(0,-.605,0))
	blade.rotation.x = -PI/2
	blade_light.reparent(blade,false)
	blade_light.position = Vector3.ZERO
	_plate(blade,DARK,0,-.28,0,.56,.034,.034)
	_plate(blade,trim,0,-.31,0,.099,.06,.04)
	_plate(blade,trim,0,.184,0,.074,.296,.196,.22,4)
	var w := .13 if boss else .083
	_plate(blade,LIGHT,0,.25,0,1.09,w,w*.7,.42,4)
	_plate(blade,LIGHT,0,1.34,0,.25,w*.7,0,.42,4)
	_plate(blade_light,FIRE,0,.275,0,.985,w*.21,0,2.24,4)
	if not boss:
		_edge = _bone(blade,Vector3.ZERO)
		_edge.visible = false
		# Close-fitting cutting edges with six floating shards of frost.
		for sign_x in [-1.0,1.0]:
			_plate(_edge,FIRE,sign_x*w,.254,0,1.087,.015,.012,1.4,4,-sign_x*w*.30)
			_plate(_edge,FIRE,sign_x*w*.70,1.341,0,.264,.012,0,1.4,4,-sign_x*w*.70)
			for k in 3:
				var y := .45 + .31*k
				_plate(_edge,FIRE,sign_x*.146,y,0,.05,0,.017,1,4)
				_plate(_edge,FIRE,sign_x*.146,y+.05,0,.09,.017,0,1,4)
		_seal = _bone(_off,Vector3(.23,-.44,-.11))
		_seal.visible = false
		for k in 32:
			var a := k*TAU/32
			var u := Vector3(0,sin(a),cos(a))
			var v := Vector3(0,cos(a),-sin(a))
			_tri(_seal,FIRE,u*.44-v*.045,u*.44+v*.045,u*(.63 if k%4==0 else .48))
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = .59
	mat.metallic = .25
	_glow = StandardMaterial3D.new()
	_glow.emission_enabled = true
	_glow.emission = Color("ff490d" if boss else "43dfff")
	_glow.emission_energy_multiplier = 2
	var ice := StandardMaterial3D.new()
	ice.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ice.albedo_color = Color("43eeff")
	ice.cull_mode = BaseMaterial3D.CULL_DISABLED
	var gold := ice.duplicate() as StandardMaterial3D
	gold.albedo_color = Color("ffe079")
	for node in _surfaces:
		var surface: SurfaceTool = _surfaces[node]
		surface.generate_normals()
		var mesh := MeshInstance3D.new()
		mesh.mesh = surface.commit()
		mesh.material_override = _glow if node == glow or node == blade_light else mat
		if node == _edge:
			mesh.material_override = ice
		elif node == _seal:
			mesh.material_override = gold
		node.add_child(mesh)
	_surfaces.clear()
	pose(0,-1,-1,false)

func pose(speed: float, attack: float, roll: float, rage: bool):
	_attack_phase = attack
	var dt := get_process_delta_time()
	_clock += dt
	_step += dt*speed*(6 if _boss else 10)
	var stride := sin(_step)*speed
	var tuck := sin(PI*maxf(0,roll))
	var swing := sin(PI*maxf(0,attack))
	_pivot.rotation.x = -TAU*maxf(0,roll)
	_pivot.position.y = _pivot.scale.y*(1-.26*tuck)
	_body.position.y = absf(stride)*.052 + sin(_clock*2)*.012
	_body.rotation.x = -.11*speed-.54*tuck
	_body.rotation.y = stride*.089+swing*(.95-attack*2.36)
	_cloak.rotation.x = -.27*speed-.055*sin(_clock*3)
	_legs[0].rotation.x = stride*.61+tuck
	_legs[1].rotation.x = -stride*.61+tuck
	_off.rotation.x = .29+.28*stride+.54*tuck
	_arm.rotation.z = -.31-.64*swing
	_arm.rotation.x = -.29-.18*stride+1.9*swing*(1-smoothstep(.4,.76,attack))+.37*tuck
	_arm.rotation.y = swing*(1.29-2.62*smoothstep(.36,.79,attack))
	_crown.rotation.z = _clock*(.21 if rage else .065)
	_glow.emission_energy_multiplier = 4+sin(_clock*9) if rage else 2.0

func effects(echo: bool, parrying: bool, heavy: bool):
	if _boss:
		return
	var dt := get_process_delta_time()
	_edge.visible = echo
	if echo:
		_edge.scale.x = 1.04+.04*sin(_clock*11)
		_glow.emission_energy_multiplier = 4.5+sin(_clock*11)
	_guard = move_toward(_guard,float(parrying),dt*(17 if parrying else 7))
	_off.rotation.x = lerpf(_off.rotation.x,1.52,_guard)
	_off.rotation.y = 1.04*_guard
	_seal.visible = parrying
	if parrying:
		_seal.rotation.x = _clock*3
		_seal.scale = Vector3.ONE*(.8+.3*_guard)
	_weight = move_toward(_weight,float(heavy),dt*8)
	# Brace during wind-up, then drive the blade down past the target.
	var release := smoothstep(.36,.74,_attack_phase)
	_body.position.y -= .10*_weight
	_body.rotation.x += (.15-.49*release)*_weight
	_arm.rotation.x += (.67-1.18*release)*_weight
	_arm.rotation.z -= .36*_weight
	_cloak.rotation.x -= .25*_weight
