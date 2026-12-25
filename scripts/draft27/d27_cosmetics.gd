class_name D27Cosmetics
extends Node3D
## Draft 27: FUTURE COSMETICS, the costume store at the west end of the road that leads past the third row of houses (the other
## end of the town than JETPACK ROBOTICS; violet beam in the sky, hanger on the map). Four figures show costumes on turning
## pedestals. Nothing can be bought yet: that comes with a later draft, for tokens (D22Tokens); prices and names are ready.
##   build(island)   the house, while the island is built
##   begin           figures, saleswoman, panel (the game waits while it is open)
## Places, costumes, prices, words: [d27_cosmetics]. The figures: [d27_cast] suits show_1 .. show_4.

const MID := Vector3(-146, 0, 38)
const HALF := Vector2(7.0, 8.6)        # x, z
const HIGH := 5.8

var watch: D24Watch
var walk: D22Walk
var place := MID + Vector3(-2.2, 0, 0)
var _figures: Array[D4Rig] = []
var _lights: Array[OmniLight3D] = []
var _seller: D4Rig
var _panel: CanvasLayer
var _money: Label
var _t := 0.0
var _far := false


static func _f(key: String) -> float:
	return float(Config.value("d27_cosmetics", key))


static func _s(key: String) -> String:
	return str(Config.value("d27_cosmetics", key))


static func allowed() -> bool:
	return Config.has_value("d27_cosmetics", "enabled") and bool(Config.value("d27_cosmetics", "enabled")) and D27Cast.on()


## Where the figures stand.
static func _stands() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for e: Vector2 in [Vector2(3.2, -5.4), Vector2(-1.2, -6.2), Vector2(3.2, 5.4), Vector2(-1.2, 6.2)]:
		out.append(MID + Vector3(e.x, 0, e.y))
	return out


# --- the house --------------------------------------------------------------------------------------------------------------------

static func build(i: D24Island) -> void:
	var paint := i._all_paints
	paint["fb"] = Color(0.055, 0.045, 0.075, D24Boxes.PLAIN)
	paint["fw"] = Color(0.62, 0.58, 0.66, D24Boxes.PLAIN)
	paint["fv"] = Color(0.66, 0.2, 1.0, D24Boxes.GLOW)
	paint["fg"] = Color(1.0, 0.66, 0.22, D24Boxes.GLOW)
	var m := MID
	var back := m.x - HALF.x       # (the front looks east)
	var front := m.x + HALF.x
	var z0 := m.z - HALF.y
	var z1 := m.z + HALF.y
	i._palms = i._palms.filter(func(e: Array) -> bool: return not Rect2(back - 5, z0 - 4, HALF.x * 2 + 14, HALF.y * 2 + 8).has_point(Vector2(e[0].x, e[0].z)))
	i._box("fb", Vector3(back, 0, z0), Vector3(front + 2.4, 0.025, z1), "out", false)
	i._box("fb", Vector3(back, 0, z0), Vector3(back + 0.4, HIGH, z1), "out")
	i._box("fb", Vector3(back, 0, z0), Vector3(front - 0.4, HIGH, z0 + 0.4), "out")
	i._box("fb", Vector3(back, 0, z1 - 0.4), Vector3(front - 0.4, HIGH, z1), "out")
	i._box("fb", Vector3(back - 0.3, HIGH, z0 - 0.5), Vector3(front + 1.6, HIGH + 0.4, z1 + 0.5), "out")
	i._box("fw", Vector3(back + 0.8, HIGH + 0.4, z0 + 1.4), Vector3(front - 1.6, HIGH + 0.75, z1 - 1.4), "out")
	# Light along the roof and up the front, in the form of a gate.
	i._box("fv", Vector3(front + 1.6, HIGH + 0.13, z0 - 0.5), Vector3(front + 1.64, HIGH + 0.27, z1 + 0.5), "out", false)
	for z: float in [z0 - 0.54, z1 + 0.5]:
		i._box("fv", Vector3(back - 0.3, HIGH + 0.13, z), Vector3(front + 1.6, HIGH + 0.27, z + 0.04), "out", false)
	for q: float in [-1.0, 1.0]:
		for k in 3:   # three frames, one behind the other: one walks through them
			var x := front + 0.95 - k * 0.75
			var wide := 2.35 + k * 0.28
			i._box("fb", Vector3(x - 0.12, 0, m.z + q * wide - 0.12), Vector3(x + 0.12, 4.0 + k * 0.25, m.z + q * wide + 0.12), "out")
			i._box("fv" if k % 2 == 0 else "fg", Vector3(x - 0.05, 0.05, m.z + q * (wide - 0.13) - 0.02), Vector3(x + 0.05, 4.0 + k * 0.25, m.z + q * (wide - 0.13) + 0.02), "out", false)
		i._box("", Vector3(front - 0.45, 0, minf(q * 3.0, q * 8.4) + m.z), Vector3(front - 0.35, HIGH, maxf(q * 3.0, q * 8.4) + m.z), "")   # (glass: begin)
		i._box("fb", Vector3(front - 0.5, 0, minf(q * 2.9, q * 8.4) + m.z), Vector3(front - 0.3, 0.2, maxf(q * 2.9, q * 8.4) + m.z), "out", false)
		i._box("fb", Vector3(front - 0.5, HIGH - 0.8, minf(q * 2.9, q * 8.4) + m.z), Vector3(front - 0.3, HIGH, maxf(q * 2.9, q * 8.4) + m.z), "out", false)
		# Rails with clothes along the walls.
		var wall := m.z + q * (HALF.y - 0.75)
		i._box("fg", Vector3(m.x - 5.6, 1.72, wall - 0.02), Vector3(m.x - 2.9, 1.76, wall + 0.02), "out", false)
		for k in 11:
			i._out.box(["cloth1", "fw", "cloth3", "fb", "cloth2"][(k * 3 + int(q)) % 5], Vector3(0.05, 0.95 + 0.12 * (k % 3), 0.46), Vector3(m.x - 5.4 + k * 0.24, 1.2 - 0.05 * (k % 3), wall))
		i._box("", Vector3(m.x - 5.7, 0, wall - 0.3), Vector3(m.x - 2.8, 1.8, wall + 0.3), "")
		i._box("fv", Vector3(back + 0.6, 3.4, m.z + q * (HALF.y - 0.42) - 0.02), Vector3(front - 0.8, 3.47, m.z + q * (HALF.y - 0.42) + 0.02), "out", false)
	for k in 3:
		i._box("fb", Vector3(front + 0.83 - k * 0.75, 4.0 + k * 0.25, m.z - 2.47 - k * 0.28), Vector3(front + 1.07 - k * 0.75, 4.24 + k * 0.25, m.z + 2.47 + k * 0.28), "out", false)
		i._box("fv" if k % 2 == 0 else "fg", Vector3(front + 0.9 - k * 0.75, 3.96 + k * 0.25, m.z - 2.35 - k * 0.28), Vector3(front + 1.0 - k * 0.75, 4.0 + k * 0.25, m.z + 2.35 + k * 0.28), "out", false)
	i._box("fb", Vector3(front - 0.5, HIGH - 0.8, m.z - 3.0), Vector3(front - 0.3, HIGH, m.z + 3.0), "out", false)
	# The pedestals, each with a mirror of light behind it.
	for c in _stands():
		var q := signf(c.z - m.z)
		i._out.cyl("fb", 1.05, 0.36, c + Vector3.UP * 0.18, "y", 24)
		i._out.cyl("fg", 1.07, 0.04, c + Vector3.UP * 0.3, "y", 24)
		i._out.cyl("fw", 0.85, 0.05, c + Vector3.UP * 0.385, "y", 24)
		i._box("", c - Vector3(0.8, 0, 0.8), c + Vector3(0.8, 0.41, 0.8), "")
		for s: float in [-0.95, 0.95]:
			i._box("fv", c + Vector3(s - 0.03, 0.0, q * 1.35 - 0.03), c + Vector3(s + 0.03, 2.9, q * 1.35 + 0.03), "out", false)
		i._box("fv", c + Vector3(-0.95, 2.87, q * 1.35 - 0.03), c + Vector3(0.95, 2.93, q * 1.35 + 0.03), "out", false)
	# The counter, the wall behind it, a carpet of light that leads there.
	i._box("fw", Vector3(m.x - 4.2, 0, m.z - 1.7), Vector3(m.x - 3.5, 1.02, m.z + 1.7), "out")
	i._box("fb", Vector3(m.x - 4.35, 1.02, m.z - 1.85), Vector3(m.x - 3.35, 1.08, m.z + 1.85), "out", false)
	i._box("fv", Vector3(m.x - 3.5, 0.22, m.z - 1.5), Vector3(m.x - 3.46, 0.28, m.z + 1.5), "out", false)
	i._box("fg", Vector3(m.x - 3.5, 0.7, m.z - 1.5), Vector3(m.x - 3.46, 0.74, m.z + 1.5), "out", false)
	for z: float in [-1.15, 1.11]:
		i._box("fv", Vector3(m.x - 3.0, 0.026, m.z + z), Vector3(front + 2.2, 0.04, m.z + z + 0.04), "out", false)
	for k in 5:
		i._box("fg" if k == 2 else "fv", Vector3(back + 0.4, 1.0 + 0.2 * absf(k - 2), m.z - 1.6 + k * 0.8 - 0.03), Vector3(back + 0.44, 4.4 - 0.45 * absf(k - 2), m.z - 1.6 + k * 0.8 + 0.03), "out", false)
	for e: Vector2 in [Vector2(2.4, -5.2), Vector2(2.4, 5.2), Vector2(-3.4, 0.0), Vector2(6.6, 0.0)]:
		i._lamp(Vector3(m.x + e.x, HIGH - 0.25, m.z + e.y), 3.4, 0, true)
	i._sheds.append(Rect2(back, z0, HALF.x * 2 - 0.4, HALF.y * 2))
	i.drawn[0]["walls"].append([Rect2(back, z0, HALF.x * 2 - 0.4, HALF.y * 2), true])


func begin(w: D24Watch) -> void:
	watch = w
	walk = w.walk
	var m := MID
	var front := m.x + HALF.x
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.7, 0.45, 0.95, 0.1)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	glass.metallic = 0.6
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	for q: float in [-1.0, 1.0]:
		var pane := BoxMesh.new()
		pane.size = Vector3(0.05, HIGH - 1.0, 5.4)
		_mesh(pane, glass, Vector3(front - 0.4, HIGH / 2 - 0.3, m.z + q * 5.7))
	_sign(_s("sign"), 130, Vector3(front + 1.66, HIGH + 0.95, m.z), Color(0.93, 0.78, 1.0), Color(0.34, 0.02, 0.55), 20, 0.0075)
	_sign(_s("sign_small"), 50, Vector3(front + 1.1, 4.5, m.z), Color(1.0, 0.76, 0.36), Color(0.2, 0.05, 0.0), 6, 0.0055)
	var beam := CylinderMesh.new()
	beam.top_radius = 2.0
	beam.bottom_radius = 0.3
	beam.height = 110.0
	beam.radial_segments = 12
	beam.cap_top = false
	beam.cap_bottom = false
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.albedo_color = Color(0.6, 0.15, 1.0, _f("beam"))
	bm.disable_fog = true
	_mesh(beam, bm, Vector3(m.x - 5.0, HIGH + 55.0, m.z - 5.6))
	for q: float in [-1.0, 1.0]:   # so that the costumes can be seen
		var o := OmniLight3D.new()
		o.position = m + Vector3(3.6, 2.7, q * 2.9)
		o.omni_range = _f("light_range")
		o.light_energy = _f("light")
		o.light_color = Color(1.0, 0.9, 0.84)
		o.light_specular = 0.6
		add_child(o)
		_lights.append(o)
	var at := _stands()
	for k in at.size():
		var r := D4Rig.new()
		r.setup(HumanoidRig.Look.PLAYER, Color.WHITE, false)
		add_child(r)
		D27Cast.suit_up(r, "show_%d" % (k + 1))
		D24Rebel.give(r)
		walk.palace.shape_light(r)
		r.position = at[k] + Vector3.UP * 0.41
		r.rotation.y = -PI / 2
		r.play(["jl/stand", "do/phone", "jl/stand", "do/talk"][k], 0.6)
		_figures.append(r)
		var costume: Array = (Config.value("d27_cosmetics", "costumes") as Array)[k]
		_sign(costume[0], 42, at[k] + Vector3(0.0, 3.12, signf(at[k].z - m.z) * 1.3), Color(1.0, 0.86, 0.55), Color(0.15, 0.05, 0.0), 8, 0.0045, 0.0 if at[k].z < m.z else PI)
		await get_tree().process_frame
	_seller = D4Rig.new()
	_seller.setup(HumanoidRig.Look.PLAYER, Color.WHITE, false)
	add_child(_seller)
	D27Cast.one(_seller, "seller", 0)
	D24Rebel.give(_seller)
	walk.palace.shape_light(_seller)
	_seller.position = m + Vector3(-5.1, 0.2, 0)
	_seller.rotation.y = -PI / 2
	_seller.play("jl/stand", 0.8)
	D27Acting.of(_seller).look = func() -> Vector3: return walk.at + Vector3.UP * 1.6
	_make_panel()
	var before := walk.extra
	walk.extra = func() -> Dictionary:
		var a := _offer()
		return a if not a.is_empty() else before.call() if before.is_valid() else {}
	print("[D27Cosmetics] the store at %s, %d costumes shown, not for sale yet (d27_cosmetics.gd; [d27_cosmetics] costumes)" % [str(MID), _figures.size()])


func _mesh(mesh: Mesh, mat: Material, at: Vector3) -> void:
	var i := MeshInstance3D.new()
	i.mesh = mesh
	i.material_override = mat
	i.position = at
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(i)


func _sign(text: String, size: int, at: Vector3, colour: Color, rim: Color, wide: int, pixel: float, turn := PI / 2) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = pixel
	l.modulate = colour
	l.outline_modulate = rim
	l.outline_size = wide
	l.shaded = false
	l.double_sided = false
	l.rotation.y = turn
	l.position = at
	add_child(l)


func _process(delta: float) -> void:
	if walk == null or _panel == null:
		return
	if is_open() and not get_tree().paused:   # (the pause menu has let the game go on)
		_panel.visible = false
	var far := walk.at.distance_to(MID) > _f("asleep")
	if far != _far:
		_far = far
		for r: D4Rig in _figures + [_seller]:
			D19Street.sleep(r, far)
		for o in _lights:
			o.visible = not far
	if far:
		return
	_t += delta
	for k in _figures.size():
		_figures[k].rotation.y = -PI / 2 + _t * _f("turn") + k * 1.3


func _offer() -> Dictionary:
	if Vector2(walk.at.x - place.x, walk.at.z - place.z).length() < _f("reach") and absf(walk.at.y) < 1.0 and not walk.running and not watch.shootout:
		return {"kind": "do", "text": _s("text"), "do": open}
	return {}


# --- the counter ---------------------------------------------------------------------------------------------------------------------------

func open() -> void:
	AudioCues.play("sc_nitro_end", 1.9)
	_money.text = _s("money") % D22Tokens.total()
	_panel.visible = true
	get_tree().paused = true


func close() -> void:
	_panel.visible = false
	get_tree().paused = false


func is_open() -> bool:
	return _panel != null and _panel.visible


func _make_panel() -> void:
	_panel = CanvasLayer.new()
	_panel.layer = 70
	_panel.visible = false
	_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_panel)
	var dark := ColorRect.new()
	dark.color = Color(0.03, 0.0, 0.05, 0.76)
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(dark)
	var mid := CenterContainer.new()
	mid.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(mid)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 22)
	mid.add_child(v)
	_line(v, _s("sign"), 60, Color(0.9, 0.7, 1.0))
	_money = _line(v, "", 30, Color(1.0, 0.85, 0.4))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 26)
	v.add_child(h)
	for e: Array in Config.value("d27_cosmetics", "costumes"):   # [name, about, price, colour]
		var box := PanelContainer.new()
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.05, 0.03, 0.08, 0.97)
		st.border_color = e[3]
		st.set_border_width_all(3)
		st.corner_radius_top_left = 30
		st.corner_radius_bottom_right = 30
		st.set_content_margin_all(24)
		box.add_theme_stylebox_override("panel", st)
		h.add_child(box)
		var w := VBoxContainer.new()
		w.add_theme_constant_override("separation", 16)
		box.add_child(w)
		_line(w, e[0], 32, (e[3] as Color).lightened(0.35))
		var t := _line(w, e[1], 23, Color(0.88, 0.85, 0.94))
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size = Vector2(290, 130)
		_line(w, _s("price") % int(e[2]), 26, Color(1.0, 0.85, 0.4))
		var b := Button.new()
		b.text = _s("soon")
		b.disabled = true
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 26)
		b.custom_minimum_size = Vector2(290, 80)
		w.add_child(b)
	_line(v, _s("note"), 26, Color(0.9, 0.88, 0.95))
	var x := Button.new()
	x.text = _s("close")
	x.focus_mode = Control.FOCUS_NONE
	x.add_theme_font_size_override("font_size", 32)
	x.custom_minimum_size = Vector2(320, 80)
	x.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	x.pressed.connect(close)
	v.add_child(x)


func _line(on: Node, text: String, size: int, colour: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	on.add_child(l)
	return l


func _exit_tree() -> void:
	if is_open():
		get_tree().paused = false
