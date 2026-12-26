class_name D28Gaze
extends SkeletonModifier3D
## Draft 28: he looks at whoever is near: first the eyes, then the head, a little the neck ([d28_gaze] in data/draft4.cfg).
##   D28Gaze.crowd(owner, rig, calm)   for Player 1 (D22Walk.begin, Player._ready): every `every` s it looks who is near him:
##       he looks at the nearest one before him; friends and townspeople near him look at him. Guards never: that would look as if
##       they had seen him.
## More things to look at: put a Node3D into the group "look_target" (it is looked at in its middle, or at its child LookTargetPoint).
## Eyes: the picture on the eyeballs is moved (these heads have no eye bones). Blinking: D25Hero._lids. People of the street
## (D27People) have their eyes in the picture of the whole body: only their head turns.
## Not while D27Acting or D4Pose lead the head, in a fight, over a thing, with the hands on a wall before him.

const B := D4Rig.B

var rig: D4Rig
var calm := Callable()
var target: Node3D          # whom he looks at (null: nobody)
var weight := 0.0
var eyes := Vector2.ZERO    # degrees: yaw (+ his left), pitch (+ down)
var _head := Vector2.ZERO
var _neck := 0.0
var _jump := Vector2.ZERO   # the small jumps of the eyes
var _next := 1.0
var _eye_mat: StandardMaterial3D
var _eye_of: Mesh
var _ids: Array[int] = [-1, -1, -1]
var _was := Vector2.ZERO


static func on() -> bool:
	return Config.has_value("d28_gaze", "enabled") and bool(Config.value("d28_gaze", "enabled"))


static var _n := {}

static func _f(key: String) -> float:
	if not _n.has(key):      # (read once: this is asked many times a frame)
		_n[key] = float(Config.value("d28_gaze", key))
	return _n[key]


static func of(r: D4Rig) -> D28Gaze:
	var g := r.skeleton.get_node_or_null("Gaze") as D28Gaze
	if g == null:
		g = D28Gaze.new()
		g.name = "Gaze"
		g.rig = r
		var i := 0
		for n: String in ["Spine2", "Neck", "Head"]:
			g._ids[i] = r.skeleton.find_bone(B + n)
			i += 1
		r.skeleton.add_child(g)
	return g


static func crowd(owner_: Node, r: D4Rig, is_calm: Callable) -> void:
	if not on():
		return
	var c := Crowd.new()
	c.name = "Gazes"
	c.me = D28Gaze.of(r)
	c.me.calm = is_calm
	owner_.add_child(c)


func head_at() -> Vector3:
	var sk := get_skeleton()
	return sk.global_transform * (sk.get_bone_global_pose(_ids[2]).origin + Vector3(0, 0.08, 0.05))


## The place on `n` to look at.
static func place(n: Node3D) -> Vector3:
	var r: Variant = n if n is D4Rig else n.get("rig")
	if r is D4Rig and is_instance_valid(r) and (r as D4Rig).skeleton:
		var sk := (r as D4Rig).skeleton
		return sk.global_transform * (sk.get_bone_global_pose(sk.find_bone(B + "Head")).origin + Vector3(0, 0.08, 0.05))
	var p := n.get_node_or_null("LookTargetPoint") as Node3D
	return p.global_position if p else n.global_position


## Whether `at` lies near enough and before him.
func sees(at: Vector3) -> bool:
	var sk := get_skeleton()
	var d := at - head_at()
	if d.length() > _f("far") or d.length() < 0.25:
		return false
	var z := sk.global_basis.z
	return rad_to_deg(Vector2(z.x, z.z).angle_to(Vector2(d.x, d.z))) < _f("cone") and rad_to_deg(absf(Vector2(z.x, z.z).angle_to(Vector2(d.x, d.z)))) < _f("cone")


func _free() -> bool:
	if calm.is_valid() and not calm.call() or rig.look_target or rig.ragdoll and rig.ragdoll.state != "":
		return false
	var acting := rig.skeleton.get_node_or_null("Acting") as D27Acting
	if acting and acting.look.is_valid():
		return false
	var limbs := rig.skeleton.get_node_or_null("Limbs") as D28Limbs
	if limbs and limbs.brace > 0.1:
		return false
	var hero := D25Hero.hero(rig)
	return hero == null or hero._hard() == 0.0


func _process_modification_with_delta(delta: float) -> void:
	if not is_instance_valid(target):
		target = null
	var want := 0.0
	var to := Vector2.ZERO
	var sk := get_skeleton()
	if target and _free():
		var at := place(target)
		if sees(at):
			var d := (sk.global_basis.orthonormalized().inverse() * (at - head_at())).normalized()
			to = Vector2(rad_to_deg(atan2(d.x, d.z)), rad_to_deg(-asin(clampf(d.y, -1.0, 1.0))))
			want = 1.0
			if (to - _was).length() > 25.0:      # another one: a blink goes with it
				var h := D25Hero.hero(rig)
				if h:
					h.blink_now()
			_was = to
	weight = move_toward(weight, want, delta * (2.2 if want > 0.0 else 3.5))
	if weight <= 0.0 and want == 0.0:
		_look(Vector2.ZERO)
		eyes = Vector2.ZERO
		_head = Vector2.ZERO
		_neck = 0.0
		return
	if want == 0.0:
		to = _was
	var slow := 1.0 - exp(-_f("head_quick") * delta)
	_head = _head.lerp(Vector2(clampf(to.x * _f("head"), -45.0, 45.0), clampf(to.y * _f("head"), -20.0, 20.0)), slow)
	_neck = lerpf(_neck, clampf(to.x * _f("neck"), -20.0, 20.0), slow)
	_next -= delta
	if _next <= 0.0:
		_next = randf_range(0.8, 2.2)
		_jump = Vector2(randf_range(-1.2, 1.2), randf_range(-0.8, 0.8))
	# From wherever the clip has it (it may hang) the head comes up and turns there, the neck helps.
	var w := smoothstep(0.0, 1.0, weight)
	for k in 2:
		var turn := Vector2(_neck, _head.y * 0.4) if k == 0 else _head + Vector2(_neck, 0.0)
		var i := _ids[1 + k]
		var t := sk.get_bone_global_pose(i)
		var goal := Quaternion(Vector3.UP, deg_to_rad(turn.x)) * Quaternion(Vector3.RIGHT, deg_to_rad(turn.y)) * sk.get_bone_global_rest(i).basis.get_rotation_quaternion()
		t.basis = Basis(t.basis.get_rotation_quaternion().slerp(goal, w * (0.55 if k == 0 else 0.92)))
		sk.set_bone_global_pose(i, t)
	# The eyes do the rest, from where the head really looks.
	var f := sk.get_bone_global_pose(_ids[2]).basis.orthonormalized() * sk.get_bone_global_rest(_ids[2]).basis.orthonormalized().inverse() * Vector3.BACK
	var rest := to - Vector2(rad_to_deg(atan2(f.x, f.z)), rad_to_deg(-asin(clampf(f.y, -1.0, 1.0))))
	rest = Vector2(clampf(rest.x, -25.0, 25.0), clampf(rest.y, -15.0, 15.0)) + _jump
	eyes = eyes.lerp(rest * weight, 1.0 - exp(-_f("eyes_quick") * delta))
	_look(eyes)


## The irises go there (yaw to his left, pitch down; degrees).
func _look(e: Vector2) -> void:
	var hero := D25Hero.hero(rig)
	if hero == null or hero.head == null or hero.head.mesh == null:
		return
	if _eye_of != hero.head.mesh:
		_eye_of = hero.head.mesh
		_eye_mat = null
		for i in _eye_of.get_surface_count():
			if (_eye_of as ArrayMesh).surface_get_name(i) == "eyes":
				var m := hero.head.get_surface_override_material(i) as StandardMaterial3D
				if m:       # (his own: the others look elsewhere)
					_eye_mat = m.duplicate()
					_eye_mat.texture_repeat = false
					hero.head.set_surface_override_material(i, _eye_mat)
	if _eye_mat:
		_eye_mat.uv1_offset = Vector3(-0.5 * sin(deg_to_rad(e.x)), -0.5 * sin(deg_to_rad(e.y)), 0.0)


## Who looks at whom.
class Crowd extends Node:
	var me: D28Gaze
	var _t := 0.0
	var _given: Array[D28Gaze] = []

	func _physics_process(delta: float) -> void:
		_t -= delta
		if _t > 0.0 or not is_instance_valid(me) or not me.rig.is_inside_tree():
			return
		_t = D28Gaze._f("every")
		var here := me.head_at()
		var best: Node3D = null
		var least := INF
		var near := []
		for group: String in ["look_target", D28People.GROUP]:
			for n: Node in get_tree().get_nodes_in_group(group):
				var one := n as Node3D
				if one == null or one == me.rig or not one.is_visible_in_tree():
					continue
				var far := one.global_position.distance_to(here)
				if far > D28Gaze._f("far") + 2.0:
					continue
				var guard := one is D22Sentry
				if guard and not one.alive():
					continue
				var at := D28Gaze.place(one)
				if me.sees(at):
					var v := far - (1.0 if one == me.target else 0.0) - (0.7 if group == "look_target" else 0.0)
					if v < least:
						least = v
						best = one
				if not guard and group == D28People.GROUP:
					var r: Variant = one if one is D4Rig else one.get("rig")
					if r is D4Rig and is_instance_valid(r):
						near.append([far, r])
		me.target = best
		near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		near.resize(mini(near.size(), int(D28Gaze._f("at_once"))))
		for g in _given:
			if is_instance_valid(g):
				g.target = null
		_given.clear()
		for e: Array in near:
			var g := D28Gaze.of(e[1])
			g.target = me.rig
			_given.append(g)
