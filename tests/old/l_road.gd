extends "res://tests/checks/check.gd"
## The buildings upgrade on the street of the ride ([d40_street]): pictures along the road and what they cost. Words: low, off. -w
## View: [name, camera (metres along, to the left, height), looks at]
const VIEWS := [["start", Vector3(62, 0, 1.8), Vector3(90, 14, 6)], ["row", Vector3(130, -2, 1.8), Vector3(160, 13, 5)], ["close", Vector3(330, 5, 1.7), Vector3(342, 13, 5)], ["roofs", Vector3(395, -14, 12), Vector3(425, 14, 9)],
	["ahead", Vector3(620, 0, 2.6), Vector3(700, 6, 6)], ["right", Vector3(700, 2, 2.0), Vector3(760, -45, 12)], ["lane", Vector3(905, 2, 1.8), Vector3(925, 14, 5)], ["stop", Vector3(1135, 1, 1.8), Vector3(1152, 14, 4)],
	["back", Vector3(1300, 0, 2.2), Vector3(1250, 10, 6)], ["end", Vector3(1600, 0, 3.0), Vector3(1750, 0, 8)],
	["yard", Vector3(640, 44, 2.0), Vector3(660, 23, 6)], ["yard long", Vector3(600, 40, 3.0), Vector3(680, 25, 6)]]

func _go() -> void:
	skip_the_start()
	var words := OS.get_cmdline_user_args()
	load("res://scripts/draft27/d27_graphics.gd").preset("LOW" if "low" in words else "HIGH")
	if "off" in words and config.has_value("d40_street", "enabled"):
		config.override("d40_street", "enabled", false)
	var n := ("low" if "low" in words else "high") + ("_off" if "off" in words else "")
	change_scene_to_file("res://scenes/main.tscn")
	await process_frame
	await until(func() -> bool: return current_scene and current_scene.get("ride") and current_scene.ride._auto, 30.0)
	await secs(3.0)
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
		c.position = Track.point(v[1].x, v[1].y, v[1].z)
		c.look_at(Track.point(v[2].x, v[2].y, v[2].z))
		var sum := 0.0
		for f in 50:
			c.make_current()
			await process_frame
			if f >= 20:
				sum += RenderingServer.viewport_get_measured_render_time_gpu(view) / 30.0
		print("LR  %s %s: graphics %.2f ms, %d triangles, %d draw calls, %d MB" % [n, v[0], sum, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576])
		root.get_texture().get_image().save_jpg("res://.godot/quick_test/pictures/s_%s_%d.jpg" % [n, i], 0.92)
	done(true, "pictures")
