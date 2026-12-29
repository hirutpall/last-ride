extends SceneTree
## Draft 36: how the port looks ([d36_look]): pictures of twelve views and how long the graphics chip needs for each. Words: low, off (as in grey
## blocks). Run it with -w.
const VIEWS := [["lane", Vector3(2, 0, 50), 0.0], ["apron", Vector3(4, 0, -8), 0.0], ["quay", Vector3(-14, 0, -58), -0.5], ["hangar", Vector3(24, 0, -30), -1.6], ["inside", Vector3(50, 0, -34), -1.57], ["yard", Vector3(4, 0, 100), 0.1], ["boxes", Vector3(46, 0, 4), -1.2], ["wall", Vector3(9, 0, 26), -1.0], ["front", Vector3(27, 0, 56), 0.0], ["side", Vector3(-3, 0, 38), 1.2], ["yard house", Vector3(-20, 0, 108), 0.35], ["high-rise", Vector3(36, 0, 110), 2.5]]
## Word kit: these instead [name, camera, looks at], as i_houses does.
const KIT := [["over the port", Vector3(6, 41, 139), Vector3(4, 0, 40)], ["roofs of the yard", Vector3(40, 17, 116), Vector3(10, 6, 80)], ["containers", Vector3(48, 1.8, 8), Vector3(74, 3, 22)], ["containers above", Vector3(50, 9, 0), Vector3(90, 1, 30)], ["hangar", Vector3(22, 24, -4), Vector3(60, 9, -36)], ["gate", Vector3(-16, 2, 84), Vector3(10, 5, 60)], ["warehouse", Vector3(3, 1.8, 6), Vector3(-16, 4, 28)], ["yard wall", Vector3(40, 1.8, 74), Vector3(70, 4, 60)]]


func _initialize() -> void:
	if not "/.godot/quick_test/" in OS.get_user_data_dir().replace("\\", "/"):
		quit(3)
		return
	var words := OS.get_cmdline_user_args()
	await process_frame
	load("res://scripts/draft18/d18_age.gd")._known = "adult"
	load("res://scripts/draft27/d27_graphics.gd").preset("LOW" if "low" in words else "HIGH")
	load("res://scripts/draft18/d18_street_lights.gd").set_level("low" if "low" in words else "high")
	if "off" in words:
		root.get_node("/root/Config").override("d36_look", "enabled", false)
	if "boxes" in words:      # (without the kit)
		root.get_node("/root/Config").override("d37_port", "enabled", false)
	load("res://scripts/draft28/d28_checkpoint.gd").file = "user://p_look_%s.cfg" % "_".join(words)
	load("res://scripts/draft28/d28_checkpoint.gd").going = {"id": "port", "data": {"step": "done", "roof": 0}}
	load("res://scripts/draft36/d36_scene.gd").again = true
	change_scene_to_file("res://scenes/port.tscn")
	while not (current_scene and current_scene.get("ready_")):
		await process_frame
	var s: Node = current_scene
	root.get_node("/root/Config").override("d36_port", "signs", false)
	for l in get_nodes_in_group("d36_signs"):
		l.visible = false
	await secs(1.0)
	s.walk.ui.visible = false
	s.show_test(false)
	var view := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	var name_ := "off" if "off" in words else "low" if "low" in words else "high"
	if "kit" in words:
		name_ += "_boxes" if "boxes" in words else "_kit"
		for l in s.get_children():
			if l is CanvasLayer:
				l.visible = false
		var c := Camera3D.new()
		s.add_child(c)
		c.fov = 62
		c.far = 600
		c.environment = s.walk.cam.environment
		s.walk.rig.visible = false
		s.walk.keyboard = false
		for i in KIT.size():
			var e: Array = KIT[i]
			var back: Vector3 = ((e[1] - e[2]) * Vector3(1, 0, 1)).normalized()
			if e[1].y < 5.0:
				s.go_to((e[1] + back * 6.0) * Vector3(1, 0, 1), 0.0)
			c.position = e[1]
			c.look_at(e[2])
			c.make_current()
			await secs(0.8)
			c.make_current()
			var sum := 0.0
			for k in 60:
				await process_frame
				sum += RenderingServer.viewport_get_measured_render_time_gpu(view)
			print("TL  %s %s: graphics %.2f ms, %d triangles, %d draw calls, %d MB pictures" % [name_, e[0], sum / 60.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576])
			await RenderingServer.frame_post_draw
			var im := root.get_texture().get_image()
			im.resize(1280, 720)
			im.save_jpg("res://.godot/quick_test/pictures/l_%s_%d.jpg" % [name_, i], 0.88)
		quit()
		return
	for i in VIEWS.size():
		s.go_to(VIEWS[i][1], VIEWS[i][2])
		s.mission.sneak.company.place_mates()
		await secs(1.2)
		var sum := 0.0
		for k in 60:
			await process_frame
			sum += RenderingServer.viewport_get_measured_render_time_gpu(view)
		print("TL  %s %s: graphics %.2f ms, %d triangles, %d draw calls" % [name_, VIEWS[i][0], sum / 60.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		await RenderingServer.frame_post_draw
		var im := root.get_texture().get_image()
		im.resize(1280, 720)
		im.save_jpg("res://.godot/quick_test/pictures/l_%s_%d.jpg" % [name_, i], 0.88)
	quit()


func secs(t: float) -> void:
	await create_timer(t).timeout
