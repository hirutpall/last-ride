extends "base.gd"
# mall | school | store | crowd
var Q
func _initialize(): go()
func walk_to(w, to: Vector3, most: float) -> void:
	var t := 0.0
	while t < most and Vector2(w.at.x - to.x, w.at.z - to.z).length() > 0.7:
		var d: Vector3 = (to - w.at) * Vector3(1, 0, 1)
		w.yaw = atan2(-d.x, -d.z); w.stick = Vector2(0, -1)
		await physics_frame
		t += 1.0 / 60
	w.stick = Vector2.ZERO
func route(w, f: Transform3D, name_: String, pts: Array) -> void:
	w.put(f * (pts[0] as Vector3), 0.0); await secs(0.3)
	for i in range(1, pts.size()):
		await walk_to(w, f * (pts[i] as Vector3), 40)
		var l: Vector3 = f.affine_inverse() * w.at
		var ok := l.distance_to(pts[i]) < 1.3
		print("T28 %s %s -> %s %s" % [name_, pts[i], l.snapped(Vector3.ONE * .1), "ok" if ok else "FAILED"])
		if not ok: return
func go():
	await process_frame; await process_frame
	var pid := OS.get_process_id()
	load("res://scripts/draft29/d29_save.gd").file = "user://gauhati_test_f%d.cfg" % pid
	var mode: String = OS.get_cmdline_user_args()[0]
	await boot("res://scenes/gauhati.tscn")
	Q = load("res://scripts/draft29/d29_places.gd")
	var s = current_scene; var w = s.walk; w.keyboard = false
	var pl = s.city.places
	if mode == "mall":
		var f = pl.mall
		await route(w, f, "mall", [Vector3(0, 0.05, 7), Vector3(0, 0, -7), Vector3(-3.4, 0, -10), Vector3(-3.4, 0, -14), Vector3(-3.2, 0, -17.8), Vector3(-3.2, 5, -32.5), Vector3(-3.2, 5, -34.2), Vector3(-3.2, 10, -48.6), Vector3(-8.5, 10, -49), Vector3(-8.5, 10, -20)])
		await route(w, f, "down", [Vector3(0, 10.05, -48.6), Vector3(0, 5, -33.5), Vector3(0, 0, -17.6), Vector3(-8, 0, -15.5), Vector3(-11.5, 0, -14.8)])
		var before: Vector3 = w.at
		w.put(f * Vector3(-3.2, 2.0, -22.5), 0.0); await secs(3)
		print("T28 the escalator carried him from 2.0 to height %.1f" % w.at.y)
	elif mode == "school":
		var f = Q.frame_of(load("res://scripts/draft29/d29_plan.gd").site("school"))
		await route(w, f, "school", [Vector3(0, 0.05, 20), Vector3(0, 0, 9), Vector3(0, 0, -12), Vector3(0, 0, -30), Vector3(0, 0, -66)])
		await route(w, f, "field", [Vector3(0, 0.05, 6), Vector3(-34, 0, 12), Vector3(-60, 0, 12), Vector3(-60, 0, -40)])
		var bq := PhysicsShapeQueryParameters3D.new(); var bs := SphereShape3D.new(); bs.radius = 0.9; bq.shape = bs; bq.transform.origin = w.at + Vector3.UP * 0.9; bq.collision_mask = 0xFFFFFFFF
		for h in w.get_world_3d().direct_space_state.intersect_shape(bq, 6):
			var n = h.collider; print("T28 near him: ", n, " ", n.get_parent().name, " shape ", h.shape)
			if n is StaticBody3D and n.shape_owner_get_owner(n.shape_find_owner(h.shape)) is CollisionShape3D: var o = n.shape_owner_get_owner(n.shape_find_owner(h.shape)); print("T28   ", o.shape.get("size"), " at ", (f.affine_inverse() * o.global_position))
		await pic("sch_field")
		w.put(f * Vector3(12, 0.05, -40), 0.0); await walk_to(w, f * Vector3(40, 0, -40), 5)
		print("T28 against the wing he stops at x %.1f" % (f.affine_inverse() * w.at).x)
	elif mode == "store":
		var j = s.jet; var r = s.robotics
		load("res://scripts/draft22/d22_tokens.gd").add(25000)
		w.put(pl.spots["robotics"], 0.0); await secs(0.5)
		print("T28 store: he is %s in it, offer '%s'" % [r._he().snapped(Vector3.ONE * .1), w._find_action().get("text", "")])
		w.put(r.global_transform * (r.place + Vector3(-1.6, 0.05, 0)) if r.frame == Transform3D() else r.frame * (r.place + Vector3(-1.6, 0.05, 0)), 0.0); await secs(0.5)
		print("T28 at the counter offer '%s'" % w._find_action().get("text", ""))
		print("T28 buy pack %s, katana %s, wears '%s'" % [r.press("pack"), r.press("katana"), j.kind])
		r.close(); await secs(0.3)
		w.put(pl.spots["latasil"], 0.0); await secs(0.5)
		var slash = s.watch.get_children().filter(func(c): return c.get_script() and c.get_script().resource_path.ends_with("d29_slash.gd"))[0]
		if not s.watch.katana.equipped: s.watch.katana.change()
		await secs(0.5)
		print("T28 katana equipped %s, button %s" % [s.watch.katana.equipped, slash.button.visible]); await pic("f_kat")
		slash.press(); await secs(0.25); await pic("f_slash"); print("T28 slashes: busy %s on %s" % [w.busy, s.watch.katana.on]); await secs(1.6)
		print("T28 can start %s" % j.can_start())
		j.press(); j.hold_up = true
		for i in 4: await secs(0.8)
		await pic("f_up"); j.hold_up = false; j.stick = Vector2(0, -1)
		await secs(2.0); await pic("f_fly")
		print("T28 flies: state %s height %.1f" % [j.state, w.at.y])
		# towards the river, over the thin walls, and further till he is turned round
		w.yaw = 0.0; j.hold_boost = true
		var far := 0.0
		for i in 24:
			await secs(1.0); far = maxf(far, s.city.out_there(w.at.x, w.at.z))
			w.yaw = 0.0
		print("T28 over the river: at %s, share %.2f most %.2f state %s health %.2f" % [w.at.snapped(Vector3.ONE), s.city.out_there(w.at.x, w.at.z), far, j.state, w.health])
		j.hold_boost = false; j.stick = Vector2.ZERO
		await secs(1.0)
		w.at = pl.spots["latasil"] + Vector3(0, 25, 0); w.body.global_position = w.at; j.v = Vector3.ZERO
		j.hold_down = true
		for i in 20:
			await secs(0.5)
			if j.state == 0: break
		j.hold_down = false; await secs(1.0); await pic("f_land")
		print("T28 landed: state %s at height %.2f busy %s health %.2f walls on %s" % [j.state, w.at.y, w.busy, w.health, w.body.collision_mask])
	elif mode == "crowd":
		for spot in [pl.spots["latasil"], Vector3(-560, 0.1, 340), Vector3(1412, 0.1, 1060)]:
			w.put(spot, 0.0); await secs(4)
			var c = s.people.crowd
			var d := {}
			for p in s.people.people: d[p.does] = d.get(p.does, 0) + 1
			var near_n := 0; var inroad := 0
			for e in c.them:
				if e.on and e.speed > 0 and s.city.on_road(c.at(e)) > 1.0: inroad += 1
			var t0 := Time.get_ticks_usec(); for i in 60: c._process(1.0 / 60)
			var us := (Time.get_ticks_usec() - t0) / 60.0
			print("T28 at %s: crowd %d there, %d handed over, %d on the road, %.0f us a frame, bodies %s, cars within 100 m %d, traffic within 100 m %d" % [spot.snapped(Vector3.ONE), c.there(), c.handed, inroad, us, d, s.garage.cars.filter(func(q): return q.position.distance_to(w.at) < 100).size(), s.garage.town.filter(func(q): return q.position.distance_to(w.at) < 100).size()])
	for q in ["gauhati", "finishers", "tokens", "techniques", "island"]:
		var fl := ProjectSettings.globalize_path("user://%s_test_f%d.cfg" % [q, pid])
		if FileAccess.file_exists(fl): DirAccess.remove_absolute(fl)
	quit()
