class_name D19Clothes
extends SkeletonModifier3D
## Draft 19 (designer's wish): the wedding suits are real cloth ([d19_clothes] in
## data/draft4.cfg): one smooth skin over the skeleton in place of the boxes
## (assets/models/suit.res, made by scripts/tools/make_suit_mesh.gd), with woven
## pictures (make_cloth_textures.gd, [d19_look] kinds wool_*, cotton, silk).
## The muscles of D19Muscles are not to be seen: they push the cloth from inside
## (flex); elbows and knees crease; the tail of the jacket blows in the wind.
##   D19Clothes.wear(rig, suit, shirt, tie, "wool_stripe")   # by D18Suit.wear
## Everybody else has clothes too (scripts/tools/make_clothes_meshes.gd), put on by
## D4Rig.setup: "shirt", "tucked" (with a belt), "kurta", "shorts"; drivers a towel. One
## mesh fits every build (_fit): the bones of the skin stretch it to his size.
##   D19Clothes.outfit(rig, "kurta", {"shirt": color, "trousers": color})
##   D19Clothes.of(rig)

const DIR := "res://assets/models/"
const B := D4Rig.B
## Boxes of the body that the cloth covers.
const COVERED := ["Hips", "Spine", "Spine1", "Spine2", "LeftShoulder", "RightShoulder", "LeftArm", "RightArm", "LeftForeArm", "RightForeArm", "LeftUpLeg", "RightUpLeg", "LeftLeg", "RightLeg"]

static var _skins := {}  # the size of a body -> Skin
static var _plain := {}  # bone -> its place in a body of normal size

var rig: D4Rig
var suit: MeshInstance3D
var _shape := {}
var _id := {}
var _was := Vector3.INF
var _wind := 0.0
var _clock := 0.0
var _extra: Array[MeshInstance3D] = []
var kind := "suit"
var towel: MeshInstance3D
var _muscles := true  # D19Muscles moves them (else: worked out from the joints)


static func on() -> bool:
	return Config.has_value("d19_clothes", "enabled") and bool(Config.value("d19_clothes", "enabled")) and ResourceLoader.exists(DIR + "suit.res")


static func _f(key: String) -> float:
	return float(Config.value("d19_clothes", key))


static func of(r: D4Rig) -> D19Clothes:
	return r.skeleton.get_node_or_null("Clothes") as D19Clothes


static func _new(r: D4Rig) -> D19Clothes:
	var old := of(r)
	if old:  # he changes: the old clothes are gone at once
		for n: Node in [old.suit, old.towel] + old._extra:
			if n:
				r.skeleton.remove_child(n)
				n.queue_free()
		r.skeleton.remove_child(old)
		old.queue_free()
	var c := D19Clothes.new()
	c.name = "Clothes"
	c.rig = r
	r.skeleton.add_child(c)
	return c


## `colors`: shirt, trousers; belt (or none), towel (or none). `few`: always the light
## mesh (people far away or many of them).
static func outfit(r: D4Rig, what: String, colors: Dictionary, few := false) -> void:
	if not on() or not ResourceLoader.exists(DIR + "shirt.res") or not bool(Config.value("d19_clothes", "everybody")):
		return
	var end := "_low.res" if few or D19Detail.value("cloth_fine") < 0.5 else ".res"
	var c := _new(r)
	c.kind = what
	var mesh: ArrayMesh = _model(what) if end == ".res" else load(DIR + what + end)
	c.suit = c._skin(mesh)
	var shirt: Color = colors.shirt
	var looks := {"shirt": _shared(shirt, "cotton"), "trim": _shared(shirt.darkened(0.16), "cotton"), "trousers": _shared(colors.trousers, "wool_twill"), "belt": _shared(colors.get("belt", shirt.darkened(0.45)), "")}
	for i in mesh.get_surface_count():
		c.suit.set_surface_override_material(i, looks[mesh.surface_get_name(i)])
	if colors.has("towel"):
		c.towel = c._skin(load(DIR + "towel" + end))
		c.towel.set_surface_override_material(0, _shared(colors.towel, "towel"))
	c._know(mesh)
	c._muscles = false
	hide_body(r)
	bare(r, what, end == "_low.res")
	# A belly pushes the shirt out (not the coat of a suit).
	var belly: float = (_c("belly") as Array)[0 if float(r.size.get("depth", 1.0)) > 1.2 else (2 if float(r.size.get("depth", 1.0)) < 0.95 else 1)]
	c._bend("belly", belly)
	if c.towel:
		c.towel.set_blend_shape_value(c.towel.mesh.get_blend_shape_count() - 1, belly)


## Bare arms (and shins) are round, on their own joints: they can come off (finishers).
static func bare(r: D4Rig, what: String, few := false) -> void:
	var parts := []
	if what != "kurta":
		parts = ["LeftArm", "RightArm", "LeftForeArm", "RightForeArm"]
	if what == "shorts":
		parts += ["LeftUpLeg", "RightUpLeg", "LeftLeg", "RightLeg"]
	var skin: Material = null
	for p in r._pieces:
		if (p.get_parent() as BoneAttachment3D).bone_name.ends_with("Hand"):
			skin = p.material_override
			break
	for p in r._pieces:
		var bone := (p.get_parent() as BoneAttachment3D).bone_name.trim_prefix(B)
		if not bone in parts or not (p.mesh is BoxMesh or p.has_meta("box")):
			continue
		if not p.has_meta("box"):
			p.set_meta("box", (p.mesh as BoxMesh).size)
		p.mesh = _round(p.get_meta("box"), few)
		p.material_override = skin
		p.layers = 1


## An arm or a leg: round, full near its top, thinner below.
static func _round(size: Vector3, few := false) -> Mesh:
	var key := "round %s %s" % [size, few]
	var n := 6 if few else 10
	if not D4Rig._mesh_cache.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rows := [[-0.5, 0.0], [-0.48, 0.55], [-0.42, 0.82], [-0.28, 1.0], [0.0, 0.98], [0.28, 0.8], [0.45, 0.7], [0.5, 0.0]]
		if few:
			rows = [[-0.5, 0.0], [-0.46, 0.75], [-0.2, 1.05], [0.45, 0.75], [0.5, 0.0]]
		for row: Array in rows:
			for j in n + 1:
				var a := TAU * j / n
				st.set_uv(Vector2(j / float(n), row[0]))
				st.add_vertex(Vector3(cos(a) * size.x * 0.5 * row[1], size.y * float(row[0]), sin(a) * size.z * 0.5 * row[1]))
		for i in rows.size() - 1:
			for j in n:
				var q := i * (n + 1) + j
				for v: int in [q, q + 1, q + n + 1, q + 1, q + n + 2, q + n + 1]:
					st.add_index(v)
		st.generate_normals()
		D4Rig._mesh_cache[key] = st.commit()
	return D4Rig._mesh_cache[key]


static func _c(key: String) -> Variant:
	return Config.value("d19_clothes", key)


## One material for all with this colour (many people).
static func _shared(color: Color, pattern: String) -> StandardMaterial3D:
	var key := "worn %s %s" % [color.to_html(), pattern]
	if not D4Rig._material_cache.has(key):
		var m: StandardMaterial3D
		var most := maxf(maxf(color.r, color.g), maxf(color.b, 0.01))
		if pattern == "cotton":
			m = _cloth(color, 0.85, pattern, minf(1.08, 0.86 / most))
		elif pattern == "wool_twill":
			m = _cloth(color, 0.9, pattern, minf(1.5, 0.95 / most))
		else:
			m = _cloth(color, 0.9 if pattern == "towel" else 0.5, "cotton", 1.08)
			m.vertex_color_use_as_albedo = pattern == "towel"
		m.normal_scale *= _f("wrinkles")
		D4Rig._material_cache[key] = m
	return D4Rig._material_cache[key]


func _know(mesh: ArrayMesh) -> void:
	for i in mesh.get_blend_shape_count():
		_shape[str(mesh.get_blend_shape_name(i))] = i
	for i in 2:
		for part: String in ["Arm", "ForeArm", "Hand", "UpLeg", "Leg", "Foot"]:
			_id[part + str(i)] = rig.skeleton.find_bone(B + ["Left", "Right"][i] + part)


## The clothes are made for a body of normal size. Each bone moves and stretches its part
## of them to where this body has it.
static func _fit(r: D4Rig) -> Skin:
	var sk := r.skeleton
	var s := r.size
	var key := "%s %s" % [s, r._rest("LeftHand")]
	if _skins.has(key):
		return _skins[key]
	if _plain.is_empty():
		var one := D4Rig.new()
		one._build_skeleton({"width": 1.0, "torso_width": 1.0, "depth": 1.0, "limbs": 1.0, "leg_length": 1.0, "torso_length": 1.0, "arm_length": 1.0})
		for i in one.skeleton.get_bone_count():
			_plain[one.skeleton.get_bone_name(i)] = one.skeleton.get_bone_global_rest(i).origin
		one.free()
	var limbs: float = s.get("limbs", 1.0)
	var body := Vector3(float(s.get("width", 1.0)) * float(s.get("torso_width", 1.0)), s.get("torso_length", 1.0), s.get("depth", 1.0))
	var hip := r._rest("Hips")
	var out := Skin.new()
	for i in sk.get_bone_count():
		var bone := sk.get_bone_name(i)
		var part := bone.trim_prefix(B)
		if not _plain.has(bone):  # (Draft 27: the bones of a hem or a tie, always the last ones)
			continue
		var rest := sk.get_bone_global_rest(i)
		var from: Vector3 = _plain[bone]
		var to := rest.origin
		var grow := body
		if part.ends_with("UpLeg") or part.ends_with("Leg") or part.ends_with("Foot"):
			grow = Vector3(limbs, s.get("leg_length", 1.0), limbs)
		elif part.ends_with("Arm") or part.ends_with("Hand"):
			grow = Vector3(s.get("arm_length", 1.0), limbs, limbs)
		else:
			from = _plain[B + "Hips"]
			to = hip
		out.add_bind(i, rest.affine_inverse() * Transform3D(Basis.from_scale(grow), to - grow * from))
	_skins[key] = out
	return out


static func wear(r: D4Rig, color: Color, shirt: Color, tie: Color, pattern: String) -> void:
	if not on():
		return
	var c := _new(r)
	var mesh: ArrayMesh = _model("suit")
	c.suit = c._skin(mesh)
	# (The woven pictures are darker than white: the colour is lifted to be the same as before.)
	var wool := _cloth(color, 0.9, pattern, 1.6)
	var looks := {"jacket": wool, "trousers": _cloth(color.darkened(0.12), 0.9, pattern, 1.6), "shirt": _cloth(shirt, 0.8, "cotton", 1.08), "tie": _cloth(tie, 0.45, "silk", 1.35), "lapel": _cloth(color.darkened(0.35), 0.5, "silk_plain", 1.0)}
	for i in mesh.get_surface_count():
		c.suit.set_surface_override_material(i, looks[mesh.surface_get_name(i)])
	c._know(mesh)
	hide_body(r)


## The boxes under the cloth stay (they keep him on the ground), but nobody sees them.
static func hide_body(r: D4Rig) -> void:
	for p in r._pieces:
		var bone := p.get_parent() as BoneAttachment3D
		if bone and bone.bone_name.trim_prefix(B) in COVERED:
			p.layers = 0


## A spot soaked into the cloth: "blood" or "dust" of the crash, `i`: which side is hurt.
func stain(kind: String, i: int, color: Color) -> MeshInstance3D:
	var mi := _skin(load(DIR + "%s_%s_%d.res" % ["suit" if self.kind == "suit" else "shirt", kind, i % 2]))
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color.darkened(0.35), 0.85) if kind == "blood" else Color(color, 0.5)
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.45 if kind == "blood" else 1.0
	mi.set_surface_override_material(0, m)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_extra.append(mi)
	return mi


## The fine clothes, with lighter versions inside for when he is small on the screen
## (scripts/tools/make_clothes_lods.gd).
static func _model(what: String) -> ArrayMesh:
	var far := DIR + what + "_lod.res"
	if Config.has_value("d19_clothes", "lods") and bool(Config.value("d19_clothes", "lods")) and ResourceLoader.exists(far):
		return load(far)
	return load(DIR + what + ".res")


func _skin(mesh: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.extra_cull_margin = 0.6
	rig.skeleton.add_child(mi)
	mi.skeleton = NodePath("..")
	mi.skin = _fit(rig)
	return mi


static func _cloth(color: Color, rough: float, kind: String, lift: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color.r * lift, color.g * lift, color.b * lift)
	m.roughness = rough
	m.metallic_specular = 0.35
	if kind.begins_with("wool"):  # the soft edge of light that wool has
		m.rim_enabled = true
		m.rim = _f("sheen")
		m.rim_tint = 0.7
	return D19Look.surface(m, kind)


## What is to be coloured with him (glow, flash, afterimage): D25Hero has a head as well.
func skins() -> Array[MeshInstance3D]:
	return [suit]


## D19Muscles: this muscle is so tense (0..1): the cloth over it is pushed out.
func flex(named: String, i: int, tense: float) -> void:
	_bend("%s_%d" % [named, i], tense * _f("muscles"))


func _bend(named: String, w: float) -> void:
	if not _shape.has(named):
		return
	suit.set_blend_shape_value(_shape[named], w)
	for s: Variant in _extra:
		if is_instance_valid(s) and s.visible:
			s.set_blend_shape_value(_shape[named], w)


func _process_modification_with_delta(delta: float) -> void:
	if _shape.size() < 3 or not suit.is_visible_in_tree():
		return
	var sk := get_skeleton()
	var at := func(part: String, i: int) -> Vector3: return sk.get_bone_global_pose(_id[part + str(i)]).origin
	for i in 2:
		var elbow: Vector3 = at.call("ForeArm", i)
		var bent := (elbow - at.call("Arm", i) as Vector3).angle_to(at.call("Hand", i) as Vector3 - elbow)
		_bend("elbow_%d" % i, smoothstep(0.15, 1.5, bent) * _f("creases"))
		if not _muscles:
			flex("biceps", i, clampf(bent * 0.45, 0.0, 1.0))
		var knee: Vector3 = at.call("Leg", i)
		bent = (knee - at.call("UpLeg", i) as Vector3).angle_to(at.call("Foot", i) as Vector3 - knee)
		_bend("knee_%d" % i, smoothstep(0.15, 1.5, bent) * _f("creases"))
		if not _muscles:
			flex("thigh", i, clampf(bent * 0.5, 0.0, 1.0))
			flex("calf", i, clampf(bent * 0.35, 0.0, 1.0))
	if not _shape.has("tail") or kind != "suit":
		return
	# The faster he goes, the more the tail lifts; it flaps.
	var here := sk.global_transform * sk.get_bone_global_pose(0).origin
	if _was == Vector3.INF or delta <= 0.0:
		_was = here
	var speed := minf((here - _was).length() / maxf(delta, 0.001), 14.0)
	_was = here
	_clock += delta
	_wind = lerpf(_wind, clampf(speed / 9.0, 0.0, 1.0), 1.0 - exp(-5.0 * delta))
	_bend("tail", _wind * _f("tail") * (0.65 + 0.35 * sin(_clock * 17.0) + 0.15 * sin(_clock * 41.0)))
