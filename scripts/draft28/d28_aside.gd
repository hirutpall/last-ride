class_name D28Aside
extends SkeletonModifier3D
## Draft 28: townspeople and friends who stand there make room when Player 1 passes close ([d28_aside] in data/draft4.cfg): the
## weight goes to the other foot and the near shoulder turns back; their feet stay. D28People asks for it. Guards never.

const B := D4Rig.B

var rig: D4Rig
var to := Vector3.ZERO          # in the world: where he gives way to (metres)
var yaw := 0.0                  # degrees: + his left shoulder back
var shift := Vector3.ZERO
var _yaw := 0.0
var _asked := 0.0


static func on() -> bool:
	return Config.has_value("d28_aside", "enabled") and bool(Config.value("d28_aside", "enabled"))


static func f(key: String) -> float:
	return float(Config.value("d28_aside", key))


## Player 1 goes past `who` (at `at`, so fast): returns how far who's body has moved.
static func ask(who: Node3D, at: Vector3, v: Vector3) -> Vector3:
	var r: Variant = who if who is D4Rig else who.get("rig")
	if not r is D4Rig or not is_instance_valid(r) or (r as D4Rig).skeleton == null:
		return Vector3.ZERO
	var sk := (r as D4Rig).skeleton
	var m := sk.get_node_or_null("Aside") as D28Aside
	var d := (who.global_position - at) * Vector3(1, 0, 1)
	v.y = 0.0
	var near: bool = v.length() > 0.4 and d.length() < f("near") and d.dot(v.normalized()) > -0.3
	if m == null:
		if not near:
			return Vector3.ZERO
		m = D28Aside.new()
		m.name = "Aside"
		m.rig = r
		sk.add_child(m)
	if near:
		var way := v.normalized()
		var off := d - way * d.dot(way)
		if off.length() < 0.06:
			off = way.cross(Vector3.UP) * 0.1
		m.to = off.normalized() * f("step") * (1.0 - smoothstep(f("near") * 0.7, f("near"), d.length()))
		m.yaw = f("turn") * signf((-d).dot(sk.global_basis.x) + 0.0001)
		m._asked = 0.25
		m.active = true
	return m.shift


func _process_modification_with_delta(delta: float) -> void:
	_asked -= delta
	if _asked <= 0.0:
		to = Vector3.ZERO
		yaw = 0.0
	var k := 1.0 - exp(-(5.0 if _asked > 0.0 else 2.5) * delta)
	shift = shift.lerp(to, k)
	_yaw = lerpf(_yaw, yaw, k)
	if _asked <= 0.0 and shift.length() < 0.002 and absf(_yaw) < 0.2:
		shift = Vector3.ZERO
		_yaw = 0.0
		active = false
		return
	var sk := get_skeleton()
	var feet := [sk.get_bone_global_pose(sk.find_bone(B + "LeftFoot")), sk.get_bone_global_pose(sk.find_bone(B + "RightFoot"))]
	var hips := sk.find_bone(B + "Hips")
	var h := sk.get_bone_global_pose(hips)
	h.origin += sk.global_basis.inverse() * shift + Vector3.DOWN * shift.length() * 0.12
	sk.set_bone_global_pose(hips, h)
	for e: Array in [["Spine", 0.4], ["Spine2", 0.6], ["Neck", -0.6]]:
		var i := sk.find_bone(B + str(e[0]))
		var t := sk.get_bone_global_pose(i)
		t.basis = Basis(Vector3.UP, deg_to_rad(_yaw * float(e[1]))) * t.basis
		sk.set_bone_global_pose(i, t)
	D22Legs.leg(sk, "Left", feet[0])
	D22Legs.leg(sk, "Right", feet[1])
