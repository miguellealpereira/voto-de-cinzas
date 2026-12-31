extends SceneTree

func _initialize():
	call_deferred("check")

func check():
	var arena := preload("res://arena.gd").new()
	root.add_child(arena)
	var count := 0
	for light in arena.get_children():
		if light is DirectionalLight3D and light.shadow_enabled:
			if light.shadow_blur > 1.0 and light.directional_shadow_fade_start < 1.0:
				count += 1
	var key := "rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality"
	var ok := count == 1 and int(ProjectSettings.get_setting(key+".mobile")) >= 1
	print("SHADOWS PASS" if ok else "SHADOWS FAIL")
	quit(0 if ok else 1)
