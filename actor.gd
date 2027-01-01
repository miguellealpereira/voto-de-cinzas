extends CharacterBody3D
const Keys = preload("res://attack_keys.gd")

# Bone-local mesh builder. One opaque draw per rigid segment.
var _surfaces: Dictionary = {}
var _glow: StandardMaterial3D
var _boss := false
var _clock := 0.0
var _step := 0.0
var _pivot: Node3D
var _body: Node3D
var _cloak: Node3D
var _forearms: Array[Node3D] = []
var _support: Node3D
var _lock := 0.0
var floor_height: Callable
var _arm: Node3D
var _off: Node3D
var _legs: Array[Node3D] = []
var _crown: Node3D
var _edge: Node3D
var _seal: Node3D
var _guard := 0.0
var blade_tip: Node3D
var hurt := 0.0
var _blade: Node3D
var _shins: Array[Node3D] = []
var _boots: Array[Node3D] = []
var _anchors: Array[Vector3] = []
var _previous := Vector3.ZERO
var _travel := Vector3.ZERO
var _fringe: Node3D
var _lift := 0.0
var _lean := 0.0

const JointSkin = preload("res://joints.gd")
var joints: JointSkin
@export_group("Controles de pose")
@export_range(-.4,.4) var shoulder_lift := 0.0
@export_range(-.3,.3) var hip_roll := 0.0
@export_range(0,1) var sword_grip := .75
@export_range(0,1) var shield_grip := .55
var _effort := 0.0
var _weight := 0.0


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

	var tile := 3
	if tint==LIGHT: tile = 2
	elif tint in ["caac77","e5a650"]: tile = 1
	elif tint in ["71889f","514051","354964"]: tile = 0
	var base := Color(tint)
	if tile==0: base = base.lightened(.36)
	if tile==1: base = base.lightened(.15)
	tool.set_color(base)
	preload("res://finish.gd").face(tool,tile,a,b,c)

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

# Closed ridged plates, batched into the existing bone surface.
func _facet(bone: Node3D, outline: Array, ridge: Vector3, back: Vector3, steel: String, trim: String):
	for i in outline.size():
		var a: Vector3 = outline[i]
		var b: Vector3 = outline[(i+1)%outline.size()]
		_tri(bone,trim if i==1 else (steel if i%2==0 else "354964"),a,b,ridge)
		_tri(bone,DARK,b,a,back)

func _raven(side: int, arm: Node3D, steel: String, trim: String):
	var s := float(side)
	# Cheek guards flank the open visor.
	_facet(_body,[Vector3(.02*s,.69,-.223),Vector3(.171*s,.707,-.15),
		Vector3(.165*s,.61,-.12),Vector3(.041*s,.535,-.17)],
		Vector3(.098*s,.64,-.222),Vector3(.09*s,.63,-.12),steel,trim)
	# Swept temple fins and overlapping shoulder feathers.
	_facet(_body,[Vector3(.154*s,.77,-.108),Vector3(.204*s,.86,.04),
		Vector3(.256*s,1.082,.226),Vector3(.182*s,.722,.135)],
		Vector3(.232*s,.829,.104),Vector3(.139*s,.807,.09),steel,trim)
	for i in 3:
		var y := .025-i*.091
		var x := s*(.328-i*.022)
		_facet(arm,[Vector3(.012*s,y+.074,.04),Vector3(.148*s,y+.061,-.153),
			Vector3(x,y+.137-i*.039,.095),Vector3(.164*s,y-.078,.198),Vector3(.02*s,y-.034,.173)],
			Vector3(.194*s,y+.047,.139),Vector3(.126*s,y-.073,.018),steel,trim)
	# Raised ribs meet at the breastbone.
	for i in 2:
		var y := .31+i*.094
		_facet(_body,[Vector3(0,y,-.245),Vector3(.257*s,y+.091,-.135),
			Vector3(.194*s,y-.01,-.168),Vector3(0,y-.066,-.227)],
			Vector3(.085*s,y+.012,-.263),Vector3(.09*s,y,-.16),steel,trim)

func setup(boss: bool):
	_boss = boss
	_previous = position
	_pivot = _bone(self,Vector3.UP)
	_pivot.scale = Vector3.ONE * (1.5 if boss else 1.0)
	_pivot.position.y = _pivot.scale.y
	_body = _bone(_pivot,Vector3.ZERO)
	_cloak = _bone(_body,Vector3(0,.51,.246))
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
	if not boss:
		for i in 8:
			var a := -PI*.62+i*PI*.155
			var b := a+PI*.155
			var u := Vector3(sin(a),0,cos(a))
			var v := Vector3(sin(b),0,cos(b))
			var low := Vector3.UP*.605
			var high := Vector3.UP*.75
			var band := Vector3.UP*.639
			_tri(_body,trim,band+.221*u,band+.225*u+Vector3.UP*.017,band+.225*v+Vector3.UP*.017)
			_tri(_body,trim,band+.221*u,band+.225*v+Vector3.UP*.017,band+.221*v)
			_tri(_body,steel,low+.208*u,high+.237*u,high+.237*v)
			_tri(_body,steel,low+.208*u,high+.237*v,low+.208*v)
	for side in [-1,1]:
		var leg := _bone(_pivot,Vector3(.166*side,0,0))
		var shin := _bone(_pivot,Vector3.ZERO)
		var boot := _bone(_pivot,Vector3.ZERO)
		_legs.append(leg)
		_shins.append(shin)
		_boots.append(boot)
		_anchors.append(position+basis*Vector3(.18*side,.12,0)*_pivot.scale.y)
		var thigh_length := .49 if boss else .39
		_plate(leg,INK,0,-thigh_length,0,thigh_length,.091,.137)
		_plate(leg,steel,0,-.32,0,.14,.119,.135,.95,6)
		_plate(shin,INK,0,-.49,0,.52 if boss else .39,.08,.105)
		_plate(shin,steel,0,-.426,0,.365,.089,.122,.98,6)
		_plate(shin,trim,0,-.097,0,.028,.129,.132)
		_plate(shin,steel,0,-.095,-.072,.16,.103,.122,.95,5)
		_plate(boot,DARK,0,-.12,-.052,.151,.123,.101,1.66)
		_plate(boot,trim,0,-.106,-.053,.018,.128,.13,1.66)
		_plate(boot,steel,0,-.077,-.134,.09,.101,.079,1.2)
		var arm := _arm if side < 0 else _off
		if boss:
			_plate(arm,INK,0,-.68,0,.68,.092,.12)
			_plate(arm,steel,0,-.57,0,.255,.089,.13)
			_plate(arm,trim,0,-.572,0,.039,.099,.1)
		else:
			var fore := _bone(arm,Vector3.DOWN*.34)
			_forearms.append(fore)
			_plate(arm,INK,0,-.385,0,.245,.086,.12)
			_plate(fore,DARK,0,-.09,0,.155,.104,.094)
			_plate(fore,steel,0,-.29,0,.265,.082,.112)
			_plate(fore,trim,0,-.297,0,.031,.088,.094)
		for j in 2:
			_plate(arm,steel,side*.03*j,-.19+.126*j,0,.18,.173+j*.02,.134-j*.05,1,6)
			_plate(arm,trim,side*.03*j,-.19+.126*j,0,.024,.176+j*.02,.174+j*.02,1,6)
		if not boss:
			_raven(side,arm,steel,trim)
		if boss:
			_plate(arm,trim,.073*side,.06,0,.259,.088,0,.85,5,.153*side)
			_plate(_body,trim,.119*side,.81,0,.185,.079,.055,1,5,.179*side)
			_plate(_body,trim,.298*side,.995,0,.214,.055,0,1,5,-.036*side)
	# Separate lower hinge gives the trailing edge its own inertia.
	_fringe = _bone(_cloak,Vector3(0,-.59,.095))
	for j in 16:
		var strip: Array[Vector3] = []
		for k in [j,j+1]:
			var f: float = (k-8)/8.0
			strip.append(Vector3(f*.317,0,.035*(k%2)))
			strip.append(Vector3(f*.421,-.59,.095+.061*(k%2)))
			strip.append(Vector3(f*.534,-1.31+.22*absf(f)+.12*(k%2),.208+.112*(k%2)))
		var tint := cloth if j%2 else lining
		if j==0 or j==15: tint = trim
		_tri(_cloak,tint,strip[0],strip[3],strip[1])
		_tri(_cloak,tint,strip[1],strip[3],strip[4])
		var mid := _fringe.position
		_tri(_fringe,tint,strip[1]-mid,strip[4]-mid,strip[2]-mid)
		_tri(_fringe,tint,strip[2]-mid,strip[4]-mid,strip[5]-mid)
	# Gilded eclipse and split shooting star.
	for j in 24:
		var a := TAU*j/24
		var u := Vector3(sin(a),cos(a),-.17*cos(a))
		var v := Vector3(cos(a),-sin(a),.17*sin(a))
		var origin := Vector3(0,-.274,.107)
		_tri(_cloak,trim,origin+.134*u-.022*v,origin+.134*u+.022*v,origin+(.212 if j%3==0 else .155)*u)
	for side in [-1,1]:
		_tri(_cloak,trim,Vector3(0,-.094,.088),Vector3(.052*side,-.263,.112),Vector3(0,-.58,.179))
		_tri(_fringe,trim,Vector3(0,0,.079),Vector3(.039*side,-.091,.108),Vector3(0,-.51,.224))
		_plate(_body,trim,side*.257,.456,.256,.095,.061,.048,.83,6)
	if boss:
		for i in 36:
			var a := TAU*i/36
			var u := Vector3(sin(a),cos(a),0)
			var v := Vector3(cos(a),-sin(a),0)
			_tri(_crown,trim,u*.417-v*.031,u*.417+v*.031,u*(.53 if i%3==0 else .438))
	else:
		var shield := _bone(_forearms[1],Vector3.UP*.265)
		_plate(shield,INK,.079,-.75,-.11,.64,.105,.132,1.91,6)
		for s in [-1,1]:
			_tri(shield,steel,Vector3(.20,-.12,-.11),Vector3(.20,-.25,-.11+.275*s),Vector3(.20,-.88,-.11))
			_tri(shield,trim,Vector3(.21,-.15,-.11),Vector3(.21,-.28,-.11+.04*s),Vector3(.21,-.79,-.11))
	# Greatsword with diamond cross section, runic channel and swept guard.
	var blade := _bone(_arm if boss else _forearms[0],Vector3.DOWN*(.605 if boss else .34))
	_blade = blade
	blade_tip = _bone(blade,Vector3(0,1.59,0))
	blade.rotation.x = -PI/2
	blade_light.reparent(blade,false)
	blade_light.position = Vector3.ZERO
	if not boss:
		_plate(blade,INK,-.063,-.09,-.047,.18,.056,.058,1.2)
		_support = _bone(_forearms[1],Vector3.DOWN*.34)
		_plate(_support,INK,.063,-.09,-.047,.18,.056,.058,1.2)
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
		_seal = _bone(_forearms[1],Vector3(.23,-.175,-.11))
		_seal.visible = false
		for k in 32:
			var a := k*TAU/32
			var u := Vector3(0,sin(a),cos(a))
			var v := Vector3(0,cos(a),-sin(a))
			_tri(_seal,FIRE,u*.44-v*.045,u*.44+v*.045,u*(.63 if k%4==0 else .48))
	var mat := preload("res://finish.gd").material()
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
		surface.index()
		var mesh := MeshInstance3D.new()
		mesh.mesh = surface.commit()
		mesh.material_override = _glow if node == glow or node == blade_light else mat
		if node == _edge:
			mesh.material_override = ice
		elif node == _seal:
			mesh.material_override = gold
		node.add_child(mesh)
	_surfaces.clear()
	if not boss:
		joints = JointSkin.new()
		_pivot.add_child(joints)
		joints.build()
	pose(0,-1,-1,false)

# Each planted ankle stays in parent space until toe-off. The free foot
# follows a predicted landing, using the measured local movement vector.
func _gait(dt: float, tuck: float, t: float, impact: float):
	var length := _pivot.scale.y
	var delta := position-_previous
	_previous = position
	var gait_velocity := (basis.inverse()*delta).slide(Vector3.UP)/length
	if gait_velocity.length()>.35 or tuck>0:
		gait_velocity = Vector3.ZERO
	gait_velocity /= maxf(.001,dt)
	var rate := gait_velocity.length()
	var running := clampf(rate/6.5,0,1)
	var cycle := 1.25+1.32*running
	var contact := .49-.18*running
	_travel = _travel.lerp(gait_velocity,1-exp(-dt*19))
	_lift = move_toward(_lift,minf(1,rate/.85),dt*10)
	if rate>.08: _step = fposmod(_step+cycle*dt,1.0)
	_lean = lerpf(_lean,clampf(-_travel.z/6.5,-.6,1),1-exp(-dt*12))
	var bounce := sin(TAU*(_step*2-contact))*running*.041
	_pivot.position.y = length*lerpf(.956-bounce-.028*running-.059*_weight,.862,tuck)
	# Blend a fencing step over locomotion without feeding it into the planted anchors.
	var plant := smoothstep(.095,impact-.055,t)
	var reset := smoothstep(impact+.145,.98,t)
	var stance := (1.0-smoothstep(.15,1.6,rate)) if not _boss and tuck==0 else 0.0
	var step := plant*(1-reset)*stance
	var shift := smoothstep(.14,impact+.045,t)*(1-smoothstep(impact+.09,.94,t))*stance
	_pivot.position.z = -(.225+.075*_weight)*shift
	_pivot.position.x = -.052*shift
	_pivot.position.y -= (.079+.027*_weight)*shift
	for i in 2:
		var phase := fposmod(_step+i*.5,1.0)
		var side := -1 if i==0 else 1
		var base := Vector3(.184*side,.12,-.025*side)
		base.z += .143*side*clampf(absf(_travel.x)*.4,0,1)
		var local := basis.inverse()*(_anchors[i]-position)/length
		var swing := clampf((phase-contact)/(1-contact),0,1)
		if rate<.08 or tuck>0:
			local = local.move_toward(base,dt*4.8)
		elif swing>0:
			var reach := velocity*(contact*.5/cycle)
			local = base+reach*(2*smoothstep(.0,1.,swing)-1)
			# Continue the backward arc beyond toe-off to avoid a velocity pop.
			local -= velocity.normalized()*.142*sin(TAU*swing)*running
			local.y += (.133+.18*running)*sin(PI*swing)
		if local.distance_to(base)>.685:
			local = base+(local-base).limit_length(.685)
		_anchors[i] = position+basis*local*length
		var hip := _legs[i].position
		if i==0:
			local.z -= (.47+.14*_weight)*step
			local.x -= .04*step
			local.y += .092*stance*(sin(PI*plant)+.72*sin(PI*reset))
		if floor_height.is_valid() and tuck==0:
			var sample := position+basis*local*length
			local.y += clampf(floor_height.call(sample.x,sample.z)-position.y,-.12,.16)/length
		var foot := local-_pivot.position/length
		foot = foot.lerp(Vector3(.192*side,-.275,.155),tuck)
		var span := (foot-hip).limit_length(.968)
		var pole := Vector3(.15*side,0,-1).slide(span.normalized()).normalized()
		var knee := hip+.5*span+pole*sqrt(maxf(0,.485*.485-span.length_squared()*.25))
		_legs[i].quaternion = Quaternion(Vector3.DOWN,(knee-hip).normalized())
		_shins[i].position = knee
		_shins[i].quaternion = Quaternion(Vector3.DOWN,(hip+span-knee).normalized())
		_boots[i].position = hip+span
		_boots[i].rotation.x = -.48*sin(PI*swing)*_lift-.89*tuck

func pose(_speed: float, attack: float, roll: float, rage: bool):
	var dt := get_physics_process_delta_time()
	_clock += dt
	hurt = move_toward(hurt,0,dt*4.4)
	var r := maxf(0,roll)
	var tuck := smoothstep(0,.24,r)*(1-smoothstep(.72,1,r))
	_pivot.rotation.x = -TAU*smoothstep(.109,.915,r)
	var t := maxf(0,attack)
	var impact := .5+.07*_weight
	_gait(dt,tuck,t,impact)
	var stride := sin(_step*TAU)*_lift
	var load := smoothstep(0,impact-.129,t)
	var cut := smoothstep(impact-.147,impact+.147,t)
	var recover := 1-smoothstep(impact+.151,1,t)
	var arc := load*recover
	var recoil := hurt*hurt
	var twist := (.74-1.57*cut)*arc
	var lean := (.12-.41*cut)*arc
	if not _boss:
		var drive := smoothstep(impact-.26,impact+.035,t)
		lean = -(.045+(.26+.075*_weight)*drive)*arc
		twist = (.42-1.04*cut)*arc
	_body.position = Vector3(stride*.027,.011*sin(_clock*2)-.09*tuck,.32*tuck+.136*recoil)
	_body.rotation = Vector3(-.21*_lean-1.01*tuck+.34*recoil+lean,twist+.137*stride,-.16*recoil-.027*_travel.x)
	_off.rotation = Vector3(.31+.35*stride+.53*tuck+.35*arc,0,.176+.36*arc)
	_arm.rotation = Vector3(.19-.44*stride+arc*(1.66-.76*cut)+.41*tuck,0,-.266-.29*arc)
	_arm.rotation.z -= shoulder_lift
	_off.rotation.z += shoulder_lift
	_body.rotation.z += hip_roll
	_effort = arc
	# The wrist drives a wide horizontal slash or a descending diagonal.
	var yaw := lerpf(.88,(1.94-4.21*cut)*(1-.36*_weight),arc)
	var pitch := lerpf(-.27,lerpf(.84+.61*_weight,-.48,cut+.23*_weight*sin(PI*cut)),arc)
	var orientation := Basis.from_euler(Vector3(pitch-PI/2,yaw,0))
	var folded := Basis(Vector3.BACK,PI/2)
	if _boss:
		if attack>=0:
			var key := Keys.sample(Keys.SWEEP if rage else Keys.CLEAVE,t)
			_arm.rotation = Vector3(key.z,0,key.w)
			orientation = Basis.from_euler(Vector3(key.y-PI/2,key.x,0))
		_blade.basis = (_body.basis*_arm.basis).inverse()*orientation.slerp(folded,tuck)
	else:
		_arms(t,cut,arc,orientation.slerp(folded,tuck))
	_cloak.rotation = Vector3(-.12-.22*maxf(_lean,0)-.077*sin(_clock*3)-.4*arc,-twist*.6,.062*_travel.x)
	_fringe.rotation = Vector3(-.075-.19*sin(_clock*5.4)-.14*_lift,.13*sin(_clock*4),.077*stride)
	_cloak.scale.y = (1.0 if _boss else .605)-.26*tuck
	_crown.rotation.z = _clock*(.21 if rage else .065)
	_glow.emission_energy_multiplier = 4+sin(_clock*9) if rage else 2.0

	_skin()

# Local FK poses blend into a two-link solve in chest space.
func _arms(t:float, cut:float, arc:float, orientation:Basis):
	_lock = smoothstep(.10,.30,t)*(1-smoothstep(.74,.96,t))*smoothstep(.6,.98,_weight)
	var direction := _body.basis.inverse()*orientation
	var center := Vector3(0,.53-.205*cut,-.37-.048*sin(PI*cut))
	for i in 2:
		var upper := _arm if i==0 else _off
		var lower := _forearms[i]
		var side := -1.0 if i==0 else 1.0
		var flex := .29+(.82*(1-cut)+.08)*arc if i==0 else .36+.14*arc
		lower.rotation = Vector3(flex,0,-side*.13)
		if _lock<=0: continue
		var wrist := center-direction.y*side*.094
		var span := (wrist-upper.position).limit_length(.6799)
		var axis := span.normalized()
		var pole := Vector3(side,-.87,.21).slide(axis).normalized()
		var elbow := span*.5+pole*sqrt(maxf(0,.34*.34-span.length_squared()*.25))
		var shoulder := Quaternion(Vector3.DOWN,elbow.normalized())
		var fore := Quaternion(Vector3.DOWN,(span-elbow).normalized())
		upper.quaternion = upper.quaternion.slerp(shoulder,_lock)
		lower.quaternion = lower.quaternion.slerp(shoulder.inverse()*fore,_lock)
	_blade.basis = (_arm.basis*_forearms[0].basis).inverse()*direction
	_support.basis = Basis(Vector3.RIGHT,PI/2).slerp((_off.basis*_forearms[1].basis).inverse()*direction,_lock)

func _skin():
	if joints:
		for i in 2:
			joints.bend(i,_shins[i].position,_legs[i].basis,_shins[i].basis)
			var arm := _arm if i==0 else _off
			var inward := Basis(Vector3.BACK,(-1 if i==0 else 1)*PI*.5)
			joints.bend(2+i,_body.transform*arm.position,_body.basis*inward,_body.basis*arm.basis)
			joints.bend(4+i,_legs[i].position,_body.basis,_legs[i].basis)
		joints.grip(0,_body.transform*_arm.transform*_forearms[0].transform*_blade.transform,minf(1,sword_grip+.25*_effort))
		var handle := _forearms[1].transform*_support.transform
		joints.grip(1,_body.transform*_off.transform*handle,minf(1,shield_grip+.45*maxf(_guard,_lock)))

func effects(echo: bool, parrying: bool, heavy: bool):
	if _boss: return
	var dt := get_physics_process_delta_time()
	_edge.visible = echo
	if echo:
		_edge.scale.x = 1.04+.04*sin(_clock*11)
		_glow.emission_energy_multiplier = 4.5+sin(_clock*11)
	_guard = move_toward(_guard,float(parrying),dt*(17 if parrying else 7))
	_off.rotation.x = lerpf(_off.rotation.x,1.52,_guard)
	_off.rotation.y = 1.04*_guard
	if _guard>0: _skin()
	_seal.visible = parrying
	if parrying:
		_seal.rotation.x = _clock*3
		_seal.scale = Vector3.ONE*(.8+.3*_guard)
	_weight = move_toward(_weight,float(heavy),dt*10)
