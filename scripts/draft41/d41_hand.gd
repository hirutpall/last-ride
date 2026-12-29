class_name D41Hand
extends RefCounted
## Draft 41: one of Player 1's people gets to a guard by himself and takes him from behind: a friend or rebel who follows (D22Mate, D24Rebel) or
## a rebel of the story (D36Man). Used by D41Silent (quietly, whoever comes near) and D41Order (the button). `can` = the way there, `go` does it.

const LEAP := 14.0      # so far he leaps down from a roof (m, over the ground)


static func flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


static func rig_of(m: Node3D) -> D4Rig:
	return (m as D22Mate).rig if m is D22Mate else (m as D36Man).rig


static func look(m: Node3D, d: Vector3) -> void:
	if Vector2(d.x, d.z).length() < 0.02:
		return
	if m is D22Mate:
		(m as D22Mate).look((d * Vector3(1, 0, 1)).normalized())
	else:
		m.rotation.y = atan2(-d.x, -d.z)


## Who has his hands free.
static func idle(watch: D22Watch) -> Array[Node3D]:
	var out: Array[Node3D] = []
	if watch.story:
		for m in watch.story.mates:
			if m.follows and not m.scripted and not m._copying and m.rig.visible and not m.rig.in_air:
				out.append(m)
	var w := watch as D36Watch
	if w and w.sneak and w.sneak.mission.step == "yard":
		for m in w.sneak.mission.rebels:
			if m.visible and not m.held and m.rig.current() in ["pal/low", "d36/signal"]:
				out.append(m)
	return out


## Metres he has to go to him; INF = he cannot.
static func far(watch: D22Watch, m: Node3D, g: D22Sentry) -> float:
	var up := m.position.y - g.position.y
	if up > 1.2:      # (from a roof, over its edge)
		return flat(m.position, g.position) + 2.0 if up < 15.0 and flat(m.position, g.position) < LEAP and _air(watch, m.position, g.position) else INF
	if up < -1.2:
		return INF
	var w := watch.way(D22Routes.level_of(m.position.y), m.position, g.level, g.position)
	return D22Routes.length(w) if not w.is_empty() else INF


static func _air(watch: D22Watch, a: Vector3, b: Vector3) -> bool:
	var last := a + Vector3.UP
	for i in range(1, 9):
		var p := _arc(a, b, i / 8.0) + Vector3.UP
		if not watch.ray(last, p).is_empty():
			return false
		last = p
	return true


static func _arc(a: Vector3, b: Vector3, k: float) -> Vector3:
	return Vector3(lerpf(a.x, b.x, k), a.y + (b.y - a.y) * k * k + 1.4 * 4.0 * k * (1.0 - k) * 0.6, lerpf(a.z, b.z, k))


## Gets him. `ok`: asked while he runs, false = he gives up. true = the man is down.
static func go(watch: D22Watch, m: Node3D, g: D22Sentry, speed: float, ok: Callable) -> bool:
	var tree := watch.get_tree()
	var mate := m as D22Mate
	var rig := rig_of(m)
	if mate:
		mate.begin_script()
	var home := m.position
	var got := false
	if m.position.y - g.position.y > 1.2:
		await _leap(watch, m, g)
	var way: Array = []
	var fresh := 0.0
	var time := 0.0
	while _good(watch, m, g, ok) and time < 16.0:
		var d := watch.get_physics_process_delta_time()
		time += d
		fresh -= d
		var behind := g.position - g.ahead() * 0.8
		if flat(m.position, g.position) < 1.9 and absf(m.position.y - g.position.y) < 1.0:
			got = true
			break
		if fresh <= 0.0 or way.is_empty():
			fresh = 0.4
			way = watch.way(D22Routes.level_of(m.position.y), m.position, g.level, behind)
			if way.is_empty():
				way = watch.way(D22Routes.level_of(m.position.y), m.position, g.level, g.position)
			if way.size() > 1:
				way.pop_front()
			if way.is_empty():
				break
		var to: Vector3 = way[0][1]
		var go_ := (to - m.position) * Vector3(1, 0, 1)
		look(m, go_)
		if rig.current() != "pk/sprint":
			rig.play("pk/sprint", speed / 5.6)
		m.position = m.position.move_toward(to, speed * d)
		if m.position.distance_to(to) < 0.05:
			way.pop_front()
		await tree.physics_frame
	if not is_instance_valid(m) or not is_instance_valid(watch) or not watch.is_inside_tree():
		return false
	if got:
		if mate:
			await watch.story.choke(mate, g)
		else:
			await _choke(watch, m as D36Man, g)
	if not is_instance_valid(m):
		return got
	if is_instance_valid(g) and g.held and g.alive() and not got:
		g.held = false
	if mate:
		mate.end_script()
	elif is_instance_valid(watch):
		_home(watch, m as D36Man, home)
	return got


static func _good(watch: D22Watch, m: Node3D, g: D22Sentry, ok: Callable) -> bool:
	return is_instance_valid(watch) and watch.is_inside_tree() and is_instance_valid(m) and is_instance_valid(g) and g.alive() and not g.gone and ok.call()


static func _leap(watch: D22Watch, m: Node3D, g: D22Sentry) -> void:
	var rig := rig_of(m)
	var a := m.position
	var b := g.position + (a - g.position) * Vector3(1, 0, 1) * minf(1.0 / maxf(flat(a, g.position), 0.1), 0.5)
	look(m, b - a)
	rig.in_air = true
	var t := 0.45 + sqrt(maxf(a.y - b.y, 0.0)) * 0.22
	rig.play("pk/leap", rig.length_of("pk/leap") / t, 0.0)
	var k := 0.0
	while k < 1.0 and is_instance_valid(m):
		k = minf(k + watch.get_physics_process_delta_time() / t, 1.0)
		m.position = _arc(a, b, k)
		await watch.get_tree().physics_frame
	if is_instance_valid(m):
		m.position = b
		rig.in_air = false
		D36Steps.cue("pk_roll", 0.8, b, watch.walk.at)


static func _choke(watch: D22Watch, m: D36Man, g: D22Sentry) -> void:
	watch.story._hold(g)
	var fast := D36Man.c_("choke")
	m.rotation.y = g.rotation.y
	m.rig.play("hg/choke", fast, 0.0)
	g.rig.play("hg/choked", fast, 0.0)
	if not await m.glide(g.position - g.ahead() * 0.4, 0.14) or not await m.wait(2.0 / fast):
		if is_instance_valid(g):
			g.held = false
		return
	g.put_down()
	g.rig.play("hg/asleep")


## A rebel of the story goes back to where he waited.
static func _home(watch: D22Watch, m: D36Man, home: Vector3) -> void:
	var w := watch.way(0, m.position, 0, home)
	if w.is_empty():
		m.rig.play("pal/low")
		return
	if await m.go(w.map(func(e: Array) -> Vector3: return e[1]) + [home], D36Man.c_("run") * 0.8, "pk/sprint") and is_instance_valid(m):
		m.face(Vector3(m.position.x, 0, m.position.z - 5.0))
		m.rig.play("pal/low")
