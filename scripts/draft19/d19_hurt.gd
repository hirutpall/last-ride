class_name D19Hurt
extends SkeletonModifier3D
## Draft 19 (designer's wish): the player and his friends look and act hurt after
## the crash ([d19_hurt] in data/draft4.cfg), from the crawl to the rooftop:
##   look  blood from a cut on the head, on the shirt, a sleeve and a knee, and
##         dust on the suits; no blood for under 18 or with GORE off: bruises
##   act   one hand holds what hurts (`holds`: ribs, arm, head, leg), bent
##         forward, breathing hard, swaying, a stab of pain now and then; they
##         limp (D4Rig.injury) and walk slowly
##
##   D19Hurt.make(rig, i)         # once, while the scene is built (hidden)
##   D19Hurt.of(rig).start(2)     # hurt from now on
##   D19Hurt.of(rig).heal()

const B := D4Rig.B

var rig: D4Rig
var hold := "ribs"
var left := true  # the hand that holds
var aching := false
var weight := 0.0  # how much the hand holds now
var _blood: Array[MeshInstance3D] = []
var _bruise: Array[MeshInstance3D] = []
var _dust: Array[MeshInstance3D] = []
var washed := false  # he was in the pool: no blood, no dust (D19Wet)
var _shown := false
var _t := 0.0
var _pain := 0.0
var _next_pain := 3.0


static func on() -> bool:
	return Config.has_value("d19_hurt", "enabled") and bool(Config.value("d19_hurt", "enabled"))


static func _c(key: String) -> Variant:
	return Config.value("d19_hurt", key)


static func _f(key: String) -> float:
	return float(_c(key))


static func of(r: D4Rig) -> D19Hurt:
	return r.skeleton.get_node_or_null("Hurt") as D19Hurt


static func make(r: D4Rig, i: int) -> void:
	if not on() or of(r):
		return
	var h := D19Hurt.new()
	h.name = "Hurt"
	h.rig = r
	h.hold = str((_c("holds") as Array)[i % (_c("holds") as Array).size()])
	h.left = i % 2 == 0
	h._t = i * 1.7
	h.aching = false
	r.skeleton.add_child(h)  # (after D4Pose: it bends the back first)
	h._marks(i)


## Boxes a few millimetres over the body, like the rest of him.
func _marks(i: int) -> void:
	var red := StandardMaterial3D.new()
	red.albedo_color = _c("blood")
	red.roughness = 0.35
	var blue := D18Shapes.material(_c("bruise"), 0.9)
	var grey := StandardMaterial3D.new()  # (see-through: a smudge, not a patch)
	grey.albedo_color = _c("dust")
	grey.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	grey.roughness = 1.0
	var e := 1.0 if i % 2 == 0 else -1.0
	var head: BoneAttachment3D = rig.joints["head"]
	var hy := rig._rest("Head").y - 0.02
	var hz := rig._rest("Head").z - 0.01 + D4Rig.HEAD.z / 2.0
	var side := D4Rig.HEAD.x / 2.0
	var hero := D25Hero.hero(rig)
	if hero:  # Draft 25: on his own skin and cloth
		_dust.append(hero.stain("dust", i, _c("dust")))
		_blood.append(hero.stain("blood", i, _c("blood")))
		_blood.append(hero.mark("blood", i, _c("blood")))
		_bruise.append(hero.mark("bruise", i, _c("bruise")))
		_show(false)
		return
	# The cut over an eye, running down the face; the nose; the side of the head.
	for b: Array in [[Vector3(0.06, 0.03, 0.01), Vector3(e * 0.06, hy + 0.195, hz + 0.003)], [Vector3(0.02, 0.13, 0.01), Vector3(e * 0.078, hy + 0.12, hz + 0.003)],
			[Vector3(0.014, 0.07, 0.01), Vector3(e * 0.045, hy + 0.165, hz + 0.004)], [Vector3(0.025, 0.035, 0.012), Vector3(-e * 0.012, hy + 0.048, hz + 0.004)],
			[Vector3(0.01, 0.12, 0.05), Vector3(e * (side + 0.003), hy + 0.14, hz - 0.08)]]:
		_blood.append(rig._box(head, b[0], b[1], red))
	_bruise.append(rig._box(head, Vector3(0.07, 0.045, 0.008), Vector3(e * 0.055, hy + 0.115, hz + 0.002), blue))
	_bruise.append(rig._box(head, Vector3(0.05, 0.03, 0.008), Vector3(-e * 0.06, hy + 0.2, hz + 0.002), blue))
	if D19Clothes.of(rig):  # soaked into the cloth, not boxes on it
		_dust.append(D19Clothes.of(rig).stain("dust", i, _c("dust")))
		_blood.append(D19Clothes.of(rig).stain("blood", i, _c("blood")))
		_show(false)
		return
	var chest: BoneAttachment3D = rig.joints["chest"]
	var belly: BoneAttachment3D = rig.joints["spine"]
	var front := D4Rig.TORSO.z / 2.0
	var neck := rig._rest("Neck").y
	var mid := rig._rest("Spine2").y
	for b: Array in [[Vector3(0.05, 0.08, 0.012), Vector3(e * 0.03, neck - 0.07, front + 0.018), 0.3], [Vector3(0.03, 0.05, 0.012), Vector3(e * 0.01, neck - 0.14, front + 0.019), -0.4],
			[Vector3(0.1, 0.07, 0.012), Vector3(-e * 0.13, neck - 0.17, front + 0.016), 0.5]]:
		_blood.append(rig._box(chest, b[0], b[1], red, Basis(Vector3.BACK, b[2])))
	_blood.append(rig._box(belly, Vector3(0.12, 0.09, 0.012), Vector3(-e * 0.12, mid - 0.07, front + 0.006), red, Basis(Vector3.BACK, 0.2)))
	_dust.append(rig._box(chest, Vector3(0.14, 0.1, 0.008), Vector3(e * 0.15, neck - 0.2, front + 0.006), grey, Basis(Vector3.BACK, 0.35)))
	for b: Array in [[Vector3(0.2, 0.09, 0.006), Vector3(-e * 0.05, neck - 0.1, -front - 0.004), -0.35], [Vector3(0.11, 0.13, 0.006), Vector3(e * 0.08, neck - 0.17, -front - 0.005), 0.5],
			[Vector3(0.15, 0.06, 0.006), Vector3(-e * 0.1, neck - 0.23, -front - 0.006), 0.2]]:
		_dust.append(rig._box(chest, b[0], b[1], grey, Basis(Vector3.BACK, b[2])))
	_dust.append(rig._box(belly, Vector3(0.12, 0.1, 0.008), Vector3(e * 0.12, mid - 0.09, front + 0.004), grey, Basis(Vector3.BACK, -0.3)))
	for s: String in ["Left", "Right"]:
		var lr := "l_" if s == "Left" else "r_"
		var knee := rig._rest(s + "Leg")
		_dust.append(rig._box(rig.joints[lr + "knee"], Vector3(0.1, 0.17, 0.01), knee + Vector3(0, -0.09, D4Rig.SHIN.z / 2.0 + 0.004), grey))
		if (s == "Left") == (e > 0.0):
			_blood.append(rig._box(rig.joints[lr + "knee"], Vector3(0.07, 0.09, 0.01), knee + Vector3(0, -0.07, D4Rig.SHIN.z / 2.0 + 0.008), red))
			var a := rig._rest(s + "ForeArm")
			var w := rig._rest(s + "Hand")
			_blood.append(rig._box(rig.joints[lr + "elbow"], Vector3(0.12, 0.05, 0.01), a.lerp(w, 0.55) + Vector3(0, 0, D4Rig.FOREARM.z / 2.0 + 0.004), red))
	_show(false)


func _show(yes: bool) -> void:
	_shown = yes
	yes = yes and not washed
	var blood := GoreSettings.blood_on()
	for m in _blood:
		m.visible = yes and blood
	for m in _bruise:
		m.visible = yes and not blood
	for m in _dust:
		m.visible = yes


## `bad`: D4Rig.injury: how deep he bends and limps (1 on the roof: they fight).
func start(bad: int) -> void:
	aching = true
	rig.injury = bad
	_show(true)


## The hotel's pool took the blood and the dust off him.
func wash() -> void:
	washed = true
	_show(_shown)


## The run starts again, before the pool.
func unwash() -> void:
	washed = false
	_show(_shown)


func heal() -> void:
	aching = false
	weight = 0.0
	rig.injury = 0
	_show(false)


func _process_modification_with_delta(delta: float) -> void:
	if not aching or delta <= 0.0:
		return
	_t += delta
	var sk := get_skeleton()
	var clip := rig.current()
	# On hands and knees, or with his fists up, both hands are needed.
	var holds := not clip.begins_with("d19/") and clip != "fight_idle"
	weight = move_toward(weight, 1.0 if holds else 0.0, delta * 2.2)
	if clip.begins_with("d19/"):
		return
	_next_pain -= delta
	if _next_pain <= 0.0:
		_next_pain = randf_range(2.5, 5.5)
		_pain = 1.0
	_pain = move_toward(_pain, 0.0, delta * 0.9)
	var bend := deg_to_rad(_f("breath") * sin(_t * 3.4) + _f("pain") * sin(_pain * PI))
	var sway := deg_to_rad(_f("sway") * sin(_t * 1.1)) + (0.1 if left else -0.1) * weight * (1.0 if hold in ["ribs", "leg"] else 0.3)
	var spine := sk.find_bone(B + "Spine")
	sk.set_bone_pose_rotation(spine, sk.get_bone_pose_rotation(spine) * Quaternion(Vector3.RIGHT, bend) * Quaternion(Vector3.BACK, sway))
	if weight > 0.0:
		_hold(sk)


## The arm bends so that the hand lies on what hurts.
func _hold(sk: Skeleton3D) -> void:
	var s := "Left" if left else "Right"
	var o := "Right" if left else "Left"
	var x := 1.0 if left else -1.0
	var bone := "Spine1"
	var rest := Vector3.ZERO
	var pole := Vector3(x * 0.8, -0.6, 0.1)
	match hold:
		"ribs":  # the other side, under the chest
			rest = Vector3(-x * 0.1, rig._rest("Spine2").y - 0.03, D4Rig.TORSO.z / 2.0 + 0.06)
		"arm":  # the other upper arm
			bone = o + "Arm"
			rest = rig._rest(o + "Arm").lerp(rig._rest(o + "ForeArm"), 0.6) + Vector3(0, 0, 0.1)
		"head":
			bone = "Head"
			rest = Vector3(x * (D4Rig.HEAD.x / 2.0 + 0.03), rig._rest("Head").y + 0.12, rig._rest("Head").z + 0.1)
			pole = Vector3(x, -0.2, 0.6)
		"leg":
			bone = s + "UpLeg"
			rest = rig._rest(s + "UpLeg").lerp(rig._rest(s + "Leg"), 0.4) + Vector3(0, 0, D4Rig.THIGH.z / 2.0 + 0.04)
			pole = Vector3(x, 0.2, -0.6)
	var on_bone := sk.find_bone(B + bone)
	var target := sk.get_bone_global_pose(on_bone) * (sk.get_bone_global_rest(on_bone).affine_inverse() * rest)
	var arm := sk.find_bone(B + s + "Arm")
	var fore := sk.find_bone(B + s + "ForeArm")
	var hand := sk.find_bone(B + s + "Hand")
	var from := sk.get_bone_global_pose(arm).origin
	var a := sk.get_bone_rest(fore).origin.length()
	var b := sk.get_bone_rest(hand).origin.length()
	var d := clampf(from.distance_to(target), absf(a - b) + 0.02, a + b - 0.01)
	var way := from.direction_to(target)
	var out := pole.slide(way).normalized()
	var along := (a * a - b * b + d * d) / (2.0 * d)
	var elbow := from + way * along + out * sqrt(maxf(a * a - along * along, 0.0))
	_aim(sk, arm, fore, elbow)
	_aim(sk, fore, hand, from + way * d)


func _aim(sk: Skeleton3D, bone: int, child: int, at: Vector3) -> void:
	var here := sk.get_bone_global_pose(bone)
	var now := here.origin.direction_to(sk.get_bone_global_pose(child).origin)
	var want := here.origin.direction_to(at)
	var turned := Quaternion(now, want) * here.basis.get_rotation_quaternion()
	var parent := sk.get_bone_global_pose(sk.get_bone_parent(bone)).basis.get_rotation_quaternion()
	sk.set_bone_pose_rotation(bone, sk.get_bone_pose_rotation(bone).slerp(parent.inverse() * turned, smoothstep(0.0, 1.0, weight)))
