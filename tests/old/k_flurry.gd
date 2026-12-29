extends "base.gd"
# city | chant <works 0/1> <win|lose> | wait | mock | stunts
var S; var W; var M; var P; var N; var cam
func _initialize(): go()
func hud(on: bool): for n in root.find_children("*", "CanvasLayer", true, false): if n != N.ui: n.visible = on and n.visible
func spot(n: String) -> Vector3: return S.city.places.spots[n]
func road_at(p: Vector3, off: float) -> Vector3:
	var e = P.near(p, false); var pts = P.edges[e.edge].pts; var d: Vector3 = (pts[e.i] - pts[e.i - 1]).normalized(); return e.at + d.cross(Vector3.UP) * off
func shot(n: String, from: Vector3, to: Vector3): 
	cam.global_position = from; cam.look_at(to); cam.make_current(); await real(3); await pic(n); W.cam.make_current()
func gang_near() -> Variant:
	var g = null
	for i in S.garage.places_.size():
		var rim: Vector3 = S.garage.places_[i][0]
		if rim.distance_to(W.at) < 110 and N._good(i, rim): g = N.settle_at(i); break
	return g
func fight_ran(t: float) -> bool:
	for i in int(t * 60):
		await physics_frame
		if M.brawl and M.brawl.state == "fight": return true
	return false
func go():
	await process_frame; await process_frame
	var a := OS.get_cmdline_user_args()
	for q in [["28/d28_checkpoint", "checkpoint"], ["29/d29_save", "gauhati"]]: load("res://scripts/draft%s.gd" % q[0]).file = "user://%s_test_f%d.cfg" % [q[1], OS.get_process_id()]
	load("res://scripts/draft18/d18_street_lights.gd")._level = "low" if "low" in a else "high"
	var SV = load("res://scripts/draft24/d24_save.gd"); SV.file = "user://island_test_f%d.cfg" % OS.get_process_id(); SV.put("super_sprint", true); SV.put("story", true)
	await boot("res://scenes/gauhati.tscn")
	S = current_scene; W = S.walk; W.keyboard = false; M = S.metors; N = M.gangs; P = load("res://scripts/draft29/d29_plan.gd")
	cam = Camera3D.new(); S.add_child(cam); cam.fov = 50; cam.environment = W.cam.environment
	if a[0] != "city": M.quiet = true
	match a[0]:
		"city":
			print("T28 places ", S.city.places.spots.keys())
			for n in a.slice(1):
				W.put(road_at(spot(n), 5.5) + Vector3.UP * .2, 0.0); await S.city.near_now(W.at); await secs(.5)
				var near_ := range(S.garage.places_.size()).filter(func(i): var d: float = (S.garage.places_[i][0] as Vector3).distance_to(W.at); return d > 34 and d < 95)
				print("T28 places near ", near_.size(), " good ", near_.filter(func(i): return N._good(i, S.garage.places_[i][0])).size(), " unseen ", near_.filter(func(i): return N._good(i, S.garage.places_[i][0]) and not M._seen(S.garage.places_[i][0])).size(), " stands ", near_.filter(func(i): return S.garage._stands.has(i)).size(), " walked ", near_.filter(func(i): return S.garage._walked(i)).size(), " wide ", near_.filter(func(i): return S.garage.places_[i][3] >= 8).size())
				var c0 = M.counts.duplicate(); var g0 = N.counts.groups; var off := 0; var frames := 0; var worst := 0.0; var city_ways := 0
				M._wait = 0.0; N._wait = 0.0
				for i in 60 * 9:
					await physics_frame
					for m in M.them:
						if m.state == 0:
							frames += 1; if m.way > 1: city_ways += 1
							if i % 10 == 0:
								var r: float = S.city.on_road(m.car.position); if r < 0.3 and m.car.position.y < .5: off += 1; worst = minf(worst, r)
				print("T28 %s: rode %d, stunts %s, fell %d, groups %d (%s m), rider frames %d on city ways %d, beside the road %d (worst %.1f)" % [n, M.counts.rode - c0.rode, M.counts.get("stunts", 0), M.counts.fell - c0.fell, N.counts.groups - g0, N.gangs.map(func(g): return snappedf(g.at.distance_to(W.at), 1)), frames, city_ways, off, worst])
		"chant", "wait":
			W.put(road_at(spot(a[3] if a.size() > 3 else "commerce"), 5.0) + Vector3.UP * .2, 0.0); await S.city.near_now(W.at); await secs(.5)
			var g = await gang_near(); if g == null: print("T28 NO GROUP"); quit(); return
			var way: Vector3 = S.garage.places_[g.place][2]; var out_: Vector3 = g.at + way * 5.5
			W.put(g.at + way * 9.5 + Vector3.UP * .2, 0.0); await S.city.near_now(W.at); W.ui.visible = false; await secs(3.0)
			W.ui.visible = true; W.put(g.at + way * 3.6 + Vector3.UP * .2, 0.0); W._face(-way); await secs(3.0); print("T28 triangles ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " calls ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " level low ", "low" in a); print("T28 close: ", g.mood, " button ", N._shows, " visible ", N.button.visible, " men at ", g.men.map(func(m): return snappedf(m.stand.position.distance_to(W.at), .1)))
			W.yaw = atan2(way.x, way.z); await secs(.4); await pic("k_%s_warn" % a[0])
			if a[0] == "chant":
				N.chance = float(a[1]); N.press(); await secs(.5); await pic("k_chant%s_1" % a[1]); await secs(1.0); await pic("k_chant%s_2" % a[1]); await secs(3.0); print("T28 after the chant: ", g.mood, " ", N.counts, " busy ", W.busy)
				if a[1] == "1":
					await secs(7); print("T28 still calm: ", g.mood, " fight ", M.brawl, " he stands %.1f m from them, state " % W.at.distance_to(g.at)); await pic("k_calm")
					var m = N._nearest(g.men); var d: Vector3 = ((m.stand.position - W.at) * Vector3(1, 0, 1)).normalized(); W.put(m.stand.position - d * 1.3 + Vector3.UP * .1, 0.0); W._face(d); await secs(.3)
					var o = W._find_action(); print("T28 offer '", o.get("text", ""), "'"); W.act()
			var t0 = Time.get_ticks_msec(); var ok = await fight_ran(14.0); print("T28 fight ", ok, " after %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
			if ok:
				var b = M.brawl; var pl = b.session.player; var F = b.session.flurry; print("T28 flurry node ", F, " his powers can ", W.super_.can())
				pl.keyboard_enabled = false
				var hurt := [0.0]; b.session.fight.player_hit.connect(func(_d): hurt[0] += 1)
				print("T28 near drops: ", S.find_children("NearDrops", "", true, false).map(func(n): return [n.visible, n.get("emitting")]), " screen effect ", F._flash._screen.visible)
				await secs(3.4); print("T28 ready ", F.ready_now(), " foes ", F._foes().size(), " hint ", F._hint != null, " time ", Engine.time_scale); await pic("fl_hint")
				for round_ in 3:
					var t := 0
					while not F.ready_now() and t < 1500: await physics_frame; t += 1
					if not F.ready_now(): print("T28 never ready ", F.wait, " ", b.enemies.map(func(e): return [e.is_down(), e.needs_finisher(), e.d7_opening_guard()])); break
					var h0: float = hurt[0]; var n0: int = F.landed; var before = b.enemies.map(func(e): return [e.knockdowns, e.count]); var p0: Vector3 = pl.global_position
					F.press(); var fr := 0; await secs(.2); await pic("fl_%d" % round_)
					while F.on_it and fr < 400: await physics_frame; fr += 1
					await secs(.1); print("T28 flurry %d: %d punches in %.2f s, went %.1f m, hurt meanwhile %d, state %d speed %s; %s -> %s" % [round_, F.landed - n0, fr / 60.0 + .2, p0.distance_to(pl.global_position), hurt[0] - h0, pl.state, Engine.time_scale, before, b.enemies.map(func(e): return [e.knockdowns, e.count])])
					if round_ == 2: break
					F.wait = 1.0; pl.set_health(1e5)
				await pic("fl_after"); var dn := 0
				for e in b.enemies: dn += 1 if e.needs_finisher() else 0
				print("T28 ready only for a finisher: ", dn, " knows ", load("res://scripts/draft22/d22_first.gd").knows("flurry"))
	quit()