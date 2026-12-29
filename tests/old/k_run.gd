extends "base.gd"
# city|island|school|palace [seconds] : runs on RUN and writes down every step: when, which file, what else sounds; pictures of jog and run
var S; var W; var A
func _initialize(): go()
func playing(n: Node, l: Array):
	if (n is AudioStreamPlayer or n is AudioStreamPlayer3D or n is AudioStreamPlayer2D) and n.playing and n.volume_db > -50 and (not n is AudioStreamPlayer3D or n.global_position.distance_to(W.cam.global_position) < n.max_distance or n.max_distance == 0.0): l.append(String(n.name) if not n is AudioStreamPlayer3D else "3D:" + str(n.stream.resource_path).get_file())
	for c in n.get_children(): playing(c, l)
func go():
	await process_frame; await process_frame
	var a := OS.get_cmdline_user_args(); var me := OS.get_process_id(); A = root.get_node("AudioCues")
	for q in [["28/d28_checkpoint", "checkpoint"], ["29/d29_save", "gauhati"]]: load("res://scripts/draft%s.gd" % q[0]).file = "user://%s_test_f%d.cfg" % [q[1], me]
	await boot({"school": "res://scenes/school.tscn", "city": "res://scenes/gauhati.tscn", "island": "res://scenes/island.tscn", "palace": "res://scenes/test/palace_walk.tscn"}[a[0]])
	S = current_scene; W = S.walk; W.keyboard = false
	var p := Vector3(W.at); var yaw: float = W.yaw
	if a[0] == "city":
		var P = load("res://scripts/draft29/d29_plan.gd"); var best := 0.0
		for e in P.edges:
			if e.deck: continue
			var l: float = e.pts[0].distance_to(e.pts[-1])
			if l > best and e.pts.size() == 2: best = l; p = e.pts[0].lerp(e.pts[1], .1); yaw = atan2(-(e.pts[1] - e.pts[0]).x, -(e.pts[1] - e.pts[0]).z)
		await S.city.near_now(p)
	elif a[0] == "island": p = Vector3(load("res://scripts/draft24/d24_plan.gd").ROADS_X[1], .05, 20); yaw = 0.0
	elif a[0] == "school": p = Vector3(-60, .05, 0); yaw = 0.0
	if a.size() > 2:
		load("res://scripts/draft24/d24_save.gd").put("jet", a[2]); 
	for mode in ["jog", "run"]:
		W.put(p + Vector3.UP * .1, yaw); await secs(.5)
		var before: Dictionary = A.heard.duplicate(); var t := 0.0; var last := -1.0; var gaps := []; var order := []; var with := {}; var way := 0.0; var was: Vector3 = W.at; var clips := {}
		W.feet.count = [0, 0]; W.feet.spare = 0; W.sprint = mode == "run"
		var two := 0
		for i in int(float(a[1]) * 60):
			W.yaw = yaw
			if mode == "jog": W._touch.move_vector = Vector2(0, -.84); W.stick = Vector2.ZERO
			else: W.stick = Vector2(0, -1); W._touch.move_vector = Vector2.ZERO
			await physics_frame; t += 1 / 60.0; way += (W.at - was).length(); was = W.at; clips[W.rig.current()] = snappedf(W.rig.anim.speed_scale, .01)
			var steps := []
			for k in A.heard:
				var n: int = A.heard[k] - before.get(k, 0)
				if n > 0 and k.begins_with("step_") and not "scuff" in k and not "land" in k:
					for j in n: steps.append(k)
			before = A.heard.duplicate()
			if steps.size() > 1: two += 1
			if not steps.is_empty():
				if last >= 0: gaps.append(snappedf(t - last, .001))
				last = t; order.append_array(steps)
			if i % 20 == 0:
				var l := []; playing(root, l)
				for q in l: if not q.begins_with("step_"): with[q] = with.get(q, 0) + 1
			if i == int(float(a[1]) * 30): await pic("krun_%s_%s" % [a[0], mode])
		W.stick = Vector2.ZERO; W._touch.move_vector = Vector2.ZERO; W.sprint = false
		var again := 0
		for i in order.size():
			var side: String = order[i]; var seen := 0
			for j in range(i - 1, -1, -1):
				if order[j].contains("left") == side.contains("left"):
					seen += 1
					if order[j] == side: again += 1
					if seen == 3: break
		var mean := 0.0
		for g in gaps: mean += g / maxi(gaps.size(), 1)
		print("T28 %s %s: %.1f m/s, clips %s, %d steps L/R %s by distance %d, two at once %d, gap mean %.3f from %.3f to %.3f, same file within 3: %d of %d, other sounds %s" % [a[0], mode, way / t, clips, order.size(), W.feet.count, W.feet.spare, two, mean, gaps.min() if gaps else 0, gaps.max() if gaps else 0, again, order.size(), with])
		print("T28   gaps ", gaps.slice(5, 21))
	for q in ["checkpoint", "gauhati", "finishers", "tokens", "techniques", "island"]: DirAccess.remove_absolute(ProjectSettings.globalize_path("user://%s_test_f%d.cfg" % [q, me]))
	quit()
