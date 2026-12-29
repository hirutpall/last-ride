extends "base.gd"
# walk | talk | hoops | leave | city | campus   [low]
var S; var W; var sv
func go_to(p: Vector3, t := 14.0) -> bool:
	for i in int(t * 60):
		var d: Vector3 = (p - W.at) * Vector3(1, 0, 1)
		if d.length() < 0.35: W.stick = Vector2.ZERO; return true
		W.yaw = atan2(-d.x, -d.z); W.stick = Vector2(0, -1); await physics_frame
	W.stick = Vector2.ZERO; return false
func way(n: String, pts: Array):
	for p in pts:
		var ok: bool = await go_to(p)
		if not ok: print("T28 %s STUCK at %s on the way to %s" % [n, W.at, p]); await pic("pl_stuck_" + n); return
	print("T28 %s: arrived %s" % [n, W.at])
func _initialize(): go()
func go():
	await process_frame; await process_frame
	var a := OS.get_cmdline_user_args(); var me := OS.get_process_id()
	for q in [["28/d28_checkpoint", "checkpoint"], ["29/d29_save", "gauhati"]]: load("res://scripts/draft%s.gd" % q[0]).file = "user://%s_test_f%d.cfg" % [q[1], me]
	sv = load("res://scripts/draft29/d29_save.gd")
	load("res://scripts/draft18/d18_street_lights.gd")._level = "low" if "low" in a else "high"
	await boot("res://scenes/school.tscn" if a[0] in ["walk", "talk", "hoops", "leave", "low"] else "res://scenes/gauhati.tscn")
	S = current_scene; W = S.walk; W.keyboard = false
	match a[0]:
		"walk":
			if "r" in a:
				if "g" in a: await way("gate_hall_court", [Vector3(0, 0, 6), Vector3(0, 0, -8), Vector3(0, 0, -20), Vector3(0, 0, -30)]); print("T28 end"); quit(); return
				W.put(Vector3(-14.2, .05, -58), 0); await real(20)
				await way("to_auditorium", [Vector3(-14.2, 0, -66), Vector3(-14.2, 0, -75), Vector3(-24, 0, -75)]); await pic("pl_aud")
				var many := 0; var bad := 0; W.sprint = false
				for r in S.school.building.rooms:
					many += 1
					var c := Vector3((r.x0 + r.x1) / 2, r.y + .05, (r.z0 + r.z1) / 2); var f := -INF
					for q in [Vector3.ZERO, Vector3(1.1, 0, 0), Vector3(-1.1, 0, .9), Vector3(.6, 0, 1.5), Vector3(-.6, 0, -1.5), Vector3(2.4, 0, -2.4), Vector3(-2.6, 0, 2.6)]:
						var f2: float = W._floor(c + q, 1.0, 1.0)
						if absf(f2 - r.y) <= .3: f = f2
					if f == -INF or absf(f - r.y) > .3: bad += 1; print("T28 room without a floor ", r.name, " ", c, " ", f)
				print("T28 rooms ", many, " without floor ", bad)
			else:
				W.put(Vector3(20.2, .05, float(a[1])), 0); await real(20)
				var y0: float = W.at.y
				await way("stairs_up", [Vector3(29.3, 0, float(a[1])), Vector3(29.3, 0, float(a[2])), Vector3(20.2, 0, float(a[2]))]); print("T28 climbed ", W.at.y - y0); await pic("pl_up")
				await way("stairs_down", [Vector3(29.3, 0, float(a[2])), Vector3(29.3, 0, float(a[1])), Vector3(20.2, 0, float(a[1]))]); print("T28 height again ", W.at.y)
				for r in S.school.building.rooms.slice(0, 40, 6):
					if r.door == null: continue
					print("T28 room ", r.name, " door ", r.door)
		"talk":
			W.put(Vector3(9.3, .05, -24.2), PI); await real(30); var o = W._find_action(); print("T28 offer ", o.get("text", "")); W.act(); await real(20)
			await pic("pl_talk1"); var n := 0
			while S.talk.on_ and n < 40:
				n += 1; var c: int = S.talk._choices.get_child_count() if S.talk._choices else 0
				if c > 2 and n < 8: await pic("pl_talk2")
				if c == 0: await real(5); continue
				S.talk.choose(0); await real(6)
			print("T28 talk over after %d presses, asked %d, busy %s, buttons back %s" % [n, S.talk.asked, W.busy, W.ui.visible]); W.act(); await real(20); S.talk.choose(0); await real(8); print("T28 again, still open ", S.talk.on_)
		"hoops":
			W.put(Vector3(-6, .05, -45.5), PI); await real(20); await go_to(Vector3(-5, 0, -41)); await real(30); print("T28 asked ", S.hoops.on_); await pic("pl_ask"); S.talk.choose(1); await real(10); print("T28 not now: busy ", W.busy, " offer ", W._find_action().get("text", ""))
			W.act(); await real(10); S.talk.choose(0); await real(10)
			var th := 0; var t0 := Time.get_ticks_msec(); var last := 0; var wins := []
			while S.hoops.left > 0 and Time.get_ticks_msec() - t0 < 14000:
				await process_frame
				if S.hoops.aiming:
					var aim: float = S.hoops.need + (0.0 if th % 3 < 2 else -.3)
					if absf(S.hoops.power - aim) < .035:
						if th == 0: await pic("pl_aim")
						S.hoops.press(); th += 1; await real(30)
						if th == 1: await secs(.45); await pic("pl_fly")
				if S.hoops.score != last: wins.append(S.hoops.score - last); last = S.hoops.score
			print("T28 throws ", th, " points ", wins, " score ", S.hoops.score); S.hoops.left = minf(S.hoops.left, .05); await secs(4); await pic("pl_over"); print("T28 best saved ", sv.value("hoops", 0)); S.talk.choose(1); await real(20); print("T28 done: busy ", W.busy, " on ", S.hoops.on_, " cam ", W.cam.current, " filmed ", W.filmed)
		"low":
			var worst := 0
			for p in [[Vector3(0, .05, 11), 0.0], [Vector3(0, .05, -18), 0.0], [Vector3(-10, .05, -30), -1.2], [Vector3(25.5, .05, -36), 0.0], [Vector3(-22, .05, -75), PI / 2], [Vector3(-45.5, .05, -75), -PI / 2], [Vector3(0, .05, -55), PI], [Vector3(-23, .05, -18), PI]]:
				W.put(p[0], p[1]); await real(45); var t: int = RenderingServer.get_rendering_info(1); worst = maxi(worst, t); print("T28 low ", p[0], " tris ", t, " draws ", RenderingServer.get_rendering_info(2), " people ", S.school.crowd.drawn)
			print("T28 LOW worst ", worst)
		"leave":
			sv.put({"at4": Vector3(-703.95, 0.05, 549.16), "yaw": 0.0}); W.put(Vector3(0, .05, 13.5), PI); W.yaw = PI; W.stick = Vector2(0, -1)
			for i in 3000:
				await process_frame
				if current_scene and current_scene.scene_file_path.contains("gauhati") and current_scene.get("ready_"): break
			await real(30); W = current_scene.walk; print("T28 back in the city ", current_scene.name, " at ", W.at, " campus ", load("res://scripts/draft33/d33_campus.gd").at(W.at)); await pic("pl_back")
		"city":
			var f = load("res://scripts/draft33/d33_door.gd").front(); W.put(f.at4, f.yaw + PI); await S.city.near_now(W.at); await secs(1); await pic("pl_gate"); print("T28 at the gate, still in the city ", current_scene == S)
			var g = load("res://scripts/draft29/d29_places.gd").frame_of(load("res://scripts/draft29/d29_plan.gd").site("school")); var d2: Vector3 = (g * Vector3(0, 0, 8) - W.at) * Vector3(1, 0, 1); W.yaw = atan2(-d2.x, -d2.z); W.stick = Vector2(0, -1)
			for i in 3000:
				await process_frame
				if current_scene and current_scene.scene_file_path.contains("school") and current_scene.get("ready_"): break
			print("T28 scene now ", current_scene.scene_file_path, " saved ", sv.value("at4", null)); await real(20); await pic("pl_in")
			if "again" in a:
				root.get_node("Personality").call("_again", false); await real(5)
				for i in 3000:
					await process_frame
					if current_scene and current_scene.get("ready_"): break
				print("T28 restarted: ", current_scene.scene_file_path, " at ", current_scene.walk.at, " paused ", paused)
		"campus":
			var K = load("res://scripts/draft33/d33_campus.gd"); print("T28 grounds ", K.areas().size())
			var n := 0
			for ar in K.areas():
				if n >= 4: break
				var c: Vector2 = ar[1].get_center(); var hit := Vector3.INF; var i: int = K.areas().find(ar)
				await S.city.near_now(Vector3(c.x, 0, c.y)); await real(3)
				for q in S.campus._tried[i]:
					if S.campus._free(q) and K.at(q): hit = q; break
				if hit == Vector3.INF: print("T28 no free place on ", i); continue
				n += 1; await S.city.near_now(hit); W.put(hit + Vector3.UP * .1, 0); await secs(2.5); var inside := 0
				for e in S.campus.crowd.folk: inside += int(not W._fits(e.at + Vector3.UP * .12) and e.at.distance_to(W.at) > 1.5)
				print("T28 at ", W.at, " students inside walls ", inside)
				var f0 = S.campus.crowd.folk[0].at if S.campus.crowd.folk.size() else W.at + Vector3.FORWARD
				for e in S.campus.crowd.folk: if e.at.distance_to(W.at) < f0.distance_to(W.at): f0 = e.at
				W.yaw = atan2(W.at.x - f0.x, W.at.z - f0.z); await real(20)
				var out_: Vector3 = load("res://scripts/draft29/d29_plan.gd").near(W.at, false).at
				print("T28 ground %d: students %d, fight inside %s, on the road %s, tris %d" % [K.areas().find(ar), S.campus.crowd.folk.size(), S.metors._may_fight(W.at), S.metors._may_fight(out_), RenderingServer.get_rendering_info(1)]); await pic("pl_campus%d" % n)
	for q in ["checkpoint", "gauhati", "finishers", "tokens", "techniques", "island"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://%s_test_f%d.cfg" % [q, me]))
	quit()
