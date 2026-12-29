extends "base.gd"
## Pictures of the parkour roofs and what they cost ([d39_parkour] soft lamps, roofs that shine a little). Words: low, hard (as before). -w
## View: [name, he stands (x, y, s), looks at (x, y, s)] in the numbers of D19Course.
const VIEWS := [["vents", Vector3(-3, 0.4, 26), Vector3(1, -1.2, 46)], ["alley", Vector3(0.4, -5.6, 74), Vector3(0, -5.8, 100)], ["site", Vector3(3, -1.0, 106), Vector3(-2, -2.6, 128)], ["hall", Vector3(1.4, -2.7, 173), Vector3(-0.5, -3.6, 200)],
	["low", Vector3(-4, -7.0, 210), Vector3(2, -8.0, 235)], ["hotel", Vector3(-2, -44.6, 320), Vector3(3, -46.6, 350)], ["yard", Vector3(3, -47.6, 394), Vector3(-2, -49.6, 420)], ["last", Vector3(-12, -42.4, 441), Vector3(4, -44.4, 462)]]


func _initialize() -> void:
	await process_frame; await process_frame
	C = root.get_node("Config"); C.override("d22_first", "enabled", false)
	var words := OS.get_cmdline_user_args()
	load("res://scripts/draft27/d27_graphics.gd").preset("LOW" if "low" in words else "HIGH")
	if "hard" in words and C.has_value("d39_parkour", "enabled"): C.override("d39_parkour", "enabled", false)
	var n := ("low" if "low" in words else "high") + ("_hard" if "hard" in words else "")
	var K = load("res://scripts/draft28/d28_checkpoint.gd"); load("res://scripts/draft18/d18_age.gd")._known = "adult"; load("res://scripts/draft16/d16_location_menu.gd").shown = true; load("res://scripts/draft16/d16_intro.gd").played = true
	for q in [["17/d17_finisher_bag", "finishers"], ["22/d22_tokens", "tokens"], ["22/d22_first", "techniques"], ["24/d24_save", "island"], ["28/d28_checkpoint", "checkpoint"]]: load("res://scripts/draft%s.gd" % q[0]).file = "user://%s_test_f%d.cfg" % [q[1], OS.get_process_id()]
	K.resume(self, {"id": "run", "data": {"story": [true, true, true], "personality": 33, "stops": 2, "count": 2, "rage": 30.0, "tokens": 50.0}})
	var t0 := Time.get_ticks_msec(); var k = null
	while Time.get_ticks_msec() - t0 < 60000:
		await process_frame
		var l = root.find_children("*", "Node3D", true, false) if Engine.get_process_frames() % 30 == 0 else []
		l = l.filter(func(x): return x.get_script() and x.get_script().resource_path.ends_with("d19_parkour.gd"))
		if l.size(): k = l[0]
		var c0 = K.here(self)
		if k and k.state == "play" and c0 and not c0.restoring: break
	if k == null: print("LP no parkour"); quit(); return
	await secs(1.0)
	k.set_process(false); k.set_physics_process(false)
	for l in root.find_children("*", "CanvasLayer", true, false): l.visible = false
	var old := root.get_camera_3d()
	var c := Camera3D.new(); root.add_child(c); c.fov = 66; c.far = old.far; c.environment = old.environment
	var view := root.get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(view, true)
	var T: Transform3D = k.course.global_transform; var At = load("res://scripts/draft19/d19_course.gd")
	for i in VIEWS.size():
		var v: Array = VIEWS[i]
		k._light.position = k.course.transform * At.at(v[1] + Vector3(1.2, 1.6, 4.0))
		c.global_position = T * At.at(v[1]); c.look_at(T * At.at(v[2]))
		var sum := 0.0
		for j in 80:
			c.make_current(); await process_frame
			if j >= 40: sum += RenderingServer.viewport_get_measured_render_time_gpu(view)
		print("LP  %s %s: graphics %.2f ms, %d triangles" % [n, v[0], sum / 40.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		root.get_texture().get_image().save_jpg("res://.godot/quick_test/pictures/k_%s_%d.jpg" % [n, i])
	quit()
