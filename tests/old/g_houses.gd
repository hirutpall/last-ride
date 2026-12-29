extends SceneTree
## The buildings upgrade in Gauhati ([d38_houses]): pictures of streets, backs and roofs, and what they cost. Words: low, off. -w
## View: [name, road, which one of that name, how far along (0..1), height, metres to the side, looks: 1 along, -1 back, degrees to the side]
const VIEWS := [["panbazar", "Hem Baruah Road", 0, 0.5, 1.8, 1.0, 1, 12.0], ["gs road", "G.S. Road", 2, 0.4, 1.8, -5.0, 1, 18.0], ["rgb road", "Radha Gobinda Baruah Road", 4, 0.5, 1.8, 2.0, -1, 15.0],
	["rajgarh", "Rajgarh Road", 3, 0.5, 1.8, 1.0, 1, -20.0], ["tarun nagar", "Tarun Nagar Road", 0, 0.5, 1.8, 0.0, 1, 22.0], ["bylane", "Tarun Nagar Bylane 1", 0, 0.5, 1.8, 0.0, 1, 25.0], ["ananda bylane", "Ananda Nagar Bylane-1", 0, 0.4, 1.8, 0.0, 1, -25.0],
	["front close", "Tarun Nagar Road", 1, 0.5, 1.8, -1.0, 1, 80.0], ["roofs", "Tarun Nagar Road", 0, 0.5, 17.0, 14.0, 1, 30.0], ["roofs panbazar", "Hem Baruah Road", 1, 0.5, 19.0, 12.0, 1, 30.0], ["high up", "G.S. Road", 1, 0.5, 60.0, 0.0, 1, 20.0], ["ulubari", "Ulubari Road", 0, 0.5, 1.8, 0.0, 1, 10.0]]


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
	load("res://scripts/draft27/d27_graphics.gd").preset("LOW" if "low" in words else "HIGH")
	if "off" in words and config.has_value("d38_houses", "enabled"):
		config.override("d38_houses", "enabled", false)
	var name_ := ("low" if "low" in words else "high") + ("_off" if "off" in words else "")
	change_scene_to_file("res://scenes/gauhati.tscn")
	while not (current_scene and current_scene.get("ready_")):
		await process_frame
	var s: Node = current_scene
	var city: Node = s.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n.get_script() and n.get_script().get_global_name() == "D29City")[0]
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
	c.far = 3000
	c.environment = s.walk.cam.environment
	var plan: Script = load("res://scripts/draft29/d29_plan.gd")
	for i in VIEWS.size():
		var v: Array = VIEWS[i]
		var mine: Array = []
		for n in plan.d["roads"].size():
			if plan.d["roads"][n].get("name", "") == v[1] and not plan.d["roads"][n]["deck"]:
				mine.append(n)
		var pts: PackedVector3Array = plan.line_of(mine[v[2] % mine.size()])
		var all := 0.0
		for n in range(1, pts.size()):
			all += pts[n].distance_to(pts[n - 1])
		var to: float = all * v[3]
		var at := pts[0]
		var way := Vector3.FORWARD
		for n in range(1, pts.size()):
			var l := pts[n].distance_to(pts[n - 1])
			way = (pts[n] - pts[n - 1]).normalized()
			if to <= l:
				at = pts[n - 1] + way * to
				break
			to -= l
			at = pts[n]
		way *= v[6]
		at += way.cross(Vector3.UP) * v[5]
		s.walk.at = at - way * 5.0 + Vector3.UP * 0.05
		var t := Time.get_ticks_msec()
		await city.near_now(at)
		t = Time.get_ticks_msec() - t
		c.position = at + Vector3.UP * v[4]
		c.look_at(c.position + way.rotated(Vector3.UP, deg_to_rad(v[7])) * 10.0 + Vector3.UP * (0.9 if v[4] < 5.0 else -3.0))
		c.make_current()
		await create_timer(0.7).timeout
		c.make_current()
		var sum := 0.0
		for k in 40:
			await process_frame
			sum += RenderingServer.viewport_get_measured_render_time_gpu(view)
		print("TG  %s %s: graphics %.2f ms, %d triangles, %d draw calls, %d MB pictures, %d MB all, there after %d ms" % [name_, v[0], sum / 40.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576, OS.get_static_memory_usage() / 1048576, t])
		await RenderingServer.frame_post_draw
		var im := root.get_texture().get_image()
		im.resize(1280, 720)
		im.save_jpg("res://.godot/quick_test/pictures/h_%s_%d.jpg" % [name_, i], 0.88)
	quit()
