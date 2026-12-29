extends "res://tests/checks/check.gd"
## Colour grading ([d39_grade]): the same picture before (b) and after (a), and what it costs. Words: places (island port gauhati palace school street night), low. -w
const AT := {"island": [Vector3(4, 0, -92), Vector3(0, 5, -112)], "port": null, "gauhati": null, "palace": [Vector3(20, 0, 30), Vector3(0, 4.5, 46)], "school": [Vector3(0, 0.05, 11), Vector3(0, 2, 0)]}

func _go() -> void:
	skip_the_start()
	var words := OS.get_cmdline_user_args()
	load("res://scripts/draft27/d27_graphics.gd").preset("LOW" if "low" in words else "HIGH")
	var view := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	for place in ["island", "port", "gauhati", "palace", "school", "street", "night"]:
		if not place in words:
			continue
		var street: bool = place in ["street", "night"]
		if not (place == "night" and "street" in words):
			change_scene_to_file("res://scenes/%s.tscn" % ("main" if street else place))
			await process_frame
			if street:
				await until(func() -> bool: return current_scene and current_scene.get("ride") and current_scene.ride._auto, 30.0)
				await secs(6.0)
			else:
				await until(func() -> bool: return current_scene and current_scene.get("ready_") and current_scene.get("walk") and current_scene.walk.ui, 60.0)
				await secs(1.0)
				current_scene.walk.keyboard = false
				if current_scene.get("watch"):
					current_scene.watch.blind = true
		var s: Node = current_scene
		if AT.get(place):
			var to: Vector3 = AT[place][1] - AT[place][0]
			s.walk.put(AT[place][0] + Vector3.UP * 0.05, atan2(-to.x, -to.z))
			await secs(1.5)
		if place == "night":
			var n: Node = load("res://scripts/draft18/d18_night.gd").new()
			s.add_child(n)
			n.begin(s)
			n.jump(1.0)
			await secs(0.5)
		var e: Environment = s.get_node("WorldEnvironment").environment if street else s.walk.cam.environment
		var new_: Texture = e.adjustment_color_correction
		var was := e.adjustment_enabled
		paused = true
		var cost := []
		for k in 2:
			e.adjustment_color_correction = new_ if k == 0 else null
			e.adjustment_enabled = true if k == 0 else street
			var sum := 0.0
			for f in 50:
				await process_frame
				if f >= 10:
					sum += RenderingServer.viewport_get_measured_render_time_gpu(view) / 40.0
			cost.append(sum)
			await RenderingServer.frame_post_draw
			var im := root.get_texture().get_image()
			im.resize(1280, 720)
			im.save_jpg("res://.godot/quick_test/pictures/c_%s_%s.jpg" % [place, "ab"[k]], 0.9)
		e.adjustment_color_correction = new_
		e.adjustment_enabled = was
		if place == "island":      # the shut palace from the air
			var c := Camera3D.new()
			s.add_child(c)
			c.environment = e
			c.far = 400.0
			c.position = Vector3(-14, 15, -66)
			c.look_at(Vector3(2, 10, -118))
			c.make_current()
			for f in 20:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("res://.godot/quick_test/pictures/c_closed.jpg", 0.9)
		paused = false
		print("TC  %s: table %s, graphics %.2f ms, without %.2f ms" % [place, new_, cost[0], cost[1]])
	done(true, "pictures")
