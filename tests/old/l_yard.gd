extends "res://tests/checks/check.gd"
## The buildings upgrade in the fight yard ([d40_yard]): the driver snaps, the fight begins, then pictures and what they cost. Words: low, off. -w
## View (metres of the yard: along, to the left, height): [name, camera, looks at]
const VIEWS := [["arrive", Vector3(67, 30, 1.8), Vector3(110, 38, 4)], ["fight", Vector3(80, 14, 2.2), Vector3(78, 40, 4)], ["shops", Vector3(100, 20, 1.8), Vector3(92, 47, 5)], ["row", Vector3(20, 18, 2.0), Vector3(70, 45, 5)],
	["other side", Vector3(80, 28, 1.8), Vector3(90, -30, 6)], ["far wall", Vector3(120, 12, 1.8), Vector3(172, 14, 4)], ["near end", Vector3(50, 12, 1.8), Vector3(0, 14, 4)], ["lane", Vector3(67.5, 34, 1.8), Vector3(67.5, 66, 3)],
	["high", Vector3(90, -8, 13), Vector3(90, 45, 6)], ["wall close", Vector3(120, 32, 1.7), Vector3(128, 47, 4)]]

func _go() -> void:
	skip_the_start()
	var words := OS.get_cmdline_user_args()
	load("res://scripts/draft27/d27_graphics.gd").preset("LOW" if "low" in words else "HIGH")
	if "off" in words and config.has_value("d40_yard", "enabled"):
		config.override("d40_yard", "enabled", false)
	var n := ("low" if "low" in words else "high") + ("_off" if "off" in words else "")
	change_scene_to_file("res://scenes/main.tscn")
	await process_frame
	await until(func() -> bool: return current_scene and current_scene.get("ride") and current_scene.ride._auto, 30.0)
	await secs(3.0)
	var main := current_scene
	main.ride.force_snap()
	if not await until(func() -> bool: return main.d4 != null and main.d4.fight and main.d4.fight.player and main.d4.fight.drivers.size() > 0, 60.0):
		done(false, "the fight did not start")
		return
	await secs(1.5)
	var yard: Node3D = main.find_child("FightYard", true, false)
	for l in root.find_children("*", "CanvasLayer", true, false):
		l.visible = false
	var view := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	var old := root.get_camera_3d()
	paused = true
	var c := Camera3D.new()
	root.add_child(c)
	c.fov = 62
	c.far = old.far
	for i in VIEWS.size():
		var v: Array = VIEWS[i]
		c.position = yard.to_global(Track.point(v[1].x, v[1].y, v[1].z))
		c.look_at(yard.to_global(Track.point(v[2].x, v[2].y, v[2].z)))
		var sum := 0.0
		for f in 50:
			c.make_current()
			await process_frame
			if f >= 20:
				sum += RenderingServer.viewport_get_measured_render_time_gpu(view) / 30.0
		print("LY  %s %s: graphics %.2f ms, %d triangles, %d draw calls, %d MB" % [n, v[0], sum, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576])
		root.get_texture().get_image().save_jpg("res://.godot/quick_test/pictures/y_%s_%d.jpg" % [n, i], 0.92)
	done(true, "pictures")
