class_name D27People
extends RefCounted
## Draft 27, step 6: the people of the street are real men and women in everyday clothes
## ([d27_real] people = false: the figures from before). Eight models, every one in several
## colours ([d27_people] looks). They stand on the old skeleton with bones of their own length:
## every move of the game stays as it is.
##   D27People.dress(rig, 3)            # D19Street.body (street, yard, the reckless auto's customer)
##   D27People.dress(rig, 3, "island")  # D24People: who belongs on the island
##   D27People.rain(0..1)               # D27Road.rain: their clothes get wet
## Meshes and pictures: people_make.py (blender_real), scripts/tools/make_people_meshes.gd.
## Material: shaders/d27_person(_low).gdshader, loose hair, brows and moustaches: d27_strands.gdshader.

const DIR := "res://assets/models/people/person_%d%s.res"
const PICS := "res://assets/textures/people/person_%d_%s%s.res"
const B := D4Rig.B

static var _skins := {}
static var _stuff: Array[WeakRef] = []
static var _wet := 0.0


static func on() -> bool:
	return D27Real.on("people") and ResourceLoader.exists(DIR % [0, ""])


static func _c(key: String) -> Variant:
	return Config.value("d27_people", key)


## The figure `r` becomes person number `i` of the list `where` ("street", "island").
static func dress(r: D4Rig, i: int, where := "street") -> void:
	var looks: Array = _c(where)
	var look: Array = looks[i % looks.size()]  # [model, first cloth, second cloth, border, hair, skin, size]
	var end := "_low" if D19Detail.low() else ""
	var mesh: ArrayMesh = load(DIR % [look[0], end])
	D25Hero._take_off(r)
	_bones(r, mesh)
	_soles(r)
	var mi := MeshInstance3D.new()
	mi.name = "Person"
	mi.mesh = mesh
	mi.extra_cull_margin = 0.5
	r.skeleton.add_child(mi)
	mi.skeleton = NodePath("..")
	mi.skin = _skin(r, mesh, look[0])
	for s in mesh.get_surface_count():
		mi.set_surface_override_material(s, _body(look, end) if mesh.surface_get_name(s) == "body" else _hair(look[4]))
	if D19Detail.value("street_shadows") < 0.5:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.scale = Vector3.ONE * float(look[6])
	r.set_meta("person", look[0])
	_steps(r, look[0] in (_c("small_steps") as Array))


## The boxes of the old body go. Small unseen ones stay at the soles, and at what touches the
## ground in a fall: D4Rig keeps the lowest of them on the ground.
static func _soles(r: D4Rig) -> void:
	for p: MeshInstance3D in r._pieces.duplicate():
		if p != r.phone:
			r._pieces.erase(p)
			p.queue_free()
	var foot := r._rest("LeftFoot")
	var toe := r._rest("LeftToeBase")
	for s: float in [1.0, -1.0]:
		var side := "l" if s > 0.0 else "r"
		_spot(r, side + "_ankle", Vector3(foot.x * s, 0.006, foot.z - 0.03), 0.012)
		r._attach("LeftToeBase" if s > 0.0 else "RightToeBase", side + "_toe")
		_spot(r, side + "_toe", Vector3(toe.x * s, 0.006, toe.z + 0.01), 0.012)
		_spot(r, side + "_wrist", r._rest("LeftHand") * Vector3(s, 1, 1), 0.06)
	_spot(r, "hips", r._rest("Hips"), 0.2)
	_spot(r, "chest", r._rest("Spine2"), 0.2)
	_spot(r, "head", r._rest("Head") + Vector3(0, 0.1, 0), 0.17)


static func _spot(r: D4Rig, joint: String, at: Vector3, size: float) -> void:
	r._box(r.joints[joint], Vector3.ONE * size, at, null).layers = 0


## Quieter colours: the picture of the sun and the sky makes them stronger.
static func _quiet(c: Color) -> Color:
	var g := c.get_luminance()
	return c.lerp(Color(g, g, g), float(_c("mute")))


static func rain(t: float) -> void:
	_wet = t
	for w in _stuff:
		var m := w.get_ref() as ShaderMaterial
		if m:
			m.set_shader_parameter("wet", t)


## His own bones: shoulders, legs, arms as long as those of the model.
static func _bones(r: D4Rig, mesh: ArrayMesh) -> void:
	var sk := r.skeleton
	var joints: Dictionary = mesh.get_meta("joints")
	for i in sk.get_bone_count():  # (parents come first)
		var n := sk.get_bone_name(i).trim_prefix(B)
		if not joints.has(n):
			continue
		var p: Array = joints[n]
		var up := sk.get_bone_parent(i)
		var rest := Transform3D(sk.get_bone_global_rest(i).basis, Vector3(p[0], p[1], p[2]))
		sk.set_bone_rest(i, sk.get_bone_global_rest(up).affine_inverse() * rest if up >= 0 else rest)
	sk.reset_bone_poses()
	sk.motion_scale = float(mesh.get_meta("motion"))


static func _skin(r: D4Rig, mesh: ArrayMesh, model: int) -> Skin:
	if not _skins.has(model):
		var s := Skin.new()
		for b: String in mesh.get_meta("bones"):
			var i := r.skeleton.find_bone(B + b)
			s.add_bind(i, r.skeleton.get_bone_global_rest(i).affine_inverse())
		_skins[model] = s
	return _skins[model]


static func _body(look: Array, end: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/d27_person%s.gdshader" % end)
	m.set_shader_parameter("picture", load(PICS % [look[0], "color", end]))
	m.set_shader_parameter("orm", load(PICS % [look[0], "orm", end]))
	if end == "":
		m.set_shader_parameter("relief", load(PICS % [look[0], "normal", end]))
	m.set_shader_parameter("one", _quiet(look[1]))
	m.set_shader_parameter("two", _quiet(look[2]))
	m.set_shader_parameter("edge", _quiet(look[3]))
	m.set_shader_parameter("hair", look[4])
	var skin: Color = look[5] * float(_c("skin_light"))
	m.set_shader_parameter("skin", Vector3(skin.r, skin.g, skin.b))
	m.set_shader_parameter("cloth", float(_c("cloth_light")))
	m.set_shader_parameter("wet", _wet)
	_stuff = _stuff.filter(func(w: WeakRef) -> bool: return w.get_ref() != null)
	_stuff.append(weakref(m))
	return m


static func _hair(color: Color) -> ShaderMaterial:
	var key := "person hair %s %s" % [color, D19Detail.low()]
	if not D4Rig._material_cache.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/d27_strands.gdshader")
		m.set_shader_parameter("picture", D27Real.picture("hero_hair"))
		m.set_shader_parameter("hair", color)
		m.set_shader_parameter("light", float(_c("strand_light")))
		D4Rig._material_cache[key] = m
	return D4Rig._material_cache[key]


## Their own walk: the arms hang closer to the body than in the walk of the game (arms_in), and
## in a saree or a lungi the steps are smaller (legs and arms swing less).
static func _steps(r: D4Rig, small: bool) -> void:
	var own := "small" if small else "near"
	if not D4Animations.more.has(own):
		var a := D4Animations.library().get_animation("walk").duplicate() as Animation
		var k := float(_c("step")) if small else 1.0
		for t in a.get_track_count():
			if a.track_get_type(t) != Animation.TYPE_ROTATION_3D:
				continue
			var bone := String(a.track_get_path(t)).get_slice(":", 1).trim_prefix(B)
			if not (bone.ends_with("Leg") or bone.ends_with("Arm")):
				continue
			var mean := Quaternion(0, 0, 0, 0)
			var first: Quaternion = a.track_get_key_value(t, 0)
			for q in a.track_get_key_count(t):
				var v: Quaternion = a.track_get_key_value(t, q)
				mean += v if v.dot(first) >= 0.0 else -v
			mean = mean.normalized()
			var turn := Quaternion.IDENTITY
			if bone in ["LeftArm", "RightArm"]:  # round the axis from back to front, inwards
				var up := r.skeleton.get_bone_global_rest(r.skeleton.find_bone(B + bone.replace("Arm", "Shoulder"))).basis.orthonormalized()
				turn = Quaternion((up.inverse() * Vector3.BACK).normalized(), deg_to_rad(float(_c("arms_in"))) * (-1.0 if bone == "LeftArm" else 1.0))
			for q in a.track_get_key_count(t):
				a.track_set_key_value(t, q, turn * mean.slerp(a.track_get_key_value(t, q), k))
		var lib := AnimationLibrary.new()
		lib.add_animation("walk", a)
		D4Animations.more[own] = lib
	if not r.anim.has_animation_library(own):
		r.anim.add_animation_library(own, D4Animations.more[own])


## Which walk is his, and how much shorter its steps are.
static func walk_of(r: D4Rig) -> Array:
	if r.anim.has_animation_library("small"):
		return ["small/walk", float(_c("step"))]
	return ["near/walk" if r.anim.has_animation_library("near") else "walk", 1.0]
