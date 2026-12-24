class_name D22Parkour
extends Node
## Draft 22: the moves of the parkour scene (Draft 19: D19Runner, D19Moves "pk/...") on the roofs
## and the open ground of the palace. D22Walk asks: `outside()` = may he run as fast as there;
## `gap()` = the best jump before him (roof, balcony, window, ground); `over()` = a thing to go
## over at full speed (by itself, as in the parkour scene); `play()` = a list of moves.
## Numbers: [d22_parkour]; the speed is [d19_parkour] run_speed.

const PULL := 14.0  # as D19Runner.GRAVITY
const TRICKS := ["frontflip", "leap", "sideflip", "splitkick", "leap_r", "spinkick", "gainer"]
const DROPS := ["frontflip", "fly", "leap", "gainer"]
## Of a slide: from here to there he sits on it (share of its time); his seat over the top (m).
const SIT := [0.36, 0.6]
const SEAT := 0.14
const LEAD := {"slide": 1.35, "vault": 1.25, "hurdle": 1.5, "kong": 1.7, "stepon": 1.3, "dive": 2.0, "boxspin": 1.5}
const LAND := {"slide": 1.6, "vault": 1.35, "hurdle": 1.5, "kong": 1.9, "stepon": 2.0, "dive": 2.0, "boxspin": 2.8}

var walk: D22Walk
var quick := 1.0   # D22Env: the world is slowed, he is not
var last := ""     # tests: the clip of the last move
var _count := 0
var _way := 0      # which way over the next thing


static func _k(key: String) -> float:
	return float(Config.value("d22_parkour", key))


static func speed() -> float:
	return float(Config.value("d19_parkour", "run_speed"))


## On a roof, on the outer wall, or on the ground between the houses.
func outside(p: Vector3) -> bool:
	if not bool(Config.value("d22_parkour", "enabled")):
		return false
	for i in D22Plan.HOUSES.size():
		if D22Plan.rect(i).has_point(Vector2(p.x, p.z)):
			return p.y > D22Plan.top(i) - 0.5
	return true


static func auto() -> bool:
	return bool(Config.value("d22_parkour", "auto"))


## Does he run squarely at the middle of an open window right before him?
func window_ahead(p: Vector3, d: Vector3) -> bool:
	for w: Dictionary in walk.palace.windows:
		var to: Vector3 = (w["at"] as Vector3) - p
		if absf(to.y) > 0.6 or absf(to.x) > 3.0 or absf(to.z) > 3.0:
			continue
		var out: Vector3 = w["out"]
		var square := absf(d.dot(out))
		if square < cos(deg_to_rad(_k("auto_window_angle"))) or to.dot(d) < 0.0:
			continue
		var side := out.cross(Vector3.UP)
		var far := absf(to.dot(out)) / square
		if absf((d * far - to).dot(side)) < _k("auto_window_side"):
			return true
	return false


## Is this jump one he does by himself? Only far enough ahead of him, to a roof, a balcony or a window,
## never down to the ground.
func sure(g: Dictionary) -> bool:
	if g.is_empty() or g.has("hop") or walk.at.distance_to(g["off"]) > 1.5:
		return false
	var off: Vector3 = g["off"]
	var to: Vector3 = g["to"]
	var way := Vector3(to.x - off.x, 0, to.z - off.z).normalized()
	var window: bool = not (g["window"] as Dictionary).is_empty()
	if way.dot(walk.facing) < (0.97 if window else 0.88):
		return false
	return window or to.y > 2.0 and to.y > off.y - _k("auto_deep")


# --- jumps -----------------------------------------------------------------------------------------------------

## A real throw from `a` to `b` in `t` seconds.
static func throw(a: Vector3, b: Vector3, t: float, k: float) -> Vector3:
	return a.lerp(b, k) + Vector3.UP * PULL * t * t / 2.0 * k * (1.0 - k)


static func air_time(a: Vector3, b: Vector3) -> float:
	var far := Vector2(b.x - a.x, b.z - a.z).length()
	return maxf(far / clampf(speed() * 0.86, 4.8, 8.4), maxf(0.62, sqrt(2.0 * maxf(a.y - b.y, 0.0) / PULL)))


func _clear(a: Vector3, b: Vector3) -> bool:
	var t := air_time(a, b)
	var was := a + Vector3.UP * 0.9
	for i in range(1, 9):
		var q := throw(a, b, t, i / 8.0) + Vector3.UP * 0.9
		if not walk._ray(was, q).is_empty():
			return false
		was = q
	return true


## No landing on the rim of a wall.
func _wide(p: Vector3, d: Vector3) -> bool:
	var side := d.cross(Vector3.UP) * 0.35
	return walk._floor(p + side, 0.3, 0.3) > -INF and walk._floor(p - side, 0.3, 0.3) > -INF


## At full speed: {kind = "leap", off, to, window} or {}.
func gap() -> Dictionary:
	var d := walk.facing
	var edge := INF
	for i in range(1, 21):
		var p := walk.at + d * i * 0.3
		if walk._floor(p, 0.6, 1.0) == -INF:
			edge = i * 0.3
			break
	if edge == INF:
		return {}
	if not walk._ray(walk.at + Vector3.UP, walk.at + Vector3.UP + d * (edge + 0.3)).is_empty():
		return {}
	var off := walk.at + d * maxf(edge - 0.4, 0.0)
	for q: float in [0.1, 0.25, 0.4]:  # the low wall at the rim: a foot on it, and off
		var y := walk._floor(walk.at + d * (edge - q), 1.4, 0.5)
		if y > walk.at.y + 0.3 and y < walk.at.y + 1.3:
			off = walk.at + d * (edge - q)
			off.y = y
			break
	var best := {}
	var worth := -INF
	for turn: float in [0.0, 0.14, -0.14, 0.3, -0.3, 0.46, -0.46]:
		var way := d.rotated(Vector3.UP, turn)
		var deep := INF
		for i in range(3, int(_k("reach") / 0.3) + 1):
			var p := off + way * i * 0.3
			var y := walk._floor(p, 1.0, _k("deepest"))
			deep = minf(deep, y)
			if y == -INF or deep > off.y - 1.0 or y < off.y - 1.5 and i * 0.3 < 2.0:
				continue
			var v := (y - off.y) * 2.0 - absf(i * 0.3 - 4.9) * 0.5 - absf(turn) * 3.0
			var to := Vector3(p.x, y, p.z)
			if v > worth and walk._fits(to) and walk._floor(to + way * 0.4, 0.3, 0.3) > -INF and _wide(to, way) and _clear(off, to):
				worth = v
				best = {"kind": "leap", "text": str(Config.value("d22_walk", "text_jump")), "off": off, "to": to, "window": {}}
	if best.is_empty() or off.y - (best["to"] as Vector3).y > 1.5 or not outside(best["to"]):
		var w := _window(off, d)
		if not w.is_empty():
			return w
	return best


## Through an open window of the house over there.
func _window(off: Vector3, d: Vector3) -> Dictionary:
	var best := {}
	var most := 0.93
	for w: Dictionary in walk.palace.windows:
		var p: Vector3 = w["at"]
		var way := Vector3(p.x - off.x, 0, p.z - off.z)
		var far := way.length()
		if far < 1.5 or far > _k("reach"):
			continue
		var up: float = p.y + 1.12 - off.y
		var see := d.dot(way / far) + minf(p.y, 0.1) * 0.2  # (rather upstairs)
		if see <= most or up > 1.3 or up < -4.8 or (-way).dot(w["out"]) < 1.0:
			continue
		var through := p + Vector3.UP * 1.12
		if not _clear(off, through + w["out"] * 0.35):
			continue
		for deep: float in [1.5, 1.15, 0.9]:
			var to: Vector3 = p - w["out"] * deep
			if walk._fits(to) and walk._floor(to, 0.3, 0.3) > -INF:
				most = see
				best = {"kind": "leap", "text": str(Config.value("d22_walk", "text_jump")), "off": off, "to": to, "window": {"at": through}}
				break
	return best


func leap(a: Dictionary) -> void:
	_count += 1
	var list: Array = []
	var off: Vector3 = a["off"]
	var to: Vector3 = a["to"]
	var run := walk.at.distance_to(off)
	if run > 1.5:  # pressed early: he runs on to the edge
		list.append({"clip": "sprint", "pace": speed() / 5.6, "secs": (run - 1.0) / speed(), "to": off.move_toward(walk.at, 1.0)})
	if run > 0.3:  # the last step: he sinks, the arms go back
		list.append({"clip": "gather", "secs": maxf(minf(run, 1.0) / speed(), 0.1), "to": off})
	var d := Vector3(to.x - off.x, 0, to.z - off.z).normalized()
	var down := off.y - to.y
	if not (a["window"] as Dictionary).is_empty():
		var hole: Vector3 = a["window"]["at"]
		var t := air_time(off, hole)
		var all := t + 0.24
		var way := func(k: float) -> Vector3:
			var s := k * all
			if s < t:
				return throw(off, hole, t, s / t)
			var q := (s - t) / 0.24
			return Vector3(lerpf(hole.x, to.x, q), lerpf(hole.y, to.y, q * q), lerpf(hole.z, to.z, q))
		list.append({"clip": "crash", "secs": all, "to": to, "way": way, "cue": "dash_whoosh"})
		list.append_array(_down(to, d, true, "crash"))
	else:
		var t := air_time(off, to)
		var clip: String = DROPS[_count % DROPS.size()] if down > 1.5 else TRICKS[_count % TRICKS.size()]
		if clip == "fly" and off.distance_to(to) < 3.5:
			clip = "frontflip"
		list.append({"clip": clip, "secs": t, "to": to, "way": func(k: float) -> Vector3: return throw(off, to, t, k), "cue": "dash_whoosh"})
		list.append_array(_down(to, d, down > 1.5, clip))
	await play(list, d)


## The landing: a roll after a drop, else a low step; as far as there is room.
func _down(to: Vector3, d: Vector3, roll: bool, clip: String) -> Array:
	var room := walk._room(to, d, 3.7)
	if roll and room > 1.8:
		return [{"clip": "rollout" if clip == "fly" else "roll", "secs": 0.48 * maxf(room / 3.7, 0.8), "to": to + d * room, "cue": "pk_roll"}]
	if roll:
		return [{"clip": "hero", "secs": 0.6, "to": to + d * minf(room, 0.6), "cue": "pk_land_heavy"}]
	return [{"clip": "recover", "secs": 0.3, "to": to + d * minf(room, 2.3), "cue": "pk_land"}]


## A trick on open ground, when there is nothing to jump over.
func hop() -> Dictionary:
	if walk._room(walk.at, walk.facing, 10.0) < 9.8:  # (not just before an edge or a wall)
		return {}
	return {"kind": "leap", "text": str(Config.value("d22_walk", "text_jump")), "off": walk.at, "to": walk.at + walk.facing * 5.2, "window": {}, "hop": true}


# --- over things ------------------------------------------------------------------------------------------------

## The thing before him and how he goes over it: {} = nothing, or it cannot be done.
func over(far: float) -> Dictionary:
	var at := walk.at
	var d := walk.facing
	var hit := {}
	var aside := Vector3.ZERO  # (two rays: between two crates is a thin gap)
	for q: float in [-0.12, 0.12]:
		for h: float in [0.35, 0.75]:
			var o := at + d.cross(Vector3.UP) * q + Vector3.UP * h
			var r := walk._ray(o, o + d * far)
			if hit.is_empty() and not r.is_empty() and absf(r["normal"].y) < 0.3 and -(r["normal"] as Vector3).dot(d) > 0.6:
				hit = r
				aside = d.cross(Vector3.UP) * q
	if hit.is_empty():
		return {}
	var s0 := Vector2(hit["position"].x - at.x, hit["position"].z - at.z).dot(Vector2(d.x, d.z))
	var top := -INF
	var s1 := INF
	for i in range(1, 36):
		var y := walk._floor(at + aside + d * (s0 + i * 0.1), 1.6, 1.2)
		if y > at.y + 0.25:
			top = maxf(top, y)
		elif top > -INF:
			s1 = s0 + i * 0.1
			break
	var high := top - at.y
	if top == -INF or high > 1.4:
		return {}
	var long := minf(s1, s0 + 3.4) + 0.6
	if not walk._ray(Vector3(at.x, top + 0.25, at.z), Vector3(at.x, top + 0.25, at.z) + d * long).is_empty() or not walk._ray(Vector3(at.x, top + 0.95, at.z), Vector3(at.x, top + 0.95, at.z) + d * long).is_empty():
		return {}
	var thick := s1 - s0
	if thick > 1.7:  # up on it, on he runs
		var on := at + d * (s0 + 0.55)
		on.y = top
		return {"kind": "over", "how": "on", "s0": s0, "to": on, "high": high} if walk._fits(on) else {}
	var hows: Array = ["hurdle", "vault"] if high < 0.85 and thick < 0.8 else ["vault", "kong", "dive"] if thick < 0.8 else ["kong", "stepon", "dive", "boxspin", "vault"]
	if thick > 0.3 and high < _k("slide_high"):  # most of the time he slides over it
		hows = ["slide", "slide", "kong"] if quick != 1.0 or high < 0.6 else ["slide", "kong", "slide", hows[_way % hows.size()], "slide"]
		hows.append("vault")
	elif quick != 1.0:  # a finisher (D22Env): only moves with a hand on it, no plain jump
		hows = ["kong", "vault"] if thick > 0.3 and high > 0.6 else ["vault"]
	for i in hows.size():
		var how: String = hows[(_way + i) % hows.size()]
		if how == "boxspin":  # he lies across it: room at both sides
			var side := d.cross(Vector3.UP)
			var m := at + d * (s0 + s1) / 2 + Vector3.UP * (high + 0.3)
			if not walk._ray(m, m + side * 1.3).is_empty() or not walk._ray(m, m - side * 1.3).is_empty():
				continue
		var to := at + d * (s1 + float(LAND[how]))
		var y := walk._floor(to, 0.5, 0.5)
		if y == -INF:
			continue
		to.y = y
		if walk._fits(to) and walk._ray(at + d * (s1 + 0.1) + Vector3.UP * 0.9, to + Vector3.UP * 0.9).is_empty():
			return {"kind": "over", "how": how, "s0": s0, "s1": s1, "to": to, "high": high}
	return {}


## Near enough to begin?
static func ripe(o: Dictionary) -> bool:
	return float(o["s0"]) <= (1.2 if o["how"] == "on" else float(LEAD[o["how"]]))


func go_over(o: Dictionary) -> void:
	_way += 1
	var how := str(o["how"])
	var at := walk.at
	var to: Vector3 = o["to"]
	var d := walk.facing
	var go := maxf(walk._speed, 4.8)
	var high: float = o["high"]
	if how == "on":
		await play([{"clip": "hurdle", "secs": at.distance_to(to) / go + 0.05, "to": to, "arc": 0.35, "cue": "dash_whoosh"}], d)
		return
	var arc: float = {"dive": maxf(high - 0.3, 0.42), "kong": maxf(high - 0.4, 0.38), "stepon": high + 0.02}.get(how, maxf(high - 0.58, 0.28))
	var m := {"clip": how, "secs": at.distance_to(to) / go, "to": to, "arc": arc, "cue": "dash_whoosh"}
	if how in ["vault", "stepon", "hurdle"] and _way % 2 == 0:
		m["clip"] = how + "_r"
	if how == "slide":
		m["way"] = slide_way(at, to, float(o["s0"]), float(o["s1"]), high)
		m["secs"] = at.distance_to(to) / go * 1.06   # (it brakes him a little)
	if how == "slide" or quick != 1.0 and how in ["vault", "kong"]:  # the gun is in the right hand: the left palm lies on it
		if how == "vault":
			m["clip"] = "vault_r"
		var palm := at + d * (float(o["s0"]) + minf((float(o["s1"]) - float(o["s0"])) * 0.5, 0.35)) - d.cross(Vector3.UP) * (0.34 if how != "kong" else 0.2)
		palm.y = at.y + high + 0.03
		var past := at.distance_to(to)
		var there := Vector2(palm.x - at.x, palm.z - at.z).dot(Vector2(d.x, d.z)) / past
		var he := D22Reload.of(walk.rig)
		if how == "slide":
			palm += d * (float(o["s0"]) + 0.14 - (palm - at).dot(d))
			there = 0.4
		m["each"] = func(k: float) -> void:
			he.hold_on(walk.to_global(palm), smoothstep(there - 0.32, there - 0.14, k) * (1.0 - smoothstep(there + 0.1, there + 0.26, k)), d, Vector3.DOWN)
	if how == "boxspin":
		m["secs"] = maxf(at.distance_to(to) / go, float(Config.value("d19_parkour", "spin_seconds")) * 0.75)
		var mid: float = (float(o["s0"]) + float(o["s1"])) / 2
		var full := at.distance_to(to)
		var k0 := high / 0.95
		var keys := [[0.0, 0.0, 0.0], [0.08, 0.2 * k0, mid * 0.3], [0.16, 0.66 * k0, mid - 0.45], [0.28, 0.8 * k0, mid + 0.1], [0.48, 0.78 * k0, mid + 0.95], [0.62, 0.62 * k0, mid + 1.6], [0.74, 0.36, mid + 2.2], [0.83, 0.14, mid + 2.65], [0.92, 0.0, mid + 3.05], [1.0, 0.0, full]]
		m["way"] = func(q: float) -> Vector3:
			var i := 0
			while i < keys.size() - 2 and q > float(keys[i + 1][0]):
				i += 1
			var part := (q - float(keys[i][0])) / (float(keys[i + 1][0]) - float(keys[i][0]))
			var out := []
			for c in [1, 2]:
				out.append(cubic_interpolate(keys[i][c], keys[i + 1][c], keys[maxi(i - 1, 0)][c], keys[mini(i + 2, keys.size() - 1)][c], part))
			return at + d * minf(maxf(out[1], 0.0), full) + Vector3.UP * maxf(out[0], 0.0)
	await play([m], d)
	AudioCues.play("pk_land", 1.05)


## The way of a slide: up on to the edge, across it on his seat, off it in a real fall.
static func slide_way(at: Vector3, to: Vector3, s0: float, s1: float, high: float) -> Callable:
	var flat := (to - at) * Vector3(1, 0, 1)
	var far := flat.length()
	var d := flat / far
	var x1 := s0 + 0.12
	var x2 := maxf(s1 - 0.04, x1 + 0.12)
	var sits := high + SEAT - 0.5       # (0.5: how high the hips are over his place in the pose "slsit")
	return func(k: float) -> Vector3:
		var a: float = SIT[0]
		var b: float = SIT[1]
		var x: float
		var y: float
		if k < a:
			var u := k / a
			x = lerpf(0.0, x1, u)
			y = sits * (1.0 - (1.0 - u) * (1.0 - u))
		elif k < b:
			x = lerpf(x1, x2, (k - a) / (b - a))
			y = sits
		else:
			var u := (k - b) / (1.0 - b)
			x = lerpf(x2, far, u)
			y = lerpf(sits, to.y - at.y, u * u)
		return at + d * x + Vector3.UP * y


# --- playing them -------------------------------------------------------------------------------------------------

func play(list: Array, d: Vector3) -> void:
	walk._face(d)
	for m: Dictionary in list:
		var clip := "pk/" + str(m["clip"])
		last = clip
		var secs := maxf(float(m["secs"]), 0.08)
		walk.rig.anim.speed_scale = quick
		if m.has("pace"):
			walk.rig.play(clip, float(m["pace"]))
		else:
			walk.rig.play(clip, walk.rig.length_of(clip) / secs, 0.0)
		if m.has("cue"):
			AudioCues.play(str(m["cue"]), randf_range(0.95, 1.06))
		if str(m.get("cue", "")).begins_with("pk_"):
			walk.jolt(0.06 if m["cue"] == "pk_land" else 0.13)
		var from := walk.at
		var to: Vector3 = m["to"]
		var arc := float(m.get("arc", 0.0))
		var was := [walk.at.y, 0.0, 0.0]   # his height, when, how fast it changes
		var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS if quick == 1.0 else Tween.TWEEN_PROCESS_IDLE).set_speed_scale(quick)
		tw.tween_method(func(k: float) -> void:
			walk.at = (m["way"] as Callable).call(k) if m.has("way") else from.lerp(to, k) + Vector3.UP * arc * 4.0 * k * (1.0 - k)
			walk.rig.position = walk.at
			if k * secs - float(was[1]) > 0.004:
				was[2] = (walk.at.y - float(was[0])) / (k * secs - float(was[1]))
				was[0] = walk.at.y
				was[1] = k * secs
			if m.has("each"):
				(m["each"] as Callable).call(k), 0.0, 1.0, secs)
		await tw.finished
		if float(was[2]) < -1.0 and not str(m.get("clip")) in ["roll", "rollout"]:  # down on his feet
			walk.touch_down(-float(was[2]))
