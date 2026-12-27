class_name D28Jacket
extends RefCounted
## Draft 28: the suit jacket is a coat over a body, not paint on it ([d28_jacket] in data/draft4.cfg). For everybody in a suit
## (Player 1, the friends, the Mafia); D25Hero calls `move` every frame, after his own moves.
## Bones that come with the mesh (blender_real/outfit_make.py, meta "extra"), all children of the chest:
##   Coat            the wool over the chest and the collar: turns a little later than the ribs (`late`), breathes (`breath`)
##   PanelL, PanelR  the two open front halves with lapels and buttons: thrown out when he stops or turns, pressed on when he starts (`out`)
##   Hem*            front corners and two tails beside the vent: D27Swing with `hem`
## The rest is shaders/d28_jacket.gdshader (`sew`): ripples, wrinkles where it pulls tight (instance uniform flex).

const B := D19Clothes.B
static var _shader: Shader
static var _sewn := {}

var him: D25Hero
var tight := Vector2.ZERO    # his right, his left (tests)
var out := 0.0               # metres the front stands off
var turned := 0.0            # degrees the coat is behind
var chest_up := 0.0          # metres of the breath
var brace := 0.0             # D28Limbs: both hands on a wall before him: the front is pushed together
var touch := Vector2.ZERO    # D28Limbs: his right, his left hand on a wall
var _out_v := 0.0
var _coat := -1
var _panels := [-1, -1]
var _chest := -1
var _arms := []
var _q := Quaternion.IDENTITY
var _at := Vector3.INF
var _v := Vector3.ZERO
var _a := Vector3.ZERO
var _side := 0.0
var _arm_was := [Vector3.ZERO, Vector3.ZERO]
var _breath := 0.0
var _tired := 0.0


static func on() -> bool:
	return Config.has_value("d28_jacket", "enabled") and bool(Config.value("d28_jacket", "enabled"))


static var _n := {}

static func _f(key: String) -> float:
	if not _n.has(key):      # (read once: this is asked many times a frame)
		_n[key] = float(Config.value("d28_jacket", key))
	return _n[key]


## Null: this one wears no such jacket.
static func of(h: D25Hero) -> D28Jacket:
	if not on() or not h.suit.mesh.has_meta("extra") or not (h.suit.mesh.get_meta("extra") as Dictionary).has("Coat"):
		return null
	var j := D28Jacket.new()
	j.him = h
	var sk := h.rig.skeleton
	j._coat = sk.find_bone(B + "Coat")
	j._panels = [sk.find_bone(B + "PanelR"), sk.find_bone(B + "PanelL")]
	j._chest = sk.find_bone(B + "Spine2")
	for s: String in ["Right", "Left"]:
		j._arms.append([sk.find_bone(B + s + "Arm"), sk.find_bone(B + s + "ForeArm")])
	return j


func move(delta: float) -> void:
	var sk := him.rig.skeleton
	var cam := him.get_viewport().get_camera_3d()
	if delta <= 0.0 or cam == null or cam.global_position.distance_squared_to(him.rig.global_position) > pow(float(D27Real.v("swing_far")), 2.0):
		_at = Vector3.INF
		return
	delta = minf(delta, 0.05)
	var g := sk.global_transform * sk.get_bone_global_pose(_chest)
	var q := g.basis.get_rotation_quaternion()
	if _at == Vector3.INF or _at.distance_to(g.origin) > 1.0:      # (just come, or put somewhere else)
		_at = g.origin
		_q = q
		_v = Vector3.ZERO
		_a = Vector3.ZERO
	# How he moves, seen from his chest: x to his left, z forward.
	var v := (g.origin - _at) / delta
	_at = g.origin
	_a = _a.lerp((v - _v).limit_length(6.0) / delta, 1.0 - exp(-14.0 * delta))
	_v = _v.lerp(v, 1.0 - exp(-22.0 * delta))
	var a := q.inverse() * _a
	# The coat follows the ribs a little later.
	var before := _q
	_q = _q.slerp(q, 1.0 - exp(-delta / _f("late_seconds")))
	var behind := q.inverse() * _q
	var angle := behind.get_angle()
	if angle > PI:
		angle -= TAU
	var most := deg_to_rad(_f("late_most"))
	var lag := Quaternion.IDENTITY
	if absf(angle) > 0.002 and behind.get_axis().length() > 0.5:
		lag = Quaternion(behind.get_axis().normalized(), clampf(angle * _f("late"), -most, most))
		if absf(angle) > most * 6.0:
			_q = q * Quaternion(behind.get_axis().normalized(), signf(angle) * most * 6.0)
	turned = rad_to_deg(lag.get_angle())
	var turning := before.angle_to(_q) / delta
	# The front: a spring that swings out and comes to rest.
	var want := clampf(-a.z * _f("out_stop") + turning * _f("out_turn"), -0.003, _f("out_most"))
	_out_v += ((want - out) * _f("out_stiff") - _out_v * _f("out_drag")) * delta
	out = clampf(out + _out_v * delta, -0.003, _f("out_most"))
	_side = lerpf(_side, clampf(-a.x * 0.0004, -0.007, 0.007), 1.0 - exp(-9.0 * delta))
	# Breath: deeper and faster after he ran.
	_tired = move_toward(_tired, clampf(_v.length() / 7.0, 0.0, 1.0), delta * (0.25 if _v.length() > 3.0 else 0.08))
	_breath += delta * TAU * lerpf(_f("breath_rate"), _f("breath_rate") * 2.2, _tired)
	var wave := 0.5 - 0.5 * cos(_breath)
	wave = wave * wave * (3.0 - 2.0 * wave)
	chest_up = _f("breath") * (1.0 + 0.8 * _tired) * wave
	if him.flow == null:      # (Player 1: D28Flow and the vertex shader do this)
		_bones(sk, lag)
	# Pulled tight: an arm far forward or back, or quick.
	for k in 2:
		var from := sk.get_bone_global_pose(_arms[k][0]).origin
		var dir := (sk.get_bone_global_pose(_chest).basis.inverse() * (sk.get_bone_global_pose(_arms[k][1]).origin - from)).normalized()
		var quick := dir.distance_to(_arm_was[k]) / delta
		_arm_was[k] = dir
		var to := clampf(smoothstep(0.25, 0.85, absf(dir.z)) + clampf(dir.y, 0.0, 1.0) * 0.5 + quick * 0.05 + touch[k] * 0.35, 0.0, 1.0)
		tight[k] = lerpf(tight[k], to, 1.0 - exp((-16.0 if to > tight[k] else -5.0) * delta))
	var both := (tight.x + tight.y) * 0.18      # (the other half pulls along a little)
	him.suit.set_instance_shader_parameter("brace_intensity", brace)
	him.suit.set_instance_shader_parameter("flex", Vector4(minf(tight.x + both, 1.0), minf(tight.y + both, 1.0),
			clampf(him._wind * 0.8 + absf(_out_v) * 5.0 + 0.06, 0.0, 1.0), clampf(him._wind * 1.1 + turning * 0.04, 0.0, 1.0)))


## Coat and front halves by their bones.
func _bones(sk: Skeleton3D, lag: Quaternion) -> void:
	var rest := sk.get_bone_rest(_coat)
	sk.set_bone_pose_position(_coat, rest.origin + Vector3(0, chest_up * 0.45, chest_up * 0.35))
	sk.set_bone_pose_rotation(_coat, rest.basis.get_rotation_quaternion() * lag)
	sk.set_bone_pose_scale(_coat, Vector3(1.0 + chest_up * 2.0, 1.0, 1.0 + chest_up * 6.0))
	for k in 2:
		var side := 2.0 * k - 1.0
		var p := sk.get_bone_rest(_panels[k])
		sk.set_bone_pose_position(_panels[k], p.origin + Vector3(side * (maxf(out, 0.0) * 0.45 - _f("bunch") * brace) + _side, 0, out * (1.0 - brace) + 0.004 * brace))      # (inwards to the breastbone and a little off the shirt, never into it)
		sk.set_bone_pose_rotation(_panels[k], p.basis.get_rotation_quaternion() * Quaternion(Vector3.UP, -side * maxf(out, 0.0) * 5.0))


## Wool and satin with ripples and wrinkles, made from the material it had.
static func sew(m: StandardMaterial3D, what: String) -> Material:
	if not on() or not what in ["wool", "satin"] or not ResourceLoader.exists(D27Real.PICS + "outfit_suit_tension.res"):
		return m
	if _sewn.has(m):
		return _sewn[m]
	if _shader == null:
		_shader = load("res://shaders/d28_jacket.gdshader")
	var s := ShaderMaterial.new()
	s.shader = _shader
	var c := m.albedo_color.srgb_to_linear()
	for e: Array in [["picture", m.albedo_texture], ["folds_map", m.normal_texture], ["rough_map", m.roughness_texture], ["tight_map", D27Real.picture("outfit_suit_tension")],
			["grain", m.detail_albedo], ["grain_map", m.detail_normal], ["tint", Vector3(c.r, c.g, c.b)], ["tiles", m.uv2_scale.x], ["rough", m.roughness], ["shine", m.metallic_specular],
			["rim", m.rim if m.rim_enabled else 0.0], ["grow", m.grow_amount if m.grow else 0.0], ["folds", _f("folds")], ["threads", _f("threads")], ["tight", _f("tight")],
			["lined", 1.0 if what == "wool" else 0.0], ["ripple", _f("ripple")], ["tail_ripple", _f("tail_ripple")], ["lining", Config.value("d28_jacket", "lining")]]:
		s.set_shader_parameter(e[0], e[1])
	_sewn[m] = s
	return s
