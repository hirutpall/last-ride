extends "base.gd"
## Draft 36: the rebels on the island: over the roofs, wide apart, down to fight and up again. Words: walk, fight, low, off, look
var bad := 0
func say(what: String, good: bool) -> void:
	print("TR %s  %s" % ["ok   " if good else "WRONG", what])
	bad += 0 if good else 1
func _initialize() -> void:
	var words := OS.get_cmdline_user_args()
	await boot("res://scenes/island.tscn")
	load("res://scripts/draft27/d27_graphics.gd").preset("LOW" if "low" in words else "HIGH")
	if "off" in words: C.override("d36_runners", "enabled", false)
	C.override("d28_downed", "enabled", false)
	var s = current_scene; var w = s.walk; var watch = s.watch
	w.keyboard = false
	watch.blind = "walk" in words
	for r in s.quests.rebels: s.crew.join(r)
	var P = load("res://scripts/draft24/d24_plan.gd")
	var inside := 0; var n := 0; var up := 0; var close := 0; var tight := 0; var far := 0; var slow := 0.0; var worst := 0.0; var jump := 0
	var was := {}
	var at: Array = [P.corner(2, 1), P.corner(3, 1), P.corner(3, 2), P.corner(4, 2), P.corner(4, 3), P.corner(2, 3), P.corner(2, 2)]
	if "fight" in words:
		var y: Dictionary = {}
		var g0 = watch.guards.filter(func(g): return g.alive() and g.position.y < 1.0 and g.position.x > -90 and g.position.x < 70 and g.position.z < 70)[0]
		var mid: Vector3 = g0.position
		w.put(P.road_point(mid), 0.0); await secs(3.0)
		C.override("d23_roofs", "friend_hits", 0.0)
		watch.spotted(g0)
		print("TR  fight at %s, he at %s, men %s" % [mid, w.at, watch.shootout.men.size() if watch.shootout else 0])
	else:
		w.put(at[0], 0.0); await secs(4.0)
	var leg := 1; var top_speed := 0.0; var way := 0.0; var was_at: Vector3 = w.at
	w.keyboard = "walk" in words
	if "run" in words: w._run._press(77); w._run.set_process(false)
	var seen := 0; var seen_all := 1
	var t := 0.0
	var shot := 0.0
	var dive_cam := Camera3D.new(); s.add_child(dive_cam); dive_cam.fov = 60; dive_cam.environment = w.cam.environment; dive_cam.far = 400
	var most := 45.0 if "walk" in words else 40.0
	while t < most:
		await physics_frame
		t += 1.0 / 60
		if "walk" in words and leg < at.size():
			var d: Vector3 = (at[leg] - w.at) * Vector3(1, 0, 1)
			if d.length() < 2.0: leg += 1
			else: w.yaw = lerp_angle(w.yaw, atan2(-d.x, -d.z), 0.1)
		if "walk" in words:
			if t < 34 and leg < at.size(): Input.action_press("move_forward")
			else: Input.action_release("move_forward")
			top_speed = maxf(top_speed, w._speed); way += was_at.distance_to(w.at); was_at = w.at
		var o0 := Time.get_ticks_usec()
		for m in s.crew.mates:
			if m.scripted: was.erase(m); continue
			n += 1
			if m.position.y > 2.6: up += 1
			var h := Vector2(m.position.x - w.at.x, m.position.z - w.at.z).length()
			if h < 4.0: close += 1
			if h > 30.0: far += 1
			for o in s.crew.mates:
				if o != m and o.position.distance_to(m.position) < 3.0: tight += 1
			if not m._copying and w.out_of_walls(m.position, 0.1).length() > 0.12: inside += 1
			if was.has(m) and was[m].distance_to(m.position) > 0.6: jump += 1
			was[m] = m.position
		shot -= 1.0 / 60
		if fmod(t, 3.0) < 1.0 / 60: print("TR  %.0f s: from him %s; doing %s" % [t, s.crew.mates.map(func(m): return int(m.position.distance_to(w.at))), s.crew.mates.map(func(m): return (m.runner.legs[0]["kind"] if m.runner and not m.runner.legs.is_empty() else "-") + (" down" if m.position.y < 2.6 else ""))])
		if t > 3.0:
			for m in s.crew.mates:
				seen_all += 1
				var head = m.position + Vector3.UP * 1.3
				if w.cam.is_position_in_frustum(head) and w._ray(w.cam.global_position, head).is_empty(): seen += 1
		if "look" in words and shot <= 0.0:
			shot = 1.3
			var m = s.crew.mates[int(t / 1.3) % 4]
			for q in s.crew.mates:
				if q._copying or q.scripted: m = q
			dive_cam.make_current()
			for a in [0.6, 1.8, 3.0, 4.2, 5.4]:
				dive_cam.global_position = m.position + Vector3(sin(a), 0.75, cos(a)) * 6.5
				if w._ray(m.position + Vector3.UP * 1.6, dive_cam.global_position).is_empty(): break
			dive_cam.look_at(m.position + Vector3.UP)
			w.lights_at = m.position
			await pic("r_%02d" % int(t / 1.3))
			w.lights_at = Vector3.INF
			if int(t / 1.3) % 4 == 3:
				w.cam.make_current(); await process_frame; await pic("r_%02d_he" % int(t / 1.3))
	var c := {}
	for m in s.crew.mates:
		if m.runner:
			for k in m.runner.counts: c[k] = c.get(k, 0) + m.runner.counts[k]
	print("TR  in the picture %d%% of the time each" % (seen * 100 / seen_all))
	for m in s.crew.mates:
		var hd = m.position + Vector3.UP * 1.3
		var hh = w._ray(w.cam.global_position, hd)
		print("TR  %d: %s ahead %.2f in frustum %s blocked %s" % [m.number, (m.position - w.at).snappedf(0.1), (-w.cam.global_basis.z).dot((m.position - w.at).normalized()), w.cam.is_position_in_frustum(hd), hh.get("position", Vector3.ZERO) - w.cam.global_position])
	print("TR  cam %s he %s yaw %.2f cam ahead %s current %s" % [w.cam.global_position, w.at, w.yaw, -w.cam.global_basis.z, w.cam.current])
	print("TR  he went %d m, fastest %.1f" % [way, top_speed])
	print("TR  counts %s" % c)
	print("TR  on roofs %d%%, nearer than 4 m %d%%, farther than 30 m %d%%, two within 3 m %d%%, in a wall %d%%, jumps of place %d" % [up * 100 / n, close * 100 / n, far * 100 / n, tight * 100 / n, inside * 100 / n, jump])
	print("TR  at the end from him %s, high %s, script time %.1f ms" % [s.crew.mates.map(func(m): return int(m.position.distance_to(w.at))), s.crew.mates.map(func(m): return snappedf(m.position.y, 0.1)), Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000])
	if "walk" in words and not "off" in words:
		say("mostly on roofs", up * 100 / n > 55)
		say("not close to him", close * 100 / n < 6)
		say("wide apart", tight * 100 / n < 6)
		say("ran up walls and leapt", c.get("climb", 0) > 2 and c.get("leap", 0) > 2)
		say("not in walls", inside * 100 / n < 2)
	if "fight" in words:
		print("TR  men left %d" % watch.guards.filter(func(g): return g.alive()).size())
		say("came down to fight", c.get("dive", 0) > 1)
		say("and up again", up > n / 4)
	var st = load("res://scripts/draft36/d36_steps.gd"); print("TR  soft steps heard: ", st.count, ", the last ones [m, m up, dB]: ", st.last.values())
	quit(bad)
