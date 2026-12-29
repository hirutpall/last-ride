extends "base.gd"
# school | city | island | palace : walks on several grounds and counts the steps
var S; var W; var D; var A
func _initialize(): go()
func walk_on(n: String, p: Vector3, yaw: float, secs_: float, run := false):
	W.put(p, yaw); await secs(.4); W.put(p, yaw); W.yaw = yaw
	D.played.clear(); W.feet.count = [0, 0]; W.feet.spare = 0; var from: Vector3 = W.at; var way := 0.0; var was: Vector3 = W.at
	W.sprint = run
	for i in int(secs_ * 60):
		W.yaw = yaw; W.stick = Vector2(0, -1); await physics_frame; way += (W.at - was).length(); was = W.at
	var end: Vector3 = W.at; W.stick = Vector2.ZERO; W.sprint = false; await secs(.5)
	print("T28 %-14s want at %s: %s  feet L/R %s spare %d  way %.1f m, %.2f m a step, y %.2f" % [n, from.snapped(Vector3.ONE * .1), D.played, W.feet.count, W.feet.spare, way, way / maxf(W.feet.count[0] + W.feet.count[1], 1), end.y])
func go():
	await process_frame; await process_frame
	var a := OS.get_cmdline_user_args(); var me := OS.get_process_id(); A = root.get_node("AudioCues")
	for q in [["28/d28_checkpoint", "checkpoint"], ["29/d29_save", "gauhati"]]: load("res://scripts/draft%s.gd" % q[0]).file = "user://%s_test_f%d.cfg" % [q[1], me]
	await boot({"school": "res://scenes/school.tscn", "city": "res://scenes/gauhati.tscn", "island": "res://scenes/island.tscn", "palace": "res://scenes/test/palace_walk.tscn"}[a[0]])
	S = current_scene; W = S.walk; W.keyboard = false; D = load("res://scripts/draft34/d34_steps.gd"); print("T28 ground is ", D.ground)
	match a[0]:
		"school":
			await walk_on("pave walk", Vector3(-10, .05, 8), PI / 2 + PI, 4.0)
			await walk_on("field walk", Vector3(-60, .05, -20), 0.0, 5.0)
			await walk_on("field run", Vector3(-60, .05, -14), 0.0, 4.0, true)
			await walk_on("stage", Vector3(-51, 1.15, -70), 0.0, 3.0)
			await walk_on("hall", Vector3(0, .05, -6), 0.0, 3.0)
			await walk_on("earth", Vector3(-60, .05, 12), PI / 2, 3.0)
		"city":
			var P = load("res://scripts/draft29/d29_plan.gd")
			for n in ["commerce", "latasil"]:
				if not S.city.places.spots.has(n): print("T28 no spot ", n); continue
				var e = P.near(S.city.places.spots[n], false); var pts = P.edges[e.edge].pts; var d: Vector3 = (pts[e.i] - pts[e.i - 1]).normalized()
				await S.city.near_now(e.at); await walk_on(n + " road", e.at + Vector3.UP * .1, atan2(-d.x, -d.z), 4.0); await walk_on(n + " road run", e.at + Vector3.UP * .1, atan2(-d.x, -d.z), 3.0, true)
			for k in ["field", "park"]:
				for q in P.polys():
					if q[0] == k:
						var c: Vector2 = q[2].get_center(); var p3 := Vector3(c.x, .1, c.y); await S.city.near_now(p3); await walk_on(k + " " + str(q[3]), p3, 0.0, 3.0); break
			var st = S.city.places.stage; await S.city.near_now(st.origin); await walk_on("bihu stage", st * Vector3(0, 1.75, 0), 0.0, 2.0)
		"island":
			for q in [["road", Vector3(D24().ROADS_X[1], .05, 0)], ["port", Vector3(-10, .05, 92)], ["shore", Vector3(-150, .05, 0)]]: await walk_on(q[0], q[1], 0.0, 3.0)
			await walk_on("road run", Vector3(D24().ROADS_X[1], .05, 0), 0.0, 3.0, true)
		"palace":
			await walk_on("yard", Vector3(0, .05, 40), 0.0, 4.0); await walk_on("yard run", Vector3(0, .05, 48), 0.0, 3.0, true)
	W.put(Vector3(W.at), W.yaw); print("T28 heard ", A.heard)
	for q in ["checkpoint", "gauhati", "finishers", "tokens", "techniques", "island"]: DirAccess.remove_absolute(ProjectSettings.globalize_path("user://%s_test_f%d.cfg" % [q, me]))
	quit()
func D24(): return load("res://scripts/draft24/d24_plan.gd")
