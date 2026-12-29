class_name D6ExecuteButton
extends TouchButton
## Draft 6: the EXECUTE button. Shows only while an execution window is open
## (D5Execution.can_execute); pressing it calls press(). R does the same.
## Size, colour and place: [d6_execute] button_size, button_color,
## button_offset.

var execution: D5Execution
## Draft 14 ([d14_hud] execute_icon): the glowing red icon.
var _icon: ExecuteIcon


func watch(e: D5Execution) -> void:
	execution = e
	var size_: float = Config.value("d6_execute", "button_size")
	setup("EXECUTE", size_, Config.value("d6_execute", "button_color"))
	var at: Vector2 = Config.value("d6_execute", "button_offset")
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_left = at.x
	offset_top = at.y
	offset_right = at.x + size_
	offset_bottom = at.y + size_
	pressed.connect(func() -> void: execution.press())
	visible = false
	if Config.has_value("d14_hud", "execute_icon") and bool(Config.value("d14_hud", "execute_icon")):
		for c in get_children():  # Draft 14: the red icon replaces the round label button
			(c as CanvasItem).visible = false
		_icon = ExecuteIcon.new()
		_icon.name = "ExecuteIcon"
		_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_icon.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(_icon)
		pressed.connect(func() -> void: _icon.flash())


func _process(_delta: float) -> void:
	if execution:
		visible = execution.can_execute()


## Draft 14: a stylish red EXECUTE icon drawn in Godot (no art files): a dark
## red disc with a bright rim and a downward blade, inside a soft glow that
## pulses while the execution is available; a white flash when pressed.
## Colours and pulse speed in [d14_hud].
class ExecuteIcon extends Control:
	var _time := 0.0
	var _flash := 0.0
	var _disc: D42Glass

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		_disc = D42Glass.behind(self)      # Draft 42: glass

	func flash() -> void:
		_flash = 1.0

	func _process(delta: float) -> void:
		var dt := delta / maxf(Engine.time_scale, 0.01)  # real time: slow motion keeps it lively
		_time += dt
		_flash = maxf(_flash - dt * 4.0, 0.0)
		queue_redraw()

	func _draw() -> void:
		var red: Color = Config.value("d14_hud", "execute_color")
		var glow: Color = Config.value("d14_hud", "execute_glow_color")
		var mid := size * 0.5
		var r := minf(size.x, size.y) * 0.5
		var pulse := 0.5 + 0.5 * sin(_time * float(Config.value("d14_hud", "execute_pulse_speed")) * TAU / 2.0)
		if _disc:
			_disc.put(mid, r * 1.9, red, clampf(_flash + 0.12 * pulse, 0.0, 1.0), 0.18 + 0.14 * pulse)
		# the soft glow: rings fading outwards, breathing with the pulse
		for i in 6:
			var k := float(i) / 6.0
			if _disc == null:
				draw_circle(mid, r * (1.0 + 0.32 * k + 0.08 * pulse), Color(glow.r, glow.g, glow.b, (0.16 + 0.12 * pulse) * (1.0 - k)))
		if _disc == null:
			draw_circle(mid, r * 0.92, red.darkened(0.55))
			draw_circle(mid, r * 0.84, red)
			draw_arc(mid, r * 0.84, 0.0, TAU, 48, glow.lightened(0.3), r * 0.06, true)
		# the blade, point down
		var ink := Color(1, 0.93, 0.88)
		var blade := PackedVector2Array([mid + Vector2(-r * 0.13, -r * 0.3), mid + Vector2(r * 0.13, -r * 0.3),
				mid + Vector2(r * 0.13, r * 0.28), mid + Vector2(0, r * 0.55), mid + Vector2(-r * 0.13, r * 0.28)])
		draw_colored_polygon(blade, ink)
		draw_line(mid + Vector2(0, -r * 0.28), mid + Vector2(0, r * 0.45), red.darkened(0.3), r * 0.04, true)
		draw_rect(Rect2(mid + Vector2(-r * 0.38, -r * 0.4), Vector2(r * 0.76, r * 0.12)), ink)  # the guard
		draw_rect(Rect2(mid + Vector2(-r * 0.07, -r * 0.66), Vector2(r * 0.14, r * 0.26)), ink.darkened(0.25))  # the grip
		draw_circle(mid + Vector2(0, -r * 0.7), r * 0.09, ink)  # the pommel
		if _flash > 0.0:
			draw_circle(mid, r * (1.0 + 0.3 * (1.0 - _flash)), Color(1, 1, 1, 0.75 * _flash))
