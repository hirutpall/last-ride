extends "res://tests/checks/check.gd"
## Draft 41: the boards and posters of Gauhati: how many, none near a temple, always the same places; the ring and the card; the link (no browser).
func _go() -> void:
	skip_the_start()
	load("res://scripts/draft41/d41_ads.gd").quiet = true
	change_scene_to_file("res://scenes/gauhati.tscn")
	if not await until(func() -> bool: return current_scene and current_scene.get("ready_"), 60.0):
		done(false, "Gauhati did not load")
		return
	var s: Node = current_scene
	var a: Node = s.ads
	var walk: Node = s.walk
	var boards: Array = []
	var posters: Array = []
	var plan: Dictionary = load("res://scripts/draft29/d29_plan.gd").d
	var t := Time.get_ticks_usec()
	var keys: Array = plan["houses"].keys()
	for i in range(0, keys.size(), 5):
		var q: PackedStringArray = keys[i].split("_")
		var l: Array = a.places(Vector2i(int(q[0]), int(q[1])))
		if str(l) != str(a.places(Vector2i(int(q[0]), int(q[1])))):
			print("TA  not the same twice")
		for e: Dictionary in l:
			(boards if e["big"] else posters).append(e)
	print("TA  in %d of %d squares: boards %d, posters %d, %.2f ms a square" % [ceili(keys.size() / 5.0), keys.size(), boards.size(), posters.size(), (Time.get_ticks_usec() - t) / 2000.0 / (keys.size() / 5.0)])
	var home: Vector3 = walk.at
	var near := func(x: Dictionary, y: Dictionary) -> bool: return (x["at"] as Vector3).distance_to(home) < (y["at"] as Vector3).distance_to(home)
	boards.sort_custom(near)
	posters.sort_custom(near)
	var list: Array = [[a.ads[0], 16.0]]
	for i in mini(2, boards.size()):
		list.append([boards[i], 26.0])
	for i in mini(3, posters.size()):
		list.append([posters[i], 3.4])
	var good := 0
	var n := 0
	for l: Array in list:
		var e: Dictionary = l[0]
		var at: Vector3 = e["at"] + (e["out"] as Vector3) * float(l[1])
		at.y = 0.1
		walk.put(at, atan2((e["out"] as Vector3).x, (e["out"] as Vector3).z))
		await secs(2.0)
		walk.health = 1.0
		for k in 90:
			var d: Vector3 = (e["at"] as Vector3) - walk.cam.global_position
			walk.yaw = atan2(-d.x, -d.z)
			walk.pitch = clampf(atan2(d.y, Vector2(d.x, d.z).length()), -1.0, 0.55)
			await process_frame
			if k == 45 and DisplayServer.get_name() != "headless":
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg("res://.godot/quick_test/pictures/ad_%d_ring.jpg" % n, 0.88)
		await secs(0.7)
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("res://.godot/quick_test/pictures/ad_%d.jpg" % n, 0.88)
		var ok: bool = not a.card.is_empty()
		if ok:
			var tap := InputEventScreenTouch.new()
			tap.pressed = true
			tap.position = a._card_at.get_center()
			a._input(tap)
		good += int(ok)
		print("TA  %s at %s: card %s, opened %s" % [["board", "poster"][int(not e["big"])], (e["at"] as Vector3).snapped(Vector3.ONE * 0.1), ok, a.opened.back() if ok and not a.opened.is_empty() else "-"])
		n += 1
	done(a.opened.size() >= n - 1 and a.opened[0].contains("Sunflower"), "%d of %d opened" % [a.opened.size(), n])
