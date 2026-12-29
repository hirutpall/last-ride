class_name D24Moves
extends Node
## Draft 24: the ready-made parkour of the town (D24Island.spots). At a sprint straight at one he does it by himself, else
## the blue button does it (D22Walk.set_pieces):
##   tic   in an alley from wall to wall up on the roof
##   wall  along a hoarding beside the gap between two roofs
##   bar   to a bar over the street, a swing, on to the other roof
##   wire  hanging from a high roof down over the streets
##   up    everywhere: straight up the wall of a house or whatever else is not higher than the roof of a ground floor
##         ([d24_moves] up_high, from the ground of the island); never up the second storey or a tall building
##         (`wall_up` looks whether it goes, `_up` does it; over a shop with a foot on its awning)
## Numbers: [d24_moves].

##   far   from roof to roof where D22Parkour.gap() does not reach (a whole street, or a roof a bit higher): two tricks in the
##         air, then a roll; or he just gets the rim with his hands and pulls himself up (`far_leap`, `_far`)
signal pushed(foot: int)     # a step on a wall: 0 = the left, 1 = the right (D24Jet: fire)

var walk: D22Walk
var island: D24Island
var why := ""       # tests: why a wall does not go
var done := {}      # tests: kind -> how often
var _hand := 2.1


static func _f(key: String) -> float:
	return float(Config.value("d24_moves", key))


static func allowed() -> bool:
	return Config.has_value("d24_moves", "enabled") and bool(Config.value("d24_moves", "enabled"))


func begin(w: D22Walk) -> void:
	walk = w
	island = w.palace
	_hand = D19Moves.reach(w.rig)
	w.set_pieces = offer
	var pk := w.rig.anim.get_animation_library("pk")
	if not pk.has_animation("climbrun"):      # up the wall, step after step
		pk.add_animation("runup", D19Moves._clip(w.rig, [[0.0, "push", [4, 0, 0]], [0.4, "drive", [0, 0, 0]], [1.0, "wall1", [-8, 0, 0]]], false))
		pk.add_animation("climbrun", D19Moves._clip(w.rig, [[0.0, "wall1", [-8, 0, 0]], [0.5, "-wall1", [-8, 0, 0]], [1.0, "wall1", [-8, 0, 0]]], true))


func offer(auto: bool) -> Dictionary:
	var best := {}
	var least := INF
	for s: Dictionary in island.spots:
		var a: Vector3 = s["a"]
		if absf(a.y - walk.at.y) > 0.7 or absf(a.x - walk.at.x) > 3.5 or absf(a.z - walk.at.z) > 3.5:
			continue
		var d: Vector3 = s["d"]
		var to := walk.at - a
		var on := to.dot(d)
		var off := absf(to.dot(d.cross(Vector3.UP)))
		var fine := on > -_f("auto_before") and on < 0.7 and off < _f("auto_side") and walk.facing.dot(d) > 0.86 if auto else on > -_f("reach") and on < 0.9 and off < 1.3 and walk.facing.dot(d) > 0.5
		if fine and to.length() < least:
			least = to.length()
			best = s
	if best.is_empty():
		var u := wall_up(auto)
		if u.is_empty():
			u = far_leap(auto)
		return {"kind": "do", "text": str((Config.value("d24_moves", "texts") as Dictionary)[u["kind"]]), "do": go.bind(u)} if not u.is_empty() else {}
	return {"kind": "do", "text": str((Config.value("d24_moves", "texts") as Dictionary)[best["kind"]]), "do": go.bind(best)}


func go(s: Dictionary) -> void:
	var a: Vector3 = s["a"]
	var d: Vector3 = s["d"]
	var list: Array = []
	var run := walk.at.distance_to(a)
	if run > 0.3 and not s["kind"] in ["up", "far"]:
		list.append({"clip": "sprint", "pace": D22Parkour.speed() / 5.6, "secs": run / D22Parkour.speed(), "to": a})
	var r := walk.rig
	match str(s["kind"]):
		"tic":
			_tic(s, list)
		"wall":
			_wall(s, list)
		"bar":
			_bar(s, list)
		"wire":
			_wire(s, list)
		"up":
			_up(s, list)
		"far":
			_far(s, list)
	await walk.parkour.play(list, d)
	r.basis = Basis(Vector3.UP, atan2(-walk.facing.x, -walk.facing.z))
	done[s["kind"]] = int(done.get(s["kind"], 0)) + 1


## Is there a wall before him that he can run up, and room on top? {} = no.
func wall_up(auto: bool) -> Dictionary:
	if not bool(Config.value("d24_moves", "up")):
		return {}
	if not auto and not walk.run_on and not (walk._ladder().is_empty() and walk._thing().is_empty() and (not walk.extra.is_valid() or (walk.extra.call() as Dictionary).is_empty())):
		return {}      # (standing there he may want something else)
	var from := walk.at + Vector3.UP * 1.0
	var h := walk._ray(from, from + walk.facing * _f("up_reach"))
	why = "no wall"
	if h.is_empty() or absf(h["normal"].y) > 0.1:
		return {}
	var d := -Vector3(h["normal"].x, 0, h["normal"].z).normalized()
	if walk.facing.dot(d) < (0.88 if auto else 0.6):
		return {}
	var x := d.cross(Vector3.UP)
	var foot := Vector3(h["position"].x, walk.at.y, h["position"].z)
	var step := {}
	for shift: float in [0.0, 0.35, -0.35, 0.7, -0.7, 1.05, -1.05, 1.4, -1.4]:
		if absf(shift) > 0.8 and auto and walk.at.distance_to(foot) < 1.2:
			continue
		var w := foot + x * shift
		var j := _in_the_way(w, d)
		if not j.is_empty() and not j["step"]:
			why = "lamp or shop"
			continue
		if not j.is_empty() and (not step.is_empty() or walk.at.y > 0.5):
			continue                 # (first look whether it goes beside the awning)
		var s := _way_up(w, d, j)
		if s.is_empty():
			continue
		if j.is_empty():
			return s
		step = s
	return step


## What sticks out of the wall there where he would run.
func _in_the_way(w: Vector3, d: Vector3) -> Dictionary:
	var out := {}
	for j: Dictionary in island.juts:
		var p: Vector3 = j["p"]
		if absf(p.x - w.x) > 2.6 or absf(p.z - w.z) > 2.6 or (j["out"] as Vector3).dot(d) > -0.9 or w.y > j["high"]:
			continue
		var to := w - p
		if absf(to.dot(d)) < 0.5 and absf(to.dot(d.cross(Vector3.UP))) < float(j["half"]) + 0.38:
			if not j["step"]:
				return j
			out = j
	return out


func _way_up(w: Vector3, d: Vector3, over: Dictionary) -> Dictionary:
	var x := d.cross(Vector3.UP)
	var most := _f("up_high")
	why = "he is up already"
	if w.y > 2.0:
		return {}
	# The rim, and what is behind it.
	var top := -INF
	for deep: float in [0.06, 0.2, 0.36]:
		top = maxf(top, walk._floor(w + d * deep, 13.0, -1.7))   # (from far above, or a taller house would look like a low one)
	why = "height %.1f" % (top - w.y)
	if top == -INF or top - w.y < _f("up_low") or top > most:
		return {}
	for q: float in [-0.35, 0.35]:           # (a wall, not a post; and it goes up to the rim)
		for y: float in [1.0, top - w.y - 0.25]:
			var a := w + x * q + Vector3.UP * y
			var h := walk._ray(a - d * 0.6, a + d * 0.2)
			if h.is_empty() or (h["normal"] as Vector3).dot(d) > -0.95:
				why = "not flat"
				return {}
	why = "no room on top"
	var b := Vector3.INF
	for deep: float in [0.75, 0.5, 0.2]:
		var p := w + d * deep
		var y := walk._floor(Vector3(p.x, top, p.z), 0.5, 1.2)
		if y > -INF and walk._fits(Vector3(p.x, y, p.z)):
			b = Vector3(p.x, y, p.z)
			break
	if b == Vector3.INF:
		return {}
	var off := _f("up_off")
	var low := w - d * _f("up_run_off")
	# Nothing solid between him and the rim: his whole body, from the ground up over it.
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = walk._shape
	q.transform.origin = low + Vector3.UP * (D22Walk.TALL / 2 + (0.1 if over.is_empty() else 1.2))
	q.motion = Vector3.UP * (top - low.y)
	q.collision_mask = D22Palace.LAYER
	var space := walk.get_world_3d().direct_space_state
	why = "something above him"
	if not space.intersect_shape(q, 1).is_empty() or space.cast_motion(q)[0] < 1.0:
		return {}
	why = "too near the awning"
	var a := walk.at
	if not over.is_empty():
		var far := (w - walk.at).dot(d)
		if far < 1.5 or not walk._ray(walk.at + Vector3.UP, walk.at + Vector3(0, 3.6, 0)).is_empty():
			return {}               # (too near: he would come up under the awning)
	return {"kind": "up", "a": a, "b": b, "d": d, "w": w, "top": top, "over": over}


## Up the wall, step after step, a grip at the rim, and over it.
func _up(s: Dictionary, list: Array) -> void:
	var d: Vector3 = s["d"]
	var w: Vector3 = s["w"]
	var b: Vector3 = s["b"]
	var top: float = s["top"]
	var out: Vector3 = w - d * _f("up_off")
	var r := walk.rig
	var pace := _f("up_speed") * walk.lift
	var run: Vector3 = w - d * _f("up_run_off")      # (while he runs his feet need more room than when he hangs)
	var hang := Vector3(out.x, top - _hand, out.z)
	var y0 := w.y
	if (s["over"] as Dictionary).is_empty():
		y0 += 0.55
		var way := walk.at.distance_to(run)
		list.append({"clip": "runup", "secs": clampf(way / D22Parkour.speed(), 0.14, 0.4), "to": Vector3(run.x, y0, run.z), "cue": "dash_whoosh", "each": func(_k: float) -> void:
			r.rotation = Vector3(0, _yaw(d), 0)})
	else:                              # over a shop: a foot on the awning, and on from there
		var j: Dictionary = s["over"]
		var on := w - d * (float(j["deep"]) * 0.72)
		on.y = 2.66
		list.append({"clip": "leap", "secs": 0.42, "to": on, "arc": 0.4, "cue": "dash_whoosh"})
		var rim := Vector3(w.x, maxf(top, b.y) + 0.15, w.z) - d * 0.32
		list.append({"clip": "kong", "secs": 0.55, "to": b, "cue": "pk_step", "way": func(k: float) -> Vector3:
			return on.lerp(rim, sin(PI / 2 * minf(k / 0.45, 1.0))) if k < 0.45 else rim.lerp(b, smoothstep(0.45, 1.0, k)),
			"each": func(_k: float) -> void:
			walk.facing = d})
		return
	var rise := hang.y - y0
	if rise > 0.15:
		var from := Vector3(run.x, y0, run.z)
		var last := Vector3(run.x, hang.y, run.z)
		var secs := rise / pace
		var steps := maxi(roundi(rise / _f("up_step")), 1)
		var seen := [-1]
		list.append({"clip": "climbrun", "pace": steps * 0.5 / secs, "secs": secs, "to": last, "way": func(k: float) -> Vector3:
			return from.lerp(last, k * (1.25 - 0.25 * k)),          # (it gets slower the higher he comes)
			"each": func(k: float) -> void:
			r.rotation = Vector3(0, _yaw(d), 0)
			walk.pitch = lerpf(walk.pitch, _f("up_look"), 0.06)
			var n := mini(int(k * steps), steps - 1)
			if n != seen[0]:
				seen[0] = n
				AudioCues.play("pk_step", randf_range(0.95, 1.1))
				pushed.emit(n % 2)})
	else:
		hang.y = y0
	list.append({"clip": "grab", "secs": 0.16, "to": hang, "cue": "fin_grab"})
	_pull_up(list, hang, top, b, d)


## From hanging at a rim up on to the roof.
func _pull_up(list: Array, hang: Vector3, top: float, b: Vector3, d: Vector3) -> void:
	var r := walk.rig
	var over := Vector3(hang.x, maxf(top, b.y), hang.z)
	var up := _f("up_mantle")
	list.append({"clip": "mantle", "secs": up, "to": b, "cue": "climb_grunt", "way": func(k: float) -> Vector3:
		return hang.lerp(over, smoothstep(0.1, 0.72, k)) if k < 0.72 else over.lerp(b, smoothstep(0.72, 1.0, k)), "each": func(_k: float) -> void:
		r.rotation = Vector3(0, _yaw(d), 0)
		walk.pitch = lerpf(walk.pitch, deg_to_rad(D22Walk._c("tilt")), 0.06)
		walk.facing = d})


## Before the edge of a roof: a roof over there that he can reach with a long leap? {} = no.
func far_leap(auto: bool) -> Dictionary:
	if not bool(Config.value("d24_moves", "far")) or not walk.running or walk.at.y < 1.8:
		return {}
	var d := walk.facing
	var edge := INF
	for i in range(1, 6 if auto else 12):
		if walk._floor(walk.at + d * i * 0.3, 0.6, 1.0) == -INF:
			edge = i * 0.3
			break
	if edge == INF or not walk._ray(walk.at + Vector3.UP, walk.at + Vector3.UP + d * (edge + 0.3)).is_empty():
		return {}
	var now := Time.get_ticks_msec()
	if now < int(_look[auto]):        # (nothing there a moment ago: this look costs time)
		return {}
	var g := walk.parkour.gap()
	var least := 2.0
	if walk.parkour.sure(g) or not auto and not g.is_empty() and (g["to"] as Vector3).y > 2.0:
		least = (g["to"] as Vector3).y + 0.9
		if least > walk.at.y:
			return {}                 # (the usual jump does it; but not down on a hut when he can reach the house behind)
	var off := walk.at + d * maxf(edge - 0.4, 0.0)
	for q: float in [0.1, 0.25, 0.4]:  # the low wall at the rim: a foot on it, and off
		var y := walk._floor(walk.at + d * (edge - q), 1.4, 0.5)
		if y > walk.at.y + 0.3 and y < walk.at.y + 1.3:
			off = walk.at + d * (edge - q)
			off.y = y
			break
	var best := {}
	var worth := -INF
	for turn: float in [0.0, 0.12, -0.12, 0.26, -0.26, 0.42, -0.42]:
		var s := _other_roof(off, d.rotated(Vector3.UP, turn), least)
		if s.is_empty():
			continue
		var v := -absf(turn) * 8.0 - off.distance_to(s["b"]) * 0.3 - (1.0 if s["catch"] else 0.0)
		if v > worth:
			worth = v
			best = s
	if best.is_empty():
		_look[auto] = now + (60 if auto else 200)
	return best


## The first roof that way: to land on, or to hang at its rim.
func _other_roof(off: Vector3, way: Vector3, least := 2.0) -> Dictionary:
	var most := _f("far_reach")
	var high := _f("far_high")
	var empty := false
	var tries := 0
	for i in range(3, int(most / 0.3) + 5):
		var p := off + way * i * 0.3
		var y := walk._floor(p, high + 0.1, _f("far_deep"))
		if y < off.y - 1.0 and (y == -INF or y < least):
			empty = true
		if y == -INF or y < least or not empty:
			continue
		tries += 1
		if tries > 6:
			return {}
		var to := Vector3(p.x, y, p.z)
		if y - off.y < 0.9 and i * 0.3 < _f("far_catch") and walk._fits(to) and walk._floor(to + way * 0.4, 0.3, 0.3) > -INF and walk._floor(to - way * 0.3, 0.3, 0.3) > -INF and walk.parkour._wide(to, way) and _free_way(off, to):
			return {"kind": "far", "a": off, "b": to, "d": way, "catch": false}
		if tries == 1 and i * 0.3 <= most and y > off.y - 1.2:
			var s := _rim(off, to, way)
			if not s.is_empty():
				return s
	return {}


## Can he hang at the rim before `on`, and get up from there?
func _rim(off: Vector3, on: Vector3, way: Vector3) -> Dictionary:
	var h := {}
	for low: float in [0.3, 0.1]:
		h = walk._ray(on - way * 1.2 - Vector3.UP * low, on + way * 0.3 - Vector3.UP * low)
		if not h.is_empty():
			break
	if h.is_empty() or absf(h["normal"].y) > 0.1:
		return {}
	var d := -Vector3(h["normal"].x, 0, h["normal"].z).normalized()
	if d.dot(way) < 0.86:
		return {}
	var w: Vector3 = h["position"]
	var top := -INF
	for deep: float in [0.06, 0.2, 0.36]:
		top = maxf(top, walk._floor(Vector3(w.x, on.y, w.z) + d * deep, 0.9, 0.5))
	if top == -INF or top - off.y > _f("far_high"):
		return {}
	var hang := Vector3(w.x, top - _hand, w.z) - d * _f("up_off")
	if hang.y < 0.3 or not walk._fits(hang) or not walk._fits(Vector3(hang.x, top + 0.05, hang.z)) or not _free_way(off, hang):
		return {}
	for deep: float in [0.75, 0.5, 0.2]:
		var p := w + d * deep
		var y := walk._floor(Vector3(p.x, top, p.z), 0.5, 1.2)
		if y > -INF and walk._fits(Vector3(p.x, y, p.z)):
			return {"kind": "far", "a": off, "b": Vector3(p.x, y, p.z), "d": d, "catch": true, "hang": hang, "top": top}
	return {}


static func _air(a: Vector3, b: Vector3) -> float:
	return maxf(Vector2(b.x - a.x, b.z - a.z).length() / _f("far_speed"), maxf(0.62, sqrt(2.0 * maxf(a.y - b.y, 0.0) / D22Parkour.PULL)))


## His body fits through the air all the way.
func _free_way(a: Vector3, b: Vector3) -> bool:
	var ball := SphereShape3D.new()
	ball.radius = 0.36
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.collision_mask = D22Palace.LAYER
	var space := walk.get_world_3d().direct_space_state
	var t := _air(a, b)
	var was := a + Vector3.UP * 0.95
	for i in range(1, 13):
		var p := D22Parkour.throw(a, b, t, i / 12.0) + Vector3.UP * 0.95
		q.transform.origin = was
		q.motion = p - was
		if space.cast_motion(q)[0] < 1.0:
			return false
		was = p
	return true


var _tricks := 0
var _look := {true: 0, false: 0}      # not before then (ms)


## The long leap.
func _far(s: Dictionary, list: Array) -> void:
	var off: Vector3 = s["a"]
	var b: Vector3 = s["b"]
	var d: Vector3 = s["d"]
	var speed := D22Parkour.speed()
	var run := walk.at.distance_to(off)
	if run > 1.5:
		list.append({"clip": "sprint", "pace": speed / 5.6, "secs": (run - 1.0) / speed, "to": off.move_toward(walk.at, 1.0)})
	if run > 0.3:
		list.append({"clip": "gather", "secs": maxf(minf(run, 1.0) / speed, 0.1), "to": off})
	var to: Vector3 = s["hang"] if s["catch"] else b
	var t := _air(off, to)
	var first: Array = Config.value("d24_moves", "far_first")
	var then: Array = Config.value("d24_moves", "far_then")
	var one: String = first[_tricks % first.size()]
	var two: String = then[_tricks % then.size()]
	_tricks += 1
	# Shares of the way through the air: a trick, a second one, the hands (or the feet) forward.
	var parts: Array = [[one, 0.0, 1.0]]
	if s["catch"]:
		var last := 1.0 - clampf(0.24 / t, 0.1, 0.35)
		parts = [[one, 0.0, last * 0.55], [two, last * 0.55, last], ["grab", last, 1.0]] if t > 1.05 else [[one, 0.0, last], ["grab", last, 1.0]]
	elif t > 0.95:
		parts = [[one, 0.0, 0.5], [two, 0.5, 1.0]]
	for i in parts.size():
		var k0: float = parts[i][1]
		var k1: float = parts[i][2]
		var m := {"clip": parts[i][0], "secs": t * (k1 - k0), "to": D22Parkour.throw(off, to, t, k1), "way": func(k: float) -> Vector3: return D22Parkour.throw(off, to, t, lerpf(k0, k1, k))}
		if i == 0:
			m["cue"] = "dash_whoosh"
		if i < parts.size() - 1 or s["catch"]:
			m["air"] = true               # (no landing at the end of it)
		list.append(m)
	if s["catch"]:
		var hang: Vector3 = s["hang"]
		list.append({"clip": "hang", "secs": 0.14, "to": hang, "cue": "fin_grab"})
		_pull_up(list, hang, s["top"], b, d)
	else:
		list.append_array(walk.parkour._down(b, d, off.y - b.y > 1.2 or off.distance_to(b) > 7.0, str(parts[-1][0])))


func _yaw(d: Vector3) -> float:
	return atan2(-d.x, -d.z)


## He runs up the alley: a foot on the wall opposite, across to the house, hangs at the edge of the roof, and up.
func _tic(s: Dictionary, list: Array) -> void:
	var a: Vector3 = s["a"]
	var d: Vector3 = s["d"]
	var b: Vector3 = s["b"]
	var x := d.cross(Vector3.UP)
	var t := x * signf((b - a).dot(x))      # towards the house he goes up on
	var r := walk.rig
	var right := (b - a).dot(x) > 0.0
	var room := D24Plan.ALLEY / 2 - 0.36
	var first := a + d * 0.95 - t * room + Vector3.UP * 1.0
	var hang := Vector3(b.x, 0, b.z) + d * 0.0
	hang = a + d * (b - a).dot(d) + t * room
	hang.y = b.y - _hand
	list.append({"clip": "towall" if right else "towall_r", "secs": 0.24, "to": first, "cue": "dash_whoosh"})
	list.append({"clip": "wallwall" if right else "wallwall_r", "secs": 0.42, "to": hang, "arc": 0.3, "cue": "pk_step", "each": func(k: float) -> void:
		r.rotation.y = lerp_angle(_yaw(d), _yaw(t), smoothstep(0.45, 1.0, k))})
	var up := Vector3(hang.x, b.y, hang.z)
	list.append({"clip": "mantle", "secs": _f("mantle"), "to": b, "cue": "climb_grunt", "way": func(k: float) -> Vector3:
		return hang.lerp(up, smoothstep(0.1, 0.72, k)) if k < 0.72 else up.lerp(b, smoothstep(0.72, 1.0, k)), "each": func(_k: float) -> void:
		r.rotation.y = _yaw(t)
		walk.facing = t})


## Off the edge at a slant on to the hoarding, along it, and off.
func _wall(s: Dictionary, list: Array) -> void:
	var a: Vector3 = s["a"]
	var b: Vector3 = s["b"]
	var d: Vector3 = s["d"]
	var side: Vector3 = s["s"]
	var right := side.dot(d.cross(Vector3.UP)) > 0.0
	var lean := deg_to_rad(_f("wall_lean")) * (1.0 if right else -1.0)
	var r := walk.rig
	var secs := a.distance_to(b) / _f("wall_speed")
	var seen := [0]
	list.append({"clip": "sprint", "pace": 1.5, "secs": secs, "to": b, "cue": "dash_whoosh",
		"way": func(k: float) -> Vector3:
			var on := smoothstep(0.02, 0.2, k) * (1.0 - smoothstep(0.8, 1.0, k))
			return a.lerp(b, k) + side * 0.93 * on + Vector3.UP * (1.05 * sin(PI * clampf(k * 1.04, 0.0, 1.0))),
		"each": func(k: float) -> void:
			var on := smoothstep(0.02, 0.2, k) * (1.0 - smoothstep(0.8, 1.0, k))
			r.rotation = Vector3(0, _yaw(d), lean * on)
			if on > 0.5 and int(k * secs / 0.24) != seen[0]:
				seen[0] = int(k * secs / 0.24)
				pushed.emit(seen[0] % 2)})
	list.append({"clip": "recover", "secs": 0.26, "to": b + d * minf(walk._room(b, d, 1.6), 1.6), "cue": "pk_land"})


func _bar(s: Dictionary, list: Array) -> void:
	var a: Vector3 = s["a"]
	var b: Vector3 = s["b"]
	var d: Vector3 = s["d"]
	var bar: Vector3 = s["bar"]
	var r := walk.rig
	var hang := func(deg: float) -> Vector3:
		var q := deg_to_rad(deg)
		return bar + (Vector3.DOWN * cos(q) + d * sin(q)) * _hand
	var from: float = -_f("swing_from")
	var to := _f("swing_to")
	var catch: Vector3 = hang.call(from)
	list.append({"clip": "leap", "secs": 0.4, "to": catch, "arc": 0.35, "cue": "dash_whoosh", "each": func(k: float) -> void:
		r.rotation = Vector3(deg_to_rad(from) * smoothstep(0.5, 1.0, k), _yaw(d), 0)})
	list.append({"clip": "hang", "secs": _f("swing_seconds"), "to": hang.call(to), "cue": "fin_grab", "way": func(k: float) -> Vector3:
		return hang.call(lerpf(from, to, 0.5 - 0.5 * cos(PI * minf(k * 0.92, 1.0)))),
		"each": func(k: float) -> void:
		r.rotation = Vector3(deg_to_rad(lerpf(from, to, 0.5 - 0.5 * cos(PI * minf(k * 0.92, 1.0)))), _yaw(d), 0)})
	var off: Vector3 = hang.call(to)
	var t := 0.55
	list.append({"clip": "gainer" if int(done.get("bar", 0)) % 2 else "frontflip", "secs": t, "to": b, "cue": "dash_whoosh", "way": func(k: float) -> Vector3:
		return D22Parkour.throw(off, b, t, k), "each": func(k: float) -> void:
		r.rotation = Vector3(deg_to_rad(to) * (1.0 - smoothstep(0.0, 0.3, k)), _yaw(d), 0)})
	list.append({"clip": "recover", "secs": 0.28, "to": b + d * minf(walk._room(b, d, 1.6), 1.6), "cue": "pk_land"})


func _wire(s: Dictionary, list: Array) -> void:
	var a: Vector3 = s["a"]
	var b: Vector3 = s["b"]
	var d: Vector3 = s["d"]
	var top: Vector3 = s["top"]
	var low: Vector3 = s["low"]
	var r := walk.rig
	var from := top.lerp(low, 0.12) + Vector3.DOWN * (_hand + 0.02)
	var to := top.lerp(low, 0.9) + Vector3.DOWN * (_hand + 0.02)
	var secs := from.distance_to(to) / _f("wire_speed")
	list.append({"clip": "leap", "secs": 0.34, "to": from, "arc": 0.25, "cue": "dash_whoosh"})
	list.append({"clip": "hang", "secs": secs, "to": to, "cue": "sc_nitro_whoosh", "way": func(k: float) -> Vector3:
		return from.lerp(to, k * k * 0.35 + k * 0.65), "each": func(k: float) -> void:
		r.rotation = Vector3(deg_to_rad(14.0) * sin(k * 7.0) * (1.0 - k) + deg_to_rad(12.0) * k, _yaw(d), 0)})
	var on := b
	list.append({"clip": "roll", "secs": 0.55, "to": on + d * minf(walk._room(on, d, 2.0), 2.0), "cue": "pk_roll", "each": func(_k: float) -> void:
		r.rotation = Vector3(0, _yaw(d), 0)})
