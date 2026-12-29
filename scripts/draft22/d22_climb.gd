class_name D22Climb
extends Node3D
## Draft 22: the way up the tower (D22Tower.ROUTE). Player 1 does a move with the blue button or, at
## a sprint, by himself (`offer`); the friends copy his moves a little later (D22Mate), but for those
## in which they help: "boost" (hands together, up he goes), "hand" (one goes first and pulls him up).
## Also the lift with the guard at its upper door. Numbers: [d22_climb].

signal moved(number: int)

const H := D22Plan.STORY

var watch: D22Watch
var walk: D22Walk
var story: D22Story
var next := 0               # the move after the last one done: marked
var riding := false
var guard: D22Sentry        # at the upper door of the lift
var _cabin: Node3D
var _leaves := {}           # "cabin", 4, 14 -> [left, right, body or null]
var _mark: MeshInstance3D
var _t := 0.0
var _reach := 2.0
var _told := 0.0
var _film := {}              # {out, d}: the camera looks from the side, clear of the wall
var _seen := 0.0             # how much of that
var _eye := Vector3.ZERO


static func _f(key: String) -> float:
	return float(Config.value("d22_climb", key))


static func _s(key: String) -> String:
	return str(Config.value("d22_climb", key))


static func allowed() -> bool:
	return Config.has_value("d22_climb", "enabled") and bool(Config.value("d22_climb", "enabled"))


func begin(w: D22Watch, s: D22Story) -> void:
	watch = w
	walk = w.walk
	story = s
	walk.climb = self
	_reach = D19Moves.reach(walk.rig)
	_make_lift()
	_make_guard()
	var m := D18Shapes.new()
	for k in 2:  # two arrows one behind the other, their points to -z (Draft 28: they pointed backwards)
		m.box("m", Vector3(0.4, 0.09, 0.09), Vector3(-0.13, 0, k * 0.3 - 0.15), Basis(Vector3.UP, 0.8))
		m.box("m", Vector3(0.4, 0.09, 0.09), Vector3(0.13, 0, k * 0.3 - 0.15), Basis(Vector3.UP, -0.8))
	_mark = MeshInstance3D.new()
	_mark.mesh = m.mesh({"m": D18Shapes.material(Color(1.0, 0.78, 0.2), 0.5, 0.0, 3.5)})
	_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mark.visible = false
	add_child(_mark)


## Where a move begins (his feet), and the way he looks.
static func start(n: int) -> Vector3:
	var m: Array = D22Tower.ROUTE[n]
	var y := float(m[4]) * H
	match str(m[0]):
		"lift":
			return D22Tower.AT + Vector3(0, y, 0.2)
		"out":
			return D22Tower.spot(m[1], m[2], D22Tower.CORE - 1.6, y)
		"roof":
			return D22Tower.spot(m[1], m[2], D22Tower.OUT + 1.9, y)
		"in":
			return D22Tower.spot(m[1], m[2] - 0.6, 5.35, y)
		"boost", "boost2", "hand", "run", "chimney":
			return D22Tower.spot(m[1], m[2] - 1.5, 5.35, y)
	return D22Tower.spot(m[1], m[2] - 0.7, 5.35, y)


static func heading(n: int) -> Vector3:
	var m: Array = D22Tower.ROUTE[n]
	match str(m[0]):
		"lift":
			return Vector3(0, 0, -1)
		"in", "roof":
			return -D22Tower.way_out(m[1])
		"out":
			return D22Tower.way_out(m[1])
	return D22Tower.along(m[1])


func _process(delta: float) -> void:
	if walk == null or walk.ui == null:
		return
	_t += delta
	_told -= delta
	_step_camera(delta)
	if next >= D22Tower.ROUTE.size() or walk.busy or riding:
		_mark.visible = false
		return
	# In or out through a window his own way counts too.
	var how := str(D22Tower.ROUTE[next][0])
	if how in ["in", "out"] and absf(walk.at.y - float(D22Tower.ROUTE[next][4]) * H) < 0.6 and D22Tower.inside(walk.at) == (how == "in") and on_ledge():
		if how == "in" or absf(walk.at.x - D22Tower.AT.x) < D22Tower.OUT and absf(walk.at.z - D22Tower.AT.z) < D22Tower.OUT:
			next += 1
			return
	var n := _shown_move()
	var p := start(n)
	var d := heading(n)
	var how_ := str(D22Tower.ROUTE[n][0])
	# How it is tilted: up a wall nearly straight up, down it down, else a little up (so that one sees it from behind).
	var tilt := 1.25 if how_ in ["boost", "boost2", "hand", "run", "chimney", "roof"] else -1.1 if how_ == "down" else 0.45
	_mark.visible = p.distance_to(walk.at) < 22.0 and absf(p.y - walk.at.y) < H * 1.6 and (next > 0 or story == null or story.at_tower())
	var way := d * cos(tilt) + Vector3.UP * sin(tilt)
	_mark.position = p + Vector3.UP * 1.25 + d * 0.55 + way * (0.16 * sin(_t * 5.0))
	_mark.rotation = Vector3(tilt, atan2(-d.x, -d.z), 0)


## The move to show: the next one; has he dropped below it, the one that leads up again from where he is.
func _shown_move() -> int:
	var y := walk.at.y / H
	if y > float(D22Tower.ROUTE[next][4]) - 0.6 or next == 0:
		return next
	for n in range(next - 1, -1, -1):
		var m: Array = D22Tower.ROUTE[n]
		if absf(float(m[4]) - y) < 0.5 and float(m[5]) >= float(m[4]):
			return n
	return next


## During a move: from outside, a little behind, so that no wall is between.
func _step_camera(delta: float) -> void:
	_seen = move_toward(_seen, 0.0 if _film.is_empty() else 1.0, delta / _f("camera_seconds"))
	if _seen <= 0.0 or walk.filmed or walk.scoped:
		_seen = 0.0 if walk.filmed else _seen
		_eye = walk.at
		return
	_eye = _eye.lerp(walk.at, 1.0 - exp(-9.0 * delta))
	if not _film.is_empty():
		_last_film = _film
	var o: Vector3 = _last_film["out"]
	var d: Vector3 = _last_film["d"]
	var c := _eye + o * _f("camera_out") - d * _f("camera_back") + Vector3.UP * 1.5
	var t := Transform3D(Basis.looking_at((_eye + Vector3.UP * 1.15 + d * 0.5 - c).normalized()), c)
	var k := smoothstep(0.0, 1.0, _seen)
	walk.cam.global_transform = walk.cam.global_transform.interpolate_with(t, k)
	walk.cam.fov = lerpf(walk.cam.fov, 58.0, k)
	walk.rig.visible = true

var _last_film := {}


# --- what he can do here ------------------------------------------------------------------------------------------------

## The move that begins where he stands; `auto`: only what he does by himself at a sprint.
func offer(auto: bool) -> Dictionary:
	if absf(walk.at.x - D22Tower.AT.x) > 9.5 or absf(walk.at.z - D22Tower.AT.z) > 9.5:
		return {}
	for n in D22Tower.ROUTE.size():
		var m: Array = D22Tower.ROUTE[n]
		if absf(walk.at.y - float(m[4]) * H) > 0.5:
			continue
		var how := str(m[0])
		var side: int = m[1]
		var q := D22Tower.uv(side, walk.at)
		var there := false
		var ahead := walk.facing.dot(heading(n))
		var left: float = float(m[2]) - q.x  # to the wall or the edge
		match how:
			"in":
				there = absf(left) < (0.7 if auto else 1.2) and q.y > D22Tower.CORE and q.y < D22Tower.OUT + 0.2 and (ahead > 0.4 or auto and walk.facing.dot(D22Tower.along(side)) > 0.7)
			"out":
				there = absf(left) < (0.8 if auto else 1.2) and q.y > D22Tower.CORE - (1.9 if auto else 2.3) and q.y < D22Tower.CORE and ahead > (0.8 if auto else 0.4)
			"lift":
				there = not auto and absf(walk.at.x - D22Tower.AT.x) < 1.5 and walk.at.z - D22Tower.AT.z < 1.4 and walk.at.z - D22Tower.AT.z > D22Tower.SHAFT.end.y and ahead > 0.3
			"roof":
				there = absf(left) < 1.6 and q.y > D22Tower.CORE + 0.2 and q.y < D22Tower.OUT + 2.6 and ahead > (0.8 if auto else 0.4)
			"boost", "boost2", "hand", "run", "chimney":
				there = left > 0.0 and left < (1.9 if auto else 2.5) and q.y > D22Tower.CORE and q.y < D22Tower.OUT + (1.2 if n == 0 else 0.3) and ahead > (0.85 if auto else 0.5)
			_:
				there = left > -0.1 and left < (1.1 if auto else 1.8) and q.y > D22Tower.CORE and q.y < D22Tower.OUT + 0.3 and ahead > (0.8 if auto else 0.5)
		if not there:
			continue
		if how in ["boost", "boost2", "hand", "roof"] and (story == null or story.near(14.0).size() < 2):
			if _told <= 0.0 and watch.sniper:
				_told = 5.0
				watch.sniper.say(_s("hint_alone"))
			return {}
		return {"kind": "do", "text": _s("text_" + how), "do": _do.bind(n), "move": n}
	return {}


func _do(n: int) -> void:
	var m: Array = D22Tower.ROUTE[n]
	var fast := walk.running
	next = maxi(next, n + 1) if n >= next else n + 1
	print("[D22Climb] move %d %s on side %d, storey %s (d22_climb.gd; D22Tower.ROUTE)" % [n, m[0], m[1], str(m[4])])
	var d := heading(n)
	if not str(m[0]) in ["in", "out", "lift"]:
		_film = {"out": D22Tower.along(m[1]) if m[0] == "roof" else D22Tower.way_out(m[1]), "d": d}
	await call("_" + str(m[0]), m)
	_film = {}
	if m[0] != "lift":
		walk.yaw = lerp_angle(walk.yaw, atan2(-d.x, -d.z), 1.0)
	if walk.gun and walk.gun.aiming:
		walk.gun.aim(false)
	walk.sprint = walk.sprint and fast
	moved.emit(n)


## On the tower he never runs over an edge by mistake.
func on_ledge() -> bool:
	return walk.at.y > 3.0 and absf(walk.at.x - D22Tower.AT.x) < 9.5 and absf(walk.at.z - D22Tower.AT.z) < 9.5


# --- moving somebody (null = Player 1, else D22Mate) ------------------------------------------------------------------------------------

func _at(who: D22Mate) -> Vector3:
	return who.position if who else walk.at


func _rig(who: D22Mate) -> D4Rig:
	return who.rig if who else walk.rig


func _put(who: D22Mate, p: Vector3, b: Basis) -> void:
	if who:
		who.position = p
		who.rig.basis = b
	else:
		walk.at = p
		walk.rig.position = p
		walk.rig.basis = b


## Plays one part after the other: {clip, secs, to | way, d (looks there), arc, tilt (k -> Basis), cue, from}.
func _go(who: D22Mate, list: Array) -> void:
	for m: Dictionary in list:
		if who and not who.scripted:
			return
		var secs := maxf(float(m["secs"]), 0.05)
		var rig := _rig(who)
		var clip: String = m["clip"]
		rig.anim.speed_scale = 1.0
		var first := float(m.get("from", 0.0))
		if m.has("pace"):
			rig.play(clip, float(m["pace"]))
		else:
			rig.play(clip, rig.length_of(clip) * (1.0 - first) / secs, first * rig.length_of(clip))
		if m.has("cue"):
			AudioCues.play(str(m["cue"]), randf_range(0.95, 1.06) * (1.0 if who == null else 0.93))
		var from := _at(who)
		var d0 := -rig.basis.z
		d0.y = 0.0
		var d: Vector3 = m.get("d", d0)
		if d0.length() < 0.2:
			d0 = d
		var a0 := atan2(-d0.x, -d0.z)
		var a1 := atan2(-d.x, -d.z)
		if who == null:
			walk.facing = d.normalized()
		if m.has("begin"):
			(m["begin"] as Callable).call()
		var quick := maxf(secs / float(m.get("turn", 0.12)), 1.0)
		var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		tw.tween_method(func(k: float) -> void:
			var p: Vector3 = (m["way"] as Callable).call(k) if m.has("way") else from.lerp(m["to"], k) + Vector3.UP * float(m.get("arc", 0.0)) * 4.0 * k * (1.0 - k)
			var b := Basis(Vector3.UP, lerp_angle(a0, a1, minf(k * quick, 1.0)))
			if m.has("tilt"):
				b *= m["tilt"].call(k)
			_put(who, p, b), 0.0, 1.0, secs)
		await tw.finished
		if str(m.get("cue", "")).begins_with("pk_") and who == null:
			walk.jolt(0.05)


## Hanging with both hands on the edge at `edge`.
func _hang(edge: Vector3, d: Vector3) -> Vector3:
	return edge - d * 0.3 - Vector3.UP * _reach


## From the edge up on to it; `far` = where he then stands.
func _pull(edge: Vector3, d: Vector3, far := 0.75, secs := 0.5, fancy := false) -> Array:
	var h := _hang(edge, d)
	var to := edge + d * far
	return [{"clip": "pk/rollup" if fancy else "pk/mantle", "secs": secs, "d": d, "cue": "hit_cloth", "way": func(k: float) -> Vector3:
		var up := smoothstep(0.0, 0.72, k)
		return Vector3(0, lerpf(h.y, to.y, up), 0) + Vector3(1, 0, 1) * h.lerp(to, smoothstep(0.45, 1.0, k))}]


func _dust(p: Vector3, n: Vector3) -> void:
	if watch.pistol:
		watch.pistol.puff(p, n, Color(0.55, 0.52, 0.48, 0.7), 7, 0.5, 1.4, false)


# --- alone ---------------------------------------------------------------------------------------------------------------------

func _edge(m: Array, v: float) -> Vector3:
	return D22Tower.spot(m[1], m[2], v, float(m[5]) * H)


func _v(who: D22Mate, side: int) -> float:
	return clampf(D22Tower.uv(side, _at(who)).y, D22Tower.CORE + 0.45, D22Tower.OUT - 0.4)


## Up the wall before him, two steps, both hands on the edge, over it like a log.
func _run(m: Array) -> void:
	await _wall_up(null, _edge(m, _v(null, m[1])), D22Tower.along(m[1]), true)


func _wall_up(who: D22Mate, edge: Vector3, d: Vector3, fancy: bool) -> void:
	var foot := Vector3(edge.x, _at(who).y, edge.z) - d * 0.5
	var run := (foot - _at(who)).length()
	var list: Array = []
	if run > 0.35:
		list.append({"clip": "pk/sprint", "pace": 1.4, "secs": run / 7.5, "to": foot, "d": d})
	list.append({"clip": "pk/wallrun", "secs": 0.2 + 0.09 * (edge.y - foot.y), "to": _hang(edge, d), "d": d, "cue": "dash_whoosh"})
	list.append({"clip": "pk/grab", "secs": 0.12, "to": _hang(edge, d), "d": d, "cue": "climb_grunt"})
	list.append_array(_pull(edge, d, 0.9, 0.5, fancy))
	_dust(foot + Vector3.UP * 0.9 + d * 0.45, -d)
	await _go(who, list)


## Over the edge and down the wall, his feet on it, his face to the ground; he jumps off low.
func _down(m: Array) -> void:
	var side: int = m[1]
	var d := D22Tower.along(side)
	var v := _v(null, side)
	var y0 := float(m[4]) * H
	var y1 := float(m[5]) * H
	var a := D22Tower.spot(side, m[2] - 0.15, v, y0)
	var b := D22Tower.spot(side, m[2] + 0.12, v, y0 - 0.25)
	var c := D22Tower.spot(side, m[2] + 0.12, v, y1 + 1.5)
	var e := D22Tower.spot(side, m[2] + 1.9, v, y1)
	var f := D22Tower.spot(side, m[2] + 2.6, 5.35, y1)
	var flat := Basis(Vector3.RIGHT, -PI / 2)
	await _go(null, [
		{"clip": "pk/sprint", "pace": 1.5, "secs": maxf(walk.at.distance_to(a) / 7.5, 0.05), "to": a, "d": d},
		{"clip": "pk/sprint", "pace": 1.6, "secs": 0.16, "to": b, "d": d, "cue": "dash_whoosh", "tilt": func(k: float) -> Basis: return Basis(Vector3.RIGHT, -PI / 2 * k)},
		{"clip": "pk/sprint", "pace": 1.7, "secs": 0.34, "to": c, "d": d, "tilt": func(_k: float) -> Basis: return flat},
		{"clip": "pk/frontflip", "secs": 0.36, "to": e, "arc": 0.25, "d": d, "from": 0.25, "cue": "dash_whoosh", "tilt": func(k: float) -> Basis: return Basis(Vector3.RIGHT, -PI / 2 * maxf(1.0 - k * 3.0, 0.0))},
		{"clip": "pk/recover", "secs": 0.24, "to": f, "d": d, "cue": "pk_land"},
	])


## Along the wall on his left over the gap, leaning away from it.
func _side(m: Array) -> void:
	var side: int = m[1]
	var d := D22Tower.along(side)
	var y := float(m[4]) * H
	var v0 := _v(null, side)
	var u0 := D22Tower.uv(side, walk.at).x
	var u1: float = m[3] + 0.7
	var secs := (u1 - u0) / 7.6
	_dust(D22Tower.spot(side, m[2] + 0.6, D22Tower.CORE + 0.1, y + 0.7), D22Tower.way_out(side))
	await _go(null, [
		{"clip": "pk/sprint", "pace": 1.6, "secs": secs, "d": d, "cue": "dash_whoosh",
			"way": func(k: float) -> Vector3:
				var on := smoothstep(0.0, 0.2, k) * (1.0 - smoothstep(0.82, 1.0, k))
				return D22Tower.spot(side, lerpf(u0, u1, k), lerpf(lerpf(v0, 5.3, k), D22Tower.CORE + 0.08, on), y + 1.25 * sin(PI * k)),
			"tilt": func(k: float) -> Basis: return Basis(Vector3.BACK, -0.62 * smoothstep(0.0, 0.2, k) * (1.0 - smoothstep(0.8, 1.0, k)))},
		{"clip": "pk/recover", "secs": 0.22, "to": D22Tower.spot(side, u1 + 1.0, 5.3, y), "d": d, "cue": "pk_land"},
	])


func _leap(m: Array) -> void:
	var side: int = m[1]
	var v := _v(null, side)
	var y := float(m[4]) * H
	await walk.parkour.leap({"off": D22Tower.spot(side, m[2] - 0.35, v, y), "to": D22Tower.spot(side, m[3] + 0.5, v, y), "window": {}})


## To the pole across the gap, once forward under it, and off.
func _swing(m: Array) -> void:
	var side: int = m[1]
	var d := D22Tower.along(side)
	var y := float(m[4]) * H
	var v := _v(null, side)
	var pole := D22Tower.spot(side, (float(m[2]) + float(m[3])) / 2, v, y + 2.75)
	var off := D22Tower.spot(side, m[2] - 0.3, v, y)
	var at := func(a: float) -> Vector3: return pole + (d * sin(a) - Vector3.UP * cos(a)) * _reach
	var to := D22Tower.spot(side, m[3] + 0.55, v, y)
	var last: Vector3 = at.call(0.95)
	var t := 0.5
	await _go(null, [
		{"clip": "pk/gather", "secs": maxf(walk.at.distance_to(off) / 7.5, 0.06), "to": off, "d": d},
		{"clip": "pk/walljump", "secs": 0.34, "to": at.call(-0.75), "arc": 0.25, "d": d, "cue": "dash_whoosh", "tilt": func(k: float) -> Basis: return Basis(Vector3.RIGHT, -0.75 * k)},
		{"clip": "pk/hang", "secs": 0.46, "d": d, "cue": "climb_grunt", "way": func(k: float) -> Vector3: return at.call(lerpf(-0.75, 0.95, k * k * 0.4 + k * 0.6)), "tilt": func(k: float) -> Basis: return Basis(Vector3.RIGHT, lerpf(-0.75, 0.95, k * k * 0.4 + k * 0.6))},
		{"clip": "pk/gainer", "secs": t, "d": d, "from": 0.12, "cue": "dash_whoosh", "way": func(k: float) -> Vector3: return D22Parkour.throw(last, to, t * 1.15, k), "tilt": func(k: float) -> Basis: return Basis(Vector3.RIGHT, 0.95 * maxf(1.0 - k * 2.5, 0.0))},
		{"clip": "pk/recover", "secs": 0.24, "to": to + d * 0.7, "d": d, "cue": "pk_land"},
	])


## Up between two walls: the one-legged wall leap of the alley in the parkour scene (D19Runner._alley), from wall to
## wall, on the left wall with the left leg, on the right one with the right leg. The walls are at his sides.
func _chimney(m: Array) -> void:
	var side: int = m[1]
	var d := D22Tower.along(side)
	var o := D22Tower.way_out(side)
	var v0 := _v(null, side)
	var v := clampf(v0, D22Tower.CORE + _f("leap_room"), D22Tower.OUT - 0.35)
	var y := float(m[4]) * H
	var top := float(m[5]) * H
	var gap := _f("leap_wall")
	var spot := func(first: bool, h: float) -> Vector3: return D22Tower.spot(side, m[2] - gap if first else m[2] - D22Tower.GAP + gap, v, h)
	var first_r := d.dot((-o).cross(Vector3.UP)) > 0.0  # the wall he runs at is at his right when he looks at the tower
	var secs := _f("leap_seconds")
	var edge := D22Tower.spot(side, m[2], v, top)
	var hang := _hang(edge, d)
	var low := y + 1.2
	var list: Array = []
	var off := D22Tower.spot(side, m[2] - 1.35, v, y)
	if walk.at.distance_to(off) > 0.25:
		list.append({"clip": "pk/sprint", "pace": 1.4, "secs": walk.at.distance_to(off) / 7.0, "to": off, "d": d})
	list.append({"clip": "pk/towall" + ("_r" if first_r else ""), "secs": secs * 0.9, "d": -o, "turn": 0.22, "cue": "dash_whoosh", "way": _hop(off, spot.call(true, low), 0.25)})
	var n := 3
	for i in range(1, n + 1):
		var from_first := i % 2 == 1
		var a: Vector3 = spot.call(from_first, lerpf(low, hang.y, float(i - 1) / (n + 1)))
		var b: Vector3 = spot.call(not from_first, lerpf(low, hang.y, float(i) / (n + 1)))
		list.append({"clip": "pk/wallwall" + ("_r" if from_first == first_r else ""), "secs": secs, "d": -o, "cue": "dash_whoosh", "way": _hop(a, b, 0.25),
				"begin": _kick.bind(a, d if from_first else -d)})
	var last: Vector3 = spot.call(false, lerpf(low, hang.y, float(n) / (n + 1)))
	list.append({"clip": "pk/toedge" + ("" if first_r else "_r"), "secs": secs * 0.85, "d": d, "turn": 0.3, "cue": "dash_whoosh", "way": _hop(last, hang, 0.12), "begin": _kick.bind(last, -d)})
	list.append({"clip": "pk/grab", "secs": 0.12, "to": hang, "d": d, "cue": "climb_grunt"})
	list.append_array(_pull(edge, d, 0.9, 0.46, true))
	await _go(null, list)


## Off one wall and on to the other: quick over, and he hangs for a moment when the foot is on it.
func _hop(a: Vector3, b: Vector3, arc: float) -> Callable:
	return func(k: float) -> Vector3:
		var p := a.lerp(b, smoothstep(0.06, 0.84, k))
		p.y = lerpf(a.y, b.y, k) + arc * 4.0 * k * (1.0 - k)
		return p


## His foot pushes off the wall that stands in the direction `d`.
func _kick(p: Vector3, d: Vector3) -> void:
	AudioCues.play("footstep", 0.9)
	_dust(p + d * _f("leap_wall") + Vector3.UP * 0.4, -d)
	walk.jolt(0.06)



## Through the window, feet last.
func _in(m: Array) -> void:
	await _through(m, true)


func _out(m: Array) -> void:
	await _through(m, false)


func _through(m: Array, into: bool) -> void:
	var side: int = m[1]
	var y := float(m[4]) * H
	var d := heading(D22Tower.ROUTE.find(m))
	var c := D22Tower.CORE
	var from := walk.at
	var before := D22Tower.spot(side, m[2], c + 0.75 if into else c - 1.05, y)
	var hole := D22Tower.spot(side, m[2], c - 0.15, y + D22Tower.SILL + 0.02)
	var to := D22Tower.spot(side, m[2], c - 1.7 if into else 5.4, y)
	await _go(null, [
		{"clip": "pk/gather", "secs": maxf(from.distance_to(before) / 6.5, 0.1), "to": before, "d": d},
		{"clip": "pk/kong" if into else "pk/vault", "secs": 0.46, "d": d, "cue": "dash_whoosh", "way": func(k: float) -> Vector3:
			var a := before.lerp(hole, 0.5) + Vector3.UP * 0.75
			var b := hole.lerp(to, 0.5) + Vector3.UP * 0.45
			return before.bezier_interpolate(a, b, to, k)},
		{"clip": "pk/recover", "secs": 0.2, "to": to + (d * 0.4 if into else Vector3.ZERO), "d": d, "cue": "pk_land"},
	])


# --- with the friends ----------------------------------------------------------------------------------------------------------------

## Who helps: [the one with the gun or the nearest, the other]; both stop following.
func _helpers() -> Array:
	var ms := story.near(14.0)
	for m: D22Mate in ms:
		m.begin_script()
	return ms


## Four friends: the last two, whom nobody needs for the move, wait beside it and are pulled up at the end.
func _wait_below(ms: Array, stand: Vector3, d: Vector3, aside: Vector3) -> void:
	for i in range(2, ms.size()):
		_come(ms[i], stand - d * (0.9 + 1.0 * i) + aside * (0.3 if i == 2 else -0.4), d)


func _rest_up(ms: Array, by: D22Mate, d: Vector3, edge: Vector3) -> void:
	for i in range(2, ms.size()):
		var m: D22Mate = ms[i]
		await _pull_up(m, by, edge, d)
		m.end_script()


## Quickly to a place (he comes from close behind if he is far away).
func _come(m: D22Mate, p: Vector3, d: Vector3) -> void:
	if absf(m.position.y - p.y) > 0.6 or m.position.distance_to(p) > 6.0:
		m.position = p - d * 2.0 if walk._ray(p + Vector3.UP, p - d * 2.0 + Vector3.UP).is_empty() and walk._floor(p - d * 2.0, 0.5, 0.5) > -INF else p
	var way := p - m.position
	if way.length() > 0.15:
		await _go(m, [{"clip": "hg/run", "pace": 1.3, "secs": clampf(way.length() / 7.5, 0.08, 0.6), "to": p, "d": way.normalized()}])


## `m` stands with his back to the wall, his hands together, and throws `who` up to `edge`.
func _throw_up(who: D22Mate, m: D22Mate, edge: Vector3, d: Vector3, fancy: bool) -> void:
	var foot := Vector3(edge.x, _at(who).y, edge.z)
	var high := edge.y - foot.y
	var run := maxf((foot - d * 1.15 - _at(who)).length(), 0.1)
	await _go(who, [{"clip": "pk/sprint", "pace": 1.3, "secs": clampf(run / 7.0, 0.06, 0.5), "to": foot - d * 1.15, "d": d}])
	await _go(who, [{"clip": "pk/stepon", "secs": 0.22, "to": foot - d * 0.95 + Vector3.UP * 0.62, "arc": 0.12, "d": d, "from": 0.1, "cue": "hit_cloth"}])
	m.rig.play("pal/throw", 1.0, 0.0)
	AudioCues.play("climb_grunt", 0.8)
	AudioCues.play("dash_whoosh", 0.95)
	if high > 6.0:  # two storeys: then two steps up the wall
		var mid := foot - d * 0.42 + Vector3.UP * (high * 0.5)
		await _go(who, [{"clip": "pk/walljump", "secs": 0.36, "to": mid, "d": d, "from": 0.1}, {"clip": "pk/wallrun", "secs": 0.36, "to": _hang(edge, d), "d": d, "cue": "footstep"}])
	else:
		await _go(who, [{"clip": "pk/walljump", "secs": 0.4, "to": _hang(edge, d), "d": d, "from": 0.1}])
	await _go(who, [{"clip": "pk/grab", "secs": 0.1, "to": _hang(edge, d), "d": d, "cue": "climb_grunt"}] + _pull(edge, d, 0.9, 0.46, fancy))


func _boost(m: Array) -> void:
	var side: int = m[1]
	await _team_up(D22Tower.along(side), D22Tower.spot(side, m[2], 5.3, float(m[5]) * H), D22Tower.way_out(side), false)


func _boost2(m: Array) -> void:
	var side: int = m[1]
	await _team_up(D22Tower.along(side), D22Tower.spot(side, m[2], 5.3, float(m[5]) * H), D22Tower.way_out(side), true)


func _roof(m: Array) -> void:
	var side: int = m[1]
	await _team_up(-D22Tower.way_out(side), D22Tower.spot(side, m[2], D22Tower.OUT, float(m[5]) * H), D22Tower.along(side), false)


## One or both of them throw him up; then one throws the other, who pulls him up after them.
func _team_up(d: Vector3, edge: Vector3, aside: Vector3, both: bool) -> void:
	var ms := _helpers()
	var a: D22Mate = ms[0]
	var b: D22Mate = ms[1]
	var y := walk.at.y
	var stand := Vector3(edge.x, y, edge.z) - d * 0.42
	walk.rig.play("pk/gather", 1.0, 0.0)
	walk._face(d)
	var away := stand - d * 1.6 + aside * 0.55
	_wait_below(ms, stand, d, aside)
	_come(b, stand + aside * 0.62 if both else away, d)
	await _come(a, stand - (aside * 0.05 if both else Vector3.ZERO), d)
	a.look(-d)
	a.rig.play("pal/cup", 1.0)
	if both:
		b.look(-d)
		b.rig.play("pal/cup", 1.0)
		get_tree().create_timer(0.3, false).timeout.connect(func() -> void: b.rig.play("pal/throw", 1.0, 0.0))
	await _throw_up(null, a, edge, d, true)
	story.new_trail()
	_others_up(a, b, d, edge, ms)


## After Player 1, who runs on: `b` thrown by `a`, then `a` up the wall to `b`'s hand.
func _others_up(a: D22Mate, b: D22Mate, d: Vector3, edge: Vector3, ms: Array) -> void:
	a.rig.play("pal/cup", 1.0)
	await _throw_up(b, a, edge, d, false)
	await _pull_up(a, b, edge, d)
	a.end_script()
	await _rest_up(ms, b, d, edge)
	b.end_script()


## `m` lies at the edge, his hand out; `who` runs up the wall and takes it.
func _pull_up(who: D22Mate, m: D22Mate, edge: Vector3, d: Vector3) -> void:
	if not m.scripted:
		return
	var side := d.cross(Vector3.UP) * 0.38
	m.position = edge + d * 0.35 + side
	m.look(-d)
	m.rig.play("pal/reach", 1.0)
	var foot := Vector3(edge.x, _at(who).y, edge.z) - d * 0.5
	var low := edge - Vector3.UP * (_reach + 0.5) - d * 0.32
	await _go(who, [{"clip": "pk/sprint", "pace": 1.3, "secs": clampf(_at(who).distance_to(foot) / 7.0, 0.06, 0.5), "to": foot, "d": d},
		{"clip": "pk/wallrun", "secs": 0.24 + 0.05 * maxf(low.y - foot.y, 0.0), "to": low, "d": d, "cue": "dash_whoosh"},
		{"clip": "pk/hang", "secs": 0.16, "to": low + Vector3.UP * 0.1, "d": d, "cue": "fin_grab"}])
	m.rig.play("pal/pull", 1.0, 0.0)
	AudioCues.play("climb_grunt", 0.85)
	await _go(who, _pull(edge, d, 0.95, 0.5))


## One of them goes up first and lies down at the edge; Player 1 takes his hand.
func _hand(m: Array) -> void:
	var side: int = m[1]
	var d := D22Tower.along(side)
	var edge := D22Tower.spot(side, m[2], 5.3, float(m[5]) * H)
	var ms := _helpers()
	var a: D22Mate = ms[0]
	var b: D22Mate = ms[1]
	var y := walk.at.y
	var stand := Vector3(edge.x, y, edge.z) - d * 0.42
	walk.rig.play("idle", 1.0)
	var back := stand - d * 2.3
	if walk.at.distance_to(stand) < 1.9 and walk._floor(back, 0.5, 0.5) > -INF:
		_go(null, [{"clip": "pk/gather", "secs": 0.3, "to": back + D22Tower.way_out(side) * 0.3, "d": d}])
	_wait_below(ms, stand, d, D22Tower.way_out(side))
	_come(a, stand - d * 1.3, d)
	await _come(b, stand, d)
	b.look(-d)
	b.rig.play("pal/cup", 1.0)
	await _throw_up(a, b, edge, d, false)
	b.position += D22Tower.way_out(side) * 0.45
	b.rig.play("idle", 1.0)
	await _pull_up(null, a, edge, d)
	story.new_trail()
	await _pull_up(b, a, edge, d)
	b.end_script()
	await _rest_up(ms, a, d, edge)
	a.end_script()


func _pull_last(b: D22Mate, edge: Vector3, d: Vector3) -> void:
	await _wall_up(b, edge, d, false)
	b.end_script()


# --- the lift ------------------------------------------------------------------------------------------------------------------------------

func _make_lift() -> void:
	var s := D18Shapes.new()
	var hx := 1.12
	var z0 := -4.0
	var z1 := -1.5
	s.box("floor", Vector3(hx * 2, 0.06, z1 - z0), Vector3(0, 0.02, (z0 + z1) / 2))
	s.box("wall", Vector3(hx * 2, 0.06, z1 - z0), Vector3(0, 2.52, (z0 + z1) / 2))
	s.box("wall", Vector3(hx * 2, 2.5, 0.06), Vector3(0, 1.27, z0))
	for x: float in [-hx, hx]:
		s.box("wall", Vector3(0.06, 2.5, z1 - z0), Vector3(x, 1.27, (z0 + z1) / 2))
		s.box("rail", Vector3(0.05, 0.05, z1 - z0 - 0.3), Vector3(x * 0.95, 0.95, (z0 + z1) / 2))
		s.box("wall", Vector3(0.36, 2.5, 0.06), Vector3(x * 0.86, 1.27, z1))
	s.box("wall", Vector3(1.6, 0.26, 0.06), Vector3(0, 2.4, z1))
	s.box("light", Vector3(1.1, 0.03, 0.5), Vector3(0, 2.48, (z0 + z1) / 2))
	s.box("rail", Vector3(0.05, 0.5, 0.24), Vector3(hx - 0.05, 1.3, z1 - 0.35))
	for i in 5:
		s.box("light", Vector3(0.02, 0.05, 0.05), Vector3(hx - 0.09, 1.12 + i * 0.09, z1 - 0.35))
	_cabin = Node3D.new()
	_cabin.name = "Lift"
	_cabin.position = D22Tower.AT + Vector3.UP * float(D22Tower.LIFT[0]) * H
	var m := MeshInstance3D.new()
	m.mesh = s.mesh({"floor": D18Shapes.material(Color(0.13, 0.12, 0.11), 0.7), "wall": D18Shapes.material(Color(0.34, 0.27, 0.2), 0.45, 0.3, 0.06), "rail": D18Shapes.material(Color(0.6, 0.5, 0.3), 0.3, 0.6), "light": D18Shapes.material(Color(1.0, 0.86, 0.6), 0.5, 0.0, 2.6)})
	_cabin.add_child(m)
	if D28World.on("screens"):      # Draft 28: small lamps that run up the wall
		var sign_ := MeshInstance3D.new()
		var plate := BoxMesh.new()
		plate.size = Vector3.ONE
		var am := plate.get_mesh_arrays()
		var cols := PackedColorArray()
		cols.resize((am[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
		cols.fill(Color(1.0, 0.5, 0.15, 0.9))
		am[Mesh.ARRAY_COLOR] = cols
		var lit := ArrayMesh.new()
		lit.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, am)
		sign_.mesh = lit
		var sm := ShaderMaterial.new()
		sm.shader = load("res://shaders/d28_screen.gdshader")
		sign_.material_override = sm
		sign_.transform = Transform3D(Basis.from_scale(Vector3(0.09, 0.62, 0.03)), Vector3(0.62, 1.6, z0 + 0.05))
		_cabin.add_child(sign_)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.84, 0.6)
	l.light_energy = 0.9
	l.omni_range = 3.4
	l.position = Vector3(0, 2.1, -2.7)
	l.distance_fade_enabled = true
	l.distance_fade_begin = 20.0
	l.distance_fade_length = 5.0
	_cabin.add_child(l)
	add_child(_cabin)
	_leaves["cabin"] = _door(_cabin, Vector3(0, 0, z1 + 0.06), false)
	for t: int in D22Tower.LIFT:
		_leaves[t] = _door(self, D22Tower.AT + Vector3(0, t * H, D22Tower.SHAFT.end.y - 0.09), true)


func _door(parent: Node3D, at: Vector3, solid: bool) -> Array:
	var out: Array = []
	for x: float in [-0.4, 0.4]:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.8, 2.3, 0.05)
		m.mesh = b
		m.material_override = D18Shapes.material(Color(0.36, 0.34, 0.32), 0.3, 0.6, 0.03)
		m.position = at + Vector3(x, 1.15, 0)
		parent.add_child(m)
		out.append(m)
	if solid:
		var body := StaticBody3D.new()
		body.collision_layer = D22Palace.LAYER
		body.collision_mask = 0
		var c := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = Vector3(1.6, 2.3, 0.12)
		c.shape = s
		body.add_child(c)
		body.position = at + Vector3.UP * 1.15
		parent.add_child(body)
		out.append(c)
	return out


func _slide(which: Variant, open: bool, secs: float) -> void:
	var l: Array = _leaves[which]
	var mid := 0.0 if str(which) == "cabin" else D22Tower.AT.x
	for i in 2:
		var x := mid + (-0.4 if i == 0 else 0.4) * (2.9 if open else 1.0)
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(l[i], "position:x", x, secs)
	if l.size() > 2:
		(l[2] as CollisionShape3D).set_deferred("disabled", open)


func _make_guard() -> void:
	guard = D22Sentry.new()
	watch.add_child(guard)
	var y := float(D22Tower.LIFT[1]) * H
	guard.setup(watch, watch.guards.size(), -1, 2, [[D22Tower.AT + Vector3(0.1, y, 0.1), 60.0, Vector3(0, 0, 1), "stand"]])
	guard.visible = false
	guard.held = true  # (he waits for the lift to come)
	watch.guards.append(guard)
	walk.enemies.append(guard)


func _lift(_m: Array) -> void:
	riding = true
	var y0 := float(D22Tower.LIFT[0]) * H
	var y1 := float(D22Tower.LIFT[1]) * H
	var o := D22Tower.AT
	var ms: Array = story.near(99.0) if story else []
	for m: D22Mate in ms:
		m.begin_script()
	if guard.alive():
		guard.held = true
		if guard.rig == null:
			guard.make()
	AudioCues.play("choice_tick", 1.2)
	_cabin.position.y = y0
	_slide(D22Tower.LIFT[0], true, 0.35)
	_slide("cabin", true, 0.35)
	AudioCues.play("dash_whoosh", 0.5)
	# In they go: Player 1 to the back, the friends beside him.
	var gate := o + Vector3(0, y0, -0.7)
	await get_tree().create_timer(0.18, false).timeout
	var spots := [Vector3(0.0, 0, -3.35), Vector3(-0.62, 0, -2.2), Vector3(0.62, 0, -2.35), Vector3(-0.74, 0, -3.1), Vector3(0.74, 0, -3.2)]
	for i in ms.size():
		var m: D22Mate = ms[i]
		if m.position.distance_to(gate) > 5.0 or absf(m.position.y - y0) > 1.0:
			m.position = o + Vector3(-0.7 + 1.4 * (i % 2), y0, 1.6 + 0.5 * i)
		_walk_in(m, gate, o + Vector3.UP * y0 + spots[i + 1], 0.32 + 0.28 * i)
	await _walk_in(null, gate, o + Vector3.UP * y0 + spots[0], 0.0)
	await get_tree().create_timer(0.15 + 0.3 * ms.size(), false).timeout
	# The doors close; the camera stands in the corner of the cabin.
	var eye := walk.cam.global_transform
	walk.filmed = true
	walk.rig.visible = true
	_slide("cabin", false, 0.35)
	_slide(D22Tower.LIFT[0], false, 0.35)
	var cam := walk.cam
	var look := func() -> void:
		var c := _cabin.position + Vector3(0.95, 2.22, -3.85)
		cam.global_position = c
		cam.look_at(_cabin.position + Vector3(-0.3, 1.0, -2.1))
		cam.fov = 82.0
	look.call()
	var secs := _f("lift_seconds")
	AudioCues.play("shop_door", 0.7)
	if story:
		story.chat("lines_lift")
	var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_method(func(k: float) -> void:
		var y := lerpf(y0, y1, smoothstep(0.0, 1.0, k))
		var shake := sin(k * secs * 40.0) * 0.004
		_cabin.position.y = y + shake
		_put(null, o + spots[0] + Vector3.UP * y, Basis(Vector3.UP, PI))
		for i in ms.size():
			_put(ms[i], o + spots[i + 1] + Vector3.UP * y, Basis(Vector3.UP, PI))
		look.call(), 0.0, 1.0, secs)
	await tw.finished
	if story and story.roofs == null and watch.sniper and watch.sniper.chute and not watch.sniper.man.alive():
		watch.sniper.chute.at_lift(o + Vector3.UP * y1)
	# There: the doors open, a guard before them; the first friend is quicker.
	_slide("cabin", true, 0.3)
	_slide(D22Tower.LIFT[1], true, 0.3)
	AudioCues.play("counter_success", 0.7)
	walk.yaw = PI
	walk.facing = Vector3(0, 0, 1)
	walk._pivot = walk.at + Vector3.UP * 1.5
	walk.filmed = false
	D22Glide.fly(walk, cam.global_transform, cam, 0.7)
	if guard.alive() and not ms.is_empty():
		guard.show_him(true)
		await story.choke(ms[0], guard)
	elif guard.alive():
		guard.held = false
	riding = false
	# Out into the open.
	await _go(null, [{"clip": "hg/run", "pace": 1.0, "secs": 0.62, "to": o + Vector3(-0.35, y1, -0.35), "d": Vector3(0, 0, 1)}, {"clip": "hg/run", "pace": 1.0, "secs": 0.55, "to": o + Vector3(0.2, y1, 2.3), "d": Vector3(0, 0, 1)}])
	walk.yaw = -PI / 2  # to the window
	walk.facing = Vector3(1, 0, 0)
	story.new_trail()
	for m: D22Mate in ms:
		m.end_script()


func _walk_in(who: D22Mate, gate: Vector3, to: Vector3, wait: float) -> void:
	if wait > 0.0:
		_rig(who).play("idle")
		await get_tree().create_timer(wait, false).timeout
	var a := gate - _at(who)
	if a.length() > 0.2 and _at(who).z > gate.z:
		await _go(who, [{"clip": "hg/run", "pace": 1.0, "secs": clampf(a.length() / 4.5, 0.05, 0.8), "to": gate, "d": a.normalized()}])
	var b := to - _at(who)
	await _go(who, [{"clip": "hg/run", "pace": 0.9, "secs": clampf(b.length() / 4.5, 0.1, 0.8), "to": to, "d": b.normalized()}])
	_rig(who).play("idle")
	await _go(who, [{"clip": "idle", "pace": 1.0, "secs": 0.2, "to": to, "d": Vector3(0, 0, 1)}])
