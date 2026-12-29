extends "../checks/check.gd"
## Draft 42: accidents (D42Crash). Words: island (else Gauhati), low. On a free road: a car into a car, a car into a bike of the town, a car into
## a metor (Gauhati), a motorbike into a wall of a lorry (Player 1 flies). Run with -w for pictures k42_*.
var s: Node
var walk: Node
var gar: Node
var crash: Node
var bad := 0

func _go() -> void:
	skip_the_start()
	var words := OS.get_cmdline_user_args()
	var island := "island" in words
	load("res://scripts/draft27/d27_graphics.gd").preset("LOW" if "low" in words else "HIGH")
	change_scene_to_file("res://scenes/island.tscn" if island else "res://scenes/gauhati.tscn")
	await until(func() -> bool: return current_scene and current_scene.get("walk") and current_scene.walk.ui and current_scene.get("ready_"), 80.0)
	s = current_scene
	walk = s.walk
	walk.keyboard = false
	gar = s.watch.garage
	crash = load("res://scripts/draft42/d42_crash.gd").now
	await secs(1.5)
	say("accidents are on", crash != null)
	# A town car goes on a straight road; there is our road.
	var c: Node = null
	await until(func() -> bool: return gar.town.any(func(x: Node) -> bool: return x.visible and x.speed > 3.0 and room(x)), 25.0)
	for x: Node in gar.town:
		if x.visible and x.speed > 3.0 and room(x):
			c = x
			break
	if c == null:
		say("a free road", false)
		quit(1)
		return
	var fwd: Vector3 = -c.basis.z
	var base: Vector3 = c.position + fwd * 14.0
	for x: Node in gar.town:
		x.position = Vector3(0, -900, 0)
		x.visible = false
	gar.set("_turn", 0)
	if not island and not "all" in words:
		await metor(base, fwd)
		await one("motorbike", "car", base, fwd, 16.0)
		print("TK  counts ", crash.counts, " wrong ", bad)
		quit(bad)
		return
	await one("car", "car", base, fwd, 16.0)
	await one("car", "motorbike", base, fwd, 15.0)
	await one("lorry", "car", base, fwd, 11.0)
	if not island:
		await metor(base, fwd)
	await one("motorbike", "lorry", base, fwd, 18.0)
	await one("car", "lorry", base, fwd, 17.5)
	print("TK  counts ", crash.counts, " wrong ", bad)
	quit(bad)


func room(x: Node) -> bool:
	var f: Vector3 = -x.basis.z
	var from: Vector3 = x.position + Vector3.UP * 0.8 + f * 3.0
	return absf(x.position.y) < 1.0 and walk._ray(from, from + f * 40.0).is_empty()


func car(kind: String) -> Node:
	var c: Node = load("res://scripts/draft24/d24_car.gd").new() if s.get_script().get_global_name() == "D24Scene" else load("res://scripts/draft29/d29_car.gd").new()
	gar.add_child(c)
	c.make(kind, Color(0.7, 0.2, 0.15))
	c.crashed.connect(gar._crash.bind(c))
	return c


func one(a: String, b: String, base: Vector3, fwd: Vector3, v: float) -> void:
	var yaw := atan2(-fwd.x, -fwd.z)
	var me := car(a)
	me.park(base - fwd * 13.0, yaw)
	gar.cars.append(me)
	walk.health = 1.0
	walk.put(me.position + me.basis.x * -1.9, yaw)
	await secs(0.4)
	var o := car(b)
	o.park(base + me.basis.x * 0.25, yaw + 0.25)
	gar.town.append(o)
	if o.get("lane") != null:
		o.lane = PackedVector3Array([o.position + fwd * 30.0])
	else:
		o.road = PackedVector3Array([o.position + fwd * 30.0])
		o.set_meta("from", Vector2i.ZERO)
		o.set_meta("to", Vector2i.ONE)
	if o.spec.get("two", false):
		var r: Node = s.watch.garage.people.body(41)
		load("res://scripts/draft19/d19_street.gd").sleep(r, false)
		r.reparent(o._view, false)
		r.sit("drive")
		r.position = o.spec["seats"][0] - Vector3.UP * r.seated_hip_height()
		o.rider = r
	gar.ride(me)
	await secs(0.6)
	me.velocity = fwd * v
	gar.stick = Vector2(0, -1)
	var was: Vector3 = o.position
	var n0: Dictionary = crash.counts.duplicate()
	await until(func() -> bool: return crash.counts.met > n0.met or crash.flying, 3.0)
	gar.stick = Vector2.ZERO
	var after: float = me.velocity.dot(fwd)
	await secs(0.12)
	await pic("k42_%s_%s_1" % [a, b])
	await secs(0.55)
	await pic("k42_%s_%s_2" % [a, b])
	await secs(1.6)
	await pic("k42_%s_%s_3" % [a, b])
	await secs(1.6)
	var flew: bool = crash.counts.flung > n0.flung
	say("%s %.0f m/s into %s: met %s, own speed after %.1f, other moved %.1f m, rider off %s, Player 1 out %s, health %.2f, walks %s" % [a, v, b, crash.counts.met > n0.met,
			after, was.distance_to(o.position), crash.counts.riders > n0.riders, flew, walk.health, not walk.busy], crash.counts.met > n0.met)
	if flew:
		await until(func() -> bool: return not walk.busy, 6.0)
		say("he stands again %.1f m away, on the ground %s, free of walls %s" % [walk.at.distance_to(me.position), walk._floor(walk.at, 0.6, 0.6) > -INF, walk._fits(walk.at + Vector3.UP * 0.05)], not walk.busy and walk._fits(walk.at + Vector3.UP * 0.05))
	else:
		await secs(5.0)
		say("the other one after a while: loose %s, upright %.2f, rider on it %s" % [crash.holds(o), o._view.rotation.z, o.rider == null or o.rider.get_parent() == o._view], not crash.holds(o))
		gar.throw_out()
	await secs(0.3)
	crash.forget(o)
	gar.town.erase(o)
	gar.cars.erase(me)
	if gar._last_own == me if "_last_own" in gar else false:
		gar._last_own = null
	o.queue_free()
	me.queue_free()
	await secs(0.2)


func metor(base: Vector3, fwd: Vector3) -> void:
	var mets: Node = gar.metors
	var w: int = mets._city_way(base, 20.0, 40.0)
	if w >= 0 and not mets.them.any(func(m: Object) -> bool: return m.state == 0 and m.kind == ""):
		mets._make(w, mets.nearest(w, base) + 12.0)
	await secs(0.5)
	for m: Object in mets.them:
		if m.state != 0 or m.kind != "":
			continue
		var p0: Vector3 = m.car.position
		gar.metors._crash(m, fwd * 13.0, true, true)
		walk.put(m.car.position + Vector3(4, 0, 4), 0.0)
		await secs(0.35)
		await pic("k42_metor_1")
		await secs(3.0)
		say("metor hit with 13 m/s: his bike moved %.1f m, he %.1f m, state %d" % [p0.distance_to(m.car.position), p0.distance_to(m.stand.position), m.state], p0.distance_to(m.car.position) > 2.0)
		return
	print("TK  no metor came")


func say(what: String, good: bool) -> void:
	print("TK %s  %s" % ["ok   " if good else "WRONG", what])
	bad += int(not good)


func pic(n: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("res://.godot/quick_test/pictures/%s.jpg" % n, 0.88)
