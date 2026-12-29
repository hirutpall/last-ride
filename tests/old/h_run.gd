extends "base.gd"
func _initialize() -> void:
	await process_frame; await process_frame
	C = root.get_node("Config"); C.override("d22_first", "enabled", false)
	var K = load("res://scripts/draft28/d28_checkpoint.gd"); load("res://scripts/draft18/d18_age.gd")._known = "adult"; load("res://scripts/draft16/d16_location_menu.gd").shown = true; load("res://scripts/draft16/d16_intro.gd").played = true
	for q in [["17/d17_finisher_bag", "finishers"], ["22/d22_tokens", "tokens"], ["22/d22_first", "techniques"], ["24/d24_save", "island"], ["28/d28_checkpoint", "checkpoint"]]: load("res://scripts/draft%s.gd" % q[0]).file = "user://%s_test_f%d.cfg" % [q[1], OS.get_process_id()]
	K.resume(self, {"id": "run", "data": {"story": [true, true, true], "personality": 33, "stops": 2, "count": 2, "rage": 30.0, "tokens": 50.0}})
	var t0 := Time.get_ticks_msec(); var k = null
	while Time.get_ticks_msec() - t0 < 60000:
		await process_frame
		var l = root.find_children("*", "Node3D", true, false) if Engine.get_process_frames() % 30 == 0 else []
		l = l.filter(func(n): return n.get_script() and n.get_script().resource_path.ends_with("d19_parkour.gd"))
		if l.size(): k = l[0]
		var c0 = K.here(self)
		if k and k.state == "play" and c0 and not c0.restoring: break
	if k == null: print("T28 no parkour"); quit(); return
	print("T28 parkour state ", k.state, " after ", (Time.get_ticks_msec() - t0) / 1000.0); var D = load("res://scripts/draft34/d34_steps.gd"); D.played.clear()
	await secs(0.5)
	var seen := {}
	for at in [3.0, 80.0, 110.0, 150.0, 400.0]:
		for f in load("res://scripts/draft19/d19_course.gd").FLOORS:
			if at > f.s0 and at < f.s1 and not f.name in ["hut"]: k.player.p = Vector3(0, f.y, at); seen[f.name] = k._surface()
	print("T28 surfaces ", seen); k.player.p = Vector3(4.6, 0, 1.5); D.played.clear(); k._feet.count = [0, 0]
	k.running = true; k._auto = true; k._step_way = 0.0
	for i in 14: await secs(.25); print("T28   ", k.state, " ", k.player.p.snapped(Vector3.ONE * .1), " v ", snappedf(k.player.v, .1), " busy ", k.player.busy(), " steps ", D.played)
	print("T28 state ", k.state, " he is at ", k.player.p, " steps ", D.played, " feet ", k._feet.count, " spare ", k._feet.spare)
	quit()
