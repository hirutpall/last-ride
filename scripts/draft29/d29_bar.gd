class_name D29Bar
extends SkeletonModifier3D
## Draft 30.2: who steers a motorbike, scooter, rickshaw, auto or jeep really holds its bar ([d30_bar] in data/draft4.cfg). Before, the hands
## were only drawn to the place (D27Grip): the wrists stood any way, the elbows stuck up, the shoulders were askew (from the "idle" clip).
##   D27Traffic.hold_bar(rig, vehicle, kind)  ->  D29Bar.hold(...): he sits in the clip "steer" (D4Rig._seated_clip), and after every animation:
##   `_bend`   he leans forward as far as his arms need (and no further), his head stays up
##   `_arm`    elbow down and a little out, wrist straight behind the hand, the palm on the grip, the thumb inwards
## It works only while he sits in that clip, so nothing has to be undone when he falls or gets off.
## Space of the skeleton: x to his left, y up, z ahead. Rest = arms straight out to the sides, palms down.

const B := "mixamorig_"

var rig: D4Rig
var view: Node3D
var grips := {}      # "Left" / "Right" -> [middle of the grip, where the thumb points] in the vehicle's space
var gap := {}        # for tests: metres between the palm and its place
var bend := {}       # for tests: degrees between hand and forearm
var leans := 0.0     # radians
var _w := 0.0
var _bones := {}


static func on() -> bool:
	return Config.has_value("d30_bar", "enabled") and bool(Config.value("d30_bar", "enabled"))


static func f_(key: String) -> float:
	return float(Config.value("d30_bar", key))


static func knows(kind: String) -> bool:
	return on() and (Config.value("d30_bar", "grips") as Dictionary).has(kind)


static func hold(r: D4Rig, vehicle: Node3D, kind: String) -> void:
	var m := r.skeleton.get_node_or_null("BarHands") as D29Bar
	if m == null:
		m = D29Bar.new()
		m.name = "BarHands"
		m.rig = r
		r.skeleton.add_child(m)
		for b: String in ["Spine", "Spine1", "Spine2", "Neck", "Head", "LeftArm", "LeftForeArm", "LeftHand", "RightArm", "RightForeArm", "RightHand"]:
			m._bones[b] = r.skeleton.find_bone(B + b)
	for n: Node in [r.skeleton.get_node_or_null("Stick"), D19Clothes.of(r)]:      # (before what follows the body)
		if n and n.get_parent() == r.skeleton and n.get_index() < m.get_index():
			r.skeleton.move_child(m, n.get_index())
	var g: Array = (Config.value("d30_bar", "grips") as Dictionary)[kind]
	var mid := float((Config.value("d30_bar", "mid") as Dictionary).get(kind, 0.0))
	var p: Vector3 = g[0]
	var t: Vector3 = (g[1] as Vector3).normalized()
	m.grips = {"Right": [p + Vector3(mid, 0, 0), t], "Left": [Vector3(mid - p.x, p.y, p.z), t * Vector3(-1, 1, 1)]}
	m.view = vehicle
	m._w = 0.0
	r.sit("steer")


static func let(r: D4Rig) -> void:
	var m := r.skeleton.get_node_or_null("BarHands") as D29Bar
	if m:
		m.view = null
		m._fists(0.0)


func _fists(w: float) -> void:
	var hero := D25Hero.hero(rig)
	if hero:
		hero.bar_hands = w * f_("hero_fist")


func _process_modification_with_delta(delta: float) -> void:
	if view == null:
		return
	if not is_instance_valid(view) or not view.is_inside_tree() or not rig.current().ends_with("sit_steer") or rig.ragdoll and rig.ragdoll.state != "":
		view = null
		_fists(0.0)
		return
	_w = move_toward(_w, 1.0, delta / f_("time"))
	_fists(_w)
	var sk := get_skeleton()
	var to := sk.global_transform.affine_inverse() * view.global_transform
	var here := {}
	for side: String in grips:
		here[side] = [to * (grips[side][0] as Vector3), (to.basis * (grips[side][1] as Vector3)).normalized()]
	_bend(sk, here)
	for side: String in here:
		_arm(sk, side, here[side][0], here[side][1])


func _long(sk: Skeleton3D, side: String) -> Vector2:
	return Vector2(sk.get_bone_rest(_bones[side + "ForeArm"]).origin.length(), sk.get_bone_rest(_bones[side + "Hand"]).origin.length())


## Forward from the hips until both arms are only as straight as [d30_bar] stretch.
func _bend(sk: Skeleton3D, here: Dictionary) -> void:
	var foot := sk.get_bone_global_pose(_bones["Spine"]).origin
	var most := deg_to_rad(f_("lean_most"))
	var a := deg_to_rad(f_("lean_least"))
	while a < most:
		var ok := true
		for side: String in here:
			var l := _long(sk, side)
			var s := foot + (sk.get_bone_global_pose(_bones[side + "Arm"]).origin - foot).rotated(Vector3.RIGHT, a)
			ok = ok and s.distance_to(here[side][0]) - f_("palm") * 0.8 < (l.x + l.y) * f_("stretch")
		if ok:
			break
		a += 0.02
	leans = a
	a *= _w
	for b: String in ["Spine", "Spine1", "Spine2"]:
		_turn(sk, _bones[b], a / 3.0)
	var up := deg_to_rad(f_("look_up")) * _w      # (eyes on the road, not on the hands)
	_turn(sk, _bones["Neck"], -a * 0.5 - up * 0.4)
	_turn(sk, _bones["Head"], -a * 0.5 - up * 0.6)


func _turn(sk: Skeleton3D, bone: int, a: float) -> void:
	var t := sk.get_bone_global_pose(bone)
	t.basis = Basis(Vector3.RIGHT, a) * t.basis
	sk.set_bone_global_pose(bone, t)


func _arm(sk: Skeleton3D, side: String, grip: Vector3, thumb: Vector3) -> void:
	var s := 1.0 if side == "Left" else -1.0
	var from := sk.get_bone_global_pose(_bones[side + "Arm"]).origin
	var l := _long(sk, side)
	var finger := _along(from.direction_to(grip), thumb)
	var palm := f_("hero_palm" if D25Hero.hero(rig) else "palm")
	var elbow := Vector3.ZERO
	var wrist := Vector3.ZERO
	var back := Vector3.UP
	for i in 3:      # (the hand follows the forearm, the forearm the hand)
		back = thumb.cross(finger) * s
		wrist = grip + back * f_("thick") - finger * palm
		elbow = _elbow(from, wrist, l, s)
		finger = _along(elbow.direction_to(wrist), thumb)
	var u := from.direction_to(elbow)
	var fo := elbow.direction_to(wrist)
	var hinge := u.cross(fo)
	var out := (hinge.normalized() if hinge.length() > 0.02 else Vector3(-s, 0, 0)) * -s      # the outer side of the elbow
	var half := (out + back.slide(fo).normalized()).slide(fo)                             # the forearm turns half of the way to the hand
	_lay(sk, side + "Arm", s, u, out)
	_lay(sk, side + "ForeArm", s, fo, half if half.length() > 0.1 else out)
	_lay(sk, side + "Hand", s, finger, back)
	gap[side] = sk.get_bone_global_pose(_bones[side + "Hand"]).origin.distance_to(wrist)
	bend[side] = rad_to_deg(fo.angle_to(finger))


## Where the fingers point: as the forearm does, square to the grip.
func _along(way: Vector3, thumb: Vector3) -> Vector3:
	way.y = clampf(way.y, -0.7, 0.2)
	return way.slide(thumb).normalized()


func _elbow(from: Vector3, wrist: Vector3, l: Vector2, s: float) -> Vector3:
	var way := from.direction_to(wrist)
	var d := clampf(from.distance_to(wrist), absf(l.x - l.y) + 0.02, l.x + l.y - 0.004)
	var low := Vector3(s * f_("elbow_out"), -1.0, 0.0).slide(way).normalized()
	var along := (l.x * l.x - l.y * l.y + d * d) / (2.0 * d)
	return from + way * along + low * sqrt(maxf(l.x * l.x - along * along, 0.0))


## A bone of the arm: it points along `way`, its upper side (in rest) looks to `up`.
func _lay(sk: Skeleton3D, name_: String, s: float, way: Vector3, up: Vector3) -> void:
	var bone: int = _bones[name_]
	var was := sk.get_bone_pose_rotation(bone)
	up = up.slide(way).normalized()
	var rest := Basis(Vector3(s, 0, 0), Vector3.UP, Vector3(s, 0, 0).cross(Vector3.UP))
	var t := sk.get_bone_global_pose(bone)
	t.basis = Basis(way, up, way.cross(up)) * rest.transposed() * sk.get_bone_global_rest(bone).basis.orthonormalized()
	sk.set_bone_global_pose(bone, t)
	if _w < 1.0:
		sk.set_bone_pose_rotation(bone, was.slerp(sk.get_bone_pose_rotation(bone), smoothstep(0.0, 1.0, _w)))
