class_name D27Grip
extends SkeletonModifier3D
## Draft 27: hands that really touch: after the animation the left / right hand goes to a place in the world (a head, a
## collar, a wrist) and stays on it however both bodies move. Used by the ending of the Mini Boss (D20Qte).
##   var g := D27Grip.of(rig); g.hold("Right", func() -> Vector3: return place, 0.12); g.let_go("Right", 0.1)
##   g.strike("Right", place, 0.1)   a blow lands there in 0.1 s (game time) and comes back
## Draft 28: `body`: the place is moved onto the skin of that figure (D28Shapes), never inside him. `finger`: the open palm lies
## on it, the fingers point there (a direction in the space of his skeleton: x his left, y up, z ahead); else the fist or
## the finger tips meet it.
##   D27Grip.clasp(a, "Right", b, "Right", 0.12)   each takes the other one's wrist;   D27Grip.wrist(...)   only `a` takes his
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
func hold(side: String, at: Callable, seconds: float, thick := 0.08, body: D4Rig = null, finger := Vector3.ZERO) -> void:
	if not on():
		return
	var w: float = arms[side]["w"] if arms.has(side) else 0.0
	arms[side] = {"at": at, "w": w, "goal": 1.0, "speed": 1.0 / maxf(seconds, 0.01), "thick": thick, "back": 0.0, "body": body, "finger": finger}


func let_go(side: String, seconds: float) -> void:
	if arms.has(side):
		arms[side]["goal"] = 0.0
		arms[side]["speed"] = 1.0 / maxf(seconds, 0.01)


func strike(side: String, at: Callable, seconds: float, stay := 0.05, body: D4Rig = null) -> void:
	hold(side, at, seconds, 0.12 if body else 0.1, body)
	if arms.has(side):
		arms[side]["back"] = seconds + stay


const SLIM := 0.034      # half a wrist
const PALM := 0.026      # from the skin to the middle of the hand
const FIST := 0.14       # from the wrist to the front of the fist
const REACH := 0.075     # from the wrist to the middle of the palm

## `a` takes the wrist of `b` (his "Left", "Right"), or that arm ("LeftArm", "RightForeArm") with one hand: the palm on the side where `a` stands, the fingers round it.
static func wrist(a: D4Rig, side: String, b: D4Rig, his: String, seconds: float, turn := 0.0) -> void:
	if not on():
		return
	var g := D27Grip.of(a)
	g.hold(side, Callable(), seconds)
	g.arms[side]["wrist"] = [b, his, turn]


static func clasp(a: D4Rig, side: String, b: D4Rig, his: String, seconds: float) -> void:
	wrist(a, side, b, his, seconds, 1.0)
	wrist(b, his, a, side, seconds, -1.0)


## On which side of the two forearms the hand of `a` is: two right hands meet palm to palm, a right and a left hand one
## above the other.
static func beside(a: D4Rig, side: String, his: String, line: Vector3) -> Vector3:
	var out := a.skeleton.global_basis.x.normalized() * (-1.0 if side == "Right" else 1.0) if side == his else Vector3.UP
	out = out.slide(line)
	return out.normalized() if out.length() > 0.2 else a.skeleton.global_basis.z.slide(line).normalized()


## Where his wrist belongs so that the two hands clasp: seen from the wrist of the other one, whose forearm points along `line`.
static func apart(a: D4Rig, side: String, his: String, line: Vector3) -> Vector3:
	return line * (REACH - 0.035) + beside(a, side, his, line) * (SLIM + PALM)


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
		if not _place(sk, side, a, true):
			arms.erase(side)
	var hero := D25Hero.hero(rig)
	if hero:
		hero.shut_hands = Vector2(_shuts("Left"), _shuts("Right"))


func _shuts(side: String) -> float:
	return float(arms[side]["w"]) if arms.has(side) and arms[side].has("wrist") else 0.0


func _place(sk: Skeleton3D, side: String, a: Dictionary, leans: bool) -> bool:
	var w := smoothstep(0.0, 1.0, float(a["w"]))
	if a.has("wrist"):
		var who: Variant = a["wrist"][0]
		if not is_instance_valid(who) or not (who as D4Rig).is_inside_tree():
			return false
		var s := D28Shapes.now(who)
		var i: int = {"Left": D28Shapes.L_FORE, "Right": D28Shapes.R_FORE, "LeftForeArm": D28Shapes.L_FORE, "RightForeArm": D28Shapes.R_FORE, "LeftArm": D28Shapes.L_ARM, "RightArm": D28Shapes.R_ARM}[a["wrist"][1]]
		var line: Vector3 = (s[0][i] as Vector3).direction_to(s[1][i])
		var turn: float = a["wrist"][2]
		if turn == 0.0:
			var p := (s[1][i] as Vector3) - line * 0.06 if not str(a["wrist"][1]).ends_with("Arm") else (s[0][i] as Vector3).lerp(s[1][i], 0.55)
			var from := sk.global_transform * sk.get_bone_global_pose(sk.find_bone(D20Contact.B + side + "Arm")).origin
			var to_me := (from - p).slide(line).normalized()
			var up := line if line.y >= 0.0 else -line
			_flat(sk, side, p + to_me * (float(s[2][i]) * 0.85), to_me, to_me.cross(up) * (1.0 if side == "Right" else -1.0), w, leans)
			return true
		var n := beside(rig, side, a["wrist"][1], line) if turn > 0.0 else -beside(who, a["wrist"][1], side, line)
		_flat(sk, side, (s[1][i] as Vector3) - line * 0.035 + n * SLIM, n, -line, w, leans)
		return true
	if not (a["at"] as Callable).is_valid():
		return false
	var at: Vector3 = (a["at"] as Callable).call()
	var body: Variant = a["body"]
	if body is D4Rig and is_instance_valid(body) and D28Apart.on():
		var on_him := D28Shapes.skin(body, at)
		at = on_him[0]
		var f: Vector3 = a["finger"]
		if f != Vector3.ZERO:
			_flat(sk, side, at, on_him[1], (body as D4Rig).skeleton.global_basis.orthonormalized() * f, w, leans)
			return true
		a["thick"] = FIST
	_arm(sk, side, sk.to_local(at), w, a["thick"], leans)
	return true


## The open palm on `p` (world), `n` = out of the skin, the fingers along `f`.
func _flat(sk: Skeleton3D, side: String, p: Vector3, n: Vector3, f: Vector3, w: float, leans: bool) -> void:
	f = f.slide(n)
	f = f.normalized() if f.length() > 0.1 else Vector3.UP.slide(n).normalized()
	var turn := sk.global_basis.orthonormalized().inverse()
	var wrist_ := sk.to_local(p + n * PALM - f * REACH)
	var c := sk.find_bone(D20Contact.B + side + "Hand")
	var was := sk.get_bone_pose_rotation(c)
	_reach(sk, side, wrist_, w, leans)
	n = turn * n
	f = turn * f
	var s := 1.0 if side == "Left" else -1.0
	var rest := Basis(Vector3(s, 0, 0), Vector3.UP, Vector3(s, 0, 0).cross(Vector3.UP))
	var t := sk.get_bone_global_pose(c)
	t.basis = Basis(f, n, f.cross(n)) * rest.transposed() * sk.get_bone_global_rest(c).basis.orthonormalized()
	sk.set_bone_global_pose(c, t)
	sk.set_bone_pose_rotation(c, was.slerp(sk.get_bone_pose_rotation(c), w))
	gap[side] = sk.get_bone_global_pose(c).origin.distance_to(wrist_)


## The body has been moved (D28Apart): the hands go back to their places, without leaning again.
func again() -> void:
	if arms.is_empty() or rig.ragdoll and rig.ragdoll.state != "":
		return
	var sk := get_skeleton()
	for side: String in arms:
		var a: Dictionary = arms[side]
		if a["w"] > 0.0:
			_place(sk, side, a, false)


func _arm(sk: Skeleton3D, side: String, target: Vector3, w: float, thick: float, leans := true) -> void:
	var c := sk.find_bone(D20Contact.B + side + "Hand")
	var from := sk.get_bone_global_pose(sk.find_bone(D20Contact.B + side + "Arm")).origin
	_reach(sk, side, target - from.direction_to(target) * thick, w, leans)
	_aim(sk, c, sk.find_bone(D20Contact.B + side + "HandMiddle1"), target, w)
	gap[side] = maxf(sk.get_bone_global_pose(c).origin.distance_to(target) - thick, 0.0)


## Shoulder and elbow: the wrist goes to `to` (skeleton space).
func _reach(sk: Skeleton3D, side: String, to: Vector3, w: float, leans: bool) -> void:
	var a := sk.find_bone(D20Contact.B + side + "Arm")
	var b := sk.find_bone(D20Contact.B + side + "ForeArm")
	var c := sk.find_bone(D20Contact.B + side + "Hand")
	var from := sk.get_bone_global_pose(a).origin
	var la := sk.get_bone_rest(b).origin.length()
	var lb := sk.get_bone_rest(c).origin.length()
	var short := from.distance_to(to) - (la + lb) * 0.985
	if short > 0.0 and leans:
		var hips := sk.find_bone(D20Contact.B + "Hips")
		var step := from.direction_to(to) * minf(short, float(Config.value("d27_grip", "lean"))) * w
		step.y *= 0.4
		sk.set_bone_pose_position(hips, sk.get_bone_pose_position(hips) + step)
		from += step
	var way := from.direction_to(to)
	var d := clampf(from.distance_to(to), absf(la - lb) + 0.02, la + lb - 0.004)
	var out := (sk.get_bone_global_pose(b).origin - from).slide(way)   # (the elbow stays on the side where it was)
	out = (out.normalized() + (Vector3(0.35 if side == "Left" else -0.35, -0.8, 0.0)).slide(way) * 0.7).slide(way).normalized()
	var along := (la * la - lb * lb + d * d) / (2.0 * d)
	_aim(sk, a, b, from + way * along + out * sqrt(maxf(la * la - along * along, 0.0)), w)
	_aim(sk, b, c, from + way * d, w)


func _aim(sk: Skeleton3D, bone: int, child: int, to: Vector3, w: float) -> void:
	var here := sk.get_bone_global_pose(bone)
	var tip := sk.get_bone_global_pose(child).origin if child >= 0 else here * (sk.get_bone_rest(bone).origin.normalized() * 0.1)
	if here.origin.distance_to(to) < 0.01 or here.origin.distance_to(tip) < 0.005:
		return
	var turned := Quaternion(here.origin.direction_to(tip), here.origin.direction_to(to)) * here.basis.get_rotation_quaternion()
	var parent := sk.get_bone_global_pose(sk.get_bone_parent(bone)).basis.get_rotation_quaternion()
	sk.set_bone_pose_rotation(bone, sk.get_bone_pose_rotation(bone).slerp((parent.inverse() * turned).normalized(), w))
