extends "res://tests/old/base.gd"
## Draft 41 in the port. One word per run: silent (a guard who sees Player 1 is taken by a rebel), alarm (a comrade falls beside a guard: scared,
## fetches 3, one phones, 3 more), order (the button over the aimed man, right and wrong), new (somebody comes out of a house),
## spread (the 100 stand everywhere), fight (friends spread out, regroup), face (shot without AIM: body and camera), dodge
var words: PackedStringArray
var bad := 0
var s: Node
var walk: Node
var watch: Node
var mission: Node


func _initialize() -> void:
	if not "/.godot/quick_test/" in OS.get_user_data_dir().replace("\\", "/"):
		quit(3)
		return
	words = OS.get_cmdline_user_args()
	await process_frame
	load("res://scripts/draft18/d18_age.gd")._known = "adult"
	load("res://scripts/draft27/d27_graphics.gd").preset("LOW" if "low" in words else "HIGH")
	load("res://scripts/draft18/d18_street_lights.gd").set_level("low" if "low" in words else "high")
	var cp: GDScript = load("res://scripts/draft28/d28_checkpoint.gd")
	cp.file = "user://p_guard_%s.cfg" % "_".join(words)
	var late := has(["spread", "fight", "face", "dodge"])
	cp.going = {"id": "port", "data": {"step": "hundred" if late else "scout" if "glass" in words else "cover" if "rifle" in words else "yard", "roof": 0}}
	load("res://scripts/draft36/d36_scene.gd").again = true
	change_scene_to_file("res://scenes/port.tscn")
	while not (current_scene and current_scene.get("ready_")):
		await process_frame
	s = current_scene
	walk = s.walk
	mission = s.mission
	watch = s.watch
	await secs(1.0)
	for w in words:
		if has_method("_" + w):
			await call("_" + w)
	print("TK  end, wrong %d" % bad)
	quit(bad)


func has(l: Array) -> bool:
	return l.any(func(w: String) -> bool: return w in words)


func say(what: String, good: bool) -> void:
	print("TK %s  %s" % ["ok   " if good else "WRONG", what])
	bad += int(not good)


func secs(t: float) -> void:
	while t > 0.0:
		await process_frame
		t -= root.get_process_delta_time()


func until(yes: Callable, most: float) -> float:
	var t := 0.0
	while t < most and not yes.call():
		await process_frame
		t += root.get_process_delta_time()
	return t


func shot(n: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("res://.godot/quick_test/pictures/%s.jpg" % n, 0.88)


func flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func stand(g: Node, p: Vector3, look: Vector3) -> void:
	g._round = [[p, 99.0, look, "stand"]]
	g.reset()


func _glass() -> void:
	await until(func() -> bool: return mission.eye.mode == "glass", 45.0)
	await secs(1.0)
	mission.eye.turn(Vector2(500, 0))
	await secs(1.0)
	var guide: Node = mission.get_children().filter(func(n: Node) -> bool: return n.get("word") != null and n.get("_pad") != null)[0]
	say("the glass: %s at %s" % [guide.word, guide.at], guide.word != "")
	await shot("guide_glass")


func _rifle() -> void:
	await secs(3.0)
	var men: Array = mission.cover.all
	var a: Array = men.map(func(m: Node) -> Vector3: return m.position)
	var yaw: Array = men.map(func(m: Node) -> float: return m.rotation.y)
	var moved := {}
	var turned := {}
	var gone := 0.0
	for k in 20:
		await secs(0.5)
		if k in [2, 8]:
			await shot("guide_rifle_%d" % k)
		for i in men.size():
			if flat(men[i].position, a[i]) > 0.4:
				moved[i] = true
			if absf(angle_difference(men[i].rotation.y, yaw[i])) > 0.2:
				turned[i] = true
			gone = maxf(gone, flat(men[i].position, men[i].home))
	say("of %d men on roofs %d walked, %d turned, farthest from his place %.1f m" % [men.size(), moved.size(), turned.size(), gone], turned.size() > men.size() * 0.8 and moved.size() > 5)


func _silent() -> void:
	await secs(9.0)      # (the rebels are down)
	walk.put(Vector3(2, 0.05, 76), 0.0)
	await secs(1.0)
	var g: Node = watch.guards[2]
	stand(g, Vector3(-6, 0, 80), Vector3(1, 0, -0.4))
	var t := await until(func() -> bool: return not g.alive() or mission.sneak.seen > 0, 12.0)
	say("he looks at Player 1 from 9 m: down after %.1f s, seen %d, taken %d" % [t, mission.sneak.seen, watch.silent.took], not g.alive() and mission.sneak.seen == 0)
	await shot("silent")
	await secs(8.0)
	say("the rebels wait again: %s" % [mission.rebels.map(func(m: Node) -> String: return m.rig.current())], mission.rebels.all(func(m: Node) -> bool: return m.rig.current() in ["pal/low", "d36/signal", "hg/choke", "pk/sprint"]))


func _alarm() -> void:
	watch.silent.process_mode = Node.PROCESS_MODE_DISABLED
	walk.put(Vector3(-100, 0.05, 80), 0.0)
	await secs(0.5)
	var a: Node = watch.guards[0]
	var b: Node = watch.guards[1]
	stand(a, Vector3(-4, 0, 82), Vector3.LEFT)
	stand(b, Vector3(-4, 0, 86), Vector3.RIGHT)
	await secs(1.0)
	watch.pistol.kill(a) if "loud" in words else a.put_down()
	var last := ""
	var t := 0.0
	while t < 70.0 and not (last != "" and watch.alarm.state == ""):
		if watch.alarm.state != last:
			last = watch.alarm.state
			print("TK  %.1f s: %s, %d men, there %d" % [t, last, watch.alarm.men.size(), watch.alarm._there() if last != "" else 0])
			most = maxi(most, watch.alarm.men.size())
			if last == "phone":
				walk.put(Vector3(-4, 0.05, 98), 0.0)
				watch.blind = false
				watch.asleep = false
				walk.busy = true
				await secs(1.2)
				await shot("alarm")
				walk.busy = false
				walk.put(Vector3(-100, 0.05, 80), 0.0)
		await secs(0.1)
		t += 0.1
	say("scared, fetched, phoned, over after %.0f s; %d men, newcomers %d, seen %d" % [t, most, watch.alarm.came, mission.sneak.seen], most >= 6)

var most := 0


func _new() -> void:
	walk.put(Vector3(-100, 0.05, 80), 0.0)
	for i in 4:
		watch.guards[i].put_down()
	await secs(3.0)
	for g: Node in watch.pool:
		g.get_script()
	var g: Node = watch.newcomer(Vector3.INF)
	say("out of a house: %s" % [g.position if g else "nobody"], g != null and g.alive())
	if g:
		var p: Vector3 = g.position
		await secs(8.0)
		say("he walks to his round: %.1f m so far" % flat(p, g.position), flat(p, g.position) > 3.0)


func _order() -> void:
	await secs(1.0)
	watch.pistol.gain(20)
	for wrong: bool in [false, true]:
		var g: Node = watch.guards[3 if wrong else 1]
		walk.put(Vector3(-60, 0.05, 78), 0.0)
		s.mission.sneak.company.place_mates()
		stand(g, Vector3(-60, 0, 67), Vector3.FORWARD)
		if not wrong:
			for o: Node in watch.guards:
				if o != g and flat(o.position, g.position) < 45.0:
					o.put_down()
		else:
			stand(watch.guards[4], Vector3(-66, 0, 70), Vector3.RIGHT)
		await secs(1.0)
		watch.pistol.aim(true)
		for k in 60:
			await process_frame
			watch.pistol._turn_to(load("res://scripts/draft22/d22_pistol.gd").chest(g) if g.rig else g.position + Vector3.UP, 0.3)
		say("button over %s at %s" % [watch.order.foe, watch.order.spot], watch.order.foe != null and watch.order.spot != Vector2.INF)
		await shot("order_%s" % wrong)
		var foe: Node = watch.order.foe
		watch.order.send()
		if foe == null:
			continue
		var t := await until(func() -> bool: return not foe.alive(), 14.0)
		say("%s: %s down after %.1f s, friends seen %d" % ["in sight of another" if wrong else "alone", foe.name, t, watch.order.seen], not foe.alive() and (wrong or watch.order.seen == 0))
		watch.pistol.aim(false)
		await secs(2.0)


func _spread() -> void:
	var h: Node = mission.hundred
	var p: Array = h.men.filter(func(g: Node) -> bool: return g.alive()).map(func(g: Node) -> Vector3: return g.position)
	var quarters := [0, 0, 0, 0]
	for q: Vector3 in p:
		quarters[int(q.x > 0) + 2 * int(q.z > -13)] += 1
	say("standing outside: %d, in the houses %d, in each quarter %s, kept %d" % [p.size(), h._off.size(), quarters, h._in_stock()], p.size() >= 85 and quarters.min() > 8)
	var worst := 0
	var sum := 0.0
	for k in 240:
		walk.yaw = TAU * k / 240.0
		await process_frame
		sum += root.get_process_delta_time()
		worst = maxi(worst, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		if k == 5:
			await shot("spread_a")
	print("TK  most triangles %d, mean %.1f ms, bodies made %d" % [worst, sum / 240.0 * 1000.0, h.men.filter(func(g: Node) -> bool: return g.rig != null).size()])
	walk.put(Vector3(0, 0.05, 8), 0.0)
	await secs(2.0)
	await shot("spread_b")


func _loud() -> void:
	pass


func start_fight() -> void:
	walk.put(Vector3(4, 0.05, 20), 0.0)
	mission.sneak.company.place_mates()
	await secs(1.0)
	var g: Node = watch.nearest(walk.at, 60.0)[0]
	g.notice = 1.0
	watch.spotted(g)


func _fight() -> void:
	await start_fight()
	var mates: Array = mission.sneak.company.mates
	var apart := 0.0
	var away := 0.0
	var n := 0
	for k in 24:
		await secs(1.0)
		walk.health = 1.0
		if watch.shootout == null:
			continue
		n += 1
		var least := 99.0
		for a: Node in mates:
			away += flat(a.position, walk.at) / mates.size()
			for b: Node in mates:
				if a != b:
					least = minf(least, flat(a.position, b.position))
		apart += least
		if k == 10:
			await shot("fight")
	print("TK  from Player 1 %.1f m, the nearest two %.1f m apart, fell %d" % [away / maxf(n, 1), apart / maxf(n, 1), mission.hundred.fallen])
	for m: Node in mates:
		print("TK   %s: %.1f m away, places %d, by hand %d" % [m.name, flat(m.position, walk.at), m.fight.places if m.fight else 0, m.fight.hands if m.fight else 0])
	say("they are spread out", away / maxf(n, 1) > 6.0 and mates.any(func(m: Node) -> bool: return m.fight and m.fight.places > 1))
	for g: Node in mission.hundred.men:
		if g.alive():
			g.put_down()
			mission.hundred._off.erase(g)
	await secs(9.0)
	var friends := mates.filter(func(m: Node) -> bool: return m.get("runner") == null)
	say("after it they are together: %s" % [friends.map(func(m: Node) -> String: return "%.0f m" % flat(m.position, walk.at))], friends.all(func(m: Node) -> bool: return flat(m.position, walk.at) < 9.0))


func _face() -> void:
	walk.put(Vector3(4, 0.05, 20), 0.0)
	await secs(0.5)
	watch.blind = true
	var g: Node = watch.nearest(walk.at, 60.0)[0]
	for run: bool in [false, true]:
		stand(g, walk.at + Vector3(7, 0, -6), Vector3.LEFT)
		await secs(0.6)
		walk.yaw = 0.0
		watch.blind = true
		if run:
			Input.action_press("move_forward")
			walk.sprint = true
			await secs(0.5)
		var ok: bool = g.rig != null
		watch.pistol.shoot()
		await secs(0.35)
		await shot("face_%s" % run)
		var to: Vector3 = g.position - walk.at
		var want := atan2(-to.x, -to.z)
		var chest: Node3D = walk.rig.joints["chest"]
		var d: Vector3 = -chest.global_basis.z if false else Vector3.FORWARD.rotated(Vector3.UP, walk.rig.rotation.y + watch.pistol.face.twist.now)
		var body := absf(rad_to_deg(angle_difference(atan2(-d.x, -d.z), want)))
		await secs(0.7)
		to = g.position - walk.at
		want = atan2(-to.x, -to.z)
		var cam := absf(rad_to_deg(angle_difference(walk.yaw, want)))
		say("%s: made %s, body %.0f degrees beside him, camera %.0f" % ["running" if run else "standing", ok, body, cam], body < 25.0 and cam < 12.0)
		await shot("face_%s_cam" % run)
		Input.action_release("move_forward")
		walk.sprint = false
		await secs(2.0)


func _dodge() -> void:
	walk.put(Vector3(4, 0.05, 20), 0.0)
	await secs(0.5)
	watch.blind = true
	var g: Node = watch.nearest(walk.at, 60.0)[0]
	stand(g, walk.at + Vector3(0, 0, -9), Vector3.BACK)
	await secs(0.5)
	var from: Vector3 = g.position + Vector3.UP * 1.4
	var far := 0.0
	for k in 8:
		walk.health = 1.0
		var a: Vector3 = walk.at
		walk.dodge.fixed = 1.2 if k % 2 else 1.62
		walk.dodge.fixed_off = 0.0
		walk.dodge.shot(g, from, func() -> Vector3: return from, 1.0, 0.05, false, func() -> void: pass)
		await secs(0.4)
		await shot("dodge_%d" % k)
		await secs(0.9)
		far = maxf(far, flat(a, walk.at))
	say("dodges %s, farthest step %.2f m" % [walk.dodge.counts, far], far > 0.45 and walk.dodge.counts["hit"] == 0)
