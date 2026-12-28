class_name D28Posture
extends SkeletonModifier3D
## Draft 28: how Player 1 carries himself, on top of any walking, running or standing clip ([d28_posture] in data/draft4.cfg):
##   leans into sharp turns, forward when he starts, back when he brakes; the hips dip a little on every step
##   turns on the spot with head and shoulders first, the hips follow after `pivot_late` seconds (the jacket follows them by itself)
##   turns a shoulder back when he passes close to somebody or through a narrow door
##   after a fight: bent and alert for a while (wind_down), then he pulls his jacket straight
## The feet stay on the ground (D22Legs.leg). It measures how he moves by itself. D22Walk.begin, Player._ready, D4Player._ready.

const B := D4Rig.B
const CLIPS := ["idle", "walk", "run", "hg/run", "d35/jog", "pk/sprint", "pal/creep", "pal/low", "d18_stand", "fight_idle"]
const BONES := ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head", "LeftArm", "LeftForeArm", "LeftHand", "RightArm", "RightForeArm", "RightHand", "LeftFoot", "RightFoot"]

static var _n := {}

var rig: D4Rig
var body: CharacterBody3D
var free := Callable()          # -> bool: nothing else has his hands (suit tug, brushing past)
var lean := 0.0                 # degrees forward
var bank := 0.0                 # degrees to his left
var brush := 0.0                # degrees: + his left shoulder back
var late := 0.0                 # degrees his hips are behind
var alert := 0.0
var tug := -1.0                 # seconds since the suit tug began (-1: none)
var crouch := false             # D22Cover: low and bent on the way to the next cover
var _crouch := 0.0
var out := 0.0                  # degrees he leans out to his left round a corner while he aims (lean_out)
var _out_to := 0.0
var _w := 0.0
var _alert_left := 0.0
var _tug_due := false
var _lean_v := 0.0
var _bank_v := 0.0
var _at := Vector3.INF
var _v := Vector3.ZERO
var _speed_was := 0.0
var _acc := 0.0
var _yaws := PackedFloat32Array()
var _tick := 0
var _brush_goal := 0.0
var _b := {}


static func on() -> bool:
	return Config.has_value("d28_posture", "enabled") and bool(Config.value("d28_posture", "enabled"))


static func f(key: String) -> float:
	if not _n.has(key):
		_n[key] = float(Config.value("d28_posture", key))
	return _n[key]


static func of(r: D4Rig, b: CharacterBody3D, is_free := Callable()) -> D28Posture:
	if not on():
		return null
	var m := r.skeleton.get_node_or_null("Posture") as D28Posture
	if m == null:
		m = D28Posture.new()
		m.name = "Posture"
		m.rig = r
		for n: String in BONES:
			m._b[n] = r.skeleton.find_bone(B + n)
		r.skeleton.add_child(m)
		for c: Node in r.skeleton.get_children():      # before the hands and feet that look for their places
			if c is SkeletonModifier3D and c != m and not c is D22Legs:
				r.skeleton.move_child(m, c.get_index())
				break
	m.body = b
	m.free = is_free
	return m


## The last enemy is down.
func wind_down() -> void:
	_alert_left = f("alert_seconds")
	_tug_due = true
	tug = -1.0


## Asked anew every frame he aims beside an edge: side + 1 = to his left. Without it he is back at once.
func lean_out(side: float) -> void:
	_out_to = side * float(Config.value("d28_cover", "lean_out"))


func _fits() -> bool:
	return rig.is_visible_in_tree() and rig.current() in CLIPS and not (rig.ragdoll and rig.ragdoll.state != "")


func _physics_process(delta: float) -> void:
	if not is_instance_valid(body) or not rig.is_inside_tree() or delta <= 0.0:
		return
	var p := rig.global_position
	var yaw := rig.global_rotation.y
	if _at == Vector3.INF or p.distance_to(_at) > 1.5:      # (put somewhere else)
		_at = p
		_v = Vector3.ZERO
		_speed_was = 0.0
		_yaws.clear()
	var v := (p - _at) / delta
	_at = p
	v.y = 0.0
	_v = _v.lerp(v, 1.0 - exp(-16.0 * delta))
	var ok := _fits()
	_w = move_toward(_w, 1.0 if ok else 0.0, delta * (4.0 if ok else 8.0))
	var speed := _v.length()
	_acc = lerpf(_acc, (speed - _speed_was) / delta, 1.0 - exp(-12.0 * delta))
	_speed_was = speed
	# How he turned.
	_yaws.append(yaw)
	var back := maxi(int(f("pivot_late") / delta), 1)
	while _yaws.size() > back + 1:
		_yaws.remove_at(0)
	var turned := rad_to_deg(angle_difference(_yaws[0], yaw))
	var rate := turned / maxf((_yaws.size() - 1) * delta, delta)          # degrees a second
	var stands := 1.0 - smoothstep(1.2, 3.0, speed)
	late = lerpf(late, clampf(turned, -f("pivot_most"), f("pivot_most")) * lerpf(0.25, 1.0, stands), 1.0 - exp(-40.0 * delta))
	var bank_to := clampf(rate / 90.0 * speed / 5.0 * f("bank"), -f("bank"), f("bank"))
	var lean_to := clampf(_acc * f("lean_by"), -f("brake"), f("lean"))
	for i in 2:      # (springs, in two small steps)
		var dt := delta * 0.5
		_bank_v += ((bank_to - bank) * 90.0 - _bank_v * 15.0) * dt
		bank += _bank_v * dt
		_lean_v += ((lean_to - lean) * 110.0 - _lean_v * 15.0) * dt
		lean += _lean_v * dt
	_tick += 1
	out = lerpf(out, _out_to, 1.0 - exp(-(11.0 if _out_to != 0.0 else 20.0) * delta))
	_out_to = 0.0
	_crouch = lerpf(_crouch, 1.0 if crouch else 0.0, 1.0 - exp(-16.0 * delta))
	var may: bool = ok and (not free.is_valid() or free.call())
	if _tick % 5 == 0:
		_brush_goal = _narrow(speed) if may and speed > 0.5 else 0.0
	brush = lerpf(brush, _brush_goal, 1.0 - exp(-8.0 * delta))
	# After the fight.
	if _alert_left > 0.0:
		_alert_left -= delta
	alert = lerpf(alert, 1.0 if _alert_left > 0.0 and ok else 0.0, 1.0 - exp(-(7.0 if _alert_left > 0.0 else 2.6) * delta))
	if _tug_due and _alert_left <= 0.0 and may and alert < 0.35 and speed < 2.2:
		_tug_due = false
		tug = 0.0
		AudioCues.play("cloth_change", 1.35)
	elif _tug_due and _alert_left <= -6.0:
		_tug_due = false
	if _tug_due and _alert_left <= 0.0:
		_alert_left -= delta
	if tug >= 0.0:
		tug += delta
		if tug > f("tug_seconds") or not may:
			tug = -1.0


## Somebody close beside him, or walls on both sides: which shoulder goes back, how far.
func _narrow(speed: float) -> float:
	var sk := get_skeleton()
	var at := rig.global_position
	var x := sk.global_basis.x.normalized()
	var z := sk.global_basis.z.normalized()
	var best := 0.0
	for n: Node in get_tree().get_nodes_in_group(D28People.GROUP):
		var who := n as Node3D
		if who == null or who == rig or not who.is_visible_in_tree():
			continue
		var d := who.global_position - at
		if absf(d.y) > 1.2 or d.length_squared() > 2.2:
			continue
		var side := d.dot(x)
		var ahead := d.dot(z)
		if ahead < -0.35 or ahead > 1.15 or absf(side) > 0.95 or absf(side) < 0.12:
			continue
		var w := (1.0 - smoothstep(0.55, 0.95, absf(side))) * signf(side)
		if absf(w) > absf(best):
			best = w
	if best != 0.0:
		return best * f("brush")
	var space := rig.get_world_3d().direct_space_state
	var gap := 0.0
	var from := at + Vector3.UP * 1.2 + z * clampf(speed * 0.12, 0.1, 0.5)
	for s: float in [1.0, -1.0]:
		var q := PhysicsRayQueryParameters3D.create(from, from + x * s * 0.62, D28Solid.TOUCH)
		q.exclude = [body.get_rid()]
		var h := space.intersect_ray(q)
		if h.is_empty():
			return 0.0
		gap += from.distance_to(h["position"])
	return f("door") if gap < 1.15 else 0.0


# --- on the skeleton ----------------------------------------------------------------------------------------------------------------

func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if absf(out) > 0.2:      # hips a little, back and head: the gun goes along
		var h := sk.get_bone_global_pose(_b["Hips"])
		var l_ := sk.get_bone_global_pose(_b["LeftFoot"])
		var r_ := sk.get_bone_global_pose(_b["RightFoot"])
		h.origin += Vector3(out * 0.006, -absf(out) * 0.0012, 0)
		sk.set_bone_global_pose(_b["Hips"], h)
		for e: Array in [["Spine", 0.4], ["Spine1", 0.35], ["Spine2", 0.25]]:
			_turn(sk, e[0], Vector3.BACK, -out * float(e[1]))
		_turn(sk, "Neck", Vector3.BACK, out * 0.45)
		D22Legs.leg(sk, "Left", l_)
		D22Legs.leg(sk, "Right", r_)
	if _w <= 0.0:
		return
	var w := smoothstep(0.0, 1.0, _w)
	# The hips behind, everything above them already there.
	if absf(late) > 0.4:
		var back := Basis(Vector3.UP, deg_to_rad(-late * w))
		var h := sk.get_bone_global_pose(_b["Hips"])
		h.basis = back * h.basis
		sk.set_bone_global_pose(_b["Hips"], h)
		_turn(sk, "Spine", Vector3.UP, late * w * 0.45)
		_turn(sk, "Spine1", Vector3.UP, late * w * 0.55)
		_turn(sk, "Head", Vector3.UP, late * w * 0.3)
	var step := 0.0
	var l := sk.get_bone_global_pose(_b["LeftFoot"])
	var r := sk.get_bone_global_pose(_b["RightFoot"])
	var speed := _v.length()
	if speed > 0.5:      # lowest when both feet are far apart: that is the step
		step = pow(clampf(absf(l.origin.z - r.origin.z) / 0.62, 0.0, 1.0), 2.0) * lerpf(f("dip_walk"), f("dip_run"), smoothstep(1.8, 5.0, speed)) * w
	var forward := (lean + alert * f("hunch") + _crouch * 26.0) * w
	var side := bank * w
	var down := step + (alert * f("alert_low") + _crouch * 0.17) * w
	if absf(forward) > 0.15 or absf(side) > 0.15 or down > 0.001:
		var all := Basis(Vector3.BACK, deg_to_rad(-side * 0.4)) * Basis(Vector3.RIGHT, deg_to_rad(forward * 0.3))
		var h := sk.get_bone_global_pose(_b["Hips"])
		h.origin = all * h.origin - Vector3.UP * down
		h.basis = all * h.basis
		sk.set_bone_global_pose(_b["Hips"], h)
		for e: Array in [["Spine", 0.3], ["Spine1", 0.3]]:
			_turn(sk, e[0], Vector3.BACK, -side * float(e[1]))
			_turn(sk, e[0], Vector3.RIGHT, forward * float(e[1]))
		_turn(sk, "Neck", Vector3.BACK, side * 0.6)      # the head stays level
		_turn(sk, "Neck", Vector3.RIGHT, -forward * (0.95 - 0.35 * _crouch))
		D22Legs.leg(sk, "Left", l)
		D22Legs.leg(sk, "Right", r)
	if absf(brush) > 0.3:
		_turn(sk, "Spine1", Vector3.UP, brush * w * 0.5)
		_turn(sk, "Spine2", Vector3.UP, brush * w * 0.5)
		_turn(sk, "Neck", Vector3.UP, -brush * w * 0.8)
	if tug >= 0.0:
		_pull_straight(sk, w)


func _turn(sk: Skeleton3D, bone: String, axis: Vector3, deg: float) -> void:
	var t := sk.get_bone_global_pose(_b[bone])
	t.basis = Basis(axis, deg_to_rad(deg)) * t.basis
	sk.set_bone_global_pose(_b[bone], t)


## Both hands at the front edges of the jacket: one short pull down, one more, and away.
func _pull_straight(sk: Skeleton3D, w: float) -> void:
	var k := clampf(tug / f("tug_seconds"), 0.0, 1.0)
	var on_it := smoothstep(0.0, 0.24, k) * (1.0 - smoothstep(0.76, 1.0, k)) * w
	var pull := smoothstep(0.28, 0.4, k) * 0.05 - smoothstep(0.46, 0.54, k) * 0.035 + smoothstep(0.58, 0.68, k) * 0.045
	var chest := sk.get_bone_global_pose(_b["Spine2"])
	var up := chest.basis.orthonormalized() * sk.get_bone_global_rest(_b["Spine2"]).basis.orthonormalized().inverse()
	_turn(sk, "Neck", Vector3.RIGHT, 5.0 * on_it)
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		var side: String = ["Left", "Right"][i]
		var to := chest.origin + up * Vector3(s * 0.1, 0.075 - pull, f("tug_ahead"))
		_arm(sk, side, to, s, on_it)
	var hero := D25Hero.hero(rig)
	if hero:
		hero.shut_hands = Vector2.ONE * on_it


func _arm(sk: Skeleton3D, side: String, hand: Vector3, s: float, w: float) -> void:
	var a: int = _b[side + "Arm"]
	var b: int = _b[side + "ForeArm"]
	var c: int = _b[side + "Hand"]
	var was := [sk.get_bone_pose_rotation(a), sk.get_bone_pose_rotation(b), sk.get_bone_pose_rotation(c)]
	var root := sk.get_bone_global_pose(a).origin
	var one := root.distance_to(sk.get_bone_global_pose(b).origin)
	var two := sk.get_bone_global_pose(b).origin.distance_to(sk.get_bone_global_pose(c).origin)
	var wrist := hand + Vector3(s * 0.06, -0.035, 0.012)      # (the hand comes from outside)
	var elbow := D28Apart._elbow(root, root + Vector3(s * 0.45, -1.0, -0.12), wrist, one, two)
	for e: Array in [[a, b, elbow], [b, c, wrist]]:
		var t := sk.get_bone_global_pose(e[0])
		var x := t.origin.direction_to(sk.get_bone_global_pose(e[1]).origin)
		t.basis = Basis(D28Limbs._arc(x, t.origin.direction_to(e[2]))) * t.basis
		sk.set_bone_global_pose(e[0], t)
	sk.set_bone_pose_rotation(c, sk.get_bone_rest(c).basis.get_rotation_quaternion())
	var j := 0
	for q: int in [a, b, c]:
		sk.set_bone_pose_rotation(q, (was[j] as Quaternion).slerp(sk.get_bone_pose_rotation(q), w))
		j += 1
