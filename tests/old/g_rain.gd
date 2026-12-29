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
				await secs(1.0); var b = M.brawl; var pl = b.session.player; print("T28 in the fight at once: ", b.enemies.size(), " attackers can come ", b.enemies.map(func(e): return snappedf(e.global_position.distance_to(pl.global_position), .1))); await pic("k_%s_fight" % a[0])
				pl.max_health = 1e6; pl.set_health(1e6); var f = b.enemies[b.enemies.size() - 1]; f.take_strike(pl, "strike_jab", false); b.session.fight.strike_landed.emit(f, false)
				var bl = load("res://scripts/draft27/d27_road.gd"); var R = S.get_node_or_null("FightRain"); print("T28 rain ", R != null)
				var en = W.cam.environment; print("T28 dry fog ", R._dry if R else "")
				for k in 5:
					pl.set_health(1e6); b.session.fight.body_hit.emit(pl, b.enemies[0], "", true, 60.0)
					await secs(1.4); await pic("rain%s_%d" % [a[2], k])
					var seen_ = pl.rig.find_children("*", "MeshInstance3D", true, false).filter(func(m): return m.mesh and "blood" in m.mesh.resource_path)
					print("T28 red men ", b.enemies.filter(func(e): return e.rig._pieces[0].material_overlay != null).map(func(e): return "%s %s %s" % [e.name, e.rig._pieces[0].material_overlay.albedo_color, e.state])); print("T28 ", k, " ramp ", R.ramp, " roofed ", R.roofed, " fps ", Engine.get_frames_per_second(), " tri ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " stains ", seen_.map(func(m): return m.mesh.resource_path.get_file()), " bends ", seen_.map(func(m): return range(m.get_blend_shape_count()).map(func(q): return snappedf(m.get_blend_shape_value(q), .01))))
				if a[2] == "lose": b.over("defeated"); await secs(3); print("T28 lost: ramp ", R.ramp); b.retry()
				else:
					for e in b.enemies: e.call("put_out"); await secs(.1)
					for q in 8:
						if M.brawl == null: break
						for e in (M.brawl.enemies if M.brawl else []): 
							if not e.out: e.call("put_out")
						await secs(1)
				await secs(7.5); await pic("rain%s_after" % a[2]); print("T28 after: brawl ", M.brawl, " ramp ", R.ramp, " fog ", en.fog_density, " amb ", en.ambient_light_energy, " sound ", root.get_node("AudioCues").is_playing("rain_loop"))
		"mock", "stunts":
			W.put(road_at(spot(a[1]), 0.0) + Vector3.UP * .2, 0.0); await S.city.near_now(W.at); await secs(.5)
			for c in S.garage.town: c.position.y = 300
			S.garage.town.clear(); M.force = "careful"
			var w: int = -1; var here := 0.0
			for k in 20:
				w = M._city_way(W.at, 145, 280); here = M.nearest(w, W.at)
				if here > 70 and M.ways[w].len > here + 90: break
			W.put(M.place(w, here, 3.4) + Vector3.UP * .2, 0.0); await secs(.3); here = M.nearest(w, W.at); var d: Vector3 = M.dir(w, here); W.yaw = atan2(-d.x, -d.z) + PI * .75
			if a[0] == "stunts":
				for what in ["wheelie", "hands", "snake", "stop"]:
					var m = M._make(w, here - 40); m.v = 15.0; m.fast = 15.0
					if what == "stop": m.goal = here + 2; m.stop_off = -2.0
					else:
						M._begin_stunt(m, what); m.stunt_t = 9.0
					for i in 400:
						await physics_frame
						if m.s > here - (1.5 if what != "stop" else 3.5): break
					var q: Vector3 = m.car.position; var r: Vector3 = d.cross(Vector3.UP); print("T28 %s: v %.1f pitch %.0f deg, rider in the seat %s, clip %s" % [what, m.v, rad_to_deg(m.pitch), m.rig.get_parent() == m.car._view, m.rig.current()])
					await shot("st_" + what, q + r * 3.6 + d * 2.4 + Vector3.UP * 1.2, q + d * .8 + Vector3.UP * .8)
					if what == "stop":
						await secs(3.2); q = m.car.position; print("T28 burnout smoke ", m.smoke != null and m.smoke.emitting, " yaw ", m.car._view.rotation.y); await shot("st_burn", q + r * 3 + d * -1.6 + Vector3.UP * 1.2, q + Vector3.UP * .5)
					M._remove(m)
			else:
				var l := [M._make(w, here - 75), M._make(w, here - 83)]; l[1].off = .8; l[1].off_to = .8
				for m in l: m.fast = 20.0; m.v = 18.0
				var from := -1.0; var till := 0.0
				for i in 700:
					await physics_frame
					if i % 40 == 0: print("T28 i ", i, " ", l[0].s - here, " v ", l[0].v, " free ", N._free(), " d ", l[0].car.position.distance_to(W.at), " shows ", N._shows, " mocked ", l[0].mocked, " st ", l[0].state)
					if N._shows == "shout":
						if from < 0: from = l[0].s - here; await pic("mo_button")
						till = l[0].s - here
						if l[0].s > here + 6: break
				print("T28 v %.1f free %s button from %.0f m to %.0f m (0 = beside him)" % [l[0].v, N._free(), from, till]); N.press(); await secs(.45); await pic("mo_shout")
				var t0 = Time.get_ticks_msec(); await secs(2.2); print("T28 states ", l.map(func(m): return m.state), " away ", l.map(func(m): return snappedf(m.car.position.distance_to(W.at), 1))); await secs(1); await pic("mo_back")
				var ok = await fight_ran(20.0); print("T28 fight ", ok, " after %.1f s with %d" % [(Time.get_ticks_msec() - t0) / 1000.0, M.brawl.enemies.size() if M.brawl else 0]); await secs(1); await pic("mo_fight")
	for q in ["checkpoint", "gauhati", "finishers", "tokens", "techniques", "island"]:
		var p := ProjectSettings.globalize_path("user://%s_test_f%d.cfg" % [q, OS.get_process_id()])
		if FileAccess.file_exists(p): DirAccess.remove_absolute(p)
	quit()

func top() -> PackedByteArray:
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image().get_region(Rect2i(320, 0, 700, 110)); im.convert(Image.FORMAT_RGB8); im.resize(350, 55); return im.get_data()
