class_name D24Treasure
extends Node3D
## Draft 24: the golden token boxes, all over the island at D24Island.hides, worth [d24_treasure] boxes together (5000).
## One that has been opened stays open for good (D22Tokens.once "island_box_<n>"). Close by they glitter and chime.

signal opened(n: int)

var watch: D24Watch
var walk: D22Walk
var boxes: Array[Dictionary] = []     # {at, n, tokens, open, node, lid}
var _look := 0.0
var _chime := 0.0
static var _body: ArrayMesh
static var _lid: ArrayMesh


static func _f(key: String) -> float:
	return float(Config.value("d24_treasure", key))


static func _s(key: String) -> String:
	return str(Config.value("d24_treasure", key))


func begin(w: D24Watch) -> void:
	watch = w
	walk = w.walk
	var worth: Array = Config.value("d24_treasure", "boxes")
	var free: Array[Vector3] = []
	for p in w.island.hides:
		if _good(p) != Vector3.INF:
			free.append(_good(p))
	# Spread out: always the hiding place that is farthest from those already taken.
	var got: Array[Vector3] = []
	var from := w.island.safe_roof
	while got.size() < worth.size() and not free.is_empty():
		var best := free[0]
		var most := -1.0
		for p in free:
			var d := p.distance_to(from) * 0.6
			for q in got:
				d = minf(d, p.distance_to(q))
			if d > most:
				most = d
				best = p
		free.erase(best)
		got.append(best)
	_shapes()
	for i in got.size():
		_lay(i, got[i], int(worth[i]))
		if i % 6 == 5:
			await get_tree().process_frame
	var before := walk.extra
	walk.extra = func() -> Dictionary:
		var a := _offer()
		return a if not a.is_empty() else before.call() if before.is_valid() else {}
	print("[D24Treasure] %d boxes, %d tokens, %d still to find (d24_treasure.gd begin; [d24_treasure] boxes)" % [boxes.size(), total(), left()])


func total() -> int:
	return boxes.reduce(func(s: int, b: Dictionary) -> int: return s + int(b["tokens"]), 0)


func left() -> int:
	return boxes.filter(func(b: Dictionary) -> bool: return not b["open"]).size()


## A place near `p` with floor and room to stand beside it.
func _good(p: Vector3) -> Vector3:
	for k in 24:
		var q := p + Vector3(cos(k * 2.4), 0, sin(k * 2.4)) * k * 0.09
		var y := walk._floor(q + Vector3.UP * 0.4, 0.4, 1.0)
		if y == -INF:
			continue
		q.y = y
		if not walk._fits(q):
			continue
		for a in 8:
			var s := q + Vector3(1.1, 0, 0).rotated(Vector3.UP, TAU * a / 8.0)
			if walk._floor(s, 0.4, 0.4) > -INF and walk._fits(s) and walk._ray(q + Vector3.UP * 0.8, s + Vector3.UP * 0.8).is_empty():
				return q
	return Vector3.INF


static func _shapes() -> void:
	if _body:
		return
	var mats := {"gold": D18Shapes.material(Color(1.0, 0.72, 0.18), 0.28, 0.75, 0.3), "dark": D18Shapes.material(Color(0.5, 0.3, 0.06), 0.4, 0.7, 0.12), "coins": D18Shapes.material(Color(1.0, 0.86, 0.35), 0.25, 0.6, 1.2)}
	var s := D18Shapes.new()
	s.box("gold", Vector3(0.72, 0.36, 0.46), Vector3(0, 0.2, 0))
	for x: float in [-0.3, 0.3]:
		s.box("dark", Vector3(0.06, 0.4, 0.5), Vector3(x, 0.2, 0))
	s.box("coins", Vector3(0.64, 0.03, 0.38), Vector3(0, 0.375, 0))
	for k in 8:
		s.cyl("coins", 0.05, 0.016, Vector3(-0.27 + 0.077 * k, 0.4, -0.08 + 0.16 * (k % 2)), "y" if k % 3 else "x", 8)
	_body = s.mesh(mats)
	var t := D18Shapes.new()
	t.box("gold", Vector3(0.74, 0.1, 0.48), Vector3(0, 0.05, -0.23))
	t.box("dark", Vector3(0.12, 0.13, 0.05), Vector3(0, 0.02, -0.48))
	_lid = t.mesh(mats)


func _lay(i: int, at: Vector3, tokens: int) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = i * 1.7
	add_child(n)
	for e: Array in [[_body, n], [_lid, null]]:
		var m := MeshInstance3D.new()
		m.mesh = e[0]
		m.visibility_range_end = _f("seen")
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if e[1]:
			n.add_child(m)
		else:
			var pin := Node3D.new()
			pin.position = Vector3(0, 0.39, 0.23)
			pin.name = "Lid"
			n.add_child(pin)
			pin.add_child(m)
	var open_ := D22Tokens.has_paid("island_box_%d" % i)
	var lid := n.get_node("Lid") as Node3D
	if open_:
		lid.rotation.x = deg_to_rad(105.0)
	var ring := D22Pistol._ring(0.65, Color(1.0, 0.78, 0.2))
	ring.position.y = 0.03
	ring.visible = not open_
	(ring as GeometryInstance3D).visibility_range_end = _f("seen")
	n.add_child(ring)
	boxes.append({"at": at, "n": i, "tokens": tokens, "open": open_, "node": n, "lid": lid, "ring": ring})


func _offer() -> Dictionary:
	for b in boxes:
		if not b["open"] and (b["at"] as Vector3).distance_to(walk.at) < _f("reach") and not walk.running:
			return {"kind": "do", "text": _s("text"), "do": open.bind(b)}
	return {}


func open(b: Dictionary) -> void:
	if b["open"]:
		return
	b["open"] = true
	(b["ring"] as Node3D).visible = false
	var to := ((b["at"] as Vector3) - walk.at) * Vector3(1, 0, 1)
	if to.length() > 0.1:
		walk._face(to.normalized())
	walk.rig.play("hg/use", 1.6)
	D22Tokens.once("island_box_%d" % b["n"], b["tokens"])
	await get_tree().create_timer(0.3, false).timeout
	AudioCues.play("fin_joint_crack", 0.7)
	(b["lid"] as Node3D).create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(b["lid"], "rotation:x", deg_to_rad(105.0), 0.5)
	await get_tree().create_timer(0.25, false).timeout
	watch.pistol.puff(b["at"] + Vector3.UP * 0.5, Vector3.UP, Color(1.0, 0.8, 0.25), 30, 1.0, 3.2, true)
	AudioCues.play("counter_success", 1.2)
	watch.sniper.say(_s("found") % [b["tokens"], D22Tokens.total(), left()])
	opened.emit(b["n"])
	await get_tree().create_timer(0.3, false).timeout


func _process(delta: float) -> void:
	if walk == null or walk.ui == null:
		return
	_look -= delta
	_chime -= delta
	if _look > 0.0:
		return
	_look = 0.3
	for b in boxes:
		if not b["open"] and _chime <= 0.0 and (b["at"] as Vector3).distance_to(walk.at) < _f("chime"):
			_chime = 2.6
			AudioCues.play("choice_tick", 1.7)
			watch.pistol.puff(b["at"] + Vector3.UP * 0.5, Vector3.UP, Color(1.0, 0.8, 0.25), 6, 0.9, 1.4, true)
