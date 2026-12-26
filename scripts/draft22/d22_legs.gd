class_name D22Legs
extends SkeletonModifier3D
## Draft 22: his knees take the landing. The faster he comes down, the deeper he sinks on a spring: the hips go down,
## the feet stay where the clip has them (two-bone legs), the back leans in, the head stays up; then he comes up again.
## On top of whatever clip he plays. D22Walk.touch_down(speed) sets it off (jumps, falls, vaults, finishers), the
## human shield too (D22Shield: a bullet pushes them down). Numbers: [d22_legs].

const B := D4Rig.B

var walk: D22Walk      # for its parkour.quick (the world slowed, he not)
var deep := 0.0        # metres his hips are down now
var _v := 0.0


static func _f(key: String) -> float:
	return float(Config.value("d22_legs", key))


static func allowed() -> bool:
	return Config.has_value("d22_legs", "enabled") and bool(Config.value("d22_legs", "enabled"))


static func of(w: D22Walk) -> D22Legs:
	var sk := w.rig.skeleton
	var m := sk.get_node_or_null("Legs") as D22Legs
	if m == null:
		m = D22Legs.new()
		m.name = "Legs"
		m.walk = w
		m.active = false
		sk.add_child(m)
		for c: Node in sk.get_children():  # before all others: the hands reach their places from the lower body
			if c is SkeletonModifier3D and c != m:
				sk.move_child(m, c.get_index())
				break
	return m


## `speed`: how fast he comes down (m/s).
func take(speed: float) -> void:
	if not allowed():
		return
	_v = maxf(_v, 0.0) + clampf(speed, 0.0, 10.0) * _f("give")
	active = true
	set_process(true)


func _process(delta: float) -> void:
	var left := delta * (walk.parkour.quick if walk.parkour else 1.0)
	while left > 0.0:  # (small steps: the spring stays the same at every frame rate)
		var dt := minf(left, 0.008)
		left -= dt
		var w := _f("spring")
		_v += (-w * w * deep - 2.0 * _f("damp") * w * _v) * dt
		deep += _v * dt
		if deep > _f("most"):
			deep = _f("most")
			_v = minf(_v, 0.0)
	if deep <= 0.0 and _v <= 0.0:
		deep = 0.0
		_v = 0.0
		active = false
		set_process(false)


func _process_modification_with_delta(_delta: float) -> void:
	if deep < 0.002:
		return
	var sk := get_skeleton()
	var hips := sk.find_bone(B + "Hips")
	var feet := []
	for side: String in ["Left", "Right"]:
		feet.append(sk.get_bone_global_pose(sk.find_bone(B + side + "Foot")))
	var p := sk.get_bone_global_pose(hips)
	var down := deep
	for i in 2:  # never folded up more than a deep squat
		var side: String = ["Left", "Right"][i]
		var hip := sk.get_bone_global_pose(sk.find_bone(B + side + "UpLeg")).origin
		down = minf(down, maxf(hip.y - (feet[i] as Transform3D).origin.y - 0.34, 0.0) if hip.distance_to((feet[i] as Transform3D).origin) > 0.45 else down)
	p.origin += Vector3(0, -down, -down * 0.22)
	sk.set_bone_global_pose(hips, p)
	var lean := down * _f("lean")
	_turn(sk, "Spine", lean * 0.55)
	_turn(sk, "Spine1", lean * 0.45)
	_turn(sk, "Neck", -lean * 0.7)
	for i in 2:
		leg(sk, ["Left", "Right"][i], feet[i])


func _turn(sk: Skeleton3D, bone: String, deg: float) -> void:
	var i := sk.find_bone(B + bone)
	var t := sk.get_bone_global_pose(i)
	t.basis = Basis(Vector3.RIGHT, deg_to_rad(deg)) * t.basis
	sk.set_bone_global_pose(i, t)


## The foot back to its place, the knee bends to where it pointed, more to the front.
static func leg(sk: Skeleton3D, side: String, foot: Transform3D) -> void:
	var a := sk.find_bone(B + side + "UpLeg")
	var b := sk.find_bone(B + side + "Leg")
	var c := sk.find_bone(B + side + "Foot")
	var hip := sk.get_bone_global_pose(a)
	var knee := sk.get_bone_global_pose(b).origin
	var ankle := sk.get_bone_global_pose(c).origin
	var up := hip.origin.distance_to(knee)
	var low := knee.distance_to(ankle)
	var line := foot.origin - hip.origin
	var far := clampf(line.length(), absf(up - low) + 0.02, up + low - 0.002)
	var dir := line.normalized()
	var pole := (knee - hip.origin) - dir * (knee - hip.origin).dot(dir) + Vector3(0, 0, 0.12)
	pole = (pole - dir * pole.dot(dir)).normalized()
	var along := (up * up - low * low + far * far) / (2.0 * far)
	var out := sqrt(maxf(up * up - along * along, 0.0))
	var to := hip.origin + dir * along + pole * out
	hip.basis = Basis(Quaternion((knee - hip.origin).normalized(), (to - hip.origin).normalized())) * hip.basis
	sk.set_bone_global_pose(a, hip)
	var shin := sk.get_bone_global_pose(b)
	var is_ := (sk.get_bone_global_pose(c).origin - shin.origin).normalized()
	shin.basis = Basis(Quaternion(is_, (hip.origin + dir * far - shin.origin).normalized())) * shin.basis
	sk.set_bone_global_pose(b, shin)
	var f := sk.get_bone_global_pose(c)
	f.basis = foot.basis
	sk.set_bone_global_pose(c, f)
