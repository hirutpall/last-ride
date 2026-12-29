extends "base.gd"
# taps per second -> speed; holding; coasting; brake; the legs
func _initialize(): go()
func go():
	await process_frame; await process_frame
	var me := OS.get_process_id()
	for q in [["28/d28_checkpoint", "checkpoint"], ["29/d29_save", "gauhati"]]: load("res://scripts/draft%s.gd" % q[0]).file = "user://%s_test_f%d.cfg" % [q[1], me]
	await boot("res://scenes/gauhati.tscn")
	var s = current_scene; var w = s.walk; var g = s.garage; w.keyboard = false
	var c = null
	for x in g.cars: if x.kind == "cycle" and c == null: c = x
	var P = load("res://scripts/draft29/d29_plan.gd"); var best := 0.0; var p; var d
	for e in P.edges:
		if e.deck or e.pts.size() != 2 or e.w < 9: continue
		var l: float = e.pts[0].distance_to(e.pts[1])
		if l > best: best = l; p = e.pts[0]; d = (e.pts[1] - e.pts[0]).normalized()
	c.park(p + d * 20 + Vector3.UP * .05, atan2(-d.x, -d.z)); w.put(c.global_transform * Vector3(1.4, .1, 0), 0.0); await s.city.near_now(w.at)
	g.rides.set_process(false)
	for t in g.town: t.position.y = -900; t.visible = false
	g.town.clear()
	g.ride(c); await secs(1.2)
	print("T28 button ", g.pedal._button.text, " long road ", best)
	var start: Transform3D = c.transform
	for rate in [1, 3, 4.5, 8, 12]:
		c.transform = start; c.velocity = Vector3.ZERO; var tt := 0.0
		var sum := 0.0; var k := 0
		for i in 600:
			tt += rate / 60.0
			if tt >= 1.0: tt -= 1.0; g._gas._press(5); await physics_frame; g._gas._release()
			else: await physics_frame
			if i > 420: sum += c.speed; k += 1
			if c.position.distance_to(start.origin) > best - 60: c.position = start.origin
			if rate == 4.5 and i in [430, 436, 442, 448]:
				var cam := Camera3D.new(); s.add_child(cam); cam.fov = 40; cam.make_current(); cam.global_position = c.global_transform * Vector3(2.7, 1.1, -.9); cam.look_at(c.global_transform * Vector3(0, .8, -.3)); g.ui.visible = false; await pic("pedal%d" % i); cam.queue_free(); w.cam.make_current(); g.ui.visible = true
			if rate == 4.5 and i == 500: await pic("pedal_ui")
		print("T28 %.1f taps/s: %.2f m/s, foot gap %s" % [rate, sum / k, g.pedal.gap])
	var v0: float = c.speed; await secs(3.0); print("T28 coasting 3 s: %.2f -> %.2f" % [v0, c.speed])
	c.transform = start; c.velocity = Vector3.ZERO; await secs(.3); var n0: int = g.pedal.taps; g._gas.pressed.emit(); g._gas.held = true; var top := 0.0
	for i in 180: await physics_frame; top = maxf(top, c.speed)
	g._gas.held = false; print("T28 held 3 s: most %.2f, taps %d" % [top, g.pedal.taps - n0])
	for i in 6: g.pedal.tap(); await secs(.2)
	v0 = c.speed; g._brake.held = true; await secs(.5); print("T28 brake 0.5 s: %.2f -> %.2f" % [v0, c.speed]); g._brake.held = false; await secs(1.0)
	var pe = g.pedal; g.throw_out(); await secs(.3); print("T28 out: button ", g._gas.get_child(1).text, " rolls ", c.rolls, " pedal ", g.pedal, " free ", not is_instance_valid(pe))
	for x in g.cars: if x.kind == "auto": w.put(x.global_transform * Vector3(1.4, .1, 0), 0.0); await s.city.near_now(w.at); g.ride(x); await secs(1.0); g._gas.held = true; await secs(1.5); print("T28 auto by gas %.1f button %s" % [x.speed, g._gas.get_child(1).text]); g._gas._release(); break
	for q in ["checkpoint", "gauhati", "finishers", "tokens", "techniques", "island"]: DirAccess.remove_absolute(ProjectSettings.globalize_path("user://%s_test_f%d.cfg" % [q, me]))
	quit()
