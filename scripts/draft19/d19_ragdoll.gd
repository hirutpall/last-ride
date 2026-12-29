class_name D19Ragdoll
extends SkeletonModifier3D
## Draft 19 Milestone 9: a body falls loosely under physics ([d19_ragdoll] in
## data/draft4.cfg): deaths, the windscreen crash, big hits.
## The physics are our own and small (no joints of the engine, so nothing shakes and a
## phone can do it): 18 points (POINTS) at the joints fall, hit the ground and walls and
## are held together by sticks (_build). Fixed steps of 1/60 s, drawn in between.
##   D19Ragdoll.fall(rig, node, velocity, 0.1)   # after 0.1 s of his falling clip
##   rig.play("get_up")                          # any other clip: he goes over into it
##   rig.ragdoll.stop()                          # gone at once
## At most `[d19_detail] ragdolls` at once (one more: the plain clip, as before). After
## `seconds` or once he lies still the points are not moved any more ("rest").

const B := D4Rig.B
const STEP := 1.0 / 60.0
const POINTS := ["Hips", "Neck", "", "LeftArm", "RightArm", "LeftForeArm", "RightForeArm", "LeftHand", "RightHand",
		"LeftUpLeg", "RightUpLeg", "LeftLeg", "RightLeg", "LeftFoot", "RightFoot", "LeftToeBase", "RightToeBase", "Spine1"]
## How near the ground each point can come (metres, normal body).
const THICK := [0.12, 0.12, 0.1, 0.1, 0.1, 0.055, 0.055, 0.05, 0.05, 0.09, 0.09, 0.075, 0.075, 0.065, 0.065, 0.035, 0.035, 0.125]
## The bones aimed from one point to the next: [bone, parent bone, from, to].
const LIMBS := [["LeftArm", "LeftShoulder", 3, 5], ["LeftForeArm", "LeftArm", 5, 7], ["RightArm", "RightShoulder", 4, 6], ["RightForeArm", "RightArm", 6, 8],
		["LeftUpLeg", "Hips", 9, 11], ["LeftLeg", "LeftUpLeg", 11, 13], ["LeftFoot", "LeftLeg", 13, 15],
		["RightUpLeg", "Hips", 10, 12], ["RightLeg", "RightUpLeg", 12, 14], ["RightFoot", "RightLeg", 14, 16]]

static var all: Array[D19Ragdoll] = []  # those that move now

var rig: D4Rig
var body: Node3D  # goes along with him (a driver, Player 1); or null
var state := ""  # "", "wait" (his clip still runs), "fall", "rest", "back" (into a clip)
var floor_y := 0.0
var touched := false  # he has hit the ground
var fastest := 0.0  # of his points now (m/s)
var steps := 0
var _wait := 0.0
var _push := Vector3.ZERO
var _t := 0.0
var _still := 0.0
var _left := 0.0  # time not stepped yet
var _p := PackedVector3Array()
var _was := PackedVector3Array()
var _seen := PackedVector3Array()
var _seen_dt := 0.0
var _thick := PackedFloat32Array()
var _a := PackedInt32Array()
var _b := PackedInt32Array()
var _long := PackedFloat32Array()
var _stiff := PackedFloat32Array()  # below 0: only keeps them apart
var _bone := {}
var _rest := PackedVector3Array()
var _from := {}  # bone index -> turn in the last picture of the clip
var _from_at := Vector3.ZERO
var _last := {}  # bone index -> turn now
var _last_at := Transform3D()
var _keep := ""
var _tone_from := 0
var _tone_to := 0
var settle := 0.0  # after getting up: how long D4Rig still eases his height
var _spin := 0.0  # all of him flies (a kick, out of a car) and turns so fast on the way (rad/s)
var gets_up := false  # he will: he rolls on his back meanwhile


static func on() -> bool:
	return Config.has_value("d19_ragdoll", "enabled") and bool(Config.value("d19_ragdoll", "enabled"))


static func _f(key: String) -> float:
	return float(Config.value("d19_ragdoll", key))


## True if he falls loosely; false: nothing happens, his clip goes on.
static func fall(r: D4Rig, node: Node3D, velocity: Vector3, wait := 0.0, ground := NAN, spin := 0.0) -> bool:
	if not on() or r == null or not r.is_inside_tree():
		return false
	all = all.filter(func(x: Variant) -> bool: return is_instance_valid(x) and x.is_inside_tree() and x.state in ["wait", "fall"])
	if all.size() >= int(D19Detail.value("ragdolls")) and not all.has(r.ragdoll):
		return false
	var me := r.ragdoll
	if me == null:
		me = D19Ragdoll.new()
		me.name = "Ragdoll"
		me.rig = r
		r.ragdoll = me
		r.skeleton.add_child(me)
		me._build()
	# After the poses, before the clothes (they crease by the bent joints).
	var clothes := D19Clothes.of(r)
	r.skeleton.move_child(me, clothes.get_index() if clothes and clothes.get_index() < me.get_index() else (clothes.get_index() - 1 if clothes else -1))
	me.body = node
	me.floor_y = ground if is_finite(ground) else (node if node else r as Node3D).global_position.y
	me._push = velocity
	me._spin = spin
	me.gets_up = false
	me._wait = wait
	me._t = 0.0
	me._still = 0.0
	me._left = 0.0
	me.steps = 0
	me.touched = false
	me._seen.clear()
	me._keep = r.anim.assigned_animation
	me.state = "wait"
	me.active = true
	if not all.has(me):
		all.append(me)
	return true


## The blow on the ground: he slides on with this speed (m/s) at most.
func brake(speed: float) -> void:
	for i in _p.size():
		var v := (_p[i] - _was[i]) / STEP
		var flat := Vector3(v.x, 0, v.z).limit_length(speed)
		_was[i] = _p[i] - Vector3(flat.x, v.y, flat.z) * STEP


## Where his hips are (world).
func hips() -> Vector3:
	return _p[0] if _p.size() > 0 and holds() else rig.global_position + Vector3.UP * 0.95


func holds() -> bool:
	return state == "fall" or state == "rest"


## D4Rig.play asks: does he stay as he lies? The clip he fell with, and the others that
## only say "he lies", change nothing.
func keeps(clip: String) -> bool:
	if state == "wait":
		if clip != _keep:
			stop()
		return false
	if not holds():
		return false
	if clip == _keep or clip in ["knockdown", "finisher_react", "defeated"]:
		return true
	_go_back()
	return false


## Over into the clip that begins now.
func _go_back() -> void:
	state = "back"
	_t = 0.0
	_from = _last.duplicate()
	_seen.clear()
	all.erase(self)


func stop() -> void:
	state = ""
	active = false
	all.erase(self)


func _exit_tree() -> void:
	all.erase(self)


# --- the points and sticks ----------------------------------------------------------------------

func _build() -> void:
	var sk := rig.skeleton
	for i in sk.get_bone_count():
		_bone[sk.get_bone_name(i).trim_prefix(B)] = i
	var wide: float = rig.size.get("limbs", 1.0)
	var deep: float = rig.size.get("depth", 1.0)
	for i in POINTS.size():
		var at: Vector3
		if POINTS[i] == "":
			at = rig._rest("Head") + Vector3(0, 0.2, 0)
		else:
			at = rig._rest(POINTS[i])
		_rest.append(at)
		_thick.append(THICK[i] * (deep if i in [0, 1, 17, 3, 4] else (wide if i != 2 else 1.0)))
	# Stiff: the hips, the chest, the head, arms, legs, feet.
	for s: Array in [[0, 9], [0, 10], [9, 10], [17, 9], [17, 10], [0, 17], [17, 1], [1, 3], [1, 4], [3, 4], [17, 3], [17, 4], [1, 2],
			[3, 5], [4, 6], [5, 7], [6, 8], [9, 11], [10, 12], [11, 13], [12, 14], [13, 15], [14, 16]]:
		_stick(s[0], s[1], 1.0)
	# Loose: the back bends and turns a little, the feet too.
	for s: Array in [[0, 1, 0.25], [3, 10, 0.12], [4, 9, 0.12], [3, 9, 0.12], [4, 10, 0.12], [11, 15, 0.3], [12, 16, 0.3], [2, 3, 0.15], [2, 4, 0.15]]:
		_stick(s[0], s[1], s[2])
	# In the first moment he is still a little stiff: he goes over instead of folding up.
	_tone_from = _a.size()
	for s: Array in [[9, 13], [10, 14], [1, 11], [1, 12], [0, 2], [17, 13], [17, 14]]:
		_stick(s[0], s[1], 0.01)
	_tone_to = _a.size()
	# Never nearer: arms and legs stay out of the body and of each other.
	var big: float = float(rig.size.get("width", 1.0)) * float(rig.size.get("torso_width", 1.0))
	for s: Array in [[5, 17, 0.2 * big], [6, 17, 0.2 * big], [7, 17, 0.19 * deep], [8, 17, 0.19 * deep], [7, 0, 0.19 * deep], [8, 0, 0.19 * deep], [7, 2, 0.17], [8, 2, 0.17],
			[11, 12, 0.15 * wide], [13, 14, 0.13 * wide], [11, 17, 0.27], [12, 17, 0.27], [7, 8, 0.1], [11, 14, 0.12 * wide], [12, 13, 0.12 * wide]]:
		_stick(s[0], s[1], -1.0, s[2])
	# An arm and a leg never fold up fully.
	for s: Array in [[3, 7, 0.45], [4, 8, 0.45], [9, 13, 0.45], [10, 14, 0.45]]:
		_stick(s[0], s[1], -1.0, _rest[s[0]].distance_to(_rest[s[1]]) * float(s[2]))


func _stick(a: int, b: int, stiff: float, long := -1.0) -> void:
	_a.append(a)
	_b.append(b)
	_stiff.append(stiff)
	_long.append(long if long >= 0.0 else _rest[a].distance_to(_rest[b]))


## Where the points are in his picture now (world).
func _look() -> PackedVector3Array:
	var sk := rig.skeleton
	var out := PackedVector3Array()
	for i in POINTS.size():
		var g := sk.get_bone_global_pose(_bone["Head" if POINTS[i] == "" else POINTS[i]])
		out.append(sk.global_transform * (g * Vector3(0, 0.2, 0) if POINTS[i] == "" else g.origin))
	return out


func _begin(now: PackedVector3Array, dt: float) -> void:
	var sk := rig.skeleton
	state = "fall"
	_t = 0.0
	for i in sk.get_bone_count():
		_from[i] = sk.get_bone_pose_rotation(i)
	_from_at = now[0]
	for n in sk.get_children():
		if n is D7Spring:
			n.release()
	_p = now.duplicate()
	_was = now.duplicate()
	for k in 6:
		_hold()
	# He keeps the speed of his clip, and gets the push: more the higher up.
	var low := now[0].y - 0.9
	var flat := Vector3(_push.x, 0, _push.z).normalized()
	for i in _p.size():
		_p[i].y = maxf(_p[i].y, floor_y + _thick[i])
		var v := ((now[i] - _seen[i]) / dt).limit_length(5.0) if dt > 0.0001 and _seen.size() > i else Vector3.ZERO
		var high := clampf((now[i].y - low) / 1.5, 0.0, 1.0)
		v = v * 0.6 + _push * (1.0 if _spin != 0.0 else lerpf(_f("push_feet"), 1.0, high))
		if _spin != 0.0:  # head first over
			var off := now[i] - now[0]
			v += (flat * off.y - Vector3.UP * off.dot(flat)) * _spin
		# (a little uneven, so that no two fall the same)
		v += Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * _f("uneven") * high
		_was[i] = _p[i] - v * STEP


func _step() -> void:
	steps += 1
	var g := 9.8 * STEP * STEP
	# Tired towards the end: he comes to rest softly.
	var tired := smoothstep(_f("seconds") * 0.55, _f("seconds"), _t)
	var keep := 1.0 - lerpf(_f("damping"), 0.35, tired)
	var before := _p.duplicate()
	for i in _p.size():
		var v := (_p[i] - _was[i]) * keep
		_was[i] = _p[i]
		_p[i] += v.limit_length(0.5) + Vector3(0, -g, 0)
	var tone := _f("tone") * (1.0 - smoothstep(0.0, _f("tone_seconds"), _t))
	for k in range(_tone_from, _tone_to):
		_stiff[k] = tone
	if gets_up and tired < 0.5:
		_roll_over()
	for k in int(D19Detail.value("ragdoll_firm")):
		_bend()
		_hold()
		_ground()
	_walls(before)
	var rub := _f("friction") * 9.8 * STEP * STEP
	fastest = 0.0
	for i in _p.size():
		var v := _p[i] - _was[i]
		if _p[i].y <= floor_y + _thick[i] + 0.004:
			if not touched and i in [0, 1, 2, 17]:
				touched = true
			var flat := Vector3(v.x, 0, v.z)
			flat = flat.move_toward(Vector3.ZERO, rub)
			v = Vector3(flat.x, minf(v.y, 0.0) * 0.0, flat.z)
			_was[i] = _p[i] - v
		fastest = maxf(fastest, v.length() / STEP)


func _hold() -> void:
	for k in _a.size():
		var i := _a[k]
		var j := _b[k]
		var way := _p[j] - _p[i]
		var d := way.length()
		if d < 0.0001:
			continue
		var stiff := _stiff[k]
		if stiff < 0.0:
			if d >= _long[k]:
				continue
			stiff = 0.5
		way *= (d - _long[k]) / d * 0.5 * stiff
		_p[i] += way
		_p[j] -= way


## Knees bend only backwards, elbows only forwards.
func _bend() -> void:
	var side := (_p[9] - _p[10]).normalized()
	var front := side.cross((_p[17] - _p[0]).normalized())  # (+X left, +Y up: +Z is the front)
	for s: Array in [[9, 11, 13], [10, 12, 14]]:
		_joint(s, front, 0.02)
	side = (_p[3] - _p[4]).normalized()
	front = side.cross((_p[1] - _p[17]).normalized())
	for s: Array in [[3, 5, 7], [4, 6, 8]]:
		_joint(s, -front, 0.0)


## With his face down: one side of him is lifted, the other pressed down, till he lies on
## his back or side.
func _roll_over() -> void:
	var long := (_p[1] - _p[0]).normalized()
	var side := (_p[3] - _p[4]).normalized()
	var front := side.cross(long)
	if front.y > -0.1 or absf(long.y) > 0.75:
		return
	var way := 1.0 if side.y >= 0.0 else -1.0
	var lift := Vector3.UP * _f("roll_over") * STEP * STEP * way
	for i: int in [3, 9]:
		_p[i] += lift
	for i: int in [4, 10]:
		_p[i] -= lift


func _joint(s: Array, way: Vector3, least: float) -> void:
	var along: Vector3 = (_p[s[2]] - _p[s[0]]).normalized()
	way = way - along * way.dot(along)
	if way.length() < 0.3:
		return
	way = way.normalized()
	var off := (_p[s[1]] - (_p[s[0]] + _p[s[2]]) * 0.5).dot(way) - least
	if off < 0.0:
		_p[s[1]] -= way * off * 0.4
		_p[s[0]] += way * off * 0.2
		_p[s[2]] += way * off * 0.2


func _ground() -> void:
	for i in _p.size():
		if _p[i].y < floor_y + _thick[i]:
			_p[i].y = floor_y + _thick[i]


## Autos, walls, shops (not people): the hips, the neck and by turns a hand or foot.
func _walls(before: PackedVector3Array) -> void:
	var space := rig.get_world_3d().direct_space_state
	for i: int in [0, 1, [2, 7, 8, 13, 14][steps % 5]]:
		var way := _p[i] - before[i]
		way.y = 0.0
		if way.length() < 0.004:
			continue
		var q := PhysicsRayQueryParameters3D.create(before[i], _p[i] + way.normalized() * (_thick[i] + 0.05), 1 | D22Palace.LAYER)
		if body is CollisionObject3D:
			q.exclude = [(body as CollisionObject3D).get_rid()]
		var hit := space.intersect_ray(q)
		if hit.is_empty() or hit.collider is CharacterBody3D and not hit.collider is D24Car or absf((hit.normal as Vector3).y) > 0.7:
			continue
		var out: Vector3 = hit.normal
		out.y = 0.0
		out = out.normalized()
		var deep := ((hit.position as Vector3) + out * (_thick[i] + 0.05) - _p[i]).dot(out)
		if deep > 0.0:
			# All of him stops there, or he would be pulled through.
			for k in _p.size():
				_p[k] += out * minf(deep, 0.3) * (1.0 if k == i else 0.6)
				var v := _p[k] - _was[k]
				if v.dot(out) < 0.0:
					_was[k] = _p[k] - (v - out * v.dot(out) * 1.2)


# --- the picture ---------------------------------------------------------------------------------------

func _process_modification_with_delta(delta: float) -> void:
	if state == "" or rig == null:
		return
	if body and "slow" in body:
		delta *= float(body.slow)
	var sk := rig.skeleton
	match state:
		"wait":
			_wait -= delta
			var now := _look()
			if _wait <= 0.0 and _seen.size() > 0:
				_begin(now, _seen_dt)
			else:
				_seen = now
				_seen_dt = delta
				if delta <= 0.0:
					_seen_dt = STEP
				return
		"back":
			_step_back(delta)
			return
	if state == "fall":
		_t += delta
		_left = minf(_left + delta, STEP * 4.0)
		while _left >= STEP:
			_left -= STEP
			_step()
		_still = _still + delta if touched and fastest < _f("still") else 0.0
		if touched and (_still > 0.25 or _t > _f("seconds")) or _t > 12.0:
			state = "rest"
			_was = _p.duplicate()
			_fit_body()
			all.erase(self)
	var k := _left / STEP
	var at := PackedVector3Array()
	for i in _p.size():
		at.append(_was[i].lerp(_p[i], k) if state == "fall" else _p[i])
	if body and state == "fall":
		body.global_position = Vector3(at[0].x, body.global_position.y, at[0].z)
	_draw_bones(sk, at)


func _frame(x: Vector3, y: Vector3) -> Basis:
	y = y.normalized()
	x = (x - y * x.dot(y)).normalized()
	return Basis(x, y, x.cross(y))


func _draw_bones(sk: Skeleton3D, world: PackedVector3Array) -> void:
	var inv := sk.global_transform.affine_inverse()
	var at := PackedVector3Array()
	for w in world:
		at.append(inv * w)
	var turns := {}  # bone name -> its turn in the skeleton
	var hips := _frame(at[9] - at[10], at[17] - at[0]) * _frame(_rest[9] - _rest[10], _rest[17] - _rest[0]).inverse()
	var chest := _frame(at[3] - at[4], at[1] - at[17]) * _frame(_rest[3] - _rest[4], _rest[1] - _rest[17]).inverse()
	var hq := hips.get_rotation_quaternion()
	var cq := chest.get_rotation_quaternion()
	turns["Hips"] = hips
	turns["Spine"] = Basis(hq.slerp(cq, 0.3))
	turns["Spine1"] = Basis(hq.slerp(cq, 0.75))
	for n: String in ["Spine2", "LeftShoulder", "RightShoulder"]:
		turns[n] = chest
	var head := _aim(chest, _rest[2] - _rest[1], at[2] - at[1])
	turns["Neck"] = Basis(cq.slerp(head.get_rotation_quaternion(), 0.5))
	turns["Head"] = head
	for l: Array in LIMBS:
		turns[l[0]] = _aim(turns[l[1]], _rest[l[3]] - _rest[l[2]], at[l[3]] - at[l[2]])
	# (every turn above is "how far from the rest pose"; now each bone in its parent)
	var ease_in := smoothstep(0.0, _f("ease_in"), _t) if state == "fall" else 1.0
	for i in sk.get_bone_count():
		var named := sk.get_bone_name(i).trim_prefix(B)
		var q: Quaternion = _from.get(i, Quaternion.IDENTITY)
		if turns.has(named):
			var mine: Basis = (turns[named] as Basis) * sk.get_bone_global_rest(i).basis
			var up := sk.get_bone_parent(i)
			if up >= 0:
				var over := sk.get_bone_name(up).trim_prefix(B)
				mine = ((turns[over] as Basis) * sk.get_bone_global_rest(up).basis).inverse() * mine
			var to := mine.orthonormalized().get_rotation_quaternion()
			q = q.slerp(to, ease_in)
		sk.set_bone_pose_rotation(i, q)
		_last[i] = q
	var h: int = _bone["Hips"]
	sk.set_bone_pose_position(h, at[0])
	_last_at = sk.global_transform * Transform3D(sk.get_bone_global_pose(h).basis, at[0])


## `from` (a turn) and then the shortest way so that its `rest` direction points to `to`.
func _aim(from: Basis, rest: Vector3, to: Vector3) -> Basis:
	var a := (from * rest).normalized()
	var b := to.normalized()
	if a.dot(b) < -0.9999 or b == Vector3.ZERO:
		return from
	return Basis(Quaternion(a, b)) * from


## His node goes where his clip lies in the same place and direction (nothing is seen of
## it: he is drawn from the points). So whoever comes to drag him finds his hands, and he
## gets up where he lies.
func _fit_body() -> void:
	if body == null or state == "rest" and not body is D4Driver:
		return
	var now := _look()
	var lies := _p[1] - _p[0]
	var clip := now[1] - now[0]
	lies.y = 0.0
	clip.y = 0.0
	if lies.length() > 0.2 and clip.length() > 0.2:
		body.global_rotation.y += clip.signed_angle_to(lies, Vector3.UP)
	now = _look()
	body.global_position += Vector3(_p[0].x - now[0].x, 0, _p[0].z - now[0].z)


## From how he lies over into the new clip.
func _step_back(delta: float) -> void:
	var sk := rig.skeleton
	var h: int = _bone["Hips"]
	if _t == 0.0:
		_fit_body()
	_t += maxf(delta, 0.0001)
	var k := smoothstep(0.0, _f("back_seconds"), _t)
	if k >= 1.0:
		stop()
		settle = 0.3
		return
	var to := sk.global_transform * sk.get_bone_global_pose(h)
	var hips := Transform3D(Basis(_last_at.basis.get_rotation_quaternion().slerp(to.basis.get_rotation_quaternion(), k)), _last_at.origin.lerp(to.origin, k))
	var mine := sk.global_transform.affine_inverse() * hips
	for i in sk.get_bone_count():
		if i != h:
			sk.set_bone_pose_rotation(i, (_from[i] as Quaternion).slerp(sk.get_bone_pose_rotation(i), k))
	sk.set_bone_pose_position(h, mine.origin)
	sk.set_bone_pose_rotation(h, mine.basis.orthonormalized().get_rotation_quaternion())
	# Turning over he would dip into the ground: up as far as his lowest point.
	var sunk := 0.0
	var now := _look()
	for i in now.size():
		sunk = maxf(sunk, floor_y + _thick[i] * 0.9 - now[i].y)
	if sunk > 0.0:
		sk.set_bone_pose_position(h, mine.origin + sk.global_transform.basis.inverse() * Vector3(0, sunk, 0))
