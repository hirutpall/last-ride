class_name D22Wounds
extends Node
## Draft 22: what bullets leave on a guard: a hole in the head and blood that spills out of it, on the body a soaked, dripping
## stain round every hit; a pool under the dead. Drawn over skin and cloth (shaders/d22_wound.gdshader), glued to the bone.
## Set off by D22Pistol.strike, D22Rush._bang, D22Story._shoot. Only with GORE and "Blood and gore" on and never for
## under 18 (GoreSettings.blood_on). Numbers: [d22_wounds]. The same body always has at most MOST wounds.
##   D22Wounds.hit(rig, "head", world_point, way)

const MOST := 8
const JOINTS := {
	"head": "head", "chest": "chest", "belly": "spine", "l_shoulder": "l_shoulder", "r_shoulder": "r_shoulder",
	"l_arm": "l_elbow", "r_arm": "r_elbow", "l_leg": "l_knee", "r_leg": "r_knee",
}

static var pace := 1.0        # D22Env: the world is slowed, his blood not so much
static var _pools: Array[MeshInstance3D] = []

var rig: D4Rig
var wounds: Array[Dictionary] = []  # {joint, local (its place on the bone), info, age, head}
var _mat: ShaderMaterial
var _worn: Array[MeshInstance3D] = []


static func _f(key: String) -> float:
	return float(Config.value("d22_wounds", key))


static func allowed() -> bool:
	return Config.has_value("d22_wounds", "enabled") and bool(Config.value("d22_wounds", "enabled")) and GoreSettings.blood_on() and GoreSettings.on("blood")


static func of(r: D4Rig) -> D22Wounds:
	return r.get_node_or_null("Wounds") as D22Wounds


## A bullet hit `r` there (world), flying `way`.
static func hit(r: D4Rig, area: String, at: Vector3, way: Vector3) -> void:
	if r == null or not allowed():
		return
	var w := of(r)
	if w == null:
		w = D22Wounds.new()
		w.name = "Wounds"
		w.rig = r
		r.add_child(w)
	w._add(area, at, way.normalized())


## D22Env: the hole exactly there (world), the blood shoots out `spray` for a moment.
static func jet(r: D4Rig, at: Vector3, spray: Vector3) -> void:
	hit(r, "head", at, -spray)
	var w := of(r) if r and allowed() else null
	if w == null or w.wounds.is_empty():
		return
	var bone: Node3D = w.rig.joints["head"]
	var own := Transform3D(Basis.looking_at(spray, Vector3.UP if absf(spray.y) < 0.9 else Vector3.RIGHT), at)
	w.wounds[-1]["local"] = bone.global_transform.affine_inverse() * own
	w._show()
	if not GoreSettings.on("blood_drops"):
		return
	for i in 2:
		var e := w._drops(int(_f("jet")), 0.55, spray, 9.0 if i == 0 else 26.0, 1.4 if i == 0 else 0.5, 2.9 if i == 0 else 1.6, false)
		e.scale_amount_min = 0.35
		e.scale_amount_max = 0.85
		bone.add_child(e)
		e.global_transform = Transform3D(Basis(), at)
		w.get_tree().create_timer(_f("jet_seconds") * (1.0 if i == 0 else 1.6), false).timeout.connect(func() -> void:
			if is_instance_valid(e):
				e.emitting = false)
		w.get_tree().create_timer(_f("jet_seconds") * 1.6 + 1.2, false).timeout.connect(func() -> void:
			if is_instance_valid(e):
				e.queue_free())


## Clean again (he starts anew).
static func clear(r: D4Rig) -> void:
	var w := of(r) if r else null
	if w:
		w.wounds.clear()
		for m in w._worn:
			if is_instance_valid(m) and m.material_overlay == w._mat:
				m.material_overlay = null
		w._worn.clear()


## After something else has used the overlay (D22Instinct).
static func again(r: D4Rig) -> void:
	var w := of(r) if r else null
	if w:
		for m in w._worn:
			if is_instance_valid(m):
				m.material_overlay = w._mat


func _init() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/d22_wound.gdshader")
	_mat.set_shader_parameter("blood", Config.value("d22_wounds", "colour"))


func _ready() -> void:
	rig.skeleton.skeleton_updated.connect(_show)


func _add(area: String, at: Vector3, way: Vector3) -> void:
	var head := area == "head"
	var bone: Node3D = rig.joints[JOINTS.get(area, "chest")]
	if head:  # somewhere on the forehead or cheek, as seen by the bullet
		at = bone.global_transform * (D28Head.forehead() if D28Head.real(rig) else Vector3(0, D4Rig.HEAD.y * randf_range(0.5, 0.75) - 0.02, -0.01))
		at += way.cross(Vector3.UP).normalized() * randf_range(-0.045, 0.045)
	var up := Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT
	var own := Transform3D(Basis.looking_at(-way, up), at)  # (z = the way of the bullet)
	wounds.append({"joint": bone, "local": bone.global_transform.affine_inverse() * own, "age": 0.0, "head": head,
		"soak": _f("head_blood" if head else "body_blood") * randf_range(0.8, 1.2), "hole": _f("hole") * (1.0 if head else 0.75), "seed": randf() * 40.0})
	if wounds.size() > MOST:
		wounds.pop_front()
	_wear(head)
	_show()
	if head and GoreSettings.on("blood_drops"):
		_spill(bone, own, way)


## Which pieces are drawn a second time with the blood on them: only those near a wound.
func _wear(head: bool) -> void:
	var real := D28Head.real(rig)   # Draft 28: one skin over all bones, or a head and a suit
	var skins: Array = real.skins() if real else []
	for n: Node in rig.skeleton.find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		if m.layers == 0 or m in _worn or m.material_override is ShaderMaterial or m is D19Blob or m.name == "Pistol":
			continue
		var b := m.get_parent()
		while b and not b is BoneAttachment3D and b != rig.skeleton:
			b = b.get_parent()
		var on_head: bool = b is BoneAttachment3D and str(b.bone_name).ends_with("Head")
		if b is BoneAttachment3D and (str(b.bone_name).contains("Hand") or on_head != head):
			continue
		if head and not on_head and not m in skins:
			continue
		_worn.append(m)
		if m.material_overlay == null:
			m.material_overlay = _mat


func _process(delta: float) -> void:
	for w in wounds:
		w["age"] += delta


func _show() -> void:
	if wounds.is_empty():
		return
	var into: Array = []
	var info := PackedVector4Array()
	for w in wounds:
		into.append(Projection((w["joint"] as Node3D).global_transform * (w["local"] as Transform3D)).inverse())
		var run := clampf(float(w["age"]) / _f("run_seconds"), 0.02, 0.99)
		info.append(Vector4(w["soak"], w["hole"], run + (1.0 if w["head"] else 0.0), w["seed"]))
	for i in range(wounds.size(), MOST):
		into.append(Projection())
		info.append(Vector4.ZERO)
	_mat.set_shader_parameter("count", wounds.size())
	_mat.set_shader_parameter("into", into)
	_mat.set_shader_parameter("info", info)


## Out of the hole: a burst behind him, then it pours for a moment.
func _spill(bone: Node3D, own: Transform3D, way: Vector3) -> void:
	var a := _drops(int(_f("burst")), 0.55, way, 28.0, 1.2, 3.4, true)
	bone.add_child(a)
	a.global_transform = Transform3D(Basis(), own.origin + way * 0.1)
	var b := _drops(int(_f("pour")), 0.6, (-way + Vector3.UP * 0.2).normalized(), 9.0, 0.25, 0.6, false)
	bone.add_child(b)
	b.global_transform = Transform3D(Basis(), own.origin - way * 0.11)
	await get_tree().create_timer(_f("pour_seconds"), false).timeout
	if is_instance_valid(b):
		b.emitting = false
	await get_tree().create_timer(1.2, false).timeout
	for e: Node in [a, b]:
		if is_instance_valid(e):
			e.queue_free()


func _drops(n: int, life: float, way: Vector3, spread: float, slow: float, fast: float, once: bool) -> CPUParticles3D:
	var e := CPUParticles3D.new()
	var m := SphereMesh.new()
	m.radius = 0.011
	m.height = 0.03
	m.radial_segments = 5
	m.rings = 2
	var s := StandardMaterial3D.new()
	s.albedo_color = Config.value("d22_wounds", "colour")
	s.roughness = 0.25
	m.material = s
	e.mesh = m
	e.amount = maxi(n, 1)
	e.lifetime = life
	e.one_shot = once
	e.explosiveness = 1.0 if once else 0.0
	e.local_coords = false
	e.direction = way
	e.spread = spread
	e.initial_velocity_min = slow
	e.initial_velocity_max = fast
	e.gravity = Vector3(0, -9.8, 0)
	e.scale_amount_min = 0.5
	e.scale_amount_max = 1.3
	e.speed_scale = pace
	e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return e


## Dead: when he lies there, a pool spreads under his head (or his chest).
static func pool(g: D22Sentry, after: float) -> void:
	if g.rig == null or of(g.rig) == null or _f("pool") <= 0.0:
		return
	await g.get_tree().create_timer(after, false).timeout
	if not is_instance_valid(g) or g.rig == null or g.alive() or of(g.rig) == null or not allowed():
		return
	var m := _under(g.rig, g.watch)
	if m:
		g.set_meta("pool", m)


## Under Player 1 (D22Dodge).
static func pool_under(r: D4Rig, watch: D22Watch, after: float) -> void:
	if of(r) == null or _f("pool") <= 0.0 or not allowed():
		return
	await watch.get_tree().create_timer(after, false).timeout
	if is_instance_valid(r) and is_instance_valid(watch):
		var m := _under(r, watch)
		if m:
			r.set_meta("pool", m)


static func _under(r: D4Rig, watch: D22Watch) -> MeshInstance3D:
	var w := of(r)
	if w == null or w.wounds.is_empty():
		return null
	var head := w.wounds.any(func(e: Dictionary) -> bool: return e["head"])
	var p := watch.to_local((r.joints["head" if head else "chest"] as Node3D).global_position)
	var floor_ := watch.ray(p + Vector3.UP * 0.3, p + Vector3.DOWN * 1.5)
	if floor_.is_empty() or floor_["normal"].y < 0.8:
		return null
	var m := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2.ONE * 2.0 * _f("pool") * randf_range(0.8, 1.2)
	m.mesh = q
	var s := ShaderMaterial.new()
	s.shader = load("res://shaders/d22_blood_pool.gdshader")
	s.set_shader_parameter("blood", Config.value("d22_wounds", "pool_colour"))
	s.set_shader_parameter("seed", randf() * 40.0)
	m.material_override = s
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visibility_range_end = 45.0
	watch.add_child(m)
	m.position = floor_["position"] + Vector3.UP * (0.026 + 0.001 * (_pools.size() % 4))
	m.rotation.y = randf() * TAU
	_pools = _pools.filter(func(e: Variant) -> bool: return is_instance_valid(e))
	_pools.append(m)
	while _pools.size() > int(_f("pools")):
		(_pools.pop_front() as Node).queue_free()
	m.create_tween().tween_method(func(k: float) -> void: s.set_shader_parameter("grown", k), 0.1, 1.0, _f("pool_seconds")).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	return m
