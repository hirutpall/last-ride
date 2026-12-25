class_name D24Blaze
extends Node3D
## Draft 24: the look of the rebels: black leather with flames licking up from hem, cuffs and trouser legs
## (shaders/d24_blaze.gdshader), blood red shirt, black gloves, a black mask with red teeth, embers for eyes, and real small
## flames on shoulders and fists (the cones of D24Fire, always pointing up). Each has something else on his head: spikes, a cap,
## a band with long tails, a hood. Numbers: [d24_rebels].

const UP := [["LeftArm", 0.0], ["RightArm", 0.0], ["LeftHand", 1.0], ["RightHand", 1.0]]

static var _mesh: ArrayMesh
static var _mats := {}

var rig: D4Rig
var _flames: Array = []       # [cone, bone, is it a fist]
var _t := 0.0
var _was: Array[Vector3] = []


static func allowed() -> bool:
	return Config.has_value("d24_rebels", "enabled") and bool(Config.value("d24_rebels", "enabled")) and D19Clothes.on()


static func _f(key: String) -> float:
	var x: Variant = Config.value("d24_rebels", key)
	return float(x[0 if D19Detail.low() else 1]) if x is Array else float(x)


static func wear(r: D4Rig, which: int) -> D24Blaze:
	var b := D24Blaze.new()
	b.name = "Blaze"
	b.rig = r
	r.add_child(b)
	if D27Cast.one(r, "rebels", which, true):  # Draft 27: a real body: flames, mask and headgear are his own
		for q: float in [-1.0, 1.0]:
			var a := r._rest("LeftArm" if q > 0.0 else "RightArm")
			for k in 3:
				b._spike(r.joints["l_shoulder" if q > 0.0 else "r_shoulder"], a + Vector3(signf(a.x) * (k * 0.045 - 0.005), 0.05 - 0.006 * k, 0.0), Vector3(signf(a.x) * 0.25, 1, 0), 0.016, 0.06, _mat("steel"))
	else:
		b._clothes(which)
		b._head(which % 4)
	b._fire()
	return b


## The suit of the game, with one more picture coordinate: how far from the hem.
static func _suit() -> ArrayMesh:
	if _mesh:
		return _mesh
	var from: ArrayMesh = load(D19Clothes.DIR + "suit.res")
	var out := ArrayMesh.new()
	out.blend_shape_mode = from.blend_shape_mode
	for i in from.get_blend_shape_count():
		out.add_blend_shape(from.get_blend_shape_name(i))
	for i in from.get_surface_count():
		var what := from.surface_get_name(i)
		var a := from.surface_get_arrays(i)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var uv := PackedVector2Array()
		uv.resize(v.size())
		for k in v.size():
			var p := v[k]
			if what == "trousers":
				uv[k] = Vector2(atan2(p.x - signf(p.x) * 0.1, p.z) * 0.085, p.y - 0.04)
			elif absf(p.x) > 0.24 and p.y > 1.2:     # a sleeve: from the cuff
				uv[k] = Vector2(atan2(p.y - 1.42, p.z) * 0.065, 0.79 - absf(p.x))
			else:
				uv[k] = Vector2(atan2(p.x, p.z) * 0.17, p.y - 0.895)
		a[Mesh.ARRAY_TEX_UV2] = uv
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, from.surface_get_blend_shape_arrays(i))
		out.surface_set_name(i, what)
	out.custom_aabb = from.get_aabb().grow(0.5)
	_mesh = out
	return out


static func _mat(what: String, which := 0) -> Material:
	var key := what + str(which)
	if _mats.has(key):
		return _mats[key]
	var out: Material
	match what:
		"jacket", "trousers", "lapel", "cloth":
			var s := ShaderMaterial.new()
			s.shader = load("res://shaders/d24_blaze.gdshader")
			s.set_shader_parameter("high", _f("trouser_flames") if what == "trousers" else 0.001 if what == "lapel" else _f("jacket_flames"))
			s.set_shader_parameter("hot", _f("glow"))
			s.set_shader_parameter("low", Config.value("d24_rebels", "flame"))
			s.set_shader_parameter("mid", Config.value("d24_rebels", "red"))
			s.set_shader_parameter("seed", which * 1.37)
			out = s
		"red":
			out = D18Shapes.material(Color(0.42, 0.012, 0.01), 0.7, 0.0, 0.35)
		"black":
			out = D18Shapes.material(Color(0.016, 0.015, 0.018), 0.42)
		"steel":
			out = D18Shapes.material(Color(0.3, 0.28, 0.28), 0.3, 0.9)
		"ember":
			out = D18Shapes.material(Color(1.0, 0.24, 0.03), 0.6, 0.0, _f("eyes"))
	_mats[key] = out
	return out


func _clothes(which: int) -> void:
	D19Clothes.wear(rig, Color.BLACK, Color(0.45, 0.02, 0.02), Color.BLACK, "wool_plain")
	var c := D19Clothes.of(rig)
	var m := _suit()
	c.suit.mesh = m
	for i in m.get_surface_count():
		var what := m.surface_get_name(i)
		c.suit.set_surface_override_material(i, _mat("red") if what == "shirt" else _mat("black") if what == "tie" else _mat(what, which))
	# Black gloves and boots.
	for p in rig._pieces:
		var bone := p.get_parent() as BoneAttachment3D
		if bone and bone.bone_name.trim_prefix(D4Rig.B) in ["LeftHand", "RightHand", "LeftFoot", "RightFoot"] and p != rig.phone:
			p.material_override = _mat("black")
	for side: String in ["Left", "Right"]:       # a red band with studs round the fist
		var wrist := rig._rest(side + "Hand")
		var on: BoneAttachment3D = rig.joints["l_wrist" if side == "Left" else "r_wrist"]
		var out := signf(wrist.x)
		rig._box(on, Vector3(0.03, 0.105, 0.115), wrist + Vector3(out * 0.005, 0, 0), _mat("red"))
		for q: float in [-0.035, 0.0, 0.035]:
			rig._box(on, Vector3(0.025, 0.02, 0.02), wrist + Vector3(out * 0.075, 0.052, q), _mat("steel"))
	for q: float in [-1.0, 1.0]:                   # steel on the shoulders
		var a := rig._rest("LeftArm" if q > 0.0 else "RightArm")
		var on: BoneAttachment3D = rig.joints["l_shoulder" if q > 0.0 else "r_shoulder"]
		for k in 3:
			_spike(on, a + Vector3(signf(a.x) * (0.0 + k * 0.05), 0.075, 0.0), Vector3(signf(a.x) * 0.25, 1, 0), 0.02, 0.07, _mat("steel"))


func _spike(on: Node3D, at: Vector3, up: Vector3, r: float, long: float, mat: Material) -> void:
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = r
	c.height = long
	c.radial_segments = 6
	c.rings = 1
	c.material = mat
	var m := MeshInstance3D.new()
	m.mesh = c
	up = up.normalized()
	var x := up.cross(Vector3.BACK).normalized()
	var t := Transform3D(Basis(x, up, x.cross(up)), at + up * long * 0.45)
	var bone := on as BoneAttachment3D
	m.transform = rig.skeleton.get_bone_global_rest(rig.skeleton.find_bone(bone.bone_name)).affine_inverse() * t
	on.add_child(m)


func _head(which: int) -> void:
	var h: Node3D = rig.joints["head"]
	var at := rig._rest("Head")
	var hy := at.y - 0.02
	var hz := at.z - 0.01
	var black := _mat("black")
	var red := _mat("red")
	# The mask over mouth and nose, with teeth; the eyes glow.
	rig._box(h, Vector3(0.212, 0.115, 0.232), Vector3(0, hy + 0.052, hz + 0.008), black)
	rig._box(h, Vector3(0.07, 0.07, 0.05), Vector3(0, hy + 0.085, hz + 0.135), black)
	for k in 5:
		rig._box(h, Vector3(0.016, 0.034, 0.012), Vector3((k - 2) * 0.034, hy + 0.034, hz + 0.128), _mat("ember") if k % 2 == 0 else red)
	for q: float in [-1.0, 1.0]:
		rig._box(h, Vector3(0.05, 0.022, 0.016), Vector3(q * 0.05, hy + 0.152, hz + 0.119), _mat("ember"))
	# The red scarf of the rebels.
	rig._box(rig.joints["chest"], Vector3(0.25, 0.08, 0.235), rig._rest("Neck") + Vector3(0, 0.005, 0.01), red)
	var top := hy + 0.24
	match which:
		0:      # a comb of spikes, black below, red at the tips
			for k in 6:
				var a := lerpf(0.85, -0.95, k / 5.0)
				var up := Vector3(0, cos(a), sin(a))
				var p := Vector3(0, hy + 0.13, hz) + up * 0.12
				_spike(h, p, up, 0.042, 0.17 + 0.05 * sin(k * 0.62), black)
				_spike(h, p + up * 0.09, up, 0.024, 0.12, _mat("ember") if k % 2 else red)
		1:      # a cap, pulled down
			rig._box(h, Vector3(0.245, 0.1, 0.265), Vector3(0, top - 0.005, hz - 0.005), black)
			rig._box(h, Vector3(0.21, 0.018, 0.12), Vector3(0, top - 0.045, hz + 0.18), black)
			rig._box(h, Vector3(0.25, 0.022, 0.27), Vector3(0, top - 0.045, hz - 0.005), red)
			_spike(h, Vector3(0, top - 0.03, hz + 0.135), Vector3(0, 1, 0.1), 0.03, 0.08, _mat("ember"))
		2:      # a red band, its ends hang down behind
			rig._box(h, Vector3(0.235, 0.05, 0.255), Vector3(0, hy + 0.2, hz), red)
			rig._box(h, Vector3(0.05, 0.05, 0.04), Vector3(0.03, hy + 0.2, hz - 0.145), red)
			for q: float in [0.0, 1.0]:
				rig._box(h, Vector3(0.035, 0.26 + 0.08 * q, 0.012), Vector3(0.012 + q * 0.045, hy + 0.05 - 0.04 * q, hz - 0.15 - q * 0.012), red)
			for k in 4:
				_spike(h, Vector3((k - 1.5) * 0.05, hy + 0.23, hz - 0.02), Vector3((k - 1.5) * 0.3, 1, -0.4), 0.04, 0.12, black)
		3:      # a hood
			rig._box(h, Vector3(0.265, 0.07, 0.28), Vector3(0, top + 0.012, hz - 0.015), black)
			rig._box(h, Vector3(0.265, 0.29, 0.07), Vector3(0, hy + 0.12, hz - 0.13), black)
			for q: float in [-1.0, 1.0]:
				rig._box(h, Vector3(0.03, 0.27, 0.26), Vector3(q * 0.122, hy + 0.13, hz - 0.02), black)
				rig._box(h, Vector3(0.012, 0.25, 0.014), Vector3(q * 0.118, hy + 0.13, hz + 0.114), red)
			rig._box(h, Vector3(0.24, 0.014, 0.014), Vector3(0, hy + 0.255, hz + 0.128), red)


## Real flames.
func _fire() -> void:
	for i in UP.size():
		if D19Detail.low() and i > 1:
			break
		var m := MeshInstance3D.new()
		m.mesh = D24Fire._cone_mesh()
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/d24_booster.gdshader")
		mat.set_shader_parameter("core", Color(1.0, 0.62, 0.2))
		mat.set_shader_parameter("fire", Color(0.95, 0.1, 0.015))
		mat.set_shader_parameter("seed", i * 2.3 + randf() * 5.0)
		mat.set_shader_parameter("power", 0.0)
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.top_level = true
		m.visible = false
		add_child(m)
		_flames.append([m, rig.skeleton.find_bone(D4Rig.B + str(UP[i][0])), float(UP[i][1])])
		_was.append(Vector3.INF)


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var yes := cam != null and rig.is_visible_in_tree() and cam.global_position.distance_to(rig.global_position) < _f("flames_far")
	_t += delta
	var sk := rig.skeleton
	for i in _flames.size():
		var m: MeshInstance3D = _flames[i][0]
		m.visible = yes
		if not yes:
			_was[i] = Vector3.INF
			continue
		var b: Transform3D = sk.global_transform * sk.get_bone_global_pose(_flames[i][1])
		var fist: float = _flames[i][2]
		var at := b.origin + (Vector3.UP * 0.05 if fist == 0.0 else b.basis.y.normalized() * 0.07)
		if _was[i] == Vector3.INF:
			_was[i] = at
		var v := (at - _was[i]) / maxf(delta, 0.001)      # the flame blows behind him
		_was[i] = at
		var up := (Vector3.UP - v.limit_length(9.0) * 0.16).normalized()
		var x := up.cross(Vector3.BACK if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
		var k := 0.8 + 0.25 * sin(_t * 9.0 + i * 2.1) + 0.12 * sin(_t * 23.0 + i)
		var long := _f("flame_long") * k * (0.8 if fist > 0.0 else 1.0)
		var wide := _f("flame_wide") * (0.85 if fist > 0.0 else 1.0)
		m.global_transform = Transform3D(Basis(x * wide, -up * long, x.cross(-up) * wide), at)
		(m.material_override as ShaderMaterial).set_shader_parameter("power", _f("flame_power") * k)
