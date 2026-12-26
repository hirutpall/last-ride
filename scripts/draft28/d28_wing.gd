class_name D28Wing
extends Node
## Draft 28: the rebels who follow Player 1 have jetpacks too: when he takes off they take off after him, fly beside him,
## boost with him and come down with him. Made by D24Jet.begin; `start` from D24Jet.start, `land` from D24Jet._stop.
##   They are moved here while D22Mate.scripted; on the ground they go back to D22Story's trail.
##   Not through walls: every step is a ball cast (D24Jet._cast). Who hangs behind something too long comes from behind the camera.
## Numbers: [d28_wing] (enabled = false: they wait on the ground as before).

var jet: D24Jet
var men: Array[Dictionary] = []   # {m, state, t, wait, at, v, q, clip, lost, goal}
var _dress := {}                  # D22Mate -> [kind, parts, D24Fire]
var _strip := false               # off with them as soon as all are down


static func on() -> bool:
	return Config.has_value("d28_wing", "enabled") and bool(Config.value("d28_wing", "enabled"))


static func f(key: String) -> float:
	return float(Config.value("d28_wing", key))


func begin(j: D24Jet) -> void:
	jet = j
	name = "WingMen"


func flying() -> int:
	return men.filter(func(e: Dictionary) -> bool: return str(e.state) != "down").size()


## The same jetpack as his on their backs ("": off).
func dress(kind: String) -> void:
	_strip = kind == "" and not men.is_empty()
	if _strip:
		return
	for m: D22Mate in _dress.keys():
		if is_instance_valid(m) and _dress[m][0] == kind:
			continue
		if is_instance_valid(m):
			D24JetModels.off(_dress[m][1])
		if is_instance_valid(_dress[m][2]):
			_dress[m][2].queue_free()
		_dress.erase(m)
	if kind == "":
		return
	for m in jet.watch.story.mates:
		if _dress.has(m):
			continue
		D24JetPoses.give(m.rig)
		var parts := D24JetModels.on(m.rig, kind)
		var fire := D24Fire.new()
		fire.plain = D19Detail.low() or _dress.size() >= int(f("full_fires"))
		add_child(fire)
		fire.make(m.rig, kind == "advanced", parts[0] if kind == "pack" else null)
		_dress[m] = [kind, parts, fire]


func start() -> void:
	for e in men.duplicate():
		_done(e)
	dress(jet.kind)
	for m in jet.watch.story.mates:
		m.begin_script()
		m.rig.play("idle")
		men.append({"m": m, "state": "wait", "t": 0.0, "wait": f("after") * (0.5 + men.size()), "at": m.position, "v": Vector3.ZERO, "q": Quaternion(m.rig.basis.orthonormalized()), "clip": "", "lost": 0.0, "goal": Vector3.ZERO, "n": men.size()})
	if not men.is_empty():
		print("[D28Wing] %d rebels take off with him (d28_wing.gd start; [d28_wing])" % men.size())


## He is down (D24Jet._stop, after D22Story.place_mates has given each his place): they fly there.
func land() -> void:
	var story := jet.watch.story
	for e in men:
		var m: D22Mate = e.m
		if not is_instance_valid(m):
			continue
		e.goal = m.position
		if str(e.state) == "wait" or (e.at as Vector3).distance_to(e.goal) > f("too_far"):
			e.at = e.goal + Vector3.UP * (0.0 if str(e.state) == "wait" else 9.0)
		m.position = e.at
		m.begin_script()
		e.state = "down"
		e.t = 0.0
	story._was = jet.walk.at      # (his landing is no leap that calls them to him: D22Story._physics_process)


func _done(e: Dictionary) -> void:
	men.erase(e)
	var m: D22Mate = e.m
	if not is_instance_valid(m):
		return
	m.rig.in_air = false
	m.rig.position = Vector3.ZERO
	m.rig.basis = Basis(Vector3.UP, atan2(m.rig.basis.z.x, m.rig.basis.z.z)) if Vector2(m.rig.basis.z.x, m.rig.basis.z.z).length() > 0.1 else Basis()
	m.rig.anim.speed_scale = 1.0
	m.rig.play("idle")
	if _dress.has(m):
		(_dress[m][2] as D24Fire).power = 0.0
		(_dress[m][2] as D24Fire).trail = 0.0
	if m.scripted:
		m.end_script()


func _physics_process(delta: float) -> void:
	for e in men.duplicate():
		if not is_instance_valid(e.m):
			men.erase(e)
		elif not (e.m as D22Mate).scripted:      # (somebody else has placed him: a scene, a leap)
			_done(e)
		elif jet.state != D24Jet.State.DEAD:
			_step(e, delta)
	if _strip and men.is_empty():
		dress("")


func _step(e: Dictionary, delta: float) -> void:
	var m: D22Mate = e.m
	var fire: D24Fire = _dress[m][2]
	var adv := jet.kind == "advanced" or str(_dress[m][0]) == "advanced"
	e.t += delta
	var head := Basis(Vector3.UP, jet._heading())
	var want := Vector3.ZERO
	var thrust := 0.7
	match str(e.state):
		"wait":
			if e.t < e.wait:
				return
			e.state = "rise"
			e.t = 0.0
			m.rig.in_air = true
			fire.burst([0, 1, 2, 3], 1.2)
			_play(e, "rise")
			AudioCues.play("dash_whoosh", randf_range(0.7, 0.85))
			return
		"rise":
			want = Vector3.UP * jet.f("rise")
			thrust = 1.3
			if e.t > f("rise_seconds"):
				e.state = "fly"
		"fly":
			var places: Array = Config.value("d28_wing", "places")
			var o: Array = places[int(e.n) % places.size()]
			var wide := lerpf(1.0, f("wide_fast"), clampf(jet.v.length() / jet.f("top"), 0.0, 1.0))
			var bob := Vector3(sin(e.t * 0.9 + e.n * 2.0), sin(e.t * 1.3 + e.n), cos(e.t * 0.7 + e.n * 3.0)) * f("drift")
			var to: Vector3 = jet.walk.at + head * Vector3(o[0] * wide, o[1], o[2]) + bob
			var off := to - (e.at as Vector3)
			want = jet.v + off * f("gain")
			want = want.limit_length(maxf(jet.v.length() * f("catch_up"), jet.f("hover") * 1.6) + off.length() * 0.4)
			thrust = 0.55 + 0.75 * clampf(want.length() / jet.f("top"), 0.0, 1.0)
			e.lost = e.lost + delta if off.length() > f("lost_from") else 0.0
			if e.lost > f("lost_seconds"):     # round from behind the camera
				var back: Vector3 = jet.walk.at + head * Vector3(o[0], 2.0, 16.0)
				e.at = back if jet._cast(jet._middle(), back - jet.walk.at, 0.4) > 0.98 else jet.walk.at + Vector3.UP * 7.0
				e.v = jet.v
				e.lost = 0.0
		"down":
			var off: Vector3 = e.goal - e.at
			var flat := Vector3(off.x, 0, off.z)
			var high: float = -off.y
			want = flat * 2.2 + Vector3.DOWN * minf(1.2 + maxf(high, 0.0) * 1.7, jet.f("sink") * 1.4) * (1.0 if flat.length() < 2.5 or high > 5.0 else 0.0)
			want = want.limit_length(16.0)
			thrust = 0.9
			if flat.length() < 0.6 and high < 0.25 or e.t > f("down_seconds"):
				m.position = e.goal
				AudioCues.play("pk_land", 1.0)
				_done(e)
				return
	e.v = (e.v as Vector3).lerp(want, 1.0 - exp(-f("quick") * delta))
	_move(e, delta)
	_pose(e, m, head, adv, delta)
	fire.power = move_toward(fire.power, thrust, delta * 5.0)
	var fast := clampf((e.v as Vector3).length() / jet.f("top"), 0.0, 1.0)
	fire.trail = move_toward(fire.trail, clampf(fast * 1.3 - 0.25, 0.0, 1.0), delta * 2.5)


## As far as a ball round him gets; held up: along the thing and up over it.
func _move(e: Dictionary, delta: float) -> void:
	var go: Vector3 = (e.v as Vector3) * delta
	var mid: Vector3 = e.at + Vector3.UP * D24Jet.WAIST
	var k := jet._cast(mid, go, 0.42)
	e.at += go * maxf(k - 0.02, 0.0) if k < 1.0 else go
	if k < 0.999 and str(e.state) != "down":
		mid = e.at + Vector3.UP * D24Jet.WAIST
		var over := Vector3.UP * maxf(jet.f("climb"), (e.v as Vector3).length() * 0.5) * delta
		var side := Vector3(go.z, 0, -go.x) * (1.0 if int(e.n) % 2 == 0 else -1.0)
		for way: Vector3 in [over, side]:
			var s := jet._cast(mid, way, 0.42)
			if s > 0.98:
				e.at += way
				break
	elif k < 0.999:      # coming down on something: to the side of it
		var flat: Vector3 = (e.goal - e.at) * Vector3(1, 0, 1)
		if jet._cast(mid, flat.limit_length(1.0) * delta * 4.0, 0.42) > 0.98:
			e.at += flat.limit_length(1.0) * delta * 4.0


func _play(e: Dictionary, clip: String) -> void:
	if e.clip != clip:
		e.clip = clip
		(e.m as D22Mate).rig.anim.play("jet/" + clip, 0.2)


func _pose(e: Dictionary, m: D22Mate, head: Basis, adv: bool, delta: float) -> void:
	var v: Vector3 = e.v
	var flat := Vector3(v.x, 0, v.z)
	var goal: Basis
	if str(e.state) == "fly" and v.length() > jet.f("hover") * 1.7:
		var d := v.normalized()
		goal = Basis(Vector3.UP, atan2(-d.x, -d.z) if flat.length() > 0.5 else jet._heading()) * Basis(Vector3.RIGHT, asin(clampf(d.y, -1.0, 1.0)) - PI / 2)
		_play(e, "fly" if adv else "packfly")
	else:
		var t := head.inverse() * v / jet.f("top")
		goal = head * Basis(Vector3.RIGHT, clampf(t.z * 2.2, -0.7, 0.6)) * Basis(Vector3.BACK, clampf(-t.x * 2.0, -0.5, 0.5))
		if str(e.state) != "rise":
			_play(e, "hover" if adv else "pack")
	e.q = (e.q as Quaternion).slerp(Quaternion(goal.orthonormalized()), 1.0 - exp(-6.0 * delta))
	m.position = e.at
	m.rig.in_air = true
	m.rig.basis = Basis(e.q)
	m.rig.position = Vector3.UP * D24Jet.WAIST - m.rig.basis.y
