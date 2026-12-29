extends SceneTree
## The buildings upgrade in the palace ([d39_palace]): pictures of courts, roofs and rooms, and what they cost. Words: low, off, hard (lamps with hard circles). -w
## View: [name, place, looks at]
const VIEWS := [["gate court", Vector3(20, 1.7, 30), Vector3(0, 4.5, 46)], ["west court", Vector3(-30, 1.7, 3), Vector3(-46, 4.0, -12)], ["boss front", Vector3(7, 1.7, -23), Vector3(20, 4.2, -36)], ["library", Vector3(-26, 1.7, -31), Vector3(-14, 4.2, -40)],
	["east court", Vector3(32, 1.7, 2), Vector3(46, 4.2, -9)], ["fort", Vector3(14, 1.7, 34), Vector3(-2, 6.0, 16)], ["roofs", Vector3(-10, 10.6, -44), Vector3(20, 7.5, -44)], ["west roof", Vector3(-50, 10.6, -30), Vector3(-70, 7.5, 10)],
	["from the tower", Vector3(-26, 60, 46), Vector3(10, 0, -10)], ["wall outside", Vector3(14, 2.0, 82), Vector3(0, 4.0, 62)], ["library inside", Vector3(-33, 1.7, -52), Vector3(-10, 3.5, -46)], ["corridor", Vector3(5, 1.7, -47), Vector3(30, 1.9, -47)]]


func _initialize() -> void:
	if not "/.godot/quick_test/" in OS.get_user_data_dir().replace("\\", "/"):
		quit(3)
		return
	var words := OS.get_cmdline_user_args()
	await process_frame
	var config := root.get_node("/root/Config")
	load("res://scripts/draft18/d18_age.gd")._known = "adult"
	config.override("d28_checkpoint", "enabled", false)
	config.override("d22_first", "enabled", false)
	load("res://scripts/draft27/d27_graphics.gd").preset("LOW" if "low" in words else "HIGH")
	if "hard" in words:      # the lamps with hard circles, dull floors
		config.override("d37_light", "palace", false)
		config.override("d39_shine", "enabled", false)
	if "off" in words and config.has_value("d39_palace", "enabled"):
		config.override("d39_palace", "enabled", false)
	var name_ := ("low" if "low" in words else "high") + ("_off" if "off" in words else "") + ("_hard" if "hard" in words else "")
	var t0 := Time.get_ticks_msec()
	change_scene_to_file("res://scenes/palace.tscn")
	while not (current_scene and current_scene.get("ready_") and current_scene.get("walk") and current_scene.walk.ui):
		await process_frame
	print("TL  %s: there after %d ms" % [name_, Time.get_ticks_msec() - t0])
	var s: Node = current_scene
	await create_timer(1.0).timeout
	s.walk.keyboard = false
	s.watch.blind = true
	for l in s.find_children("*", "CanvasLayer", true, false):
		l.visible = false
	s.walk.rig.visible = false
	var view := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	var c := Camera3D.new()
	s.add_child(c)
	c.fov = 62
	c.far = s.walk.cam.far
	c.environment = s.walk.cam.environment
	for i in VIEWS.size():
		var v: Array = VIEWS[i]
		if v[1].y < 3.0:
			s.walk.at = Vector3(v[1].x, 0.02, v[1].z)
		elif v[1].y < 20.0:
			s.walk.at = Vector3(v[1].x, 8.82, v[1].z)
		c.position = v[1]
		c.look_at(v[2])
		c.make_current()
		var ahead: Vector3 = v[1] + (v[2] - v[1]).normalized() * 7.0      # the real lamps come to where one looks, as in the game
		s.walk.lights_at = Vector3(ahead.x, s.walk.at.y, ahead.z)
		for k in 90:
			s.walk.palace.step_lights(s.walk.lights_at, 0.03)
			await process_frame
		c.make_current()
		var sum := 0.0
		for k in 40:
			await process_frame
			sum += RenderingServer.viewport_get_measured_render_time_gpu(view)
		print("TL  %s %s: graphics %.2f ms, %d triangles, %d draw calls, %d MB pictures, %d MB all" % [name_, v[0], sum / 40.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576, OS.get_static_memory_usage() / 1048576])
		await RenderingServer.frame_post_draw
		var im := root.get_texture().get_image()
		im.resize(1280, 720)
		im.save_jpg("res://.godot/quick_test/pictures/l_%s_%d.jpg" % [name_, i], 0.88)
	quit()
