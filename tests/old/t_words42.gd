extends "../checks/check.gd"
## Draft 42: the words of the combo on walls and ground, in the real yard (word: roof = the rooftop fight). Pictures v42_word_*. Run with -w.
func _go() -> void:
	skip_the_start()
	config.override("d28_checkpoint", "enabled", false)
	load("res://scripts/draft27/d27_graphics.gd").preset("LOW" if "low" in OS.get_cmdline_user_args() else "HIGH")
	var roof := "roof" in OS.get_cmdline_user_args()
	var p: Node = null
	if roof:
		change_scene_to_file("res://scenes/test/roof_arena.tscn")
		await secs(5.0)
		p = current_scene.roof.session.fight.player
	else:
		change_scene_to_file("res://scenes/main.tscn")
		await until(func() -> bool: return current_scene and current_scene.get("ride") and current_scene.ride._auto, 20.0)
		await secs(1.0)
		current_scene.ride.force_snap()
		await until(func() -> bool: return current_scene.d4 != null and current_scene.d4.fight and current_scene.d4.fight.player, 40.0)
		p = current_scene.d4.fight.player
	p.max_health = 1e6
	p.set_health(1e6)
	await until(func() -> bool: return p.state == 0 and not p.locked, 15.0)
	if not roof:
		current_scene.d4.hud.debug_label.visible = false
	var W: GDScript = load("res://scripts/draft42/d42_words.gd")
	if "ground" in OS.get_cmdline_user_args():
		config.override("d42_words", "ground_share", 1.0)
	if "stand" in OS.get_cmdline_user_args():      # no walls: it has to stand on the road
		config.override("d42_words", "far", 9.0)
		config.override("d42_words", "ground_share", 0.0)
	var atk: Control = null      # a button at five moments after it is pressed
	for b: Node in root.find_children("*", "Control", true, false):
		if b.has_method("pop") and b.visible and b.size.x > 200.0:
			atk = b
	for q in 12 if atk else 0:      # past the first hints
		atk.pressed.emit()
		await secs(0.3)
	var found := 0
	var took := 0
	var i := 0
	for word: String in ["QUICK", "FIERY", "FULL SPEED", "FAST"]:
		p.health = p.max_health
		await until(func() -> bool: return get_nodes_in_group("d42_words").is_empty(), 4.0)
		var t := Time.get_ticks_usec()
		var w: Node3D = W.say(word, p)
		took = maxi(took, Time.get_ticks_usec() - t)
		if w == null:
			await until(func() -> bool: return not get_nodes_in_group("d42_words").is_empty(), 1.6)
			w = get_first_node_in_group("d42_words")
			print("TK  %s: found only after looking again: %s" % [word, w != null])
		if w:
			found += 1
			print("TK  %s: %s, %.1f m high, %.0f m away" % [word, "stands" if w._stands else "ground" if w.global_basis.z.normalized().y > 0.8 else "wall", w.global_basis.y.length() * 100.0, w.global_position.distance_to(root.get_camera_3d().global_position)])
		await secs([0.45, 0.8, 0.8, 0.45, 0.8, 0.8, 0.8, 0.8][i])
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("res://.godot/quick_test/pictures/v42_word_%d.jpg" % i, 0.9)
		await secs(1.4)
		i += 1
	for q in 5 if atk else 0:
		if q == 0:
			atk.pop(1.8)
		await secs(0.05)
		await RenderingServer.frame_post_draw
		var im := root.get_texture().get_image()
		im.get_region(Rect2i(im.get_width() * 7 / 10, im.get_height() / 2, im.get_width() * 3 / 10, im.get_height() / 2)).save_jpg("res://.godot/quick_test/pictures/v42_btn_%d.jpg" % q, 0.92)
	if not roof:      # the health tube after a blow, EXECUTE, a real number with its flash
		p.set_health(p.max_health * 0.55)
		await secs(0.35)
		current_scene.d4.hud._tube._speed = 7.0      # (as if the camera had turned)
		await secs(0.18)
		await RenderingServer.frame_post_draw
		var hi := root.get_texture().get_image()
		hi.get_region(Rect2i(0, 0, hi.get_width() * 35 / 100, hi.get_height() * 35 / 100)).save_jpg("res://.godot/quick_test/pictures/v42_health.jpg", 0.93)
		var ex: Node = null
		for b: Node in root.find_children("*", "Control", true, false):
			if b.get("execution") != null and b.has_method("watch"):
				ex = b
		if ex:
			ex.set_process(false)
			ex.visible = true
		await secs(0.4)
		await RenderingServer.frame_post_draw
		hi = root.get_texture().get_image()
		hi.get_region(Rect2i(hi.get_width() * 65 / 100, hi.get_height() * 45 / 100, hi.get_width() * 35 / 100, hi.get_height() * 55 / 100)).save_jpg("res://.godot/quick_test/pictures/v42_exec.jpg", 0.93)
	print("TK  found a place %d of 4, longest search %.1f ms" % [found, took / 1000.0])
	quit()
