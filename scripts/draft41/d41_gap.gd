class_name D41Gap
extends RefCounted
## Draft 41: an attack on somebody on another roof ([d41_gap]). The katana, taking a gun, the run with a friend, the gun take down and
## the taunt all ran straight at the man and never asked whether there is ground in between: he ran through the air or into the wall.
##   can()     may this man be attacked from here? (ground all the way, or a gap he can leap, with a place to land beside the man)
##   over()    the leap: to the place beside the man
##   rescue()  after every attack: he stands on something and not in a wall
## Asked by D22Disarm.target, D28Katana.find, D22Calls._find_pair, D22Rush._path, D22Take. enabled = false: as before.

static var leaps := 0       # tests


static func f(key: String) -> float:
	return float(Config.value("d41_gap", key))


static func on() -> bool:
	return Config.has_value("d41_gap", "enabled") and bool(Config.value("d41_gap", "enabled"))


## Is there a hole on the straight way?
static func open(walk: D22Walk, a: Vector3, b: Vector3) -> bool:
	var n := int(Vector2(a.x - b.x, a.z - b.z).length() / 0.35)
	for i in range(1, n):
		if walk._floor(a.lerp(b, float(i) / n), 0.9, 1.1) == -INF:
			return true
	return false


## Where he comes down beside the man; INF = nowhere.
static func spot(walk: D22Walk, g: D22Sentry, short: float) -> Vector3:
	var best := Vector3.INF
	var least := INF
	for i in 12:
		var p := g.position + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 12.0) * short
		var y := walk._floor(p, 0.5, 0.5)
		if y == -INF:
			continue
		p.y = y
		var far := p.distance_to(walk.at)
		if far < least and walk._fits(p) and walk._ray(p + Vector3.UP, g.position + Vector3.UP).is_empty():
			least = far
			best = p
	return best


static func _arc(a: Vector3, b: Vector3, k: float) -> Vector3:
	return a.lerp(b, k) + Vector3.UP * (f("high") + a.distance_to(b) * 0.09) * 4.0 * k * (1.0 - k)


static func can(walk: D22Walk, g: D22Sentry) -> bool:
	if not on() or not open(walk, walk.at, g.position):
		return true
	if walk.at.distance_to(g.position) > f("far"):
		return false
	var to := spot(walk, g, 1.1)
	if to == Vector3.INF:
		return false
	var last := walk.at + Vector3.UP
	for i in range(1, 9):      # (nothing in the way of his chest)
		var p := _arc(walk.at, to, i / 8.0) + Vector3.UP
		if not walk._ray(last, p).is_empty():
			return false
		last = p
	return true


## True when he had to leap; then he stands beside the man.
static func over(walk: D22Walk, g: D22Sentry, short := 1.1) -> bool:
	if not on() or not open(walk, walk.at, g.position):
		return false
	var to := spot(walk, g, short)
	if to == Vector3.INF:
		to = spot(walk, g, 1.1)
	if to == Vector3.INF:
		return false
	leaps += 1
	var from := walk.at
	walk._face(((to - from) * Vector3(1, 0, 1)).normalized())
	var t := clampf(from.distance_to(to) / f("speed"), 0.32, 0.9)
	walk.rig.anim.speed_scale = 1.0
	walk.rig.play("pk/leap", 0.8 / t, 0.1)
	AudioCues.play("dash_whoosh", 0.9)
	var tw := walk.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_method(func(k: float) -> void:
		walk.at = _arc(from, to, k)
		walk.rig.position = walk.at, 0.0, 1.0, t)
	await tw.finished
	AudioCues.play("pk_land", 0.8)
	walk.jolt(0.18, 2.0)
	walk._face(((g.position - to) * Vector3(1, 0, 1)).normalized())
	print("[D41Gap] leapt %.1f m over the gap to %s (d41_gap.gd over; [d41_gap])" % [from.distance_to(to), g.name])
	return true


## He must stand on something and not in a wall; else to the nearest good place.
static func rescue(walk: D22Walk) -> void:
	if not on() or walk.flying or walk._floor(walk.at, 0.6, 1.2) > -INF and walk._fits(walk.at):
		return
	for r: float in [0.3, 0.6, 0.9, 1.3, 1.8, 2.4]:
		for i in 12:
			var p := walk.at + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 12.0) * r
			var y := walk._floor(p, 0.9, 1.2)
			if y > -INF and walk._fits(Vector3(p.x, y, p.z)):
				print("[D41Gap] moved %.1f m out of a wall or off the edge (d41_gap.gd rescue)" % r)
				walk.at = Vector3(p.x, y, p.z)
				walk.rig.position = walk.at
				return
