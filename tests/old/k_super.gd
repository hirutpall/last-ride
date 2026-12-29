extends "base.gd"
# city|island  shop|car
var s; var w; var g
func _initialize(): go()
var line: PackedVector3Array = []
var hits := 0
func hold(t: float) -> void:
	var C = g.super_
	for i in int(t * 60):
		if line.size():
			var c = C.car; var best := 0; var l := INF
			for k in line.size():
				var d: float = line[k].distance_squared_to(c.position)
				if d < l: l = d; best = k
			var to: Vector3 = line[mini(best + 8 + int(c.speed * .35), line.size() - 1)] - c.position
			var off := angle_difference(c.rotation.y, atan2(-to.x, -to.z)); g.stick = Vector2(clampf(-off * 2.2, -1, 1), -.001)
		await physics_frame
func go():
	await process_frame; await process_frame
	var a := OS.get_cmdline_user_args(); var place: String = a[0]; var what: String = a[1]; var me := OS.get_process_id()
	for q in [["28/d28_checkpoint", "checkpoint"], ["29/d29_save", "gauhati"]]: load("res://scripts/draft%s.gd" % q[0]).file = "user://%s_test_f%d.cfg" % [q[1], me]
	var S = load("res://scripts/draft24/d24_save.gd"); S.file = "user://island_test_f%d.cfg" % me
	var T = load("res://scripts/draft22/d22_tokens.gd")
	S.put("story", true)
	if what != "shop": S.put("super_sprint", true); S.put("super_car", true)
	if a.size() > 2: load("res://scripts/draft18/d18_street_lights.gd")._level = "low"
	await boot("res://scenes/gauhati.tscn" if place == "city" else "res://scenes/island.tscn")
	s = current_scene; w = s.walk; w.keyboard = false; g = s.garage
	var t0 := Time.get_ticks_msec()
	while not s.ready_ and Time.get_ticks_msec() - t0 < 60000: await process_frame
	await secs(.5)
	if what == "shop":
		var R = s.find_children("*", "Node3D", true, false).filter(func(n): return n.get_script() and n.get_script().get_global_name() == "D24Robotics")[0]
		print("T28 file ", T.file, " tokens ", T.total(), " icons ", w.super_._icon.visible, g.super_._icon.visible)
		R.press("super_sprint"); print("T28 poor: ", R._money.text)
		T.add(30500); R.open(); await real(3); await pic("shop5")
		print("T28 buy ", R.press("super_sprint"), " ", T.total(), " | ", R._money.text); print("T28 buy ", R.press("super_car"), " ", T.total(), " | ", R._money.text); print("T28 again ", R.press("super_car"), " ", T.total())
		await real(3); await pic("shop5b")
		var box = R._panel.get_child(1).get_child(0); print("T28 panel ", box.get_global_rect(), " screen ", box.get_viewport_rect().size)
		R.close(); await real(5); print("T28 icons ", w.super_._icon.visible, g.super_._icon.visible, " ", w.super_._icon.get_global_rect(), g.super_._icon.get_global_rect(), " saved ", S.value("super_sprint", 0), S.value("super_car", 0)); await pic("shop_icons")
		print("T28 forget gives back: ", T.total()); S.forget(); print("T28 -> ", T.total())
	if what == "icons":
		S.put("jets", ["advanced"]); S.put("jet", "advanced"); S.put("katana", true); w.health = .6
		w.super_.look_again(); g.super_.look_again(); s.watch.jet.kind = "advanced"
		if s.watch.katana: s.watch.katana.look_again()
		await secs(1.0); await pic("ic_" + place)
		var list = [w.super_._icon, g.super_._icon, s.watch.jet._wear_b, s.watch.katana.equip if s.watch.katana else null, s.watch.instinct._button if s.watch.instinct else null].filter(func(c): return c != null)
		for c in list: print("T28 ", c.name, " middle ", (c.position + Vector2(52, 52)).round(), " seen ", c.visible)
		for c in list:   # a real tap on each: who gets it?
			var on0 = [w.super_.said, g.super_.said, s.watch.jet.kind, s.watch.katana.equipped if s.watch.katana else 0]
			w.super_.said = ""; g.super_.said = ""
			var e := InputEventScreenTouch.new(); e.pressed = true; e.position = root.get_final_transform() * (c.get_global_rect().get_center()); root.push_input(e, false); await process_frame
			e = e.duplicate(); e.pressed = false; root.push_input(e, false); await secs(.4)
			print("T28 tap ", c.name, ": sprint '", w.super_.said, "' car '", g.super_.said, "' jet ", on0[2], ">", s.watch.jet.kind, " katana ", on0[3], ">", s.watch.katana.equipped if s.watch.katana else 0, " map open ", s.map.is_open(), " paused ", paused)
	if what == "off":
		var sp = w.super_; var J = s.watch.jet
		S.put("jets", ["advanced"]); J.wear("advanced"); await secs(.3)
		sp.toggle(); w.stick = Vector2(0, -1); await secs(.8); print("T28 sprints ", sp.v, " world ", load("res://scripts/draft35/d35_sprint.gd").world, " jet on ", J.on())
		w.stick = Vector2.ZERO; await secs(.6); J.call(a[3] if a.size() > 3 else "take_off"); await secs(.6); print("T28 flying ", J.on(), " sprint on ", sp.on, " world ", load("res://scripts/draft35/d35_sprint.gd").world)
	if what == "car":
		var C = g.super_; var P = load("res://scripts/draft29/d29_plan.gd")
		var good := 0; var bad := 0; var fars := []
		for i in 14:
			var p: Vector3
			if place == "city":
				var e = P.edges[(i * 379 + 11) % P.edges.size()]; var m: Vector3 = e.pts[e.pts.size() / 2]; p = m; w.put(m + Vector3.UP * .1, i); await s.city.near_now(w.at)
			else: w.put(Vector3(-100 + i * 15, .1, [-48, 0, 40][i % 3]), i)
			await secs(.3); C.call_it(); await secs(.15)
			if C.said == "here":
				var d: float = C.car.position.distance_to(w.at); fars.append(roundi(d)); good += 1
				var near = g._near()
				if i in [2, 3]: w.cam.look_at(C.car.position); 
			else: bad += 1; print("T28  no: ", C.said, " at ", w.at.round())
			if g.cars.filter(func(c): return c.kind == "super").size() > 1: print("T28 TWO CARS")
		print("T28 called: ", good, " set down, ", bad, " refused, metres ", fars)
		# drive
		var road_ := 0.0
		if place == "city":
			var best = null
			for e in P.edges: if not e.deck and e.w >= 10 and (best == null or e.len > best.len): best = e
			var d: Vector3 = (best.pts[1] - best.pts[0]).normalized(); w.put(best.pts[0] + d * 20 + Vector3.UP * .1, atan2(-d.x, -d.z)); await s.city.near_now(w.at)
			for i in range(1, best.pts.size()):
				var n := int(best.pts[i - 1].distance_to(best.pts[i])); for k in n: line.append(best.pts[i - 1].lerp(best.pts[i], float(k) / n))
		else: w.put(Vector3(-120, .1, -46), -PI / 2)
		await secs(.4); C.call_it(); await secs(.3); print("T28 said ", C.said, " ", C.car.position.round()); await pic("car_there")
		g.ride(C.car); await secs(.6); var from: Vector3 = C.car.position; C.car.crashed.connect(func(at, hard): hits += 1; print("T28  crash ", hard, " at ", at.round())); g._gas.held = true
		await hold(1.0); print("T28 1 s: %.1f m/s" % C.car.speed); await hold(1.5); print("T28 2.5 s: %.1f" % C.car.speed)
		C.hold_nitro = true; await hold(1.0); print("T28 nitro 1 s: %.1f fuel %.2f visible %s" % [C.car.speed, C.fuel, C._nitro.visible]); await pic("car_nitro")
		await hold(2.6); print("T28 nitro empty: %.1f fuel %.2f boost %s" % [C.car.speed, C.fuel, C.boost]); C.hold_nitro = false
		if s.get("city"): print("T28 square built up ", s.city.cell(Vector2i((Vector2(C.car.position.x, C.car.position.z) / 64.0).floor())).state, " y ", C.car.position.y)
		g._gas.held = false; g.stick = Vector2.ZERO; g._brake.held = true; var n := 0
		while C.car.speed > .5 and n < 300: await physics_frame; n += 1
		g._brake.held = false; print("T28 stops in %.1f s, %.0f m gone" % [n / 60.0, from.distance_to(C.car.position)]); g.leave(); await secs(.6); print("T28 out ", g.driving == null, " nitro ", C._nitro.visible, " fits ", w._fits(w.at + Vector3.UP * .1)); var c2 := Camera3D.new(); s.add_child(c2); c2.fov = 45; c2.make_current(); c2.global_position = C.car.to_global(Vector3(-4.2, 1.3, -4.5)); c2.look_at(C.car.position + Vector3.UP * .5); await pic("car_out"); c2.queue_free(); w.cam.make_current()
		w.super_.toggle(); w.stick = Vector2(0, -1); await secs(.8); C.call_it(); await secs(.2); print("T28 while he sprints: ", C.said, " sprint on ", w.super_.on)
	for q in ["checkpoint", "gauhati", "finishers", "tokens", "techniques", "island"]: DirAccess.remove_absolute(ProjectSettings.globalize_path("user://%s_test_f%d.cfg" % [q, me]))
	quit()
