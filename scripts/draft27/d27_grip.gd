class_name D27Grip
extends SkeletonModifier3D
## Draft 27: hands that really touch: after the animation the left / right hand goes to a place in the world (a head, a
## collar, a wrist) and stays on it however both bodies move. Used by the ending of the Mini Boss (D20Qte).
##   var g := D27Grip.of(rig); g.hold("Right", func() -> Vector3: return place, 0.12); g.let_go("Right", 0.1)
##   g.strike("Right", place, 0.1)   a blow lands there in 0.1 s (game time) and comes back
## The shoulders lean along when the arm is too short (at most `lean` metres). Numbers: [d27_grip].

var rig: D4Rig
var arms := {}            # "Left" / "Right" -> {at, w, goal, speed, thick, back}
var gap := {}             # for tests: how far the palm was from its place at the last frame


static func on() -> bool:
	return Config.has_value("d27_grip", "enabled") and bool(Config.value("d27_grip", "enabled"))


static func of(r: D4Rig) -> D27Grip:
	var g := r.skeleton.get_node_or_null("HandGrip") as D27Grip
	if g == null:
		g = D27Grip.new()
		g.name = "HandGrip"
		g.rig = r
		r.skeleton.add_child(g)
	# After the loose limbs, before what follows the body (stick, clothes).
	for n: Node in [r.skeleton.get_node_or_null("Stick"), D19Clothes.of(r)]:
		if n and n.get_parent() == r.skeleton and n.get_index() < g.get_index():
			r.skeleton.move_child(g, n.get_index())
	return g


## `thick`: from the wrist to the middle of what it touches with (palm 0.09, fist 0.1).
func hold(side: String, at: Callable, seconds: float, thick := 0.08) -> void:
	if not on():
		return
	var w: float = arms[side]["w"] if arms.has(side) else 0.0
	arms[side] = {"at": at, "w": w, "goal": 1.0, "speed": 1.0 / maxf(seconds, 0.01), "thick": thick, "back": 0.0}


func let_go(side: String, seconds: float) -> void:
	if arms.has(side):
		arms[side]["goal"] = 0.0
		arms[side]["speed"] = 1.0 / maxf(seconds, 0.01)


func strike(side: String, at: Callable, seconds: float, stay := 0.05) -> void:
	hold(side, at, seconds, 0.1)
	if arms.has(side):
		arms[side]["back"] = seconds + stay


func all_off() -> void:
	arms.clear()


func _process_modification_with_delta(delta: float) -> void:
	if arms.is_empty() or rig == null or rig.ragdoll and rig.ragdoll.state != "":
		return
	var sk := get_skeleton()
	for side: String in arms.keys():
		var a: Dictionary = arms[side]
		if a["back"] > 0.0:
			a["back"] -= delta
			if a["back"] <= 0.0:
				a["goal"] = 0.0
		a["w"] = move_toward(a["w"], a["goal"], delta * a["speed"])
		if a["w"] <= 0.0 and a["goal"] <= 0.0:
			arms.erase(side)
			continue
		if not (a["at"] as Callable).is_valid():
			arms.erase(side)
			continue
		_arm(sk, side, sk.to_local((a["at"] as Callable).call()), smoothstep(0.0, 1.0, a["w"]), a["thick"])


func _arm(sk: Skeleton3D, side: String, target: Vector3, w: float, thick: float) -> void:
	var a := sk.find_bone(D20Contact.B + side + "Arm")
	var b := sk.find_bone(D20Contact.B + side + "ForeArm")
	var c := sk.find_bone(D20Contact.B + side + "Hand")
	var from := sk.get_bone_global_pose(a).origin
	var la := sk.get_bone_rest(b).origin.length()
	var lb := sk.get_bone_rest(c).origin.length()
	var to := target - from.direction_to(target) * thick
	var short := from.distance_to(to) - (la + lb) * 0.985
	if short > 0.0:
		var hips := sk.find_bone(D20Contact.B + "Hips")
		var step := from.direction_to(to) * minf(short, float(Config.value("d27_grip", "lean"))) * w
		step.y *= 0.4
		sk.set_bone_pose_position(hips, sk.get_bone_pose_position(hips) + step)
		from += step
		to = target - from.direction_to(target) * thick
	var way := from.direction_to(to)
	var d := clampf(from.distance_to(to), absf(la - lb) + 0.02, la + lb - 0.004)
	var out := (sk.get_bone_global_pose(b).origin - from).slide(way)   # (the elbow stays on the side where it was)
	out = (out.normalized() + (Vector3(0.35 if side == "Left" else -0.35, -0.8, 0.0)).slide(way) * 0.7).slide(way).normalized()
	var along := (la * la - lb * lb + d * d) / (2.0 * d)
	_aim(sk, a, b, from + way * along + out * sqrt(maxf(la * la - along * along, 0.0)), w)
	_aim(sk, b, c, from + way * d, w)
	_aim(sk, c, sk.find_bone(D20Contact.B + side + "HandMiddle1"), target, w)
	gap[side] = maxf(sk.get_bone_global_pose(c).origin.distance_to(target) - thick, 0.0)


func _aim(sk: Skeleton3D, bone: int, child: int, to: Vector3, w: float) -> void:
	var here := sk.get_bone_global_pose(bone)
	var tip := sk.get_bone_global_pose(child).origin if child >= 0 else here * (sk.get_bone_rest(bone).origin.normalized() * 0.1)
	if here.origin.distance_to(to) < 0.01 or here.origin.distance_to(tip) < 0.005:
		return
	var turned := Quaternion(here.origin.direction_to(tip), here.origin.direction_to(to)) * here.basis.get_rotation_quaternion()
	var parent := sk.get_bone_global_pose(sk.get_bone_parent(bone)).basis.get_rotation_quaternion()
	sk.set_bone_pose_rotation(bone, sk.get_bone_pose_rotation(bone).slerp((parent.inverse() * turned).normalized(), w))
