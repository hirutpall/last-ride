class_name D37Rim
extends RefCounted
## Over the low wall at the edge of a roof, also where it goes deep down behind it (before, D22Walk knew nothing to do there: he stood at the wall and
## the button was empty): a hand on it and over, he hangs at its edge, slides down the front of the house, lets go and rolls. By himself at RUN, else
## with the button. `offer` looks whether it goes (D22Walk._find_action and _automatic, when nothing else is there), `go` does it. Only in the towns
## (island, port, Gauhati). Deeper than `most` he stays up. Numbers: [d37_rim].

const UP := Vector3.UP
static var why := ""      # tests


static func f(key: String) -> float:
	return float(Config.value("d37_rim", key))


static func on(w: D22Walk) -> bool:
	return w.palace.town and Config.has_value("d37_rim", "enabled") and bool(Config.value("d37_rim", "enabled"))


static func offer(w: D22Walk) -> Dictionary:
	if not on(w) or w.at.y < 2.0:
		return {}
	# Where does the floor end, and which way does the front of the house look there?
	var d := w.facing
	var edge := INF
	for i in range(1, int(f("near") / 0.1) + 1):
		var y := w._floor(w.at + d * i * 0.1, f("high") + 0.05, 0.6)
		if y == -INF:
			if not w._ray(w.at + UP * (f("high") + 0.05), w.at + UP * (f("high") + 0.05) + d * i * 0.1).is_empty():
				why = "a wall"
				return {}
			edge = i * 0.1
			break
	why = "no edge"
	if edge == INF:
		return {}
	why = "no front"
	var out := w.at + d * (edge + 0.5) - UP * 0.3
	var h := w._ray(out, out - d * 1.2)
	if h.is_empty() or absf(h["normal"].y) > 0.1:
		return {}
	var n := Vector3(h["normal"].x, 0, h["normal"].z).normalized()
	if n.dot(d) < 0.6:
		return {}
	var x := n.cross(UP)
	for aside: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6]:      # (beside a balcony, an awning, a hoist)
		var p := Vector3(h["position"].x, w.at.y, h["position"].z) + x * aside
		var a := _here(w, p, n)
		if not a.is_empty():
			return a
	return {}


## From the edge at `p` straight down?
static func _here(w: D22Walk, p: Vector3, n: Vector3) -> Dictionary:
	var top := -INF
	for deep: float in [0.05, 0.15, 0.28]:
		top = maxf(top, w._floor(p - n * deep, f("high") + 0.05, 0.6))
	why = "no rim"
	if top == -INF:
		return {}
	var off := D24Moves._f("up_off")
	var hang := p + n * off
	hang.y = top - D19Moves.reach(w.rig)
	var land := p + n * (off + 0.35)
	var y := w._floor(Vector3(land.x, top, land.z), 0.0, f("most") + 1.0)
	why = "too deep"
	if y == -INF or top - y > f("most"):
		return {}
	land.y = y
	why = "no room"
	if hang.y < y + 0.2 or not w._fits(hang) or not w._fits(land) or not w._fits(Vector3(hang.x, top + 0.05, hang.z)):
		return {}
	var isle := w.palace as D24Island
	for j: Dictionary in isle.juts if isle else []:
		if (j["out"] as Vector3).dot(n) > 0.9 and absf((j["p"] - p).dot(n)) < 0.6 and absf((j["p"] - p).dot(n.cross(UP))) < float(j["half"]) + 0.38 and j["high"] < top:
			return {}
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = w._shape
	q.collision_mask = D22Palace.LAYER
	q.transform.origin = Vector3(hang.x, top + D22Walk.TALL / 2 + 0.1, hang.z)
	q.motion = UP * (y - top)
	if w.get_world_3d().direct_space_state.cast_motion(q)[0] < 1.0:
		return {}
	var a := {"top": top, "wall": p, "n": n, "hang": hang, "land": land}
	return {"kind": "do", "text": str(Config.value("d22_walk", "text_over" if top > w.at.y + 0.3 else "text_drop")), "at": Vector3(p.x, top, p.z), "do": go.bind(w, a)}


static func go(w: D22Walk, a: Dictionary) -> void:
	var n: Vector3 = a["n"]
	var top: float = a["top"]
	var wall: Vector3 = a["wall"]
	var hang: Vector3 = a["hang"]
	var land: Vector3 = a["land"]
	var r := w.rig
	var over := Vector3(wall.x, top - 0.3, wall.z) + n * 0.1
	var yaw := atan2(-n.x, -n.z)
	# The camera goes to that side of him where it has room (behind him is the house), and back behind him when he rolls.
	var x := n.cross(UP)
	var side := 1.0 if w._ray(hang + UP, hang + UP - x * 4.0 + n * 1.5).is_empty() else -1.0
	var before := w.yaw
	var turned := yaw + side * deg_to_rad(f("camera"))
	var look := func(k: float) -> void:
		r.rotation = Vector3(0, yaw + PI * k, 0)
		w.yaw = lerp_angle(w.yaw, turned, 0.13)
	var list: Array = [
		{"clip": "vault", "secs": 0.36, "to": over, "cue": "hit_cloth", "air": true},
		{"clip": "grab", "secs": 0.34, "to": hang, "cue": "fin_grab", "air": true, "each": look},
		{"clip": "hang", "secs": 0.14, "to": hang, "air": true, "each": func(_k: float) -> void: look.call(1.0)}]
	var low := Vector3(hang.x, minf(land.y + f("let_go"), hang.y), hang.z)
	if hang.y - low.y > 0.2:
		var from := hang
		list.append({"clip": "hang", "secs": (hang.y - low.y) / f("speed"), "to": low, "cue": "dash_whoosh", "air": true, "way": func(k: float) -> Vector3: return from.lerp(low, k * (0.55 + 0.45 * k)), "each": func(_k: float) -> void: look.call(1.0)})
	list.append({"clip": "fall", "secs": maxf(sqrt(2.0 * (low.y - land.y) / D22Parkour.PULL) * 0.8, 0.12), "to": land, "each": func(k: float) -> void: look.call(1.0 - k), "way": func(k: float) -> Vector3: return Vector3(lerpf(low.x, land.x, k), lerpf(low.y, land.y, k * k), lerpf(low.z, land.z, k))})
	list.append_array(w.parkour._down(land, n, top - land.y > 5.0, "vault"))
	list[-1]["each"] = func(k: float) -> void: w.yaw = lerp_angle(turned, before, smoothstep(0.0, 1.0, k))
	await w.parkour.play(list, n)
	w.yaw = before
	r.rotation = Vector3(0, yaw, 0)
	w._fall_from = -INF
