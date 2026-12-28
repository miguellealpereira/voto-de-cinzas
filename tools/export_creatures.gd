extends SceneTree

# Export the visible neutral poses without audio, markers or combat rings.
func _initialize():
	call_deferred("run")

func run():
	var names := ["Loba","Grifo","Aranha","Cervo","Serpente","Escorpiao","Sapo","Corvo","Dragao"]
	for i in 9:
		var beast := preload("res://beast.gd").new()
		root.add_child(beast)
		beast.setup(i,true)
		beast.tick(0,Vector3.FORWARD*8,1)
		beast.body.name = names[i]
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		if doc.append_from_scene(beast.body,state)!=OK or doc.write_to_filesystem(state,"res://models/creatures/"+names[i]+".glb")!=OK:
			quit(1)
			return
		beast.queue_free()
		await process_frame
	quit()
