extends SceneTree
## Draft 36: the port. Words: look (pictures of every place), count (triangles), crowd (the 50 men test), climb (over the wall, ladder), low
var out := "user://"
var words: PackedStringArray


func _initialize() -> void:
	if not "/.godot/quick_test/" in OS.get_user_data_dir().replace("\\", "/"):
		quit(3)
		return
	words = OS.get_cmdline_user_args()
	await process_frame
	load("res://scripts/draft18/d18_age.gd")._known = "adult"
	load("res://scripts/draft27/d27_graphics.gd").preset("LOW" if "low" in words else "HIGH")
	load("res://scripts/draft18/d18_street_lights.gd").set_level("low" if "low" in words else "high")
	change_scene_to_file("res://scenes/port.tscn")
	while not (current_scene and current_scene.get("ready_")):
		await process_frame
	var s: Node = current_scene
	await secs(1.0)
	s.walk.keyboard = false
	print("T36 level ", load("res://scripts/draft19/d19_detail.gd").low())
	var places: Array = load("res://scripts/draft36/d36_plan.gd").places()
	if "look" in words:
		for i in places.size():
			s.go_to(places[i][1], places[i][2])
			await secs(1.0)
			await shot("p%d" % i)
			print("T36 %s: at %s, %d triangles, %d draw calls" % [places[i][0], s.walk.at.snapped(Vector3.ONE * 0.1), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		var c := Camera3D.new()
		s.add_child(c)
		c.far = 900
		c.environment = s.walk.cam.environment
		c.position = Vector3(150, 120, 150)
		c.look_at(Vector3(0, 0, -10))
		c.make_current()
		await secs(0.5)
		await shot("p9")
		s.walk.cam.make_current()
	if "crowd" in words:
		s.test.run()
		for k in 3:
			var n := k
			while s.test.results.size() < n + 1:
				if s.test.results.size() == n and Engine.get_process_frames() % 200 == 0:
					pass
				await process_frame
			await shot("c%d" % k) if k == 2 else await process_frame
		print("T36 nearest heads %.0f pixels of %s, all in view %s" % [s.test.nearest_heads(), root.get_visible_rect().size, s.test.all_in_view()])
		await s.test.crowd.show_(2)
		s.test._cam.make_current()
		s.test._text.visible = false
		await secs(0.5)
		await shot("c_mix")
	if "climb" in words:
		await climb(s)
	quit()


func climb(s: Node) -> void:
	var w: Node = s.walk
	var plan: GDScript = load("res://scripts/draft36/d36_plan.gd")
	# up and down every ladder
	for l: Dictionary in s.port.ladders:
		s.go_to(l["at"] + l["out"] * 0.6 + Vector3.UP * l["y0"], atan2(l["out"].x, l["out"].z))
		await secs(0.4)
		var a: Dictionary = w._ladder()
		if a.is_empty():
			print("T36 LADDER not offered at ", l["at"])
			continue
		w._do(a)
		await secs(0.3)
		var t := 0
		while w.busy and t < 1500:
			t += 1
			await physics_frame
		await secs(0.4)
		print("T36 ladder %s: up to %s (want %.1f)%s" % [l["at"], w.at.snapped(Vector3.ONE * 0.1), l["y1"], "" if absf(w.at.y - l["y1"]) < 1.2 else "   WRONG"])
	# over the wall by the boxes
	s.go_to(Vector3(-32.4, 0, 64.1), 0.0)
	await secs(0.4)
	for e: Array in [[Vector3.FORWARD, 0.0], [Vector3.LEFT, PI / 2], [Vector3.LEFT, PI / 2], [Vector3.FORWARD, 0.0]]:      # box, box, box, the wall
		w.yaw = e[1]
		var a := {}
		for k in 40:
			w.facing = e[0]
			a = w._thing(e[0])
			if not a.is_empty():
				break
			w.stick = Vector2(0, -0.6)
			await secs(0.05)
		w.stick = Vector2.ZERO
		if a.is_empty():
			print("T36 WALL: nothing to climb at ", w.at.snapped(Vector3.ONE * 0.1))
			break
		w._do(a)
		await secs(2.0)
		print("T36 wall: ", a["kind"], ", now at ", w.at.snapped(Vector3.ONE * 0.1))
	# planks between the high-rises, the small door, the ship's gangway
	for e: Array in [[Vector3(2, 38, 150), PI / 2, "plank left"], [Vector3(10, 38, 150), -PI / 2, "plank right"], [Vector3(15.9, 0, 64), 0.0, "small door"], [Vector3(48, 0, -34), PI / 2, "out of the hangar"], [Vector3(0, 0, -78), 0.0, "gangway"], [Vector3(0, 0, 122), 0.0, "into the yard"]]:
		s.go_to(e[0], e[1])
		await secs(0.3)
		w.stick = Vector2(0, -1)
		await secs(6.0)
		w.stick = Vector2.ZERO
		await secs(0.3)
		print("T36 %s: from %s to %s" % [e[2], e[0], w.at.snapped(Vector3.ONE * 0.1)])
	print("T36 ways: street to hangar in %d steps, yard to a watchtower's foot in %d" % [s.port.routes.way(0, Vector3(0, 0, 125), 0, Vector3(60, 0, -34)).size(), s.port.routes.way(0, Vector3(0, 0, 100), 0, Vector3(82, 0, 76)).size()])


func secs(t: float) -> void:
	for i in int(t * 60.0):
		await physics_frame


func shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_user_data_dir() + "/" + n + ".png")
	print("T36 picture ", OS.get_user_data_dir() + "/" + n + ".png")
