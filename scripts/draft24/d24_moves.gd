class_name D24Moves
extends Node
## Draft 24: the ready-made parkour of the town (D24Island.spots). At a sprint straight at one he does it by himself, else
## the blue button does it (D22Walk.set_pieces):
##   tic   in an alley from wall to wall up on the roof
##   wall  along a hoarding beside the gap between two roofs
##   bar   to a bar over the street, a swing, on to the other roof
##   wire  hanging from a high roof down over the streets
## Numbers: [d24_moves].

var walk: D22Walk
var island: D24Island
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
		return {}
	return {"kind": "do", "text": str((Config.value("d24_moves", "texts") as Dictionary)[best["kind"]]), "do": go.bind(best)}


func go(s: Dictionary) -> void:
	var a: Vector3 = s["a"]
	var d: Vector3 = s["d"]
	var list: Array = []
	var run := walk.at.distance_to(a)
	if run > 0.3:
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
	await walk.parkour.play(list, d)
	r.basis = Basis(Vector3.UP, atan2(-walk.facing.x, -walk.facing.z))
	done[s["kind"]] = int(done.get(s["kind"], 0)) + 1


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
	list.append({"clip": "mantle", "secs": _f("mantle"), "to": b, "cue": "grab_grunt", "way": func(k: float) -> Vector3:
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
	list.append({"clip": "sprint", "pace": 1.5, "secs": secs, "to": b, "cue": "dash_whoosh",
		"way": func(k: float) -> Vector3:
			var on := smoothstep(0.02, 0.2, k) * (1.0 - smoothstep(0.8, 1.0, k))
			return a.lerp(b, k) + side * 0.93 * on + Vector3.UP * (1.05 * sin(PI * clampf(k * 1.04, 0.0, 1.0))),
		"each": func(k: float) -> void:
			var on := smoothstep(0.02, 0.2, k) * (1.0 - smoothstep(0.8, 1.0, k))
			r.rotation = Vector3(0, _yaw(d), lean * on)})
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
