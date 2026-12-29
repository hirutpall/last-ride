extends "base.gd"
# city|island  run|wall|water|look
var s; var w; var sp; var P
var bad := 0; var low := 0.0; var people_hit := 0; var frames := 0; var inside := []
func _initialize(): go()
func watch_(secs_: float, each := Callable()):
	var n := int(secs_ * 60)
	for i in n:
		await physics_frame
		frames += 1; low = minf(low, w.at.y)
		if sp.mode != 1 and not w._fits(w.at + Vector3.UP * .12):
			bad += 1
			if inside.size() < 5: inside.append([w.at.round(), sp.mode, snappedf(sp.v, .1)])
		if sp.v > 12:
			for q in s.people.near(w.at, .45): people_hit += 1
			for c in s.garage.town:
				if c.visible:
					var l = c.to_local(w.at)
					if absf(l.x) < c.spec.size.x / 2 and absf(l.z) < c.spec.size.z / 2 and l.y < 1.2 and l.y > -1: people_hit += 1
		if each.is_valid() and each.call(i): return
func trace(i, top, tell):
	top[0] = maxf(top[0], w.at.y)
	if tell and (i < 12 or w.at.y < -.1 and i % 20 == 0): print("T28   ", i, " ", w.at.snapped(Vector3.ONE * .01), " fall ", sp._fall, " mode ", sp.mode, " v ", snappedf(sp.v, .1), " floor ", w.body.is_on_floor(), " fits ", w._fits(w.at))
	return false
func go():
	await process_frame; await process_frame
	var me := OS.get_process_id(); var args := OS.get_cmdline_user_args(); var place: String = args[0]; var what: String = args[1]
	for q in [["28/d28_checkpoint", "checkpoint"], ["29/d29_save", "gauhati"]]: load("res://scripts/draft%s.gd" % q[0]).file = "user://%s_test_f%d.cfg" % [q[1], me]
	var S = load("res://scripts/draft24/d24_save.gd"); S.file = "user://island_test_f%d.cfg" % me
	S.put("super_sprint", true); S.put("super_car", true); S.put("story", true); S.put("jets", ["advanced"]) 
	if what == "low": load("res://scripts/draft18/d18_street_lights.gd")._level = "low"
	await boot("res://scenes/gauhati.tscn" if place == "city" else "res://scenes/island.tscn")
	s = current_scene; w = s.walk; w.keyboard = false; sp = w.super_
	var t0 := Time.get_ticks_msec()
	while not s.ready_ and Time.get_ticks_msec() - t0 < 60000: await process_frame
	print("T28 ", place, " ", what, " has ", sp.has, " can ", sp.can())
	if place == "city":
		P = load("res://scripts/draft29/d29_plan.gd")
		var best := []
		for e in P.edges:
			if e.deck or e.w < 9: continue
			best.append([e.len, e])
		best.sort_custom(func(a, b): return a[0] > b[0])
		if what in ["run", "low", "look"]:
			for k in (3 if what != "look" else 1):
				var e = best[k * 2][1]; var a: Vector3 = e.pts[0]; var b: Vector3 = e.pts[1]; var d := (b - a).normalized()
				w.put(a + d * 6 + Vector3.UP * .1, atan2(-d.x, -d.z)); await s.city.near_now(w.at); await secs(.6)
				sp.off(); sp.toggle(); w.stick = Vector2(0, -1); sp.longest = 0.0; sp.most = 0.0
				var t95 := [-1.0]; var from: Vector3 = w.at; var gone := [0.0]; var was := [w.at]; var pops := [0, 0]
				var each := func(i): 
					gone[0] += w.at.distance_to(was[0]); was[0] = w.at
					if t95[0] < 0 and sp.v > sp.f("top") * .95: t95[0] = i / 60.0
					var kk := Vector2i((Vector2(w.at.x, w.at.z) / 64.0).floor()); pops[1] += 1
					if s.city.cell(kk).state != 2: pops[0] += 1
					return false
				if what == "look":
					await watch_(.45, each); await pic("sp_start"); await watch_(.8, each); await pic("sp_top"); await watch_(.6, each); await pic("sp_top2")
					var cam := Camera3D.new(); s.add_child(cam); cam.fov = 50; cam.make_current(); w.ui.visible = true
					cam.global_position = w.at + w.facing * 1.5 + w.facing.cross(Vector3.UP) * 4 + Vector3.UP * 1.2; cam.look_at(w.at + Vector3.UP); await pic("sp_side"); cam.queue_free(); w.cam.make_current()
				else: await watch_(7.0, each)
				w.stick = Vector2.ZERO; var t := 0
				while sp.v > 0 and t < 120: await physics_frame; t += 1
				print("T28 road %.0f m: top %.1f after %.2f s, %.0f m gone in all, longest piece %.2f, square not yet built up %d of %d, stops in %.2f s, at %s" % [e.len, sp.most, t95[0], gone[0], sp.longest, pops[0], pops[1], t / 60.0, w.at.round()])
		if what == "wall":
			var done := 0
			for c in s.city.cell(Vector2i((Vector2(w.at.x, w.at.z) / 64).floor())).houses if false else []: pass
			for q in best.slice(0, 60):
				if done >= 4: break
				var e = q[1]; var m: Vector3 = (e.pts[0] + e.pts[1]) / 2; var d: Vector3 = (e.pts[1] - e.pts[0]).normalized(); var side := d.cross(Vector3.UP)
				w.put(m + Vector3.UP * .1, 0); await s.city.near_now(m); await secs(.3)
				var h = w._ray(m + Vector3.UP * 1.25, m + Vector3.UP * 1.25 + side * 30)
				if h.is_empty(): continue
				var house = sp._house(h.position - h.normal * .4)
				if house.is_empty() or m.distance_to(h.position) < 8: continue
				w.put(m - side * (e.w / 2 - 1.5) + Vector3.UP * .1, atan2(-side.x, -side.z)); await secs(.3)
				sp.off(); sp.toggle(); w.stick = Vector2(0, -1); var n0: int = sp.walls; var shot := [false]
				await watch_(5.0, func(i): 
					if sp.walls == n0 + 1 and i % 60 == 59: return false
					return w.at.y > house.top - .5 and sp.mode == 0)
				w.stick = Vector2.ZERO; await secs(.8)
				var under = s.city.roofs.house_at(w.at, 9.0); print("T28   his wall: top %.1f, under him a roof at %.1f, y %.2f" % [sp._wall.get("top", -1.0), under.get("top", -1.0), w.at.y]); print("T28 house %.1f m (%s): walls %d, now at %s, on roof %s, mode %d" % [house.top, house.k, sp.walls - n0, w.at.round(), absf(w.at.y - house.top) < .4, sp.mode]); done += 1
				if done == 1: await pic("sp_roof")
		if what == "wallpic":
			var m: Vector3; 
			for q in best.slice(0, 60):
				var e = q[1]; m = (e.pts[0] + e.pts[1]) / 2; var d: Vector3 = (e.pts[1] - e.pts[0]).normalized(); var side := d.cross(Vector3.UP)
				w.put(m + Vector3.UP * .1, 0); await s.city.near_now(m); await secs(.2)
				var h = w._ray(m + Vector3.UP * 1.25, m + Vector3.UP * 1.25 + side * 30)
				if h.is_empty(): continue
				var house = sp._house(h.position - h.normal * .4)
				if house.is_empty() or house.top < 12: continue
				w.put(m - side * (e.w / 2 - 1.5) + Vector3.UP * .1, atan2(-side.x, -side.z)); await secs(.3)
				sp.toggle(); w.stick = Vector2(0, -1)
				await watch_(4.0, func(i): return sp.mode == 2 and sp._steep >= 1 and w.at.y > 8)
				print("T28 rig visible ", w.rig.visible, " ", w.rig.position, " he ", w.at, " cam ", w.cam.position, " basis ", w.rig.basis, " mode ", sp.mode, " clip ", w.rig.current()); await pic("sp_wall")
				var sk = w.rig.skeleton; paused = true
				for mo in sk.get_children():
					if mo is SkeletonModifier3D: print("T28  mod ", mo.name, " active ", mo.active)
				var no = sk
				while no != w.rig.get_parent():
					print("T28  node ", no.name, " ", no.position); no = no.get_parent()
				print("T28 hip rest ", sk.get_bone_pose_position(0), " scale ", sk.global_transform.basis.get_scale(), " names ", sk.get_bone_name(0))
				for mo in sk.get_children():
					if mo is SkeletonModifier3D: mo.modification_processed.connect(func(): print("T28  after ", mo.name, " ", sk.get_bone_pose_position(0)), CONNECT_ONE_SHOT)
				paused = false; await process_frame; await process_frame
				print("T28 after: visible ", w.rig.is_visible_in_tree(), " y ", w.at, " rig ", w.rig.global_position, " mode ", sp.mode, " k ", sp.flash._k, " scale ", w.rig.scale, " hip ", w.rig.skeleton.global_transform * w.rig.skeleton.get_bone_global_pose(0).origin, " skel ", w.rig.skeleton.global_transform)
				var cam := Camera3D.new(); s.add_child(cam); cam.fov = 45; cam.make_current(); cam.global_position = w.at + d * 5 + h.normal * 2; cam.look_at(w.at); await pic("sp_wall2"); break
		if what == "water":
			var x: float = P.site("robotics").c[0] if P.site("robotics").has("c") else w.at.x
			var bx := -1.0; var z := 0.0
			for dx in range(-200, 260, 20):
				var b: float = s.city._bank_z(dx); w.put(Vector3(dx, .1, b + 14), 0); await s.city.near_now(w.at); await secs(.1)
				if w._fits(w.at) and w._ray(w.at + Vector3.UP, w.at + Vector3(0, 1, -11)).is_empty(): bx = dx; z = b; break
			print("T28 bank at ", bx, " ", z); await secs(.3)
			sp.toggle(); w.stick = Vector2(0, -1); await watch_(2.2, func(i): return sp.mode == 3); print("T28 mode ", sp.mode, " at ", w.at.round(), " v ", sp.v)
			await watch_(.8); await pic("sp_water"); print("T28 on the river ", w.at.round(), " mode ", sp.mode, " bank ", s.city._bank_z(w.at.x))
			w.stick = Vector2(1, 0); await watch_(1.0); print("T28 along it ", w.at.round(), " v ", sp.v)
			w.stick = Vector2.ZERO; w.yaw = PI; w.stick = Vector2(0, -1); 
			await watch_(6.0, func(i): w.yaw = PI; return sp.mode == 0); print("T28 back on land ", w.at.round(), " mode ", sp.mode, " bank ", s.city._bank_z(w.at.x))
			w.yaw = 0; await watch_(3.0, func(i): w.yaw = 0; return sp.mode == 3 and i > 60); w.stick = Vector2.ZERO; await secs(2.0); print("T28 stood still on the river: ", w.at.round(), " on ", sp.on, " said ", sp.said)
		if what == "perf":
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
			var low_ := args.size() > 2
			if low_: load("res://scripts/draft18/d18_street_lights.gd")._level = "low"
			RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
			for how in ["run", "super", "run", "super"]:
				var e = best[0][1]; var d: Vector3 = (e.pts[1] - e.pts[0]).normalized(); w.put(e.pts[0] + d * 6 + Vector3.UP * .1, atan2(-d.x, -d.z)); await s.city.near_now(w.at); await secs(1.5)
				sp.off(); w.sprint = how == "run"
				if how == "super": sp.toggle()
				w.stick = Vector2(0, -1); await secs(1.0); var ts := []; var gpu := 0.0; var t := Time.get_ticks_usec(); var stop := t + 6000000
				while t < stop:
					await process_frame; var n := Time.get_ticks_usec(); ts.append((n - t) / 1000.0); t = n; gpu += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
				ts.sort(); print("T28 %s: middle %.1f ms, worst 1 of 100 %.1f, worst %.1f, gpu %.2f, over 33 ms: %d of %d" % [how, ts[ts.size() / 2], ts[int(ts.size() * .99)], ts[-1], gpu / ts.size(), ts.filter(func(x): return x > 33).size(), ts.size()]); w.stick = Vector2.ZERO; await secs(.8)
		if what == "rules":
			# holy places, court, campuses: never up their walls; pop-in, bends with a turning stick; walls head on; off in the car
			print("T28 shut areas ", s.city._shut.size())
			var tried := 0; var up := 0
			for poly in s.city._shut:
				var mid := Vector2.ZERO
				for q in poly: mid += q / poly.size()
				var r := 0.0
				for q in poly: r = maxf(r, mid.distance_to(q))
				for k in 3:
					var a := TAU * k / 3.0 + .3; var from := Vector3(mid.x + cos(a) * (r + 14), .1, mid.y + sin(a) * (r + 14))
					w.put(from, atan2(cos(a), sin(a))); await s.city.near_now(from); await secs(.1)
					var y: float = w._floor(from, 3.0, 3.0)
					if y == -INF or not w._fits(Vector3(from.x, y + .05, from.z)): continue
					sp.off(); sp.toggle(); w.stick = Vector2(0, -1); tried += 1; var n0: int = sp.walls
					await watch_(1.5, func(_i): return false)
					if sp.walls > n0 and Geometry2D.is_point_in_polygon(Vector2(sp._wall.p.x, sp._wall.p.z) - Vector2(sp._wall.n.x, sp._wall.n.z) * .5, poly): up += 1; print("T28 UP A SHUT ONE at ", sp._wall)
					w.stick = Vector2.ZERO
			print("T28 shut: ", tried, " runs at them, up ", up)
		if what == "wild":
			var seed_ := RandomNumberGenerator.new(); seed_.seed = int(args[2]) if args.size() > 2 else 5
			for k in 8:
				var e = P.edges[seed_.randi() % P.edges.size()]; var m: Vector3 = e.pts[0]; w.put(m + Vector3.UP * .1, seed_.randf() * TAU); await s.city.near_now(m); await secs(.2); sp.off(); sp.toggle()
				for t in 5:
					w.stick = Vector2.from_angle(seed_.randf_range(-PI, 0)); await watch_(1.0)
				if w.at.y < -4 or w.at.y > 60: print("T28 STRANGE HEIGHT ", w.at)
			w.stick = Vector2.ZERO; await secs(1.0); print("T28 wild: walls ", sp.walls, " hops ", sp.hops, " longest ", sp.longest, " mode ", sp.mode)
	else:
		if what == "wild":
			var seed_ := RandomNumberGenerator.new(); seed_.seed = 4
			for k in 8:
				w.put(Vector3([-120, -80, -30, 0, 26, 62, 100, 130][k], .1, [-48, 0, 40][k % 3]), seed_.randf() * TAU); await secs(.2); sp.off(); sp.toggle()
				for t in 5:
					w.stick = Vector2.from_angle(seed_.randf_range(-PI, 0)); await watch_(1.0)
				if w.at.y < -2 or w.at.y > 60: print("T28 STRANGE HEIGHT ", w.at)
				if sp.said == "sunk": print("T28 sunk, back at ", w.at.round())
			w.stick = Vector2.ZERO; await secs(1.0); print("T28 wild: walls ", sp.walls, " hops ", sp.hops, " longest ", sp.longest, " mode ", sp.mode, " at ", w.at.round())
		if what in ["run", "look"]:
			var z0: float = load("res://scripts/draft24/d24_plan.gd").ROADS_Z[1]
			w.put(Vector3(-120, .1, z0), -PI / 2); await secs(.5); sp.toggle(); w.stick = Vector2(0, -1)
			await watch_(1.2); await pic("sp_isl"); print("T28 top %.1f at %s" % [sp.most, w.at.round()]); await watch_(5.0); print("T28 then at %s mode %d v %.1f" % [w.at.round(), sp.mode, sp.v])
		if what == "water":
			w.put(Vector3(-100, .1, 112), PI); await secs(.4); print("T28 fits ", w._fits(w.at)); sp.toggle(); w.stick = Vector2(0, -1); 
			await watch_(2.4); await pic("sp_sea"); print("T28 sea at %s v %.1f on sea %s share %.2f" % [w.at.round(), sp.v, sp._on_sea(), s.walk.palace.out_there(w.at.x, w.at.z)])
			w.stick = Vector2.ZERO; await secs(1.5); print("T28 stood still: ", w.at.round(), " on ", sp.on, " said ", sp.said)
		if what == "wall":
			for p in [Vector3(-80, .1, 0), Vector3(0, .1, 0), Vector3(60, .1, 30)]:
				for yaw in ([0.0, PI / 2, PI, -PI / 2] if args.size() < 3 else [PI / 2, PI]):
					if args.size() > 2 and p.x < 50: continue
					w.put(p, yaw); await secs(.1); sp.off(); sp.toggle(); w.stick = Vector2(0, -1); var n0: int = sp.walls; var top := [0.0]
					await watch_(2.0, trace.bind(top, args.size() > 2)); print("T28 from %s: walls %d highest %.1f now %s" % [p, sp.walls - n0, top[0], w.at.round()]); w.stick = Vector2.ZERO; await secs(.4)
	print("T28 frames %d, inside something %d %s, lowest %.2f, ran into people or cars %d (frames), hops %d" % [frames, bad, inside, low, people_hit, sp.hops])
	for q in ["checkpoint", "gauhati", "finishers", "tokens", "techniques", "island"]: DirAccess.remove_absolute(ProjectSettings.globalize_path("user://%s_test_f%d.cfg" % [q, me]))
	quit()
