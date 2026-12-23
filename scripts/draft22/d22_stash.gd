class_name D22Stash
extends Node3D
## Draft 22: two golden boxes full of tokens, far from the friends and the start. Kiran knows where they
## are: from then on they are marked green on the mini map (D22Map) and close by on the screen too. Going
## there is up to the player. The blue button opens one; the tokens are kept (D22Tokens). Numbers: [d22_stash].

signal opened(number: int)

var watch: D22Watch
var walk: D22Walk
var known := false
var boxes: Array[Dictionary] = []  # {at, level, node, lid, ring, open}


static func _f(key: String) -> float:
	return float(Config.value("d22_stash", key))


static func _s(key: String) -> String:
	return str(Config.value("d22_stash", key))


static func allowed() -> bool:
	return Config.has_value("d22_stash", "enabled") and bool(Config.value("d22_stash", "enabled"))


func begin(w: D22Watch) -> void:
	watch = w
	walk = w.walk
	for e: Array in Config.value("d22_stash", "places"):
		_lay(e[0], int(e[1]))
	var before := walk.extra
	walk.extra = func() -> Dictionary:
		var a := _offer()
		return a if not a.is_empty() else before.call() if before.is_valid() else {}
	print("[D22Stash] at %s (d22_stash.gd; [d22_stash] places)" % str(boxes.map(func(b: Dictionary) -> Vector3: return b["at"])))


## On the free place nearest to `p`, its front to the open side.
func _lay(p: Vector3, l: int) -> void:
	var r := watch.palace.routes
	var at := r.place(l, r.cell(l, p, 10))
	for k in 120:
		var q := p + Vector3(cos(k * 2.4), 0, sin(k * 2.4)) * k * 0.05
		if watch.watch_free(l, q) and not watch._tiny(l, r.cell(l, q, 1)) and _front(l, q) != Vector3.ZERO:
			at = Vector3(q.x, l * D22Plan.STORY, q.z)
			break
	var to := _front(l, at)
	if to == Vector3.ZERO:
		to = Vector3.FORWARD
	var n := Node3D.new()
	n.position = at
	n.rotation.y = atan2(-to.x, -to.z)
	add_child(n)
	var gold := D18Shapes.material(Color(1.0, 0.72, 0.18), 0.28, 0.75, 0.35)
	var dark := D18Shapes.material(Color(0.5, 0.3, 0.06), 0.4, 0.7, 0.12)
	var coins := D18Shapes.material(Color(1.0, 0.86, 0.35), 0.25, 0.6, 1.4)
	var mats := {"gold": gold, "dark": dark, "coins": coins}
	var s := D18Shapes.new()
	s.box("gold", Vector3(0.9, 0.46, 0.56), Vector3(0, 0.25, 0))
	for x: float in [-0.38, 0.0, 0.38]:
		s.box("dark", Vector3(0.07, 0.5, 0.6), Vector3(x, 0.25, 0))
	s.box("dark", Vector3(0.94, 0.06, 0.6), Vector3(0, 0.03, 0))
	s.box("coins", Vector3(0.8, 0.04, 0.46), Vector3(0, 0.475, 0))
	for k in 16:
		s.cyl("coins", 0.055, 0.016, Vector3(-0.33 + 0.094 * (k % 8), 0.505 + 0.012 * (k % 3), -0.1 + 0.2 * (k / 8)), "y" if k % 3 else "x", 10)
	var m := MeshInstance3D.new()
	m.mesh = s.mesh(mats)
	n.add_child(m)
	var lid := Node3D.new()
	lid.position = Vector3(0, 0.49, 0.28)
	n.add_child(lid)
	var t := D18Shapes.new()
	t.box("gold", Vector3(0.92, 0.12, 0.58), Vector3(0, 0.07, -0.28))
	t.box("gold", Vector3(0.92, 0.08, 0.4), Vector3(0, 0.16, -0.28))
	for x: float in [-0.38, 0.0, 0.38]:
		t.box("dark", Vector3(0.07, 0.15, 0.62), Vector3(x, 0.08, -0.28))
	t.box("dark", Vector3(0.14, 0.16, 0.05), Vector3(0, 0.02, -0.59))
	var lm := MeshInstance3D.new()
	lm.mesh = t.mesh(mats)
	lid.add_child(lm)
	var ring := D22Pistol._ring(0.8, Color(0.25, 1.0, 0.4))
	ring.position.y = 0.03
	ring.visible = false
	n.add_child(ring)
	watch._block(l, at, 0.5)
	var body := StaticBody3D.new()
	body.collision_layer = D22Palace.LAYER
	body.collision_mask = 0
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.92, 0.66, 0.6)
	c.shape = b
	c.position.y = 0.33
	body.add_child(c)
	n.add_child(body)
	boxes.append({"at": at, "level": l, "node": n, "lid": lid, "ring": ring, "open": false})


## Where one can stand well before it (ZERO = nowhere): floor and room for two metres.
func _front(l: int, p: Vector3) -> Vector3:
	var best := Vector3.ZERO
	var most := 0.0
	for k in 8:
		var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 8.0)
		var far := 0.0
		while far < 5.0 and watch.watch_free(l, p + d * (far + 0.5)) and walk._floor(p + d * (far + 0.5) + Vector3.UP * 0.1, 0.5, 0.5) > -INF:
			far += 0.5
		if far >= 2.0 and far > most:
			most = far
			best = d
	return best


## Kiran has told him.
func tell() -> void:
	if known:
		return
	known = true
	for b in boxes:
		(b["ring"] as Node3D).visible = not b["open"]
	AudioCues.play(str(Config.value("d22_map", "cue")), 1.2)
	watch.sniper.say(_s("hint_known"))


## Those the map shows.
func marked() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for b in boxes:
		if known and not b["open"]:
			out.append(b["at"])
	return out


func _offer() -> Dictionary:
	for i in boxes.size():
		var b := boxes[i]
		if not b["open"] and b["at"].distance_to(walk.at) < _f("reach") and not walk.running:
			return {"kind": "do", "text": _s("text_open"), "do": _open.bind(i)}
	return {}


func _open(i: int) -> void:
	var b := boxes[i]
	b["open"] = true
	(b["ring"] as Node3D).visible = false
	walk._face((((b["at"] as Vector3) - walk.at) * Vector3(1, 0, 1)).normalized())
	walk.rig.play("hg/use", 1.4)
	await get_tree().create_timer(0.35, false).timeout
	AudioCues.play("fin_joint_crack", 0.7)
	(b["lid"] as Node3D).create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(b["lid"], "rotation:x", deg_to_rad(105.0), 0.6)
	await get_tree().create_timer(0.3, false).timeout
	if watch.pistol:
		watch.pistol.puff(b["at"] + Vector3.UP * 0.6, Vector3.UP, Color(1.0, 0.8, 0.25), 40, 1.1, 3.4, true)
	AudioCues.play("counter_success", 1.2)
	var n := int(_f("tokens"))
	D22Tokens.once("palace_stash_%d" % i, n)
	watch.sniper.say(_s("hint_open") % [n, D22Tokens.total()])
	opened.emit(i)
	await get_tree().create_timer(0.35, false).timeout
