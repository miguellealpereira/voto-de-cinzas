extends SceneTree
func _initialize(): call_deferred("check")

func triangles(meshes) -> int:
	var count := 0
	for mesh in meshes:
		count += mesh.surface_get_array_len(0)/3
	return count

func check():
	var ok := true
	var totals := [0,0,0,0,0]
	for region in 9:
		for minor in [false,true]:
			var site := preload("res://landmark.gd").new()
			var animal := preload("res://beast.gd").new()
			root.add_child(site)
			root.add_child(animal)
			site.setup(region,minor,120)
			animal.setup(region,not minor)
			var initial: Mesh = site.get_child(0).mesh
			var body := animal.body
			var hp := animal.hp
			var factor := 1.0 if minor else 1.65
			for step in [[120,4],[104,4],[88,3],[76,3],[60,2],[50,2],[40,1],[30,1],[4,0],[30,0],[34,1],[55,2],[82,3],[105,3],[120,4],[0,0],[120,4]]:
				site.update_detail(step[0])
				animal.update_detail(step[0]*factor*.5)
				ok = ok and site.level==step[1] and animal.level==step[1]
			ok = ok and initial==site.get_child(0).mesh and animal.body==body and animal.hp==hp
			var prev := [999999,999999]
			for i in 5:
				var counts := [triangles(site.variants[i]),triangles(animal.variants[i].values())]
				if counts[0]>=prev[0] or counts[1]>=prev[1]: print(region,minor,i,counts,prev)
				ok = ok and counts[0]<prev[0] and counts[1]<prev[1]
				totals[i] += counts[0]+counts[1]
				prev = counts
			site.free()
			animal.free()
	print("LOD PASS" if ok else "LOD FAIL", totals)
	quit(0 if ok else 1)
