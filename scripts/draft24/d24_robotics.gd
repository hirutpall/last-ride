class_name D24Robotics
extends Node3D
## Draft 24: JETPACK ROBOTICS, the futuristic store at the east end of the road past the safe house (light beam in the sky, icon on the
## map). For tokens: JETPACK and ADVANCED JETPACK, Draft 28: the LASER KATANA, and one trial of each jetpack; what is bought stays for ever (D24Save "jets"), WEAR changes over.
##   build(island)   the house, while the island is built (walls that are really there)
##   begin           what moves in it, the robot at the counter, the panel (as D24Shops: the game waits while it is open)
## Places, prices, words: [d24_robotics].

signal bought(kind: String)

const MID := Vector3(144, 0, -7)
const HALF := Vector2(7.2, 9.0)        # x, z
const HIGH := 6.4

var watch: D24Watch
var walk: D22Walk
var jet: D24Jet
var place := MID + Vector3(2.4, 0, 0)
var frame := Transform3D()     # where the house stands (Draft 29: in Gauhati turned and moved; the island: as it is built)
var _spin: Array[Node3D] = []
var _dummy: D4Rig
var _dummy_fire: D24Fire
var _bot: Node3D
var _arms: Array[Node3D] = []
var _panel: CanvasLayer
var _money: Label
var _buttons := {}
var _tries := {}              # Draft 28: kind -> TRY IT
var _t := 0.0
var _far := false


static func _f(key: String) -> float:
	return float(Config.value("d24_robotics", key))


static func _s(key: String) -> String:
	return str(Config.value("d24_robotics", key))


static func allowed() -> bool:
	return Config.has_value("d24_robotics", "enabled") and bool(Config.value("d24_robotics", "enabled"))


static func price(kind: String) -> int:
	return int(_f("price_" + kind))


# --- the house --------------------------------------------------------------------------------------------------------------------

static func build(i: D24Island) -> void:
	var paint := i._all_paints
	paint["jw"] = Color(0.6, 0.65, 0.7, D24Boxes.PLAIN)
	paint["jd"] = Color(0.07, 0.08, 0.1, D24Boxes.PLAIN)
	paint["jc"] = Color(0.12, 0.75, 1.0, D24Boxes.GLOW)
	paint["jo"] = Color(1.0, 0.42, 0.08, D24Boxes.GLOW)
	var m := MID
	var x0 := m.x - HALF.x
	var x1 := m.x + HALF.x
	var z0 := m.z - HALF.y
	var z1 := m.z + HALF.y
	i._palms = i._palms.filter(func(e: Array) -> bool: return not Rect2(x0 - 9, z0 - 4, HALF.x * 2 + 14, HALF.y * 2 + 8).has_point(Vector2(e[0].x, e[0].z)))
	i._box("jd", Vector3(x0 - 2.4, 0, z0), Vector3(x1, 0.025, z1), "out", false)
	i._box("jw", Vector3(x1 - 0.4, 0, z0), Vector3(x1, HIGH, z1), "out")
	i._box("jw", Vector3(x0 + 1.0, 0, z0), Vector3(x1, HIGH, z0 + 0.4), "out")
	i._box("jw", Vector3(x0 + 1.0, 0, z1 - 0.4), Vector3(x1, HIGH, z1), "out")
	i._box("jd", Vector3(x0 - 2.2, HIGH, z0 - 0.6), Vector3(x1 + 0.4, HIGH + 0.45, z1 + 0.6), "out")
	i._box("jw", Vector3(x0 + 2.5, HIGH + 0.45, z0 + 1.5), Vector3(x1 - 0.4, HIGH + 0.9, z1 - 1.5), "out")
	# Light along the edges.
	i._box("jc", Vector3(x0 - 2.24, HIGH + 0.16, z0 - 0.6), Vector3(x0 - 2.2, HIGH + 0.28, z1 + 0.6), "out", false)
	for z: float in [z0 - 0.64, z1 + 0.6]:
		i._box("jc", Vector3(x0 - 2.2, HIGH + 0.16, z), Vector3(x1 + 0.4, HIGH + 0.28, z + 0.04), "out", false)
	for z: float in [z0 - 0.04, z1]:
		for k in 5:
			i._box("jc" if k % 2 else "jw", Vector3(x0 + 2.0 + k * 2.6, 0.3, z), Vector3(x0 + 2.12 + k * 2.6, HIGH - 0.3, z + 0.04), "out", false)
	for z: float in [z0 + 0.42, z1 - 0.46]:
		i._box("jc", Vector3(x0 + 1.4, 3.0, z), Vector3(x1 - 0.6, 3.08, z + 0.04), "out", false)
		i._box("jd", Vector3(x0 + 1.4, 0.0, z - 0.02), Vector3(x1 - 0.6, 1.1, z + 0.06), "out", false)
	i._box("jd", Vector3(x1 - 0.46, 1.2, m.z - 5.0), Vector3(x1 - 0.4, 4.6, m.z + 5.0), "out", false)
	for k in 4:
		i._box("jc", Vector3(x1 - 0.5, 1.5 + k * 0.75, m.z - 4.6 + k * 0.5), Vector3(x1 - 0.46, 1.54 + k * 0.75, m.z + 4.6 - k * 0.9), "out", false)
	for z: float in [m.z - 6.0, m.z - 2.0, m.z + 2.0, m.z + 6.0]:
		i._box("jc", Vector3(x0 + 0.5, HIGH - 0.06, z - 0.06), Vector3(x1 - 1.0, HIGH - 0.02, z + 0.06), "out", false)
	# The leaning pillars at the front, and the way in between them.
	for q: float in [-1.0, 1.0]:
		var lean := Basis(Vector3.BACK, 0.2)
		for z: float in [3.1, 8.4]:
			i._out.box("jw", Vector3(0.5, HIGH + 0.2, 0.35), Vector3(x0 - 0.7, HIGH / 2, m.z + q * z), lean)
			i._out.box("jo", Vector3(0.06, HIGH - 1.0, 0.1), Vector3(x0 - 0.97, HIGH / 2, m.z + q * z), lean)
			i._box("", Vector3(x0 - 1.4, 0, m.z + q * z - 0.2), Vector3(x0 + 0.1, HIGH, m.z + q * z + 0.2), "")
		i._box("", Vector3(x0 + 0.95, 0, m.z + q * 3.1), Vector3(x0 + 1.05, HIGH, m.z + q * 8.8), "")    # (glass: _glass)
		i._box("jd", Vector3(x0 + 0.9, 0, m.z + q * 3.0), Vector3(x0 + 1.1, 0.16, m.z + q * 8.8), "out", false)
		i._box("jd", Vector3(x0 + 0.9, HIGH - 0.9, m.z + q * 3.0), Vector3(x0 + 1.1, HIGH, m.z + q * 8.8), "out", false)
		# Pedestals.
		var c := Vector3(m.x - 1.6, 0, m.z + q * 5.6)
		i._out.cyl("jd", 1.25, 0.5, c + Vector3.UP * 0.25, "y", 24)
		i._out.cyl("jc", 1.27, 0.05, c + Vector3.UP * 0.42, "y", 24)
		i._out.cyl("jw", 1.05, 0.06, c + Vector3.UP * 0.53, "y", 24)
		i._box("", c - Vector3(0.95, 0, 0.95), c + Vector3(0.95, 0.55, 0.95), "")
	i._box("jd", Vector3(x0 + 0.9, HIGH - 0.9, m.z - 3.0), Vector3(x0 + 1.1, HIGH, m.z + 3.0), "out", false)
	# The counter.
	i._box("jw", Vector3(m.x + 3.6, 0, m.z - 1.9), Vector3(m.x + 4.4, 1.02, m.z + 1.9), "out")
	i._box("jd", Vector3(m.x + 3.45, 1.02, m.z - 2.05), Vector3(m.x + 4.55, 1.08, m.z + 2.05), "out", false)
	i._box("jc", Vector3(m.x + 3.56, 0.2, m.z - 1.7), Vector3(m.x + 3.6, 0.26, m.z + 1.7), "out", false)
	i._box("jo", Vector3(m.x + 3.56, 0.7, m.z - 1.7), Vector3(m.x + 3.6, 0.74, m.z + 1.7), "out", false)
	# The landing place on the roof.
	var top := HIGH + 0.91
	for k in 28:
		var a := TAU * k / 28.0
		i._out.box("jc" if k % 2 else "jo", Vector3(0.12, 0.02, 0.6), m + Vector3(1.0 + cos(a) * 3.6, top, sin(a) * 3.6), Basis(Vector3.UP, -a))
	i._box("jw", m + Vector3(0.2, top - 0.01, -1.0), m + Vector3(0.5, top + 0.01, 1.0), "out", false)
	i._box("jw", m + Vector3(1.5, top - 0.01, -1.0), m + Vector3(1.8, top + 0.01, 1.0), "out", false)
	i._box("jw", m + Vector3(0.5, top - 0.01, -0.15), m + Vector3(1.5, top + 0.01, 0.15), "out", false)
	for z: float in [m.z - 5.6, m.z, m.z + 5.6]:
		i._lamp(Vector3(m.x - 1.4, HIGH - 0.25, z), 3.5, 0, true)
	i._lamp(Vector3(x0 - 1.4, HIGH - 0.25, m.z), 3.2, 0, true)
	i._sheds.append(Rect2(x0 + 1, z0, HALF.x * 2 - 1, HALF.y * 2))
	i.drawn[0]["walls"].append([Rect2(x0 + 1, z0, HALF.x * 2 - 1, HALF.y * 2), true])


## Player 1 as seen from the house.
func _he() -> Vector3:
	return frame.affine_inverse() * walk.at


func begin(w: D24Watch, j: D24Jet, there := Transform3D()) -> void:
	frame = there
	transform = there
	watch = w
	walk = w.walk
	jet = j
	var m := MID
	var x0 := m.x - HALF.x
	# Glass, the name, the beam.
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.3, 0.75, 0.95, 0.13)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	glass.metallic = 0.6
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	for q: float in [-1.0, 1.0]:
		_mesh_box(Vector3(0.05, HIGH - 1.0, 5.7), Vector3(x0 + 1.0, HIGH / 2 - 0.4, m.z + q * 5.95), glass)
	for e: Array in [[_s("sign"), 150, HIGH - 0.45, Color(0.75, 0.97, 1.0), x0 + 0.86], [_s("sign_small"), 52, HIGH - 1.35, Color(1.0, 0.6, 0.2), x0 + 0.86]]:
		var l := Label3D.new()
		l.text = e[0]
		l.font_size = e[1]
		l.pixel_size = 0.0055
		l.modulate = e[3]
		l.outline_modulate = Color(0.0, 0.25, 0.5)
		l.outline_size = 16 if e[1] > 100 else 6
		l.shaded = false
		l.double_sided = false
		l.rotation.y = -PI / 2
		l.position = Vector3(e[4], e[2], m.z)
		add_child(l)
	var roof := Label3D.new()      # to be read from afar and from the air
	roof.text = _s("sign")
	roof.double_sided = false
	roof.font_size = 200
	roof.pixel_size = 0.0085
	roof.modulate = Color(0.55, 0.92, 1.0)
	roof.outline_modulate = Color(0.0, 0.2, 0.45)
	roof.outline_size = 22
	roof.rotation.y = -PI / 2
	roof.position = Vector3(x0 - 1.4, HIGH + 1.35, m.z)
	add_child(roof)
	var beam := CylinderMesh.new()
	beam.top_radius = 2.2
	beam.bottom_radius = 0.35
	beam.height = 110.0
	beam.radial_segments = 12
	beam.cap_top = false
	beam.cap_bottom = false
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.albedo_color = Color(0.15, 0.7, 1.0, _f("beam"))
	bm.disable_fog = true
	bm.no_depth_test = false
	beam.material = bm
	var bi := MeshInstance3D.new()
	bi.mesh = beam
	bi.position = Vector3(m.x + 5.4, HIGH + 55.0, m.z + 6.0)
	bi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bi)
	# On the pedestals: the big one turning, a figure with the advanced one floating on its fire.
	var p := MeshInstance3D.new()
	p.mesh = D24JetModels.pack_mesh()
	p.scale = Vector3.ONE * 1.9
	p.position = Vector3(m.x - 1.6, 1.85, m.z - 5.6)
	add_child(p)
	_spin.append(p)
	_dummy = D4Rig.new()
	_dummy.setup(HumanoidRig.Look.PLAYER, Color(0.1, 0.11, 0.13), false, Color(0.06, 0.065, 0.075))
	add_child(_dummy)
	D27Cast.one(_dummy, "dummy", 0)  # Draft 27: a real body
	_dummy.in_air = true
	D24JetPoses.give(_dummy)
	D24JetModels.on(_dummy, "advanced")
	walk.palace.shape_light(_dummy)
	_dummy.position = Vector3(m.x - 1.6, 1.0, m.z + 5.6)
	_dummy.play("jet/hover")
	_dummy_fire = D24Fire.new()
	_dummy_fire.top_level = true
	add_child(_dummy_fire)
	_dummy_fire.make(_dummy, true, null)
	_dummy_fire.power = 0.35
	await get_tree().process_frame
	_make_bot()
	for q: float in [-1.0, 1.0]:
		_make_arm(Vector3(m.x + 4.6, 0, m.z + q * 6.4), q)
	_make_panel()
	var before := walk.extra
	walk.extra = func() -> Dictionary:
		var a := _offer()
		return a if not a.is_empty() else before.call() if before.is_valid() else {}
	print("[D24Robotics] the store at %s, he owns %s (d24_robotics.gd; [d24_robotics] price_pack, price_advanced)" % [str(MID), str(D24Jet.owned())])


func _mesh_box(size: Vector3, at: Vector3, mat: Material, on: Node3D = self) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	var m := MeshInstance3D.new()
	m.mesh = b
	m.material_override = mat
	m.position = at
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(m)
	return m


## He serves: white shell, one blue eye band, floats behind the counter.
func _make_bot() -> void:
	var s := D18Shapes.new()
	s.cyl("dark", 0.2, 0.1, Vector3(0, 0.45, 0), "y", 20, 0.08)
	s.cyl("glow", 0.14, 0.03, Vector3(0, 0.4, 0), "y", 20)
	s.cyl("shell", 0.24, 0.5, Vector3(0, 0.78, 0), "y", 20, 0.3)
	s.cyl("shell", 0.3, 0.16, Vector3(0, 1.1, 0), "y", 20, 0.12)
	s.box("dark", Vector3(0.28, 0.16, 0.05), Vector3(0, 0.95, 0.25))
	s.cyl("glow", 0.045, 0.02, Vector3(0, 0.95, 0.285), "z", 16)
	s.cyl("dark", 0.05, 0.1, Vector3(0, 1.2, 0), "y", 12)
	s.ball("shell", 0.2, Vector3(0, 1.4, 0), 18)
	s.box("dark", Vector3(0.33, 0.12, 0.12), Vector3(0, 1.42, 0.13))
	s.box("glow", Vector3(0.26, 0.035, 0.02), Vector3(0, 1.43, 0.195))
	for x: float in [-1.0, 1.0]:
		s.ball("dark", 0.075, Vector3(x * 0.33, 1.05, 0), 12)
		s.cyl("shell", 0.05, 0.3, Vector3(x * 0.36, 0.88, 0.06), "y", 12)
		s.cyl("dark", 0.04, 0.28, Vector3(x * 0.34, 0.76, 0.2), "z", 12)
		s.box("shell", Vector3(0.07, 0.05, 0.1), Vector3(x * 0.34, 0.76, 0.37))
		s.cyl("dark", 0.05, 0.03, Vector3(x * 0.2, 1.42, 0), "x", 12)
	_bot = MeshInstance3D.new()
	(_bot as MeshInstance3D).mesh = s.mesh(D24JetModels._mats(Color(0.2, 0.8, 1.0)))
	_bot.position = Vector3(MID.x + 5.4, 0.1, MID.z)
	_bot.rotation.y = -PI / 2
	add_child(_bot)


## An arm that builds at something in the corner.
func _make_arm(at: Vector3, side: float) -> void:
	var mats := D24JetModels._mats(Color(1.0, 0.45, 0.1))
	var parts: Array = []
	var on: Node3D = self
	for e: Array in [[Vector3(0.3, 0.9, 0.3), 0.9], [Vector3(0.16, 1.1, 0.16), 1.1], [Vector3(0.12, 0.8, 0.12), 0.8]]:
		var n := Node3D.new()
		var s := D18Shapes.new()
		s.box("shell" if parts.size() != 1 else "red", e[0], Vector3(0, e[1] / 2, 0))
		s.ball("dark", 0.16 - parts.size() * 0.03, Vector3(0, e[1], 0), 12)
		if parts.size() == 2:
			s.box("dark", Vector3(0.04, 0.2, 0.05), Vector3(0.06, e[1] + 0.12, 0))
			s.box("dark", Vector3(0.04, 0.2, 0.05), Vector3(-0.06, e[1] + 0.12, 0))
			s.box("glow", Vector3(0.03, 0.05, 0.03), Vector3(0, e[1] + 0.12, 0))
		var m := MeshInstance3D.new()
		m.mesh = s.mesh(mats)
		n.add_child(m)
		n.position = at if parts.is_empty() else Vector3(0, parts[-1][1], 0)
		on.add_child(n)
		on = n
		parts.append([n, e[1]])
	(parts[0][0] as Node3D).rotation.y = PI / 2 * side
	_arms.append_array([parts[0][0], parts[1][0], parts[2][0]])


func _process(delta: float) -> void:
	if walk == null:
		return
	if is_open() and not get_tree().paused:   # (the pause menu has let the game go on)
		_panel.visible = false
	var far := _he().distance_to(MID) > _f("asleep")
	if far != _far:
		_far = far
		_dummy.visible = not far
		_dummy.anim.active = not far
		_dummy_fire.power = 0.0 if far else 0.35
	if far:
		return
	_t += delta
	_spin[0].rotation.y = _t * 0.7
	_spin[0].position.y = 1.85 + 0.06 * sin(_t * 1.7)
	_dummy.position.y = 1.0 + 0.07 * sin(_t * 1.3)
	_dummy.rotation.y = -PI / 2 * -1.0 + 0.35 * sin(_t * 0.5)
	_dummy_fire.power = 0.32 + 0.06 * sin(_t * 5.0)
	_bot.position.y = 0.1 + 0.04 * sin(_t * 2.1)
	var to := _he() - _bot.position
	if Vector2(to.x, to.z).length() < 12.0:
		_bot.rotation.y = lerp_angle(_bot.rotation.y, atan2(to.x, to.z), 1.0 - exp(-3.0 * delta))
	for i in _arms.size():
		var k := i % 3
		if k == 0:
			_arms[i].rotation.y += 0.25 * cos(_t * 0.6 + i) * delta
		else:
			_arms[i].rotation.x = (0.7 if k == 1 else 1.1) + 0.3 * sin(_t * (0.8 + 0.3 * k) + i)


func _offer() -> Dictionary:
	var he := _he()
	if Vector2(he.x - place.x, he.z - place.z).length() < _f("reach") and absf(walk.at.y) < 1.0 and not walk.run_on and not watch.shootout:
		return {"kind": "do", "text": _s("text"), "do": open}
	return {}


# --- the counter ---------------------------------------------------------------------------------------------------------------------------

func open() -> void:
	AudioCues.play("sc_nitro_end", 1.6)
	_fill()
	_panel.visible = true
	get_tree().paused = true


func close() -> void:
	_panel.visible = false
	get_tree().paused = false


func is_open() -> bool:
	return _panel != null and _panel.visible


## Buys it, or puts on what he has already.
func press(kind: String) -> bool:
	if kind == "katana":
		return _press_katana()
	if kind.begins_with("super_"):
		return _press_super(kind)
	var has := D24Jet.owned()
	if not kind in has:
		if not D22Tokens.spend(price(kind)):
			AudioCues.play("reply_timeout", 1.0)
			_money.text = _s("poor") % [price(kind) - D22Tokens.total(), D22Tokens.total()]
			return false
		has = has.duplicate()
		has.append(kind)
		D24Save.put("jets", has)
		AudioCues.play("counter_success", 0.9)
		jet.wear(kind)
		_fill()
		_money.text = _s("yours") % _s("name_" + kind)
		bought.emit(kind)
		print("[D24Robotics] bought %s for %d (d24_robotics.gd press; [d24_robotics] price_%s)" % [kind, price(kind), kind])
		return true
	AudioCues.play("cloth_change", 1.1)
	jet.wear("" if jet.kind == kind else kind)
	_fill()
	return true


## Draft 28: the LASER KATANA (D28Katana): bought once, his for ever.
func _press_katana() -> bool:
	if D28Katana.owned():
		return false
	if not D22Tokens.spend(price("katana")):
		AudioCues.play("reply_timeout", 1.0)
		_money.text = _s("poor") % [price("katana") - D22Tokens.total(), D22Tokens.total()]
		return false
	D24Save.put("katana", true)
	if watch.katana:
		watch.katana.look_again()
	AudioCues.play("counter_success", 0.9)
	AudioCues.play("blade_take", 1.4)
	_fill()
	_money.text = D28Katana.s("yours")
	bought.emit("katana")
	print("[D24Robotics] bought the katana for %d (d24_robotics.gd _press_katana; [d24_robotics] price_katana)" % price("katana"))
	return true


## Draft 35: SUPER SPRINT (D35Sprint) and SUPER CAR (D35Car): bought once, his for ever, their round buttons appear at once.
func _press_super(kind: String) -> bool:
	if bool(D24Save.value(kind, false)):
		return false
	if not D22Tokens.spend(price(kind)):
		AudioCues.play("reply_timeout", 1.0)
		_money.text = _s("poor") % [price(kind) - D22Tokens.total(), D22Tokens.total()]
		return false
	D24Save.put(kind, true)
	if walk.super_:
		walk.super_.look_again()
	if watch.garage and watch.garage.super_:
		watch.garage.super_.look_again()
	AudioCues.play("counter_success", 0.9)
	AudioCues.play("sc_nitro_end", 1.2)
	_fill()
	_money.text = _s("yours_" + kind)
	bought.emit(kind)
	print("[D24Robotics] bought %s for %d (d24_robotics.gd _press_super; [d24_robotics] price_%s)" % [kind, price(kind), kind])
	return true


## Draft 28: one flight of 40 seconds without buying it (D24Jet.try_out; the clock runs from the first take-off).
func try_it(kind: String) -> bool:
	if not jet.try_out(kind):
		AudioCues.play("reply_timeout", 1.0)
		return false
	AudioCues.play("cloth_change", 1.1)
	_fill()
	_money.text = str(Config.value("d28_jet", "trial_yours")) % _s("name_" + kind)
	return true


func _fill() -> void:
	_money.text = _s("money") % D22Tokens.total()
	if _buttons.has("katana"):
		var k: Button = _buttons["katana"]
		k.text = D28Katana.s("owned") if D28Katana.owned() else _s("buy") % price("katana")
		k.disabled = D28Katana.owned()
	for kind: String in ["super_sprint", "super_car"]:
		if _buttons.has(kind):
			var o := bool(D24Save.value(kind, false))
			(_buttons[kind] as Button).text = D28Katana.s("owned") if o else _s("buy") % price(kind)
			(_buttons[kind] as Button).disabled = o
	for kind: String in _tries:
		var b: Button = _tries[kind]
		var gone := D24Jet.tried(kind) or jet.trial == kind
		b.modulate.a = 0.0 if kind in D24Jet.owned() else 1.0
		b.disabled = gone or kind in D24Jet.owned()
		b.text = str(Config.value("d28_jet", "trial_used" if gone else "trial_try"))
	for kind: String in ["pack", "advanced"]:
		var b: Button = _buttons[kind]
		b.text = _s("take_off") if jet.kind == kind and jet.trial == "" else _s("wear") if kind in D24Jet.owned() else _s("buy") % price(kind)


func _make_panel() -> void:
	_panel = CanvasLayer.new()
	_panel.layer = 70
	_panel.visible = false
	_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_panel)
	var dark := ColorRect.new()
	dark.color = Color(0, 0.02, 0.05, 0.72)
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(dark)
	var mid := CenterContainer.new()
	mid.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(mid)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 22)
	mid.add_child(v)
	_line(v, _s("sign"), 60, Color(0.6, 0.95, 1.0))
	_money = _line(v, "", 30, Color(1.0, 0.85, 0.4))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 28)
	v.add_child(h)
	var kinds := ["pack", "advanced"]
	if D28Katana.allowed():
		kinds.append("katana")
	if D35Sprint.allowed():
		kinds.append("super_sprint")
	if D35Car.allowed():
		kinds.append("super_car")
	var wide := 520.0 if kinds.size() == 2 else 470.0 if kinds.size() == 3 else (1840.0 - 16.0 * (kinds.size() - 1)) / kinds.size() - 38.0
	var many := kinds.size() > 3
	if many:
		h.add_theme_constant_override("separation", 16)
	for kind: String in kinds:
		var c := Color(1.0, 0.5, 0.15) if kind == "pack" else Color(0.2, 0.8, 1.0) if kind == "advanced" else Color(0.35, 0.55, 1.0) if kind == "super_sprint" else Color(1.0, 0.78, 0.2) if kind == "super_car" else Color(1.0, 0.2, 0.25)
		var box := PanelContainer.new()
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.03, 0.05, 0.08, 0.97)
		st.border_color = c
		st.set_border_width_all(3)
		st.corner_radius_top_left = 34
		st.corner_radius_bottom_right = 34
		st.set_content_margin_all(32 if wide > 500.0 else 19 if many else 26)
		box.add_theme_stylebox_override("panel", st)
		h.add_child(box)
		var w := VBoxContainer.new()
		w.add_theme_constant_override("separation", 20)
		box.add_child(w)
		_line(w, _s("name_" + kind), 42 if wide > 500.0 else 27 if many else 38, c)
		var t := _line(w, _s("about_pack_city" if kind == "pack" and walk.palace is D29City else "about_" + kind), 22 if many else 25, Color(0.85, 0.9, 0.95))
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size = Vector2(wide, 290 if many else 190)
		var b := _press_button(w, 24 if many else 34, press.bind(kind))
		b.custom_minimum_size = Vector2(wide, 100)
		_buttons[kind] = b
		if D24Jet.trials():
			var y := _press_button(w, 20 if many else 28, try_it.bind(kind) if kind in ["pack", "advanced"] else Callable(self, "_fill"))
			y.custom_minimum_size = Vector2(wide, 74)
			if not kind in ["pack", "advanced"]:     # (only so that they all are equally high)
				y.modulate.a = 0.0
				y.disabled = true
			else:
				_tries[kind] = y
	var low := HBoxContainer.new()
	low.alignment = BoxContainer.ALIGNMENT_CENTER
	low.add_theme_constant_override("separation", 40)
	v.add_child(low)
	if int(_f("test_tokens")) > 0:
		var b := _press_button(low, 24, func() -> void:
			D22Tokens.add(int(_f("test_tokens")))
			_fill())
		b.text = _s("test") % int(_f("test_tokens"))
		b.custom_minimum_size = Vector2(420, 80)
	var x := _press_button(low, 32, close)
	x.text = _s("close")
	x.custom_minimum_size = Vector2(320, 80)


func _line(on: Node, text: String, size: int, colour: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	on.add_child(l)
	return l


func _press_button(on: Node, size: int, what: Callable) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", size)
	b.pressed.connect(what)
	on.add_child(b)
	return b


func _exit_tree() -> void:
	if is_open():
		get_tree().paused = false
