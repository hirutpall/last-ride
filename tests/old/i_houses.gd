extends SceneTree
## The buildings upgrade on the island ([d37_kit]): pictures of block 21 (before the gate of the port) and what they cost. Words: low, off, tag. -w
const VIEWS := [["road north", Vector3(6, 1.7, 35.5), Vector3(22, 2.6, 42)], ["corner", Vector3(-9, 3, 33), Vector3(8, 2.5, 48)], ["road west", Vector3(-6.5, 1.7, 52), Vector3(0, 2.6, 66)], ["corner south", Vector3(-8, 3.4, 84), Vector3(8, 2.5, 70)], ["yard", Vector3(13.5, 1.7, 62), Vector3(22, 3, 50)], ["roof", Vector3(18, 6.1, 72), Vector3(14, 5, 45)], ["close", Vector3(5, 1.7, 38), Vector3(8, 2.2, 42)], ["from above", Vector3(-14, 13, 30), Vector3(16, 3, 58)]]


func _initialize() -> void:
	if not "/.godot/quick_test/" in OS.get_user_data_dir().replace("\\", "/"):
		quit(3)
		return
	var words := OS.get_cmdline_user_args()
	await process_frame
	var config := root.get_node("/root/Config")
	load("res://scripts/draft18/d18_age.gd")._known = "adult"
	load("res://scripts/draft24/d24_save.gd").put("story", true)
	config.override("d28_checkpoint", "enabled", false)
	config.override("d22_first", "enabled", false)
	config.override("d23_wake", "enabled", false)
	load("res://scripts/draft27/d27_graphics.gd").preset("LOW" if "low" in words else "HIGH")
	load("res://scripts/draft18/d18_street_lights.gd").set_level("low" if "low" in words else "high")
	if "off" in words:
		config.override("d37_kit", "enabled", false)
	var name_ := ("low" if "low" in words else "high") + ("_off" if "off" in words else "")
	change_scene_to_file("res://scenes/island.tscn")
	while not (current_scene and current_scene.get("ready_")):
		await process_frame
	var s: Node = current_scene
	await create_timer(1.0).timeout
	s.walk.ui.visible = false
	s.walk.keyboard = false
	for l in s.get_children():
		if l is CanvasLayer:
			l.visible = false
	s.walk.rig.visible = false
	var view := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	var c := Camera3D.new()
	s.add_child(c)
	c.fov = 62
	c.far = 600
	c.environment = s.walk.cam.environment
	for i in VIEWS.size():
		var v: Array = VIEWS[i]
		var back: Vector3 = ((v[1] - v[2]) * Vector3(1, 0, 1)).normalized()
		s.walk.at = (v[1] + back * 5.0) * Vector3(1, 0, 1) + Vector3.UP * 0.05
		c.position = v[1]
		c.look_at(v[2])
		c.make_current()
		await create_timer(0.8).timeout
		c.make_current()
		var sum := 0.0
		for k in 60:
			await process_frame
			sum += RenderingServer.viewport_get_measured_render_time_gpu(view)
		print("TK  %s %s: graphics %.2f ms, %d triangles, %d draw calls, %d MB pictures" % [name_, v[0], sum / 60.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576])
		await RenderingServer.frame_post_draw
		var im := root.get_texture().get_image()
		im.resize(1280, 720)
		im.save_jpg("res://.godot/quick_test/pictures/k_%s_%d.jpg" % [name_, i], 0.88)
	quit()
