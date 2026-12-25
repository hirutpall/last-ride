class_name D24Shops
extends Node3D
## Draft 24: the medical shops (green cross, on the map too): for tokens there are medkits and bullets. The game waits while
## the counter is open. Blocks that have one, and prices: [d24_shops].

signal bought(what: String)

var watch: D24Watch
var walk: D22Walk
var nurse: D24Nurse
var places: Array[Vector3] = []
var _panel: CanvasLayer
var _money: Label
var _buy: Array[Button] = []


static func _f(key: String) -> float:
	return float(Config.value("d24_shops", key))


static func _s(key: String) -> String:
	return str(Config.value("d24_shops", key))


func begin(w: D24Watch, people: D24People) -> void:
	watch = w
	walk = w.walk
	nurse = w.sniper
	var used := {}
	var n := 0
	for b: int in Config.value("d24_shops", "blocks"):
		for s: Array in w.island.stands:
			if int(s[2]) == b and not used.has(s):
				used[s] = true
				await _open_one(s[0], s[1], people, n)
				n += 1
				break
		if not w.island.stands.any(func(s: Array) -> bool: return int(s[2]) == b):   # no market there: a shop in the house in the middle
			var side: Array = D24Island._sides(D24Plan.plot(b, 1, 2))[2]
			await _open_one(side[0], side[1], people, n, true)
			n += 1
	_make_panel()
	var before := walk.extra
	walk.extra = func() -> Dictionary:
		var a := _offer()
		return a if not a.is_empty() else before.call() if before.is_valid() else {}
	print("[D24Shops] %d medical shops (d24_shops.gd; [d24_shops] blocks)" % places.size())


func _open_one(m: Vector3, out: Vector3, people: D24People, n: int, alone := false) -> void:
	var side := out.cross(Vector3.UP)
	(watch.palace as D24Island).juts.append({"p": m, "out": out, "half": 1.95, "low": 0.0, "high": 4.1, "deep": 0.95, "step": false})
	var b := D24Boxes.new()
	b.paint = w_paint()
	var turn := Basis(Vector3.UP, atan2(-out.x, -out.z))
	b.box("white", Vector3(3.0, 0.8, 0.14), m + Vector3.UP * 2.85 + out * 0.2, turn)
	for x: float in [-1.15, 1.15]:
		b.box("cross", Vector3(0.5, 0.16, 0.05), m + side * x + Vector3.UP * 2.85 + out * 0.3, turn)
		b.box("cross", Vector3(0.16, 0.5, 0.05), m + side * x + Vector3.UP * 2.85 + out * 0.3, turn)
	if alone:
		b.box("inside", Vector3(2.9, 2.3, 0.1), m + Vector3.UP * 1.25 + out * 0.06, turn)
		for y: float in [1.1, 1.6, 2.1]:
			b.box("wood", Vector3(2.7, 0.04, 0.3), m + Vector3.UP * y + out * 0.2, turn)
			for k in 11:
				b.box(["white", "cross2", "wood", "blue"][(k * 7 + int(y * 10)) % 4], Vector3(0.16, 0.14 + 0.04 * (k % 4), 0.2), m + side * (-1.2 + k * 0.24) + Vector3.UP * (y + 0.1) + out * 0.2, turn)
	b.box("cross", Vector3(0.1, 0.9, 0.3), m + side * 1.75 + Vector3.UP * 3.6 + out * 0.55, turn)
	b.box("cross", Vector3(0.1, 0.3, 0.9), m + side * 1.75 + Vector3.UP * 3.6 + out * 0.55, turn)
	b.box("white", Vector3(2.3, 0.9, 0.5), m + Vector3.UP * 0.45 + out * 0.62, turn)
	for k in 7:
		b.box("cross" if k % 3 == 0 else "white", Vector3(0.2, 0.12 + 0.05 * (k % 2), 0.14), m + side * (-0.9 + k * 0.3) + Vector3.UP * 0.99 + out * 0.6, turn)
	var mesh := MeshInstance3D.new()
	mesh.mesh = b.mesh({"town": D24Models.material()})
	mesh.layers = 1 | 4
	add_child(mesh)
	var l := Label3D.new()
	l.text = _s("sign")
	l.font_size = 60
	l.pixel_size = 0.006
	l.modulate = Color(0.05, 0.3, 0.14)
	l.outline_size = 0
	l.position = m + Vector3.UP * 2.85 + out * 0.29
	l.rotation.y = atan2(out.x, out.z)
	add_child(l)
	var body := StaticBody3D.new()
	body.collision_layer = D22Palace.LAYER
	body.collision_mask = 0
	var c := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.3, 0.9, 0.5)
	c.shape = shape
	body.add_child(c)
	body.transform = Transform3D(turn, m + Vector3.UP * 0.45 + out * 0.62)
	add_child(body)
	var keeper := people.body(20 + n)
	D22Doings.give(keeper)
	keeper.reparent(self, false)
	keeper.position = m + out * 0.24
	keeper.rotation = Vector3(0, atan2(-out.x, -out.z), 0)
	D19Street.sleep(keeper, false)  # (awake: else his arms stay stretched out)
	keeper.play("do/talk" if n % 2 else "idle", 0.7)
	places.append(m + out * 1.35)
	await get_tree().process_frame


static func w_paint() -> Dictionary:
	return {"white": Color(0.62, 0.66, 0.62, D24Boxes.PLAIN), "cross": Color(0.15, 0.95, 0.4, D24Boxes.GLOW), "cross2": Color(0.12, 0.4, 0.24, D24Boxes.PLAIN), "blue": Color(0.16, 0.26, 0.42, D24Boxes.PLAIN), "wood": Color(0.3, 0.2, 0.12, D24Boxes.WOOD), "inside": Color(0.62, 0.42, 0.22, D24Boxes.GLOW)}


func _offer() -> Dictionary:
	for p in places:
		if p.distance_to(walk.at) < _f("reach") and not walk.running:
			if watch.shootout:
				return {}
			return {"kind": "do", "text": _s("text"), "do": open}
	return {}


func nearest() -> Vector3:
	var best := Vector3.INF
	for p in places:
		if best == Vector3.INF or p.distance_to(walk.at) < best.distance_to(walk.at):
			best = p
	return best


# --- the counter -----------------------------------------------------------------------------------------------------------

func open() -> void:
	AudioCues.play("shop_door", 1.0)
	_fill()
	_panel.visible = true
	get_tree().paused = true


func close() -> void:
	_panel.visible = false
	get_tree().paused = false


func is_open() -> bool:
	return _panel != null and _panel.visible


func buy(what: String) -> bool:
	var price := int(_f("price_" + what))
	if what == "medkit" and nurse.medkits >= int(_f("most")):
		_money.text = _s("full")
		return false
	if not D22Tokens.spend(price):
		AudioCues.play("reply_timeout", 1.0)
		_money.text = _s("poor") % D22Tokens.total()
		return false
	if what == "medkit":
		nurse.medkits += 1
		D24Save.put("medkits", nurse.medkits)
		nurse.used.emit()
	else:
		watch.pistol.gain(int(_f("bullets")))
	AudioCues.play("counter_success", 1.3)
	_fill()
	bought.emit(what)
	return true


func _fill() -> void:
	_money.text = _s("money") % [D22Tokens.total(), nurse.medkits]


func _make_panel() -> void:
	_panel = CanvasLayer.new()
	_panel.layer = 70
	_panel.visible = false
	_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_panel)
	var dark := ColorRect.new()
	dark.color = Color(0, 0, 0, 0.55)
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(dark)
	var mid := CenterContainer.new()
	mid.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(mid)
	var box := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.05, 0.08, 0.07, 0.97)
	st.border_color = Color(0.15, 0.8, 0.4)
	st.set_border_width_all(3)
	st.set_corner_radius_all(14)
	st.set_content_margin_all(34)
	box.add_theme_stylebox_override("panel", st)
	mid.add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	box.add_child(v)
	for e: Array in [[_s("title"), 44], ["", 28]]:
		var l := Label.new()
		l.text = e[0]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", e[1])
		v.add_child(l)
		_money = l
	for e: Array in [["medkit", _s("item_medkit") % int(_f("price_medkit"))], ["bullets", _s("item_bullets") % [int(_f("bullets")), int(_f("price_bullets"))]], ["", _s("close")]]:
		var b := Button.new()
		b.text = e[1]
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(620, 92)
		b.add_theme_font_size_override("font_size", 32)
		b.pressed.connect(close if e[0] == "" else buy.bind(e[0]))
		v.add_child(b)
		_buy.append(b)


func _process(_delta: float) -> void:
	if is_open() and not get_tree().paused:   # (the pause menu has let the game go on)
		_panel.visible = false


func _exit_tree() -> void:
	if is_open():
		get_tree().paused = false
