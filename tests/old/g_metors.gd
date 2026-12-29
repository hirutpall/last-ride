extends "g_func.gd"
# ride <secs> | hit | push <x> <z> <win|lose> [katana] | car | pics
var S; var W; var M; var P
func inside_tell(b, e):
	var q := PhysicsShapeQueryParameters3D.new(); q.shape = b._shape; q.transform.origin = Vector3(e.global_position.x, 1.05, e.global_position.z); q.collision_mask = 1 << 19
	print("T28 in: ", e.name, " st ", e.state, " mind ", e.mind, " v ", snappedf(e.velocity.length(), .1), " at ", e.global_position.snapped(Vector3.ONE*.01), " ", W.get_world_3d().direct_space_state.intersect_shape(q, 3).map(func(h): return h.collider.name), " floor ", W._floor(Vector3(e.global_position.x, 0, e.global_position.z), .9, .9))
func at_road(x: float, z: float) -> void:
	var s: float = M.nearest(0, Vector3(x, 0, z)); var p: Vector3 = M.place(0, s, -3.6)
	W.put(p + Vector3.UP * 0.15, 0.0); await secs(0.4)
	print("T28 stands at %s, road is %.1f m away, state %s" % [W.at.snapped(Vector3.ONE * .1), p.distance_to(W.at), M.at(0, s).snapped(Vector3.ONE * .1)])
func go():
	await process_frame; await process_frame
	var a := OS.get_cmdline_user_args()
	load("res://scripts/draft29/d29_save.gd").file = "user://gauhati_test_f%d.cfg" % OS.get_process_id()
	await boot("res://scenes/gauhati.tscn")
	S = current_scene; W = S.walk; W.keyboard = false; M = S.metors; P = load("res://scripts/draft29/d29_plan.gd")
	seed(5)
	print("T28 way %.0f m, belle %.1f m off it, highest %.1f" % [M.ways[0].len, M.at(0, M.nearest(0, Vector3(1056, 33, -915))).distance_to(Vector3(1056, 33, -915)), Array(M.ways[0].pts).map(func(q): return q.y).max()])
	match a[0]:
		"ride":
			await at_road(134, -370) if a.size() < 4 else await at_road(float(a[2]), float(a[3]))
			W.put(W.at + (W.at - M.at(0, M.nearest(0, W.at))).normalized() * 2.2 + Vector3.UP * .1, 0.0)
			M.force = "tell"; var top := 0.0; var states := {}; var bad := 0; var most := 0; var last := {}
			for i in int(a[1]) * 60:
				await physics_frame
				most = maxi(most, M.them.size())
				for m in M.them:
					top = maxf(top, m.v); states[m.state] = states.get(m.state, 0) + 1
					var p: Vector3 = m.car.position
					if last.has(m) and (last[m] as Vector3).distance_to(p) > 1.2: bad += 1
					last[m] = p
					if m.state == 0 and i % 30 == 0:
						var h = W._ray(p + Vector3.UP * 2.2, p + Vector3.DOWN * 1.5)
						if not h.is_empty() and not h.collider is CharacterBody3D and absf(h.position.y - p.y) > 0.35: print("T28 floor off by %.2f at %s" % [h.position.y - p.y, p.snapped(Vector3.ONE * .1)])
			print("T28 ride: most at once %d, top %.0f km/h, jumps %d, states %s, %s, health %.2f" % [most, top * 3.6, bad, states, M.counts, W.health])
		"pics":
			await at_road(134, -370); M.quiet = true; M.force = "careful"; C.override("d29_metors", "falls", 0.0)
			var s: float = M.nearest(0, W.at)
			var l := []
			for k in 3: var m = M._make(0, s - 34 - k * 7); m.off = [-1.6, 0.6, 1.8][k]; m.off_to = m.off; l.append(m)
			for x in W.ui.get_parent().get_children(): pass
			W.ui.visible = false; S.map.visible = false
			var cam := Camera3D.new(); S.add_child(cam); cam.fov = 55
			cam.position = M.place(0, s + 6, 2.9) + Vector3.UP * 1.3; cam.look_at(M.place(0, s - 14, 0.0) + Vector3.UP * .9); cam.make_current()
			while l[0].s < s - 4 and l[0] in M.them: await physics_frame
			await pic("m_ride1"); print("T28 speed %.0f km/h" % (l[0].v * 3.6))
			for m in l:
				if m in M.them and m.state == 0: M._crash(m, M.dir(0, m.s) * m.v, false); break
			await secs(.45); await pic("m_fall"); await secs(4.5); cam.position += Vector3(0, .6, 0)
			await pic("m_up")
		"hit":
			await at_road(134, -370); M.force = "careless"; M.quiet = true; C.override("d29_metors", "weave", 0.0); C.override("d29_metors", "falls", 0.0)
			var s: float = M.nearest(0, W.at); W.put(M.place(0, s, 0.0) + Vector3.UP * .1, 0.0); await secs(.3)
			S.garage.town.map(func(c): c.position.y = 300); S.garage.town.clear()
			var from: Vector3 = W.at
			var m = M._make(0, s - 45); m.off = 0.0; m.off_to = 0.0
			for i in 600:
				await physics_frame
				if M.counts.hit_player: break
			print("T28 hit %s after, busy %s" % [M.counts, W.busy]); await secs(.35); await pic("m_hit"); await secs(3.5)
			print("T28 thrown from %s to %s, busy %s health %.2f, metor state %d angry %s" % [from.snapped(Vector3.ONE * .1), W.at.snapped(Vector3.ONE * .1), W.busy, W.health, m.state, m.angry])
			for i in 900:
				await physics_frame
				if M.brawl and M.brawl.state == "fight": break
			print("T28 fight began: ", M.brawl != null and M.brawl.state == "fight")
			await secs(.8); await pic("m_hit2")
		"people":
			await at_road(134, -370); M.quiet = true
			var p = S.people.people.filter(func(q): return q.does != "off")[0]
			var y0: float = p.at.y
			S.people.knock(p, Vector3(7, 2, 0)); await secs(1.0); print("T28 passer-by: ", p.does, " loose ", p.rig.ragdoll != null and p.rig.ragdoll.holds()); await secs(4.5); print("T28 then: ", p.does, " height ", snappedf(p.at.y - y0, .01), " says ", p.word.text)
		"car":
			await at_road(134, -370); M.quiet = true; M.force = "careless"
			var s: float = M.nearest(0, W.at)
			var c = S.garage.cars.filter(func(q): return q.kind == "car")[0]
			c.park(M.place(0, s + 14, 0.0) + Vector3.UP * .05, 0.0); W.put(M.place(0, s, 0.0) + Vector3.UP * .1, 0.0)
			W.put(c.position + c.basis.x * 1.6 + Vector3.UP * .1, 0.0); await secs(.3); S.garage.ride(c); await secs(1)
			var m = M._make(0, M.nearest(0, c.position) - 45); m.off = 0.0; m.off_to = 0.0
			for i in 1500:
				await physics_frame
				if M.brawl and M.brawl.state == "fight": break
			print("T28 with the car: %s, sits in it %s, fight %s" % [M.counts, S.garage.driving != null, M.brawl != null])
		"push":
			if a.size() > 4: load("res://scripts/draft24/d24_save.gd").put("katana", true); S.watch.katana.look_again()
			await at_road(float(a[1]), float(a[2])); M.quiet = true
			for c in S.garage.town: c.position.y = 300
			S.garage.town.clear()
			var s: float = M.nearest(0, W.at); var m = M._make(0, s - 30); m.goal = s + 1.0; m.stop_off = -2.3; M.force = "careful"
			for i in 900:
				await physics_frame
				if m.state == 1: break
			print("T28 he stopped: %s, %.1f m from Player 1" % [m.state == 1, M._near_him(m)])
			W.put(m.car.position - m.car.basis.x * 1.15 + Vector3.UP * .1, 0.0); await secs(.3); W.facing = (m.car.position - W.at).normalized(); W.yaw = m.car.rotation.y + PI / 2 + PI; await secs(.2)
			await pic("m_stop"); var o = W._find_action(); print("T28 offer '%s'" % o.get("text", "")); W.act()
			for i in 600:
				await physics_frame
				if M.brawl and M.brawl.state == "fight": break
			var b = M.brawl; if b == null or b.state != "fight": print("T28 NO FIGHT, state ", m.state); quit(); return
			await secs(1.0); print("T28 fight, moved %s, slope %.1f deg, weapon %s; player y %.2f" % [b._moved, rad_to_deg(b._frame.basis.y.angle_to(Vector3.UP)), b.session.weapon.kind, b.session.player.global_position.y]); await pic("m_fight1")
			var pl = b.session.player; pl.max_health = 1e6; pl.set_health(1e6)
			var first = b.enemies[0]; first.take_strike(pl, "strike_jab", false); b.session.fight.strike_landed.emit(first, false)
			var t := 0; var called := -1; var coming := -1; var all_ := -1; var shot := false
			while t < 60 * 26 and all_ < 0:
				await physics_frame; t += 1
				if called < 0 and first.is_calling():
					called = t; print("T28 call after %.1f s, bubble '%s'" % [t / 60.0, first.markers._bubble_words.text])
				if called > 0 and not shot and t > called + 50: shot = true; await pic("m_call"); W.get_viewport().get_camera_3d()
				if coming < 0 and b._phase == "coming": coming = t; print("T28 five sent after %.1f s; first can be hurt %s" % [t / 60.0, first.can_be_hit()])
				if coming > 0 and t == coming + 150: await pic("m_come")
				if b._phase == "all": all_ = t
				if called < 0 and t % 120 == 0: print("T28 waits: state %d mind %d pending %s %s phase %s out %s" % [first.state, first.mind, first._lunge_pending, first._call_pending, b._phase, first.out])
			print("T28 all six after %.1f s: enemies %d, came %d, left shown %d, kinds %s" % [all_ / 60.0, b.enemies.size(), M.counts.came, b.session.fight.drivers_left(), M.them.map(func(q): return q.car.kind)])
			await secs(3); await pic("m_all")
			var far := 0.0; var inside := 0
			for i in 240:
				await physics_frame
				for e in b.enemies:
					far = maxf(far, e.global_position.distance_to(pl.global_position)); inside += 0 if b._room(e.global_position) else 1; if i % 60 == 0 and not b._room(e.global_position): inside_tell(b, e)
			print("T28 farthest %.1f m, frames inside something %d, weapon in hand %s katana %s" % [far, inside, b.session.weapon.kind, b.session.weapon.katana])
			if a[3] == "win":
				for e in b.enemies: e.call("put_out"); await secs(.4)
				await secs(.3)
				await secs(4.0); print("T28 ended by itself: ", M.brawl == null)
				if M.brawl: b.over("all_out")
				await secs(1.2); await pic("m_won")
				print("T28 won: fight gone %s, he stands at %s on the ground %s, busy %s, bikes to take %d, scene back %s, people run %s" % [M.brawl == null, W.at.snapped(Vector3.ONE * .1), W.body.is_on_floor(), W.busy, M.left_behind.filter(func(e): return e[0] is CharacterBody3D and e[0].has_method("park")).size(), S.transform == Transform3D(), S.people.is_processing()])
				W.put(S.city.places.spots["latasil"], 0.0); await secs(6); print("T28 left behind after going away: ", M.left_behind.size())
			else:
				b.over("defeated"); await secs(.5); await pic("m_lost"); b.retry(); await secs(1)
				print("T28 retry: fight gone %s, at %s, on the ground %s, health %.1f, metors left %d, katana worn %s" % [M.brawl == null, W.at.snapped(Vector3.ONE * .1), W.body.is_on_floor(), W.health, M.them.size(), S.watch.katana.equipped])
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gauhati_test_f%d.cfg" % OS.get_process_id()))
	quit()
