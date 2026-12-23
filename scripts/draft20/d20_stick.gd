class_name D20Stick
extends SkeletonModifier3D
## Draft 20: the stick in his hands. After the animation it lays the stick where
## the clip says (D20Moves: the nodes StickPlace and StickHands), then puts both
## hands exactly onto it. In a clip without a stick (dodge, being hit) it simply
## stays in his right fist. The blur and the warp behind it: D20Swish.
##   var s := D20Stick.new(); s.hold(rig); ... s.let_go()

const B := D4Rig.B
const FIST := 0.075  # from the wrist to the middle of the fist

static var _mats := {}
static var _mesh := {}

var rig: D4Rig
var model: MeshInstance3D
var tip := Vector3.ZERO  # its fast end, in the world
var tail := Vector3.ZERO
var off_by := 0.0  # for tests: how far the right fist is from the stick (m)
var _w := 0.0
var _long := 1.75
var _swish: D20Swish
var lib := D20Moves.LIB  # in the clips of this library it knows its place
var loose_back := 0.18  # in any other clip: held so far behind its middle (of its length)
## D20Finish: it goes exactly there (world), as much as `aimed` says; the hands follow.
var aim := Transform3D()
var aimed := 0.0
## D20Contact: at the moment of a blow it is turned round his fist onto this point (world);
## `strike_deep`: the end itself has to meet him, not just some part of it.
var strike_at := Vector3.ZERO
var strike_w := 0.0
var strike_deep := false
var stow_in := ""  # while this clip plays it is on his back
var _stowed := 0.0


static func _f(key: String) -> float:
	return float(Config.value("d20_stick", key))


## One stick (the middle at 0, the tip at +z), `long` metres; used for the ones on the ground too.
static func make_model(long: float, cut := 0) -> MeshInstance3D:
	var key := "%.2f/%d" % [long, cut]
	if not _mesh.has(key):
		if _mats.is_empty():
			for e: Array in [["wood", Config.value("d20_stick", "color"), 0.55], ["grip", Config.value("d20_stick", "grip_color"), 0.9], ["raw", Color(0.85, 0.68, 0.42), 0.95]]:
				var m := StandardMaterial3D.new()
				m.albedo_color = e[1]
				m.roughness = e[2]
				_mats[e[0]] = m
		var s := D18Shapes.new()
		var r := _f("thick") * 0.5
		if cut == 0:
			s.cyl("wood", r, long, V0, "z", 8, r * 0.88)
			s.cyl("grip", r * 1.12, 0.3, Vector3(0, 0, -long * 0.18), "z", 8)
			for z: float in [-0.5, 0.5]:
				s.cyl("grip", r * 1.18, 0.05, Vector3(0, 0, long * z * 0.985), "z", 8)
			for z: float in [-0.29, 0.07, 0.24, 0.37]:  # the knots of a bamboo lathi
				s.cyl("wood", r * 1.13, 0.018, Vector3(0, 0, long * z), "z", 8)
		else:  # a half, its broken end towards +z, with splinters
			s.cyl("wood", r, long, V0, "z", 8)
			for i in 5:
				var a := TAU * i / 5.0
				s.cyl("raw", r * 0.42, 0.09 + 0.05 * (i % 3), Vector3(cos(a) * r * 0.55, sin(a) * r * 0.55, long * 0.5 + 0.02), "z", 4, 0.001)
		_mesh[key] = s.mesh(_mats)
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh[key]
	return mi

const V0 := Vector3.ZERO


func hold(r: D4Rig) -> void:
	rig = r
	name = "Stick"
	_make()
	r.skeleton.add_child(self)
	# After the poses, before the clothes.
	var clothes := D19Clothes.of(r)
	if clothes:
		r.skeleton.move_child(self, clothes.get_index())
	r.skeleton.add_child(model)
	_swish = D20Swish.new()
	r.add_child(_swish)


func _make() -> void:
	_long = _f("long")
	model = make_model(_long)


## (D20Machete: the edge)
func _turned(at: Transform3D, _delta: float) -> Transform3D:
	return at


func _trace(there: Transform3D, delta: float) -> void:
	tip = there.origin + there.basis.z.normalized() * _long * 0.5
	tail = there.origin - there.basis.z.normalized() * _long * 0.5
	_swish.draw(there.orthonormalized(), _long, delta)


func let_go() -> void:
	for n: Node in [model, _swish]:
		if is_instance_valid(n):
			n.queue_free()
	queue_free()


## Where the stick is now, in the world (the tip at +z).
func place() -> Transform3D:
	return model.global_transform


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	var playing := rig.anim.current_animation
	var knows := playing.begins_with(lib + "/") or (playing == "" and rig.anim.assigned_animation.begins_with(lib + "/"))
	if rig.ragdoll and rig.ragdoll.state != "":
		knows = false
	_w = move_toward(_w, 1.0 if knows else 0.0, delta * _f("ease"))
	# In the fist: across the palm, the tip ahead of him.
	var hand := sk.find_bone(B + "RightHand")
	var rest := sk.get_bone_global_rest(hand)
	var out := (rest.origin - sk.get_bone_global_rest(sk.find_bone(B + "RightForeArm")).origin).normalized()
	var loose := sk.get_bone_global_pose(hand) * (rest.affine_inverse() * Transform3D(Basis(), rest.origin + out * FIST + Vector3.BACK * _long * loose_back))
	var at := loose.orthonormalized()
	if _w > 0.0:
		var mark: Node3D = sk.get_node(D20Moves.PLACE)
		var to := Transform3D(Basis(mark.quaternion), mark.position)
		at = at.interpolate_with(to, smoothstep(0.0, 1.0, _w))
		if aimed > 0.0:
			at = at.interpolate_with(sk.global_transform.affine_inverse() * aim, aimed).orthonormalized()
		if strike_w > 0.01:
			at = _meet(at, sk.to_local(strike_at), (sk.get_node(D20Moves.HANDS) as Node3D).position.x)
		var hands: Vector3 = (sk.get_node(D20Moves.HANDS) as Node3D).position
		var way := at.basis.z
		_onto(sk, "Right", at.origin + way * hands.x, way, _w)
		if hands.z > 0.02:
			_onto(sk, "Left", at.origin + way * hands.y, way, _w * hands.z)
		off_by = (sk.get_bone_global_pose(hand) * (Vector3.UP * 0.0)).distance_to(at.origin + way * hands.x) - FIST
	_stowed = move_toward(_stowed, 1.0 if stow_in != "" and playing == stow_in else 0.0, delta * 5.0)
	if _stowed > 0.0:  # (step 5: the machete on his back while he smokes)
		var back := sk.find_bone(B + "Spine2")
		var rest_b := sk.get_bone_global_rest(back)
		var down := Vector3(0.55, -1.0, 0.0).normalized()
		var on := Transform3D(Basis(down.cross(Vector3.BACK), Vector3.BACK, down).orthonormalized(), rest_b.origin + Vector3(-0.2, 0.26, -0.175))
		at = at.interpolate_with(sk.get_bone_global_pose(back) * rest_b.affine_inverse() * on, smoothstep(0.0, 1.0, _stowed)).orthonormalized()
	model.transform = _turned(at, delta) if _stowed < 0.5 else at
	if _stowed <= 0.0:
		_trace(sk.global_transform * at, delta)


## `at` turned (and drawn back a little) so that its striking end meets `to`.
func _meet(at: Transform3D, to: Vector3, hand: float) -> Transform3D:
	var way := at.basis.z.normalized()
	var fist := at.origin + way * hand
	var ends := _ends()  # how far its two ends are from its middle
	var tip_ := at.origin + way * ends.x
	var tail_ := at.origin + way * ends.y
	var end := tip_ if ends.y == 0.0 or tip_.distance_to(to) <= tail_.distance_to(to) else tail_
	var now := fist.direction_to(end)
	var want := fist.direction_to(to)
	var angle := now.angle_to(want)
	if angle > 0.001 and angle < 2.4:
		var turn := Quaternion(now.cross(want).normalized(), minf(angle, 1.9) * strike_w)
		at = Transform3D(Basis(turn) * at.basis, fist + turn * (at.origin - fist))
	var over := fist.distance_to(end) - fist.distance_to(to)
	if strike_deep or over > 0.12:
		at.origin -= want * clampf(over - (0.0 if strike_deep else 0.12), -0.3, 0.45) * strike_w
	return at


func _ends() -> Vector2:
	return Vector2(_long * 0.5, -_long * 0.5)


## A hand onto the stick: arm and forearm reach for it, the fist closes round it.
func _onto(sk: Skeleton3D, side: String, grip: Vector3, way: Vector3, w: float) -> void:
	var arm := sk.find_bone(B + side + "Arm")
	var fore := sk.find_bone(B + side + "ForeArm")
	var hand := sk.find_bone(B + side + "Hand")
	var from := sk.get_bone_global_pose(arm).origin
	var a := sk.get_bone_rest(fore).origin.length()
	var b := sk.get_bone_rest(hand).origin.length()
	# The wrist stands off the stick, square to it, on the shoulder's side.
	var off := (from - grip).slide(way)
	off = off.normalized() if off.length() > 0.02 else Vector3.UP
	var target := grip + (off * 0.7 + (from - grip).normalized() * 0.3).normalized() * FIST
	var to := from.direction_to(target)
	var d := clampf(from.distance_to(target), absf(a - b) + 0.02, a + b - 0.005)
	# Elbows hang down and a little out.
	var x := 1.0 if side == "Left" else -1.0
	var out := (Vector3(x * 0.55, -1.0, -0.25)).slide(to)
	out = out.normalized() if out.length() > 0.05 else Vector3(x, 0, 0).slide(to).normalized()
	var along := (a * a - b * b + d * d) / (2.0 * d)
	_aim(sk, arm, fore, from + to * along + out * sqrt(maxf(a * a - along * along, 0.0)), w)
	_aim(sk, fore, hand, from + to * d, w)
	# The fist: its thumb side along the stick, the knuckles away from the arm.
	var now := sk.get_bone_global_pose(hand).basis.get_rotation_quaternion()
	var rest := sk.get_bone_global_rest(hand).basis.get_rotation_quaternion()
	var thumb := now * (rest.inverse() * Vector3.BACK)
	var want := way if thumb.dot(way) >= 0.0 else -way
	var q := Quaternion(thumb, want) * now
	var knuckles := q * (rest.inverse() * Vector3(x, 0, 0))
	var k_to := (grip - (from + to * d)).slide(way)
	if k_to.length() > 0.01:
		q = Quaternion(want, knuckles.signed_angle_to(k_to.normalized(), want)) * q
	var parent := sk.get_bone_global_pose(sk.get_bone_parent(hand)).basis.get_rotation_quaternion()
	sk.set_bone_pose_rotation(hand, sk.get_bone_pose_rotation(hand).slerp((parent.inverse() * q).normalized(), w))


func _aim(sk: Skeleton3D, bone: int, child: int, to: Vector3, w: float) -> void:
	var here := sk.get_bone_global_pose(bone)
	var turned := Quaternion(here.origin.direction_to(sk.get_bone_global_pose(child).origin), here.origin.direction_to(to)) * here.basis.get_rotation_quaternion()
	var parent := sk.get_bone_global_pose(sk.get_bone_parent(bone)).basis.get_rotation_quaternion()
	sk.set_bone_pose_rotation(bone, sk.get_bone_pose_rotation(bone).slerp((parent.inverse() * turned).normalized(), w))
