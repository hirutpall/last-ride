extends "../checks/check.gd"
## Draft 42: the pace of the strikes by the combo, the time of a real strike at 0, 10 and 20 hits; pictures v42_combo_*. Run with -w.
func _go() -> void:
	skip_the_start()
	change_scene_to_file("res://scenes/test/finisher_arena.tscn")
	await secs(3.5)
	load("res://scripts/draft27/d27_graphics.gd").preset("HIGH")
	var s := current_scene
	s.set_process(false)
	s.set_physics_process(false)
	s.l2.executions = 0
	s.l2.taunt.charged = false
	var p: Node = s.fight.player
	var C: GDScript = load("res://scripts/draft42/d42_combo.gd")
	if s.get("hud"):
		s.hud.debug_label.visible = false
	print("TK  pace ", [0, 3, 6, 9, 11, 12, 14, 15, 18, 21, 24, 27, 30, 40].map(func(n: int) -> String: return "%d: %.3f" % [n, C.pace(n)]))
	for n: int in ([] if "look" in OS.get_cmdline_user_args() else [0, 12, 27]):
		var all := []
		for k in 3:
			p.health = p.max_health
			await until(func() -> bool: return p.state == 0, 4.0)
			p.combo = n
			p.attack() if p.has_method("attack") else p.press_attack()
			if await until(func() -> bool: return p.state == 1, 2.0):
				all.append("%.3f" % p._hit_at)
			if k == 1:
				await secs(0.12)
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg("res://.godot/quick_test/pictures/v42_combo_%d.jpg" % n, 0.9)
			await until(func() -> bool: return p.state != 1, 2.0)
		print("TK  %d hits: his blow lands after %s s, pace %.3f" % [n, all, p._pace])
	# what the hits earn
	var l2: Node = s.l2
	var show := func() -> String: return "taunt charged %s, finisher shown %s, count from %d" % [l2.taunt.charged, l2.finisher_shown(), l2.combo_from]
	p.combo = 0
	await secs(0.2)
	l2.combo_due = false
	l2._taunt_given = false
	l2.taunt.charged = false
	l2.executions = 0
	l2.combo_from = 0
	l2.taunt.cooldown_left = 20.0
	for n: int in [7, 8, 13, 14]:
		p.combo = n
		await secs(0.2)
		print("TK  %d hits: %s" % [n, show.call()])
	p.combo = 0
	await secs(0.2)
	print("TK  combo broken: ", show.call())
	await until(func() -> bool: return p.state == 0 and not l2.fight.finisher_running, 5.0)
	print("TK  power taunt used: ", l2.taunt.press())
	await secs(0.5)
	print("TK    during it: ", show.call())
	await until(func() -> bool: return l2.taunt.phase == 0 and p.state == 0, 12.0)
	await secs(0.3)
	print("TK    after it: ", show.call())
	p.combo = 15
	await until(func() -> bool: return l2.finisher_ready(), 4.0)
	print("TK  pressed: ", l2.press_finisher(), "  ", show.call())
	await until(func() -> bool: return l2.running == "", 9.0)
	print("TK  after it: ", show.call(), ", combo ", p.combo)
	p.combo = l2.combo_from + 13
	await secs(0.2)
	print("TK  13 more: ", show.call())
	p.combo += 1
	await secs(0.2)
	print("TK  14 more: ", show.call())
	l2.combo_from = 0
	l2.combo_due = false
	l2.taunt.charged = false
	l2._taunt_given = false
	p.combo = 0
	await secs(0.2)
	config.override("d42_combo", "place", "bottom")
	for n: int in [3, 6, 9, 13, 17, 24]:
		p.combo = n - 1
		await secs(0.4)
		p.combo = n
		await secs(0.07)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("res://.godot/quick_test/pictures/v42_combo_%d.jpg" % n, 0.9)
	p.combo = 0
	await secs(0.15)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("res://.godot/quick_test/pictures/v42_combo_lost.jpg", 0.9)
	config.override("d42_combo", "place", "hit")
	# real blows, a picture just after each
	var before := 0
	var shots := 0
	for k in 60:
		p.health = p.max_health
		p.attack()
		before = p.combo
		if await until(func() -> bool: return p.combo > before, 0.7) and shots < 6:
			if shots == 1: p.combo = 6
			if shots == 2: p.combo = 11
			if shots == 3: p.combo = 15
			if shots == 4: p.combo = 19
			await secs(0.1)
			await RenderingServer.frame_post_draw
			var im := root.get_texture().get_image()
			im = im.get_region(Rect2i(im.get_width() * 27 / 100, im.get_height() * 25 / 100, im.get_width() * 4 / 10, im.get_height() * 4 / 10))
			im.save_jpg("res://.godot/quick_test/pictures/v42_real_%d.jpg" % shots, 0.9)
			shots += 1
		if shots >= 6:
			break
	print("TK  pictures of real hits ", shots)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	for v: bool in [true, false, true, false]:
		var gpu := 0.0
		var most := 0
		for i in 60:
			if v and i % 40 == 0:
				p.combo += 1
			s.hud._meter.visible = v
			await process_frame
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
			most += 1
		print("TK  meter %s: graphics %.2f ms" % [v, gpu / most])
	quit()
