extends "../checks/check.gd"
## Draft 42: pictures v42_* of the pink sunset and the riverside garden of Gauhati, triangles and graphics time. Words: low. Run with -w.
var city: Node

func _go() -> void:
	skip_the_start()
	var low := "low" in OS.get_cmdline_user_args()
	load("res://scripts/draft27/d27_graphics.gd").preset("LOW" if low else "HIGH")
	change_scene_to_file("res://scenes/gauhati.tscn")
	await until(func() -> bool: return current_scene and current_scene.get("walk") and current_scene.walk.ui and current_scene.get("ready_"), 80.0)
	var s := current_scene
	var walk: Node = s.walk
	walk.keyboard = false
	var park: Node = s.walk.get_tree().root.find_child("LuitGarden", true, false)
	if park == null:
		print("TK WRONG no garden")
		quit(1)
		return
	city = park.pl.city
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	var cam := Camera3D.new()
	s.add_child(cam)
	cam.environment = walk.cam.environment
	cam.far = walk.cam.far
	walk.ui.visible = false
	walk.filmed = true
	walk.rig.visible = false
	# name, metres along, metres inland, up, looks at metres along, inland, up
	var L: float = park._long
	for v: Array in [["gate", 21.0, 40.0, 2.4, 21.0, 10.0, 3.2], ["way", 88.0, 3.4, 1.8, 60.0, 5.0, 2.0], ["river", 150.0, 5.0, 2.2, 90.0, -26.0, 2.4], ["pavilion", 172.0, 8.0, 2.2, 189.0, 15.0, 2.2],
			["pergola", 122.0, 4.0, 1.8, 105.0, 3.6, 2.0], ["high", 330.0, 38.0, 22.0, 240.0, 6.0, 4.0], ["end", L - 60.0, 3.0, 2.0, L, 3.0, 3.0]]:
		var a: Vector3 = park.at(v[1], v[2], v[3])
		walk.put(park.at(v[1], minf(v[2], 5.0), 0.1), 0.0)
		cam.position = a
		cam.look_at(park.at(v[4], v[5], v[6]))
		cam.make_current()
		await secs(1.6 if not "looks" in OS.get_cmdline_user_args() else 0.0)
		if not "looks" in OS.get_cmdline_user_args():
			await shot(cam, v[0])
	var S: GDScript = load("res://scripts/draft42/d42_sunset.gd")
	var spots: Dictionary = park.pl.spots
	var road: Vector3 = spots.get("market", park.at(100, 45))
	for look: String in ["golden", "mix", "storm"]:
		config.override("d42_sunset", "look", look)
		S.air(cam.environment)
		S.light(city.sun)
		S.water(city.get_node("River").material_override)
		for q: Array in [["a", park.at(150, 5, 2.2), park.at(90, -30, 5.5)], ["b", park.at(330, 46, 24), park.at(200, 60, 12)], ["c", road + Vector3.UP * 2, road + Vector3(9, 2.6, 4)]]:
			walk.put(Vector3(q[1].x, 0.1, q[1].z), 0.0)
			cam.position = q[1]
			cam.look_at(q[2])
			await secs(1.0)
			await shot(cam, "look_%s_%s" % [look, q[0]])
	var up: float = walk._floor(park.at(100.0, 3.0, 0.5), 0.5, 1.5)
	print("TK  floor on the promenade ", up, "  length ", L)
	quit()


func shot(cam: Camera3D, n: String) -> void:
	cam.make_current()
	var ms := 0.0
	for i in 20:
		await process_frame
		ms += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()) / 20.0
	print("TK %s: %.2f ms, %d thousand triangles, %d calls" % [n, ms, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	im.resize(960, 540)
	im.save_jpg("res://.godot/quick_test/pictures/v42_%s.jpg" % n, 0.86)
