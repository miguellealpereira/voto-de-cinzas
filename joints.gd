extends Skeleton3D

# One shared skin. Each cross-section has its own rotation to preserve volume.
const SIDES := 12
const LOOPS := 7
const RADII := [.68,1.04,.97,1.09,.97,1.04,.68]
var fabric := MeshInstance3D.new()

func build():
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for joint in 4:
		var radius := .108 if joint<2 else .139
		for row in LOOPS:
			var bone := add_bone("joint_%d_%d"%[joint,row])
			var first := bone*SIDES
			for j in SIDES:
				var angle := TAU*j/SIDES
				var normal := Vector3(cos(angle),0,sin(angle))
				st.set_bones(PackedInt32Array([bone,0,0,0]))
				st.set_weights(PackedFloat32Array([1,0,0,0]))
				st.set_normal(normal)
				st.set_color(Color("536173") if row in [1,5] else Color("242839") if row==3 else Color("111725"))
				st.add_vertex(normal*radius*RADII[row])
				if row>0:
					var a := first+j
					var b := first+(j+1)%SIDES
					for idx in [a-SIDES,a,b-SIDES,a,b,b-SIDES]:
						st.add_index(idx)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = .94
	st.set_material(mat)
	fabric.mesh = st.commit()
	fabric.skin = create_skin_from_rest_transforms()
	fabric.skeleton = NodePath("..")
	fabric.custom_aabb = AABB(Vector3(-1,-1,-1),Vector3(2,2,2))
	add_child(fabric)

func bend(joint:int, center:Vector3, proximal:Basis, distal:Basis):
	var start := proximal.get_rotation_quaternion()
	var end := distal.get_rotation_quaternion()
	var reach := .193 if joint<2 else .235
	for row in LOOPS:
		var t := float(row)/(LOOPS-1)
		var q := start.slerp(end,smoothstep(0,1,t))
		var bone := joint*LOOPS+row
		set_bone_pose_rotation(bone,q)
		set_bone_pose_position(bone,center+q*Vector3.UP*reach*(1-2*t))
