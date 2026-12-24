class_name D20Contact
extends SkeletonModifier3D
## Draft 21 fixes: Player 1's blows meet the man ([d20_contact]). After the animation:
##  - bare-handed he stands square: the boxing clips turn his hips up to 77 degrees away, here
##    they are held within `square` degrees and the chest and arms are turned back with them;
##  - for a moment around each blow the fist, elbow, knee or foot that strikes is put exactly
##    on the part of the body it is meant for (BLOWS), his head looks there, and if the arm is
##    too short he leans in (at most `lean` metres);
##  - with a stick or a machete the weapon itself is turned onto that part (D20Stick.strike_*).
## BLOWS also says how the man hit flinches (D20Hurt).
## D4Player makes it (`contact`) and calls start() for every blow; his root keeps facing the man.

const B := D4Rig.B
## move -> [what strikes, where, flinch]. l/r = left/right; h hand, f foot, k knee, e elbow, w weapon.
const BLOWS := {
	"strike_jab": ["lh", "head", "back"], "strike_cross": ["rh", "head", "back"], "strike_hook": ["lh", "cheek", "left"],
	"strike_body": ["rh", "belly", "belly"], "strike_front_kick": ["rf", "chest", "chest"], "strike_elbow": ["le", "cheek", "left"],
	"strike_uppercut": ["rh", "chin", "up"], "strike_knee": ["rk", "belly", "belly"], "strike_roundhouse": ["lf", "ribs", "side_r"],
	"counter_strike": ["rh", "head", "back"], "counter_strike_left": ["lh", "head", "back"],
	"fr/flykick": ["rf", "chest", "chest"], "fr/spinheel": ["rf", "chest", "side_l"],
	"stick/slash": ["w", "head", "left"], "stick/rise": ["w", "chin", "up"], "stick/wheel": ["w", "head", "back"], "stick/side": ["w", "ribs", "side_l"],
	"stick/kick": ["rf", "belly", "belly"], "stick/jab": ["w", "head", "back"], "stick/shoulder": ["w", "chest", "chest"], "stick/palm": ["", "chest", "chest"],
	"stick/spin": ["w", "head", "right"], "stick/flip": ["w", "head", "down"], "stick/thrust": ["w", "belly", "belly"], "stick/heli": ["w", "head", "right"],
	"stick/smash": ["w", "head", "down"], "stick/low": ["w", "leg", "leg_l"], "stick/reap": ["w", "leg", "leg_r"],
	"blade/cut": ["w", "chest", "side_l"], "blade/flat": ["w", "chest", "side_r"], "blade/rise": ["w", "chest", "up"], "blade/kick": ["lf", "chest", "chest"],
	"blade/spin": ["w", "chest", "side_r"], "blade/lunge": ["w", "belly", "belly"], "blade/kneel": ["w", "belly", "belly"], "blade/leap": ["w", "head", "down"],
	"blade/low": ["w", "leg", "leg_l"], "blade/riposte": ["w", "chest", "chest"], "blade/circle": ["", "chest", "side_l"], "blade/throw": ["", "chest", "chest"],
	"stick/circle": ["", "head", "right"],
}
const LIMBS := {"h": ["Arm", "ForeArm", "Hand"], "f": ["UpLeg", "Leg", "Foot"], "k": ["UpLeg", "Leg", ""], "e": ["Arm", "ForeArm", ""]}

## Clips in which he stands square to the man, whatever he holds (the hit clip turned him 60 degrees away).
const SQUARE := ["hit_head", "hit_body", "hit_heavy", "dodge_back", "stick/idle", "stick/jab", "stick/kick", "stick/slash", "stick/side", "stick/block", "stick/hold", "stick/blocked", "stick/low",
	"blade/idle", "blade/cut", "blade/flat", "blade/kick", "blade/low", "blade/riposte", "blade/rise", "blade/lunge"]

var player: D4Player
var rig: D4Rig
## Where the blow meets him (world); INF: no blow now. Read by D20Feel and D4Impact.
var point := Vector3.INF
## For tests: how far the fist's (foot's, stick's) surface was from that point at the blow.
var miss := 0.0
var _move := ""
var _what := ""
var _where := ""
var _who: Node3D
var _at := 0.0
var _w := 0.0
var _sq := 0.0
var _state := -1
var _lead := 0.13
var _hold := 0.05
var _leave := 0.15


static func on() -> bool:
	return Config.has_value("d20_contact", "enabled") and bool(Config.value("d20_contact", "enabled"))


static func _f(key: String) -> float:
	return float(Config.value("d20_contact", key))


static func of(p: D4Player) -> D20Contact:
	var c := D20Contact.new()
	c.name = "Contact"
	c.player = p
	c.rig = p.rig
	p.rig.skeleton.add_child(c)
	c._order()
	return c


## After the loose limbs, before the stick and the clothes.
func _order() -> void:
	var sk := rig.skeleton
	for n: String in ["Stick", "Clothes"]:
		var other := sk.get_node_or_null(n)
		if n == "Clothes":
			other = D19Clothes.of(rig)
		if other and other.get_index() < get_index():
			sk.move_child(self, other.get_index())
	var loose := sk.get_node_or_null("Loose")
	if loose and loose.get_index() > get_index():
		sk.move_child(loose, get_index())


## `move` will land on `who` when player.state_time is `at`.
func start(move: String, who: Node3D, at: float) -> void:
	_move = move
	var b: Array = BLOWS.get(move, [])
	_what = b[0] if not b.is_empty() else ""
	_where = b[1] if not b.is_empty() else ""
	_who = who
	_at = at
	_lead = _f("lead")
	_hold = _f("hold")
	_leave = _f("leave")
	_state = player.state
	point = Vector3.INF
	_order()


## A blow of the finisher: `bone` strikes.
## `gap`: seconds since the blow before it (they follow each other quickly).
func start_blow(bone: String, who: Node3D, at: float, last: bool, gap: float) -> void:
	point = Vector3.INF
	_lead = minf(_f("lead"), gap * 0.6)
	_hold = minf(_f("hold"), gap * 0.15)
	_leave = minf(_f("leave"), gap * 0.25)
	_what = ("l" if bone.begins_with("Left") else "r") + ("k" if bone.ends_with("Leg") else ("f" if bone.ends_with("Foot") else "h"))
	_move = "finisher"
	_where = "belly" if _what.ends_with("k") else ("chin" if last else "head")
	_who = who
	_at = at
	_state = player.state


## The place on him for `where`, as the one who strikes sees him (`side`: +1 from his right).
static func place(who: Node3D, where: String, from: Vector3, side: float) -> Vector3:
	var r: D4Rig = who.get("rig")
	var to := (who.global_position - from) * Vector3(1, 0, 1)
	to = to.normalized() if to.length() > 0.01 else Vector3.FORWARD
	var right := to.cross(Vector3.UP)
	var joint := {"head": "head", "cheek": "head", "chin": "head", "chest": "chest", "ribs": "chest", "belly": "spine", "leg": "l_knee"}
	var at := who.global_position + Vector3.UP * 1.2
	if r and r.joints.has(joint.get(where, "chest")):
		at = r.joints[joint.get(where, "chest")].global_position
	match where:
		"head":
			return at + Vector3.UP * 0.12 - to * 0.12
		"cheek":
			return at + Vector3.UP * 0.1 - to * 0.05 + right * side * 0.11
		"chin":
			return at + Vector3.UP * 0.01 - to * 0.1
		"chest":
			return at + Vector3.UP * 0.12 - to * 0.14
		"ribs":
			return at + Vector3.UP * 0.02 - to * 0.05 + right * side * 0.17
		"belly":
			return at + Vector3.UP * 0.06 - to * 0.14
		"leg":
			var other: Vector3 = r.joints["r_knee"].global_position if r else at
			return ((other if from.distance_to(other) < from.distance_to(at) else at) - to * 0.07) * Vector3(1, 0, 1) + Vector3.UP * 0.3
	return at


func _process_modification_with_delta(delta: float) -> void:
	if player == null:
		return
	var sk := get_skeleton()
	var now := rig.anim.current_animation
	var armed: bool = player.weapon != null and player.weapon.armed()
	var kick := _what in ["lf", "rf", "lk", "rk"] and player.state == D4Player.State.STRIKE
	var boxing := now in SQUARE or (not armed and (now == "fight_idle" or (now.begins_with("strike_") or now.begins_with("counter_strike"))))
	_sq = move_toward(_sq, 1.0 if boxing and not (rig.ragdoll and rig.ragdoll.state != "") else 0.0, delta * 7.0)
	if _sq > 0.0:
		_square(sk, deg_to_rad(_f("square_kick" if kick else "square")), smoothstep(0.0, 1.0, _sq))
	if absf(player.legs) > 0.01:   # he steps round the man: the legs go that way, chest and eyes stay on him
		_turn(sk, sk.find_bone(B + "Hips"), player.legs)
		_turn(sk, sk.find_bone(B + "Spine1"), -player.legs)
	var t := player.state_time - _at
	var stick: Variant = player.weapon.stick if armed else null
	if stick:
		stick.strike_w = 0.0
	if _what == "" or player.state != _state or not is_instance_valid(_who) or t < -_lead or t > _hold + _leave:
		_w = 0.0
		return
	_w = smoothstep(-_lead, 0.0, t) * (1.0 - smoothstep(_hold, _hold + _leave, t))
	var side := -1.0 if _what.begins_with("l") else 1.0
	if t <= 0.0 or point == Vector3.INF:  # (after the blow it stays where it met him: he flies off)
		point = place(_who, _where, player.global_position, side)
	_look(sk, _w)
	if _what == "w":
		if stick:
			stick.strike_at = point
			stick.strike_w = _w
			stick.strike_deep = _where in ["head", "chin"] or now in ["stick/thrust", "blade/lunge", "blade/riposte"]
		return
	_put(sk, ("Left" if side < 0.0 else "Right"), _what.right(1), sk.to_local(point), _w)


# --- standing square ------------------------------------------------------------------------------------

func _yaw_of(sk: Skeleton3D, bone: int) -> float:
	var f := (sk.get_bone_global_pose(bone).basis * sk.get_bone_global_rest(bone).basis.inverse()) * Vector3.BACK
	return atan2(f.x, f.z) if Vector2(f.x, f.z).length() > 0.25 else 0.0


## How much to turn back from `yaw` so that at most `most` is left (softly; a full spin is left alone).
static func _back(yaw: float, most: float) -> float:
	return (most * tanh(yaw / most) - yaw) * (1.0 - smoothstep(1.75, 2.8, absf(yaw)))


func _square(sk: Skeleton3D, most: float, w: float) -> void:
	var hips := sk.find_bone(B + "Hips")
	var turn := _back(_yaw_of(sk, hips), most) * w
	_turn(sk, hips, turn)
	var chest := sk.find_bone(B + "Spine1")
	var c := _back(_yaw_of(sk, sk.find_bone(B + "Spine2")), most * 1.1) * w
	_turn(sk, chest, c)
	for s: String in ["Left", "Right"]:  # the guard still points at the man
		_turn(sk, sk.find_bone(B + s + "Arm"), -(turn + c) * 0.7)
	_look(sk, w)


func _turn(sk: Skeleton3D, bone: int, angle: float) -> void:
	if absf(angle) < 0.002:
		return
	var parent := sk.get_bone_parent(bone)
	var p := sk.get_bone_global_pose(parent).basis.get_rotation_quaternion() if parent >= 0 else Quaternion.IDENTITY
	sk.set_bone_pose_rotation(bone, (p.inverse() * Quaternion(Vector3.UP, angle) * p * sk.get_bone_pose_rotation(bone)).normalized())


## His eyes on him.
func _look(sk: Skeleton3D, w: float) -> void:
	var neck := sk.find_bone(B + "Neck")
	var yaw := _yaw_of(sk, sk.find_bone(B + "Head"))
	if absf(yaw) < 2.2:
		_turn(sk, neck, -yaw * 0.8 * w)


# --- the limb ----------------------------------------------------------------------------------------------

func _put(sk: Skeleton3D, side: String, kind: String, target: Vector3, w: float) -> void:
	var names: Array = LIMBS[kind]
	var a := sk.find_bone(B + side + names[0])
	var b := sk.find_bone(B + side + names[1])
	var one_bone := String(names[2]) == ""
	var c := b if one_bone else sk.find_bone(B + side + names[2])
	var from := sk.get_bone_global_pose(a).origin
	var thick: float = {"h": 0.1, "f": 0.08, "k": 0.09, "e": 0.06}[kind]
	var to := target - from.direction_to(target) * thick
	var la := sk.get_bone_rest(b).origin.length()
	var lb := 0.0 if one_bone else sk.get_bone_rest(c).origin.length()
	var short := from.distance_to(to) - (la + lb) * 0.985
	if short > 0.0:  # he leans into it
		var hips := sk.find_bone(B + "Hips")
		var step := from.direction_to(to) * minf(short, _f("lean")) * w
		step.y *= 0.4
		sk.set_bone_pose_position(hips, sk.get_bone_pose_position(hips) + step)
		from += step
		to = target - from.direction_to(target) * thick
	if one_bone:
		_aim(sk, a, b, to, w)
	else:
		var way := from.direction_to(to)
		var d := clampf(from.distance_to(to), absf(la - lb) + 0.02, la + lb - 0.004)
		var out := (sk.get_bone_global_pose(b).origin - from).slide(way)
		if out.length() < 0.03:
			out = (Vector3(1.0 if side == "Left" else -1.0, -0.6, 0) if kind == "h" else Vector3(0, 0.4, 1)).slide(way)
		out = out.normalized()
		var along := (la * la - lb * lb + d * d) / (2.0 * d)
		_aim(sk, a, b, from + way * along + out * sqrt(maxf(la * la - along * along, 0.0)), w)
		_aim(sk, b, c, from + way * d, w)
	miss = maxf(sk.get_bone_global_pose(c).origin.distance_to(target) - thick, 0.0)


func _aim(sk: Skeleton3D, bone: int, child: int, to: Vector3, w: float) -> void:
	var here := sk.get_bone_global_pose(bone)
	var turned := Quaternion(here.origin.direction_to(sk.get_bone_global_pose(child).origin), here.origin.direction_to(to)) * here.basis.get_rotation_quaternion()
	var parent := sk.get_bone_global_pose(sk.get_bone_parent(bone)).basis.get_rotation_quaternion()
	sk.set_bone_pose_rotation(bone, sk.get_bone_pose_rotation(bone).slerp((parent.inverse() * turned).normalized(), w))
