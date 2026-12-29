extends "base.gd"
# drives by itself along the way between two places: args: ax az bx bz [maxsecs]
func _initialize(): go()
func go():
	await process_frame; await process_frame
	load("res://scripts/draft29/d29_save.gd").file = "user://gauhati_test_f%d.cfg" % OS.get_process_id()
	await boot("res://scenes/gauhati.tscn")
	var s = current_scene; var w = s.walk; var g = s.garage; w.keyboard = false
	for i in 30: await physics_frame
	var a = OS.get_cmdline_user_args()
	var Plan = load("res://scripts/draft29/d29_plan.gd")
	# args: x z height  metres seed kind secs: begins on the piece of road nearest to (x, height, z), goes on as the traffic does
	var Car = load("res://scripts/draft29/d29_car.gd")
	var ghost = Car.new(); ghost.number = 0
	var n = Plan.near(Vector3(float(a[0]), float(a[2]), float(a[1])))
	seed(int(a[3])); g._rng.seed = int(a[3])
	ghost.edge = n["edge"]; ghost.dir = 1
	var e0 = Plan.edges[n["edge"]]
	var pts: PackedVector3Array = Plan.beside(e0["pts"], g.lane_of(e0, 0))
	var l := 0.0
	while l < float(a[6]) * 8.0:
		var q: Vector3 = pts[-1] - pts[-2]
		ghost.rotation.y = atan2(-q.x, -q.z)
		ghost.lane = PackedVector3Array()
		g._onward(ghost)
		for p in ghost.lane: l += p.distance_to(pts[-1]); pts.append(p)
	g._rng.seed = 5
	for x in g.town: x.position += Vector3(0, 300, 0)
	g.town.clear()
	print("T28 way %.0f m, highest %.1f from %s" % [l, Array(pts).map(func(p): return p.y).max(), e0["deck"]])
	var c = null
	for x in g.cars:
		if x.kind == str(a[5]): c = x; break
	for x in g.cars:
		if x != c and x.position.distance_to(pts[0]) < 12: x.position += Vector3(0, 0, 400)
	var d := pts[1] - pts[0]
	c.position = pts[0] + Vector3.UP * 0.1; c.rotation = Vector3(0, atan2(-d.x, -d.z), 0)
	w.put(pts[0] + Vector3(1.5, 0.1, 0), 0.0)
	await physics_frame
	g.ride(c)
	for i in 40: await physics_frame
	var k := 1; var t := 0.0; var stuck := 0.0; var most := 0.0; var hits := 0; var last: Vector3 = c.position; var off := 0.0; var worst := 0.0; var slow := 0
	c.crashed.connect(func(_x, _y = null): hits += 1)
	while k < pts.size() and t < float(a[6]):
		await physics_frame
		t += 1.0 / 60
		while k < pts.size() and Vector2(pts[k].x - c.position.x, pts[k].z - c.position.z).length() < 3.0 + absf(c.speed) * 0.3: k += 1
		if k >= pts.size(): break
		var to: Vector3 = pts[k] - c.position
		var e := angle_difference(c.rotation.y, atan2(-to.x, -to.z))
		var want := 9.0 if absf(e) < 0.2 else 3.5
		g.stick = Vector2(clampf(-e * 2.2, -1, 1), -1.0 if c.speed < want else (0.6 if c.speed > want + 1.5 else 0.001))
		most = maxf(most, c.position.y)
		var dh: float = Plan.deck_height(c.position)
		off = c.position.y - (dh if dh > 0.0 and absf(dh - c.position.y) < 3.0 else 0.0) if c.position.y > 0.3 else 0.0
		worst = maxf(worst, absf(off))
		if int(t * 60) % 60 == 0:
			if a.size() > 7: print("T28 %d s at %s point %d %s off %.2f speed %.1f" % [t, c.position.snapped(Vector3.ONE*.1), k, pts[k].snapped(Vector3.ONE*.1), e, c.speed])
			if c.position.distance_to(last) < 0.6:
				stuck += 1
				if stuck in [3.0, 6.0]: print("T28 stuck at ", c.position.snapped(Vector3.ONE*.1), " point ", k, " ", pts[k].snapped(Vector3.ONE*.1), " speed ", c.speed, " wall ", c.is_on_wall())
				if stuck >= 6: break
			last = c.position
	print("T28 %s: point %d of %d after %.0f s, highest %.1f, worst height off %.2f, crashes %d, slow secs %d, driving %s, health %.2f" % [a[4], k, pts.size(), t, most, worst, hits, stuck, g.driving != null, w.health])
	for f in [load("res://scripts/draft29/d29_save.gd").file]: DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	quit()
