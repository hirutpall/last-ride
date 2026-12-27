class_name D28Joints
extends SkeletonModifier3D
## Draft 28: Player 1's sleeves, shoulders, hands, eyes and skin ([d28_joints] in data/draft4.cfg; false: as before).
##   twist bones in forearm and upper arm: a turned hand turns the sleeve bit by bit; elbows and knees keep their shape when bent
##   (shapes elbow_*, knee_*); the collar bone goes up with the arm; hands: soft curl, flat palm on walls, fist (D25Hero._hands)
##   one material for all of the clothes (weaves in one layered picture), skin with pores and two shines, wet eyes
## The meshes: scripts/tools/make_hero_joints.gd ("..._joints"). It is always the last modifier of the skeleton. D25Hero._put_on.

const B := D4Rig.B
const LAYERS := ["wool", "satin", "cotton", "leather", "silk", "metal", "twill", "knit", "denim"]
const GRAINS := ["wool", "silk", "cotton", "leather", "knit", "denim"]
static var _made := {}

var him: D25Hero
var _b := {}
var _t := {}              # twist bone -> [its bone, axis in it, rest inside it]
var _bent := {}
var strain := 0.0
var _was := -1.0


static func on() -> bool:
	return Config.has_value("d28_joints", "enabled") and bool(Config.value("d28_joints", "enabled")) and D28Jacket.on() and D28Flow.on() and D27Real.on("hero") and D27Real.on("outfit")


static func _f(key: String) -> float:
	return float(Config.value("d28_joints", key))


## A friend's head with longer fingers.
static func friend(named: String) -> String:
	return named + "_long" if on() and ResourceLoader.exists(D25Hero.DIR + named + "_long.res") else named


## The file with these joints, if there is one.
static func file(named: String) -> String:
	return named + "_joints" if on() and named.begins_with("hero_") and ResourceLoader.exists(D25Hero.DIR + named + "_joints.res") else named


static func of(h: D25Hero) -> void:
	var sk := h.rig.skeleton
	var old := sk.get_node_or_null("Joints")
	if old:
		sk.remove_child(old)
		old.queue_free()
	if not on() or h is D27Friend or not (h.suit.mesh as ArrayMesh).has_meta("extra") or not (h.suit.mesh.get_meta("extra") as Dictionary).has("LeftForeTwist"):
		return
	var m := D28Joints.new()
	m.name = "Joints"
	m.him = h
	for s: String in ["Left", "Right"]:
		for n: String in ["Shoulder", "Arm", "ForeArm", "Hand", "UpLeg", "Leg", "Foot"]:
			m._b[s + n] = sk.find_bone(B + s + n)
		for t: Array in [["ArmTwist", "Arm", "ForeArm"], ["ForeTwist", "ForeArm", "Hand"]]:
			var i := sk.find_bone(B + s + t[0])
			var to := sk.get_bone_rest(m._b[s + t[2]]).origin.normalized()
			m._t[s + t[0]] = [i, to, sk.get_bone_rest(i)]
	m._b["Spine2"] = sk.find_bone(B + "Spine2")
	sk.add_child(m)


# --- materials ----------------------------------------------------------------------------------------------------------------------------------

## All cloth of an outfit with one material.
static func outfit(kind: String) -> Material:
	var suit := "suit" in kind
	var key := "outfit %s %s%s" % [suit, D19Detail.low(), " town" if D27Real.charcoal else ""]
	if _made.has(key):
		return _made[key]
	var base := D27Real.cloth("wool" if suit else "twill", kind)
	var s := (D28Jacket.sew(D27Real.cloth("wool", "suit"), "wool") as ShaderMaterial).duplicate() as ShaderMaterial
	s.set_shader_parameter("picture", base.albedo_texture)
	s.set_shader_parameter("folds_map", base.normal_texture)
	s.set_shader_parameter("rough_map", base.roughness_texture)
	s.set_shader_parameter("layered", 1.0)
	s.set_shader_parameter("grains", load(D27Real.PICS + "outfit_grains.res"))
	var c: Dictionary = D27Real.v("cloths")
	var a := PackedVector4Array()
	var b := PackedVector4Array()
	for n: String in LAYERS:
		var k: Dictionary = c.get(n, {})
		a.append(Vector4(GRAINS.find(str(k.get("weave", ""))), float(k.get("tiles", 35.0)), float(k.get("shine", 0.35)), float(k.get("rim", 0.0))))
		b.append(Vector4(float(k.get("rough", 1.0)), float(k.get("metal", 0.0)), float(k.get("through", 0.0)), 1.0 if n in ["wool", "satin"] else 0.0))
	s.set_shader_parameter("cloth_a", a)
	s.set_shader_parameter("cloth_b", b)
	if suit:
		s.set_shader_parameter("flow", 1.0)
		s.set_shader_parameter("thigh", D28Flow.f("thigh"))
	else:
		s.set_shader_parameter("masked", 0.0)
	_made[key] = s
	D28Jacket._sewn["layers " + key] = s      # (D19Wet finds it there)
	return s


static func skin() -> Material:
	var key := "skin %s" % D19Detail.low()
	if not _made.has(key):
		var from := D25Hero._material("skin")
		var s := ShaderMaterial.new()
		s.shader = load("res://shaders/d28_skin.gdshader")
		var c := from.albedo_color.srgb_to_linear()
		var g := from.backlight.srgb_to_linear()
		for e: Array in [["picture", from.albedo_texture], ["relief", from.normal_texture], ["rough_map", from.roughness_texture], ["pores", D27Real.picture("hero_pores")], ["tint", Vector3(c.r, c.g, c.b)],
				["through", Vector3(g.r, g.g, g.b)], ["relief_deep", from.normal_scale], ["shine", from.metallic_specular], ["rim", from.rim], ["pore_deep", _f("pores")], ["pore_tiles", _f("pore_tiles")], ["dry", _f("dry")], ["oily", _f("oily")], ["oil", _f("oil")]]:
			s.set_shader_parameter(e[0], e[1])
		s.set_meta("wet", true)
		_made[key] = s
	return _made[key]


static func eyes(mesh: Mesh) -> Material:
	if not _made.has("eyes"):
		var s := ShaderMaterial.new()
		s.shader = load("res://shaders/d28_eye.gdshader")
		s.set_shader_parameter("picture", D27Real.picture("hero_eyes"))
		s.set_shader_parameter("lid", Config.value("d28_joints", "lid"))
		for k: String in ["deep", "spark", "tears"]:
			s.set_shader_parameter(k, _f(k))
		_made["eyes"] = s
	return _made["eyes"] if mesh else null


# --- every frame, after everything else ------------------------------------------------------------------------------------------------------------

static func _turned(q: Quaternion, axis: Vector3) -> float:
	return wrapf(2.0 * atan2(Vector3(q.x, q.y, q.z).dot(axis), q.w), -PI, PI)


func _process_modification_with_delta(delta: float) -> void:
	if him == null or not is_instance_valid(him) or not him.suit.is_visible_in_tree():
		return
	var sk := get_skeleton()
	if get_index() < sk.get_child_count() - 1:
		for i in range(get_index() + 1, sk.get_child_count()):
			if sk.get_child(i) is SkeletonModifier3D:
				_last.call_deferred()
				break
	var chest := (sk.get_bone_global_pose(_b["Spine2"]).basis.orthonormalized() * sk.get_bone_global_rest(_b["Spine2"]).basis.orthonormalized().inverse())
	for side in 2:
		var s: String = ["Left", "Right"][side]
		_collar(sk, s, 1.0 - 2.0 * side, chest)
		var arm := sk.get_bone_pose_rotation(_b[s + "Arm"]) * sk.get_bone_rest(_b[s + "Arm"]).basis.get_rotation_quaternion().inverse()
		var a: Array = _t[s + "ArmTwist"]
		var over: Vector3 = sk.get_bone_rest(_b[s + "Arm"]).basis.orthonormalized() * (a[1] as Vector3)
		sk.set_bone_pose_rotation(a[0], Quaternion(a[1], -clampf(_turned(arm, over), -1.9, 1.9) * _f("upper")) * (a[2] as Transform3D).basis.get_rotation_quaternion())
		var hand := sk.get_bone_pose_rotation(_b[s + "Hand"]) * sk.get_bone_rest(_b[s + "Hand"]).basis.get_rotation_quaternion().inverse()
		a = _t[s + "ForeTwist"]
		sk.set_bone_pose_rotation(a[0], Quaternion(a[1], clampf(_turned(hand, a[1]), -1.9, 1.9) * _f("fore")) * (a[2] as Transform3D).basis.get_rotation_quaternion())
		var e := ["l", "r"][side] as String
		_shape("elbow_" + e, _angle(sk, s + "Arm", s + "ForeArm", s + "Hand"))
		_shape("knee_" + e, _angle(sk, s + "UpLeg", s + "Leg", s + "Foot"))
	# The neck.
	var c := him.rig.current() if him.rig.anim else ""
	var want := 1.0 if him._hard() > 0.0 or c.begins_with("qte/") or c in ["pk/sprint", "pk/hang", "pk/shimmy", "pal/choke"] else 0.0
	strain = move_toward(strain, want, delta * 2.2)
	if absf(strain - _was) > 0.01:
		_was = strain
		him.head.set_instance_shader_parameter("strain", strain)


func _last() -> void:
	if is_inside_tree():
		get_parent().move_child(self, -1)


func _angle(sk: Skeleton3D, a: String, b: String, c: String) -> float:
	var p := sk.get_bone_global_pose(_b[b]).origin
	return clampf((p - sk.get_bone_global_pose(_b[a]).origin).angle_to(sk.get_bone_global_pose(_b[c]).origin - p) / (PI / 2), 0.0, 1.25)


func _shape(n: String, w: float) -> void:
	w *= _f("bends")
	if absf(w - float(_bent.get(n, -1.0))) < 0.012:
		return
	_bent[n] = w
	for mi: Variant in [him.suit] + him._extra:
		if is_instance_valid(mi) and (mi as MeshInstance3D).mesh is ArrayMesh:
			var i := (mi as MeshInstance3D).find_blend_shape_by_name(n)
			if i >= 0:
				(mi as MeshInstance3D).set_blend_shape_value(i, w)


## The collar bone takes its share when the arm goes up (what the clip has not done already); the hand stays where it is.
func _collar(sk: Skeleton3D, s: String, out: float, chest: Basis) -> void:
	var c: int = _b[s + "Shoulder"]
	var a: int = _b[s + "Arm"]
	var e: int = _b[s + "ForeArm"]
	var h: int = _b[s + "Hand"]
	var shoulder := sk.get_bone_global_pose(a).origin
	var elbow := sk.get_bone_global_pose(e).origin
	var up := rad_to_deg(asin(clampf((chest.inverse() * (elbow - shoulder)).normalized().y, -1.0, 1.0)))
	var want := clampf((up + 15.0) * _f("collar"), 0.0, 24.0)
	if want < 0.5:
		return
	var from := sk.get_bone_global_pose(c)
	var now := chest.inverse() * (shoulder - from.origin)
	var rest := sk.get_bone_global_rest(a).origin - sk.get_bone_global_rest(c).origin
	var have := rad_to_deg(atan2(now.y, absf(now.x)) - atan2(rest.y, absf(rest.x)))
	var more := want - maxf(have, 0.0)
	if more < 0.5:
		return
	var upper := sk.get_bone_global_pose(a)
	var fore := sk.get_bone_global_pose(e)
	var hand := sk.get_bone_global_pose(h)
	from.basis = Basis((chest * Vector3.BACK).normalized(), deg_to_rad(more) * out) * from.basis
	sk.set_bone_global_pose(c, from)
	var root := sk.get_bone_global_pose(a).origin
	var one := shoulder.distance_to(elbow)
	var two := elbow.distance_to(hand.origin)
	var joint := D28Apart._elbow(root, elbow, hand.origin, one, two)
	upper.basis = Basis(D28Limbs._arc(shoulder.direction_to(elbow), root.direction_to(joint))) * upper.basis
	upper.origin = root
	sk.set_bone_global_pose(a, upper)
	fore.basis = Basis(D28Limbs._arc(elbow.direction_to(hand.origin), joint.direction_to(hand.origin))) * fore.basis
	fore.origin = sk.get_bone_global_pose(e).origin
	sk.set_bone_global_pose(e, fore)
	hand.origin = sk.get_bone_global_pose(h).origin
	sk.set_bone_global_pose(h, hand)
