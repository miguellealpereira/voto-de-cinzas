extends Skeleton3D

# One shared skin. Each cross-section has its own rotation to preserve volume.
const SIDES := 12
const LOOPS := 7
const RADII := [.68,1.04,.97,1.09,.97,1.04,.68]
const JOINTS := ["knee_L","knee_R","shoulder_L","shoulder_R","hip_L","hip_R"]
const FIRST_DIGIT := 42
const SEGMENTS := 6
var fabric := MeshInstance3D.new()

func build():
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for joint in JOINTS.size():
		var radius := .108 if joint<2 else .139 if joint<4 else .145
		for row in LOOPS:
			var bone := add_bone("%s_%d"%[JOINTS[joint],row])
			var first := bone*SIDES
			for j in SIDES:
				var angle := TAU*j/SIDES
				var normal := Vector3(cos(angle),0,sin(angle))
				# Anchor the cuffs and soften the folds toward the center.
				var w := .16 if row in [2,3,4] else .09 if row in [1,5] else 0.0
				st.set_bones(PackedInt32Array([bone,maxi(0,bone-1),mini(FIRST_DIGIT-1,bone+1),0]))
				st.set_weights(PackedFloat32Array([1-2*w,w,w,0]))
				st.set_normal(normal)
				st.set_color(Color("536173") if row in [1,5] else Color("242839") if row==3 else Color("111725"))
				st.add_vertex(normal*radius*RADII[row])
				if row>0:
					var a := first+j
					var b := first+(j+1)%SIDES
					for idx in [a-SIDES,a,b-SIDES,a,b,b-SIDES]:
						st.add_index(idx)
	_digits(st)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = .94
	mat.rim_enabled = true
	mat.rim = .13
	st.set_material(mat)
	fabric.mesh = st.commit()
	fabric.skin = create_skin_from_rest_transforms()
	fabric.skeleton = NodePath("..")
	fabric.custom_aabb = AABB(Vector3(-1.6,-1.6,-1.6),Vector3(3.2,3.2,3.2))
	add_child(fabric)

func bend(joint:int, center:Vector3, proximal:Basis, distal:Basis):
	var start := proximal.get_rotation_quaternion()
	var end := distal.get_rotation_quaternion()
	var reach := .193 if joint<2 else .235 if joint<4 else .16
	for row in LOOPS:
		var t := float(row)/(LOOPS-1)
		var q := start.slerp(end,smoothstep(0,1,t))
		var bone := joint*LOOPS+row
		set_bone_pose_rotation(bone,q)
		set_bone_pose_position(bone,center+q*Vector3.UP*reach*(1-2*t))

func _digits(st:SurfaceTool):
	for digit in 10:
		var first := FIRST_DIGIT*SIDES+digit*5*SEGMENTS
		var base := FIRST_DIGIT+3*digit
		for section in 3:
			add_bone("finger_%d_%d"%[digit,section])
		for row in 5:
			var bone := base+row/2
			var blend := .5 if row%2 else 0.0
			for j in SEGMENTS:
				var angle := TAU*j/SEGMENTS
				var n := Vector3(cos(angle),sin(angle),0)
				st.set_normal(n)
				st.set_bones(PackedInt32Array([bone,mini(base+2,bone+1),0,0]))
				st.set_weights(PackedFloat32Array([1-blend,blend,0,0]))
				st.set_color(Color("9b8461") if row==1 else Color("536173"))
				st.add_vertex(n*(.003 if row==4 else .021))
				if row>0:
					var a := first+row*SEGMENTS+j
					var b := first+row*SEGMENTS+(j+1)%SEGMENTS
					for idx in [a-SEGMENTS,b-SEGMENTS,a,a,b-SEGMENTS,b]:
						st.add_index(idx)

func grip(hand:int, handle:Transform3D, amount:float):
	var side := -1.0 if hand==0 else 1.0
	for finger in 5:
		var thumb := finger==4
		var origin := Vector3(side*.067,.087 if thumb else .059-.041*finger,.068 if thumb else -.062)
		var angle := -1.5 if thumb else 1.05
		for section in 3:
			var bone := FIRST_DIGIT+hand*15+3*finger+section
			var rotation := Basis(Vector3.UP,side*angle)
			set_bone_pose_position(bone,handle*origin)
			set_bone_pose_rotation(bone,(handle.basis*rotation).get_rotation_quaternion())
			angle -= (.46 if thumb else .69)+.57*amount
			origin += Basis(Vector3.UP,side*(angle+.37))*Vector3.BACK*(.055 if thumb else .077)
