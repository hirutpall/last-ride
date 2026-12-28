class_name D22Instinct
extends Node
## Draft 22, step 4: Survival Instinct (Tab, the eye button beside the map). On: a slow second, a wave,
## a cold tone, and red outlines of all guards within `radius` m, through walls; red dots on the map
## (D22Map). It stays on until it is pressed again or he starts to sprint (Draft 28: `sprinting`), then it needs `recharge` seconds.
## Numbers: [d22_instinct]; shaders d22_red.gdshader, d22_red_edge.gdshader, d22_cold.gdshader.

var watch: D22Watch
var on := false
var wait := 0.0          # seconds until it can be used again
var last: Array = []     # [place, seconds left]: where they were when it went off
var used := 0

var _button: Control
var _cold: ColorRect
var _mat := ShaderMaterial.new()
var _red: ShaderMaterial
var _k := 0.0
var _wave := 9.0


static func _f(key: String) -> float:
	return float(Config.value("d22_instinct", key))


static func allowed() -> bool:
	return Config.has_value("d22_instinct", "enabled") and bool(Config.value("d22_instinct", "enabled"))


func begin(w: D22Watch) -> void:
	watch = w
	if not allowed():
		return
	_red = ShaderMaterial.new()
	_red.shader = load("res://shaders/d22_red.gdshader")
	_red.render_priority = 20
	var edge := ShaderMaterial.new()
	edge.shader = load("res://shaders/d22_red_edge.gdshader")
	edge.render_priority = 30
	for m: ShaderMaterial in [_red, edge]:
		m.set_shader_parameter("color", Config.value("d22_instinct", "color"))
	_red.set_shader_parameter("fill", _f("fill"))
	edge.set_shader_parameter("thick", _f("thick"))
	_red.next_pass = edge
	_mat.shader = load("res://shaders/d22_cold.gdshader")
	_cold = ColorRect.new()
	_cold.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cold.material = _mat
	_cold.visible = false
	watch.walk.ui.add_child(_cold)
	watch.walk.ui.move_child(_cold, 0)
	_button = D35Icon.new()
	var s := D22Map._m("size")
	_button.position = D35Icon.at(watch.walk, "instinct", Vector2(40 + s + 6, 40 + s * 0.62))
	_button.size = Vector2.ONE * 104.0
	_button.draw.connect(_draw_button)
	_button.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventScreenTouch and e.pressed or e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and e.device != InputEvent.DEVICE_ID_EMULATION:
			_button.accept_event()
			press())
	watch.walk.ui.add_child(_button)


func reaches(p: Vector3) -> bool:
	return p.distance_to(watch.walk.at) < _f("radius")


## Draft 28 (designer): it ends as soon as he sprints, and does not start while he does. [d22_instinct] sprint_ends.
func sprinting() -> bool:
	var w := watch.walk
	return w.sprints and not w.busy and not w.flying and Config.has_value("d22_instinct", "sprint_ends") and bool(Config.value("d22_instinct", "sprint_ends"))


func press() -> void:
	if not allowed() or watch.walk.ui == null or not watch.walk.ui.visible:
		return
	if on:
		off()
		return
	if wait > 0.0 or sprinting():
		AudioCues.play("choice_tick", 0.5)
		return
	on = true
	used += 1
	_wave = 0.0
	for g in watch.guards:
		paint(g)
	AudioCues.play("heavy_warning", 0.55)
	D17GameSpeed.slow("d22_instinct", _f("slow"))
	await get_tree().create_timer(_f("slow_seconds"), true, false, true).timeout
	D17GameSpeed.clear("d22_instinct")


func off() -> void:
	if not on:
		return
	on = false
	wait = _f("recharge")
	D17GameSpeed.clear("d22_instinct")
	last.clear()
	for g in watch.guards:
		if g.alive() and reaches(g.position):
			last.append([g.position, _f("remembered")])
		paint(g)
	AudioCues.play("dash_whoosh", 0.6)


## The red outline over his body, or away again.
func paint(g: D22Sentry) -> void:
	if g.rig == null:
		return
	var want: Material = _red if on and g.alive() and reaches(g.position) else null
	if g.get_meta("red", false) == (want != null):
		return
	g.set_meta("red", want != null)
	for m in parts(g.rig):
		m.material_overlay = want
	if want == null:
		D22Wounds.again(g.rig)


## All that is his body (not the soft shadow under his feet, nor the light of his torch).
static func parts(rig: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for m: Node in rig.find_children("*", "MeshInstance3D", true, false):
		if not m is D19Blob and not (m as MeshInstance3D).material_override is ShaderMaterial:
			out.append(m)
	return out


## Called by D22Watch every frame.
func step(delta: float) -> void:
	if _cold == null:
		return
	var real := delta / maxf(Engine.time_scale, 0.05)
	_wave += real
	wait = maxf(wait - delta, 0.0)
	for e: Array in last:
		e[1] -= delta
	last = last.filter(func(e: Array) -> bool: return e[1] > 0.0)
	_k = move_toward(_k, 1.0 if on else 0.0, real * 3.0)
	_cold.visible = _k > 0.0
	_mat.set_shader_parameter("k", _k * _f("cold"))
	_mat.set_shader_parameter("wave", _wave / 0.8)
	if on and sprinting():
		off()
	if on:
		for g in watch.guards:
			paint(g)
	_button.queue_redraw()


## An eye; while it recharges it fills up like a clock.
func _draw_button() -> void:
	var c := _button.size / 2
	var ready_ := wait <= 0.0
	_button.draw_circle(c, 46.0, Color(0, 0, 0, 0.55))
	var col := Color(1.0, 0.22, 0.14) if on else Color(0.8, 0.92, 1.0) if ready_ else Color(0.5, 0.55, 0.6)
	if not ready_:
		var k := 1.0 - wait / _f("recharge")
		var p := PackedVector2Array([c])
		for i in 25:
			p.append(c + Vector2.from_angle(-PI / 2 + TAU * k * i / 24.0) * 44.0)
		if k > 0.02:
			_button.draw_colored_polygon(p, Color(0.3, 0.5, 0.75, 0.55))
	_button.draw_arc(c, 46.0, 0, TAU, 40, col, 4.0, true)
	var up := PackedVector2Array()
	var low := PackedVector2Array()
	for i in 17:
		var x := -26.0 + 52.0 * i / 16.0
		var y := 15.0 * (1.0 - pow(x / 26.0, 2.0))
		up.append(c + Vector2(x, -y))
		low.append(c + Vector2(x, y))
	_button.draw_polyline(up, col, 4.0, true)
	_button.draw_polyline(low, col, 4.0, true)
	_button.draw_circle(c, 8.5, col)


func _unhandled_key_input(event: InputEvent) -> void:
	if watch and watch.walk.keyboard and event.pressed and not event.echo and (event as InputEventKey).physical_keycode == KEY_TAB:
		press()
		get_viewport().set_input_as_handled()
