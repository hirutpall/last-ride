class_name D42Tube
extends ColorRect
## Draft 42 ([d42_health], [d42_rage]): a bar as a glass tube with a red liquid (health) or yellow fire (rage) in it. What is inside runs
## against the turn of the camera, sideways only, like a wave, and swings when the value jumps.
##   var t := D42Tube.put(back, "d42_health", func() -> float: return share)      # null = switched off, the old bar stays

var section := "d42_health"
var share: Callable
var low := 0.0             # 1 = it glows and beats (little health, a driver near his limit)
var flash := Color(0, 0, 0, 0)
var _shown := -1.0
var _was := -1.0
var _slosh := 0.0
var _time := 0.0
var _lean := 0.0           # a spring brings it back
var _speed := 0.0
var _roll := 0.0
var _yaw := INF


static func put(back: Control, section_: String, share_: Callable) -> D42Tube:
	if not Config.has_value(section_, "enabled") or not bool(Config.value(section_, "enabled")):
		return null
	var t := D42Tube.new()
	t.section = section_
	t.share = share_
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/d42_health.gdshader")
	m.set_shader_parameter("px", back.size)
	m.set_shader_parameter("clear", 1.0 if D19Detail.low() else 0.0)
	m.set_shader_parameter("liquid", Config.value(section_, "liquid"))
	m.set_shader_parameter("fire", 1.0 if section_ == "d42_rage" else 0.0)
	t.material = m
	back.add_child(t)
	return t


func _f(key: String) -> float:
	return float(Config.value(section, key))


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var real := delta / maxf(Engine.time_scale, 0.01)
	var now: float = share.call()
	if _shown < 0.0:
		_shown = now
	if _was >= 0.0 and absf(now - _was) > 0.004:
		_slosh = 1.0
	_was = now
	_time = fmod(_time + real, 600.0)
	_slosh = move_toward(_slosh, 0.0, real / _f("slosh"))
	_shown = lerpf(_shown, now, 1.0 - exp(-real * _f("follow")))
	var cam := get_viewport().get_camera_3d()
	if cam:
		var yaw := cam.global_rotation.y
		if _yaw != INF:
			var turn := angle_difference(_yaw, yaw)      # (to the left is above 0)
			if absf(turn) < 0.6:      # (a cut to another picture is no turn)
				_speed -= turn * _f("swing")
		_yaw = yaw
	var dt := minf(real, 0.033)
	_speed += (-_lean * 38.0 - _speed * 3.2) * dt
	_lean = clampf(_lean + _speed * dt, -1.0, 1.0)
	_roll = fmod(_roll + real * (1.1 + 9.0 * _lean), TAU * 10.0)
	var m := material as ShaderMaterial
	m.set_shader_parameter("lean", _lean)
	m.set_shader_parameter("roll", _roll)
	m.set_shader_parameter("clock", _time)
	m.set_shader_parameter("share", clampf(_shown, 0.0, 1.0))
	m.set_shader_parameter("slosh", _slosh * _slosh)
	m.set_shader_parameter("low", low)
	m.set_shader_parameter("flash", flash)
