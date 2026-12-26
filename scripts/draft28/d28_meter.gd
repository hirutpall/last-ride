class_name D28Meter
extends MeshInstance3D
## Draft 28: how much a guard has noticed, over his head: the ring round his "?" fills while Player 1 is in his sight (yellow, then
## red; full = seen) and empties when he is not. Used by D22Sentry._watch and D21Guard._watch. Numbers: [d28_notice].
##   D28Meter.show_on(guard, notice, eye_from)

static var _quad: QuadMesh

var _mat := ShaderMaterial.new()
var _fill := 0.0
var _shown := 0.0
var _goal := 0.0


static func on() -> bool:
	return Config.has_value("d28_notice", "enabled") and bool(Config.value("d28_notice", "enabled"))


static func f(key: String) -> float:
	return float(Config.value("d28_notice", key))


static func of(g: Node3D) -> D28Meter:
	return g.get_node_or_null("Meter") as D28Meter


## `up`: so high over his feet (where his "?" is).
static func show_on(g: Node3D, notice: float, up: float) -> void:
	var m := of(g)
	if m == null:
		if notice <= 0.02 or not on():
			return
		m = D28Meter.new()
		m.name = "Meter"
		m.position.y = up
		g.add_child(m)
	m._goal = notice
	if notice > 0.02:
		m.visible = true
		m.set_process(true)


static func hide_on(g: Node3D) -> void:
	var m := of(g)
	if m:
		m._goal = 0.0
		m._shown = 0.0
		m._fill = 0.0
		m.visible = false
		m.set_process(false)


func _init() -> void:
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.size = Vector2.ONE
	mesh = _quad
	_mat.shader = load("res://shaders/d28_meter.gdshader")
	_mat.render_priority = -4      # (behind the "?")
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(delta: float) -> void:
	_fill = move_toward(_fill, _goal, delta * 3.0)
	_shown = move_toward(_shown, 1.0 if _goal > 0.02 else 0.0, delta * 4.0)
	if _shown <= 0.0 and _goal <= 0.02:
		visible = false
		set_process(false)
		return
	var cam := get_viewport().get_camera_3d()
	var far := cam.global_position.distance_to(global_position) if cam else 5.0
	scale = Vector3.ONE * f("size") * far_size(far)
	_mat.set_shader_parameter("fill", _fill)
	_mat.set_shader_parameter("shown", _shown)
	_mat.set_shader_parameter("pulse", 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.02) if _fill > 0.7 else 0.0)


## From further away it is drawn bigger, so that a phone shows it too.
static func far_size(far: float) -> float:
	return clampf(far / f("size_from"), 1.0, 3.0)
