class_name D24Treasure
extends Node3D
## Draft 24: the golden token boxes, all over the island at D24Island.hides, worth [d24_treasure] boxes together (5000).
## One that has been opened stays open for good (D22Tokens.once "island_box_<n>"). Close by they glitter and chime.
## Draft 28 ([d28_tokens], 15000 together): more small ones in the open ("island_more_<n>"), and big red ones in the hideouts
## of the Mafia ("island_red_<n>"), worth much more.

signal opened(n: int)

var watch: D24Watch
var walk: D22Walk
var boxes: Array[Dictionary] = []     # {at, n, id, red, tokens, open, node, lid}
var _look := 0.0
var _chime := 0.0
static var _body: ArrayMesh
static var _lid: ArrayMesh
static var _red_body: ArrayMesh
static var _red_lid: ArrayMesh


static func _f(key: String) -> float:
	return float(Config.value("d24_treasure", key))


static func _s(key: String) -> String:
	return str(Config.value("d24_treasure", key))


## Every box there is: id -> tokens (D24Save.forget).
static func all_ids() -> Dictionary:
	var out := {}
	var worth: Array = Config.value("d24_treasure", "boxes")
	for i in worth.size():
		out["island_box_%d" % i] = int(worth[i])
	if more_on():
		var open_: Array = Config.value("d28_tokens", "open")
		for i in open_.size():
			out["island_more_%d" % i] = int(open_[i])
		var n := 0
		for y: Array in Config.value("d28_tokens", "yards"):
			for t: Variant in y:
				out["island_red_%d" % n] = int(t)
				n += 1
	return out


static func more_on() -> bool:
	return Config.has_value("d28_tokens", "enabled") and bool(Config.value("d28_tokens", "enabled"))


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
	if more_on():
		await _lay_more(free, got)
	var before := walk.extra
	walk.extra = func() -> Dictionary:
		var a := _offer()
		return a if not a.is_empty() else before.call() if before.is_valid() else {}
	print("[D24Treasure] %d boxes, %d tokens, %d still to find (d24_treasure.gd begin; [d24_treasure] boxes)" % [boxes.size(), total(), left()])


## Draft 28: `free` = the hiding places that are left, `got` = where the old boxes are.
func _lay_more(free: Array[Vector3], got: Array[Vector3]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 28
	var n := 0
	var yards: Array = Config.value("d28_tokens", "yards")
	for y in mini(yards.size(), watch.island.yards.size()):    # deep in the hideout, far from each other
		var r: Rect2 = (watch.island.yards[y]["rect"] as Rect2).grow(-1.5)
		var here: Array[Vector3] = []
		for tries in 70:
			var p := _good(Vector3(rng.randf_range(r.position.x, r.end.x), 0.05, rng.randf_range(r.position.y, r.end.y)))
			if p != Vector3.INF and r.has_point(Vector2(p.x, p.z)):
				here.append(p)
		var mine: Array[Vector3] = []
		for t: Variant in yards[y]:
			var best := _farthest(here, got + mine, Vector3(0, 0, 0))
			if best != Vector3.INF:
				here.erase(best)
				mine.append(best)
				_lay(n, best, int(t), "island_red_%d" % n, true)
			n += 1
		got.append_array(mine)
		await get_tree().process_frame
	var worth: Array = Config.value("d28_tokens", "open")
	if free.size() < worth.size():     # (not enough hiding places: anywhere in the streets)
		for tries in 400:
			var p := _good(Vector3(rng.randf_range(-150, 150), 0.05, rng.randf_range(-125, 125)))
			if p != Vector3.INF and D24Island.share(p.x, p.z) < 0.85:
				free.append(p)
	for i in worth.size():
		var best := _farthest(free, got, watch.island.safe_roof)
		if best == Vector3.INF:
			push_warning("[D24Treasure] no place for box island_more_%d" % i)
			continue
		free.erase(best)
		got.append(best)
		_lay(i, best, int(worth[i]), "island_more_%d" % i)
		if i % 6 == 5:
			await get_tree().process_frame


static func _farthest(from: Array[Vector3], taken: Array[Vector3], start: Vector3) -> Vector3:
	var best := Vector3.INF
	var most := 2.0
	for p in from:
		var d := p.distance_to(start) * 0.6
		for q in taken:
			d = minf(d, p.distance_to(q))
		if d > most:
			most = d
			best = p
	return best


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
	var red := mats.duplicate()
	red["gold"] = D18Shapes.material(Color(0.72, 0.02, 0.015), 0.3, 0.5, 0.35)
	red["dark"] = D18Shapes.material(Color(0.1, 0.01, 0.01), 0.4, 0.6, 0.05)
	_red_body = s.mesh(red)
	_red_lid = t.mesh(red)


func _lay(i: int, at: Vector3, tokens: int, id := "", red := false) -> void:
	if id == "":
		id = "island_box_%d" % i
	var n := Node3D.new()
	n.position = at
	if red:
		n.scale = Vector3.ONE * 1.35
	n.rotation.y = i * 1.7
	add_child(n)
	for e: Array in [[_red_body if red else _body, n], [_red_lid if red else _lid, null]]:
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
	var open_ := D22Tokens.has_paid(id)
	var lid := n.get_node("Lid") as Node3D
	if open_:
		lid.rotation.x = deg_to_rad(105.0)
	var ring := D22Pistol._ring(0.65, Color(1.0, 0.08, 0.04) if red else Color(1.0, 0.78, 0.2))
	ring.position.y = 0.03
	ring.visible = not open_
	(ring as GeometryInstance3D).visibility_range_end = _f("seen")
	n.add_child(ring)
	boxes.append({"at": at, "n": i, "id": id, "red": red, "tokens": tokens, "open": open_, "node": n, "lid": lid, "ring": ring})


func _offer() -> Dictionary:
	for b in boxes:
		if not b["open"] and (b["at"] as Vector3).distance_to(walk.at) < _f("reach") and not walk.run_on:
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
	D22Tokens.once(b["id"], b["tokens"])
	await get_tree().create_timer(0.3, false).timeout
	AudioCues.play("fin_joint_crack", 0.7)
	(b["lid"] as Node3D).create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(b["lid"], "rotation:x", deg_to_rad(105.0), 0.5)
	await get_tree().create_timer(0.25, false).timeout
	_glitter(b["at"], 60 if b["red"] else 30, 1.0, 3.2)
	AudioCues.play("counter_success", 1.2)
	watch.sniper.say(_s("found") % [b["tokens"], D22Tokens.total(), left()])
	opened.emit(b["n"])
	await get_tree().create_timer(0.3, false).timeout


func _glitter(at: Vector3, n: int, life: float, speed: float) -> void:
	if watch.pistol:
		watch.pistol.puff(at + Vector3.UP * 0.5, Vector3.UP, Color(1.0, 0.8, 0.25), n, life, speed, true)
		return
	var e := CPUParticles3D.new()      # (Gauhati: no pistol, no sparks of its own)
	var m := SphereMesh.new()
	m.radius = 0.02
	m.height = 0.04
	m.radial_segments = 6
	m.rings = 3
	m.material = D18Shapes.material(Color(1.0, 0.8, 0.25), 0.3, 0.0, 2.5)
	e.mesh = m
	e.amount = n
	e.lifetime = life
	e.one_shot = true
	e.explosiveness = 0.9
	e.direction = Vector3.UP
	e.spread = 50.0
	e.initial_velocity_min = speed * 0.4
	e.initial_velocity_max = speed
	e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(e)
	e.position = at + Vector3.UP * 0.5
	e.finished.connect(e.queue_free)
	e.emitting = true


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
			_glitter(b["at"], 6, 0.9, 1.4)
