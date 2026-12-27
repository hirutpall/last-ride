class_name D28Gaze
extends SkeletonModifier3D
## Draft 28: he looks at whoever is near: first the eyes, then the head, a little the neck ([d28_gaze] in data/draft4.cfg).
##   D28Gaze.crowd(owner, rig, calm)   for Player 1 (D22Walk.begin, Player._ready): every `every` s it looks who is near him:
##       he looks at the nearest one before him; friends and townspeople near him look at him. Guards never: that would look as if
##       they had seen him.
## More things to look at: put a Node3D into the group "look_target" (it is looked at in its middle, or at its child LookTargetPoint).
## Eyes: the picture on the eyeballs is moved (these heads have no eye bones). Blinking: D25Hero._lids. People of the street
## (D27People) have their eyes in the picture of the whole body: only their head turns.
## Films and talks (`scene`, `spoke`): whoever speaks looks at the one he speaks to (the one who spoke before him, else Player 1,
## else the nearest before him), all others look at him; nobody speaks: everybody at the nearest one before him.
## Not while D27Acting or D4Pose lead the head, in a fight, over a thing, with the hands on a wall before him.

const B := D4Rig.B

const RIGS := "d28_rigs"

var rig: D4Rig
var film_until := -1.0      # seconds: until then a film or a talk leads his eyes
var talks := false          # he speaks or is spoken to: the head goes along further
var _turned := Quaternion.IDENTITY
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


func in_film() -> bool:
	return Time.get_ticks_msec() / 1000.0 < film_until


func _process_modification_with_delta(delta: float) -> void:
	if not is_instance_valid(target):
		target = null
	if in_film():
		_film_look(delta)
		return
	_turned = Quaternion.IDENTITY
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


## In a film the pose is made by hand: the head only turns some way from where the pose has it (also lying, hanging), the eyes
## go all the way.
func _film_look(delta: float) -> void:
	var sk := get_skeleton()
	var i := _ids[2]
	var t := sk.get_bone_global_pose(i)
	var rest := sk.get_bone_global_rest(i).basis.orthonormalized().inverse()
	var acting := rig.skeleton.get_node_or_null("Acting") as D27Acting
	var led := acting != null and acting.look.is_valid()
	var to := Vector3.INF
	if led:
		to = acting.look.call()
	elif target:
		to = place(target)
	var hero := D25Hero.hero(rig)
	var clip := rig.current() if rig.anim else ""
	var out := hero != null and bool((D25Hero._h("eyes_shut") as Array).has(clip.get_file())) or rig.ragdoll != null and rig.ragdoll.state != ""
	var want := Quaternion.IDENTITY
	var see := Vector2.ZERO
	var d := Vector3.ZERO
	if to != Vector3.INF and not out:
		d = (sk.global_basis.orthonormalized().inverse() * (to - head_at())).normalized()
		var f := t.basis.orthonormalized() * rest * Vector3.BACK
		var angle := rad_to_deg(f.angle_to(d))
		if to.distance_to(head_at()) < 0.2 or angle > 140.0:
			d = Vector3.ZERO
		elif not led and f.cross(d).length() > 0.01:
			var most := _f("film_talk") if talks else _f("film_head")
			if clip.begins_with("pk/") or clip in ["run", "sprint"]:
				most = 8.0
			want = Quaternion(f.cross(d).normalized(), deg_to_rad(minf(angle * 0.85, most)))
	_turned = _turned.slerp(want, 1.0 - exp(-_f("film_quick") * delta))
	if absf(_turned.w) < 0.99999:
		var neck := sk.get_bone_global_pose(_ids[1])
		neck.basis = Basis(Quaternion.IDENTITY.slerp(_turned, 0.35)) * neck.basis
		sk.set_bone_global_pose(_ids[1], neck)
		t = Transform3D(Basis(_turned) * t.basis, sk.get_bone_global_pose(i).origin)
		sk.set_bone_global_pose(i, t)
	if d != Vector3.ZERO:
		var l := (t.basis.orthonormalized() * rest).inverse() * d
		see = Vector2(clampf(rad_to_deg(atan2(l.x, l.z)), -22.0, 22.0), clampf(rad_to_deg(-asin(clampf(l.y, -1.0, 1.0))), -12.0, 12.0))
	_next -= delta
	if _next <= 0.0:
		_next = randf_range(0.8, 2.2)
		_jump = Vector2(randf_range(-1.0, 1.0), randf_range(-0.6, 0.6))
	eyes = eyes.lerp(see + _jump, 1.0 - exp(-_f("eyes_quick") * delta))
	_look(eyes)
	weight = 0.0


# --- films and talks --------------------------------------------------------------------------------------------------------------

static var voice: Node3D            # who says the next line (D16Bubble, D23Film; null: found by his name)
static var _casts := {}             # the film -> Callable: Array of its rigs, or Dictionary rig -> whom he looks at
static var _tree: SceneTree
static var _look_in := 0.0
static var _speaker: D4Rig
static var _before: D4Rig           # who spoke before him
static var _speaks_until := 0.0
static var _last := 0.0


## `cast` (asked ten times a second): the rigs of the film now; empty = no film.
static func scene(owner_: Node, cast: Callable) -> void:
	if on():
		_casts[owner_] = cast
		_wake(owner_.get_tree())


static func _wake(tree: SceneTree) -> void:
	if _tree == null and tree:
		_tree = tree
		tree.process_frame.connect(_tick)


## Somebody says something (D25Hero.speak: every box, bubble and film line).
static func spoke(who: String, seconds: float) -> void:
	var by := voice
	voice = null
	if not on() or who == "":
		return
	var r: D4Rig = null
	if is_instance_valid(by):
		r = by as D4Rig if by is D4Rig else by.get("rig") as D4Rig
	_wake(Engine.get_main_loop() as SceneTree)
	if r == null:
		r = _named(who)
	var now := Time.get_ticks_msec() / 1000.0
	if r != _speaker or now - _last > 12.0:
		_before = _speaker if now - _last < 12.0 and _speaker != r else null
	_speaker = r
	_last = now
	_speaks_until = now + maxf(seconds, 1.2) + 0.5


static func _named(who: String) -> D4Rig:
	var cam := _tree.root.get_viewport().get_camera_3d()
	var friends: Array = D27Real.v("friend_names")
	var best: D4Rig = null
	var least := 30.0
	for r: D4Rig in _tree.get_nodes_in_group(RIGS):
		if not r.is_visible_in_tree():
			continue
		var h := D25Hero.hero(r)
		if h == null:
			continue
		if h is D27Friend and ((h as D27Friend).who >= friends.size() or friends[(h as D27Friend).who] != who) or not h is D27Friend and not who in (D25Hero._h("names") as Array):
			continue
		var d := r.global_position.distance_to(cam.global_position) if cam else 1.0
		if d < least:
			least = d
			best = r
	return best


static func _tick() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now < _look_in:
		return
	_look_in = now + 0.1
	if not is_instance_valid(_speaker) or not _speaker.is_inside_tree() or not _speaker.is_visible_in_tree():
		_speaker = null
	if not is_instance_valid(_before) or not _before.is_inside_tree() or not _before.is_visible_in_tree():
		_before = null
	var told := {}
	var people: Array[D4Rig] = []
	for o: Variant in _casts.keys():
		if not is_instance_valid(o) or not (o as Node).is_inside_tree():
			_casts.erase(o)
			continue
		var c: Variant = (_casts[o] as Callable).call()
		if c is Dictionary:
			told.merge(c)
		for r: Variant in (c.keys() if c is Dictionary else c):
			if is_instance_valid(r) and (r as D4Rig).is_inside_tree() and (r as D4Rig).is_visible_in_tree() and not r in people:
				people.append(r)
	var talk := _speaker != null and now < _speaks_until
	if talk:      # (a talk outside a film: who stands near and has eyes)
		for r: D4Rig in _tree.get_nodes_in_group(RIGS):
			if not r in people and r.is_visible_in_tree() and (r == _speaker or D25Hero.hero(r) != null) and r.global_position.distance_to(_speaker.global_position) < 8.0:
				people.append(r)
	for r in people:
		var g := of(r)
		g.film_until = now + 0.35
		var to: D4Rig = told.get(r)
		g.talks = false
		if talk and to == null:
			to = _spoken_to(people) if r == _speaker else _speaker
			g.talks = to != null and r.global_position.distance_to(to.global_position) < 12.0
			if not g.talks:
				to = null
		if to == null:
			to = g._before_him(people, 7.0, 85.0)
		if g.target != to and g.target and to and D25Hero.hero(r):
			D25Hero.hero(r).blink_now()
		g.target = to


static func _spoken_to(people: Array[D4Rig]) -> D4Rig:
	if _before and _before in people:
		return _before
	if D25Hero.hero(_speaker) == null or D25Hero.hero(_speaker) is D27Friend:
		for r in people:
			if r != _speaker and D25Hero.hero(r) and not D25Hero.hero(r) is D27Friend:
				return r
	return of(_speaker)._before_him(people, 10.0, 180.0)


## The nearest one, those before him first.
func _before_him(people: Array[D4Rig], far: float, cone: float) -> D4Rig:
	var best: D4Rig = null
	var least := INF
	var f := rig.skeleton.global_basis.z
	for r in people:
		if r == rig:
			continue
		var d := r.global_position - rig.global_position
		var a := rad_to_deg(Vector3(f.x, 0, f.z).angle_to(Vector3(d.x, 0, d.z)))
		if d.length() > far or a > cone or d.length() < 0.05:
			continue
		var v := d.length() + a / 40.0 - (0.6 if r == target else 0.0)
		if v < least:
			least = v
			best = r
	return best


var _eye_wet: ShaderMaterial

## The irises go there (yaw to his left, pitch down; degrees).
func _look(e: Vector2) -> void:
	var hero := D25Hero.hero(rig)
	if hero == null or hero.head == null or hero.head.mesh == null:
		return
	if _eye_of != hero.head.mesh:
		_eye_of = hero.head.mesh
		_eye_mat = null
		_eye_wet = null
		for i in _eye_of.get_surface_count():
			if (_eye_of as ArrayMesh).surface_get_name(i) == "eyes":
				var wet := hero.head.get_surface_override_material(i) as ShaderMaterial
				if wet:     # Draft 28: D28Joints.eyes
					_eye_wet = wet.duplicate()
					hero.head.set_surface_override_material(i, _eye_wet)
				var m := hero.head.get_surface_override_material(i) as StandardMaterial3D
				if m:       # (his own: the others look elsewhere)
					_eye_mat = m.duplicate()
					_eye_mat.texture_repeat = false
					hero.head.set_surface_override_material(i, _eye_mat)
	if _eye_wet:
		_eye_wet.set_shader_parameter("look", Vector2(-0.5 * sin(deg_to_rad(e.x)), -0.5 * sin(deg_to_rad(e.y))))
	if _eye_mat:
		_eye_mat.uv1_offset = Vector3(-0.5 * sin(deg_to_rad(e.x)), -0.5 * sin(deg_to_rad(e.y)), 0.0)


## Who looks at whom.
class Crowd extends Node:
	var me: D28Gaze
	var _t := 0.0
	var _given: Array[D28Gaze] = []

	func _physics_process(delta: float) -> void:
		_t -= delta
		if _t > 0.0 or not is_instance_valid(me) or not me.rig.is_inside_tree() or me.in_film():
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
