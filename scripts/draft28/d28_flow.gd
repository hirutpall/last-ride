class_name D28Flow
extends RefCounted
## Draft 28: Player 1's suit jacket and hair are moved by the vertex shader alone ([d28_flow] in data/draft4.cfg): no swinging
## bones, no cloth on the processor. This script only tells the shaders a few numbers a frame: how far the cloth and the hair are
## behind (a spring), where his thighs and his head are. The rest is shaders/d28_jacket.gdshader (flow) and d28_hair.gdshader.
## Only Player 1; everybody else keeps the bones (D27Swing, D28Jacket). enabled = false: he has them too.

const B := D4Rig.B
static var _n := {}
static var _hair: ShaderMaterial

var him: D25Hero
var behind := Vector3.ZERO      # metres the tails are behind (skeleton space)
var hair := Vector3.ZERO
var _v := Vector3.ZERO
var _hv := Vector3.ZERO
var _at := Vector3.INF
var _was := Vector3.ZERO
var _head_at := Vector3.INF
var _head_was := Vector3.ZERO
var _ids := {}
var _breath := 0.0
var _tired := 0.0
var _speed := 0.0


static func on() -> bool:
	return Config.has_value("d28_flow", "enabled") and bool(Config.value("d28_flow", "enabled"))


static func f(key: String) -> float:
	if not _n.has(key):
		_n[key] = float(Config.value("d28_flow", key))
	return _n[key]


static func of(h: D25Hero) -> D28Flow:
	if not on() or h is D27Friend:
		return null
	var w := D28Flow.new()
	w.him = h
	for b: String in ["Hips", "Spine2", "Head", "LeftUpLeg", "LeftLeg", "RightUpLeg", "RightLeg"]:
		w._ids[b] = h.rig.skeleton.find_bone(B + b)
	return w


## The cloth of his jacket, his own copy (D19Wet finds it among the sewn ones).
static func jacket(m: Material) -> Material:
	if not on() or not m is ShaderMaterial or not D28Jacket._sewn.values().has(m):
		return m
	var key := "flow %d" % m.get_instance_id()
	if not D28Jacket._sewn.has(key):
		var s := (m as ShaderMaterial).duplicate() as ShaderMaterial
		s.set_shader_parameter("flow", 1.0)
		s.set_shader_parameter("thigh", f("thigh"))
		D28Jacket._sewn[key] = s
	return D28Jacket._sewn[key]


static func strands(from: StandardMaterial3D) -> Material:
	if not on() or from.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
		return from
	if _hair == null:
		_hair = ShaderMaterial.new()
		_hair.shader = load("res://shaders/d29_hair.gdshader" if D27Real.on("hero") and D27Real.v("hero_strands") else "res://shaders/d28_hair.gdshader")      # (Draft 29.6: finer strands)
		var c := from.albedo_color.srgb_to_linear()
		for e: Array in [["picture", from.albedo_texture], ["relief", from.normal_texture], ["relief_deep", from.normal_scale if from.normal_enabled else 0.0], ["tint", Vector3(c.r, c.g, c.b)], ["hole", from.alpha_scissor_threshold],
				["rough", from.roughness], ["shine", from.metallic_specular], ["rim", from.rim], ["rim_tint", from.rim_tint], ["skull", f("skull")], ["loose", f("loose")]]:
			_hair.set_shader_parameter(e[0], e[1])
	return _hair


static func _spring(x: Vector3, v: Vector3, want: Vector3, stiff: float, drag: float, dt: float) -> Array:
	v += ((want - x) * stiff - v * drag) * dt
	return [x + v * dt, v]


func move(delta: float) -> void:
	var sk := him.rig.skeleton
	if delta <= 0.0:
		return
	delta = minf(delta, 0.04)
	var back := sk.global_basis.orthonormalized().inverse()
	var hips := sk.get_bone_global_pose(_ids["Hips"])
	var head := sk.get_bone_global_pose(_ids["Head"])
	var here := sk.global_transform * hips.origin
	var top := sk.global_transform * (head.origin + head.basis.orthonormalized() * Vector3(0, 0.1, 0.02))
	if _at == Vector3.INF or _at.distance_to(here) > 1.0:
		_at = here
		_head_at = top
		_was = Vector3.ZERO
		_head_was = Vector3.ZERO
		behind = Vector3.ZERO
		hair = Vector3.ZERO
		_v = Vector3.ZERO
		_hv = Vector3.ZERO
	var v := ((here - _at) / delta).limit_length(16.0)
	var hv := ((top - _head_at) / delta).limit_length(16.0)
	_at = here
	_head_at = top
	var a := ((v - _was) / delta).limit_length(60.0)
	var ha := ((hv - _head_was) / delta).limit_length(80.0)
	_was = _was.lerp(v, 1.0 - exp(-20.0 * delta))
	_head_was = _head_was.lerp(hv, 1.0 - exp(-24.0 * delta))
	_speed = lerpf(_speed, _was.length(), 1.0 - exp(-6.0 * delta))
	# The tails hang down in the world, stay behind when he starts and fly on when he stops.
	var turn := hips.basis.orthonormalized() * sk.get_bone_global_rest(_ids["Hips"]).basis.orthonormalized().inverse()
	var hang := (back * Vector3.DOWN - turn * Vector3.DOWN) * f("hang")
	var want := (hang - back * (_was * f("wind") + a * f("late"))).limit_length(f("tail_most"))
	var s := _spring(behind, _v, want, f("tail_stiff"), f("tail_drag"), delta)
	behind = (s[0] as Vector3).limit_length(f("tail_most"))
	_v = s[1]
	var up := head.basis.orthonormalized() * sk.get_bone_global_rest(_ids["Head"]).basis.orthonormalized().inverse()
	var fall := (back * Vector3.DOWN - up * Vector3.DOWN) * f("hair_hang")
	s = _spring(hair, _hv, (fall - back * (_head_was * f("hair_wind") + ha * f("hair_late"))).limit_length(f("hair_most")), f("hair_stiff"), f("hair_drag"), delta)
	hair = (s[0] as Vector3).limit_length(f("hair_most"))
	_hv = s[1]
	_tired = move_toward(_tired, clampf(_speed / 7.0, 0.0, 1.0), delta * (0.25 if _speed > 3.0 else 0.08))
	_breath += delta * TAU * lerpf(f("breath_rate"), f("breath_rate") * 2.2, _tired)
	var chest := sk.get_bone_global_pose(_ids["Spine2"]).basis.orthonormalized() * sk.get_bone_global_rest(_ids["Spine2"]).basis.orthonormalized().inverse()
	var fast := clampf(_speed / 7.0, 0.0, 1.0)
	for i in him.suit.mesh.get_surface_count():
		var m := him.suit.get_surface_override_material(i) as ShaderMaterial
		if m == null or m.shader != D28Jacket._shader:
			continue
		m.set_shader_parameter("behind", behind)
		m.set_shader_parameter("ahead", chest * Vector3.BACK)
		m.set_shader_parameter("aside", chest * Vector3.RIGHT)
		m.set_shader_parameter("breath", f("breath") * (1.0 + 0.8 * _tired) * (0.5 - 0.5 * cos(_breath)))
		m.set_shader_parameter("fast", fast)
		m.set_shader_parameter("leg_a", PackedVector3Array([sk.get_bone_global_pose(_ids["LeftUpLeg"]).origin, sk.get_bone_global_pose(_ids["RightUpLeg"]).origin]))
		m.set_shader_parameter("leg_b", PackedVector3Array([sk.get_bone_global_pose(_ids["LeftLeg"]).origin, sk.get_bone_global_pose(_ids["RightLeg"]).origin]))
	for i in him.head.mesh.get_surface_count():
		var m := him.head.get_surface_override_material(i) as ShaderMaterial
		if m and m.shader.resource_path.ends_with("_hair.gdshader"):
			m.set_shader_parameter("behind", hair)
			m.set_shader_parameter("middle", head.origin + up * Vector3(0, 0.1, 0.02))
			m.set_shader_parameter("fast", fast)
