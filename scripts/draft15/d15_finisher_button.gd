class_name D15FinisherButton
extends TouchButton
## Draft 15 (designer change): the FINISHER button for the power-up taunt
## Level 2 ([power_taunt_l2] finisher_button*). Fiery green: a green button
## with green flames flickering round its rim. It shows only once Level 2 is
## charged (two executions and the Taunt button charged); greyed while
## Player 1 is busy. Pressing it (or the finisher key, V) calls
## D15PowerL2.press_finisher(): the Level 2 finisher at once, no taunt.

var power: Node  # D15PowerL2
var _flames: Control
var _t := 0.0


func watch(p: Node) -> void:
	power = p
	var size_ := float(Config.value("power_taunt_l2", "finisher_button_size"))
	setup("FINISHER", size_, Config.value("power_taunt_l2", "finisher_button_color"))
	var at: Vector2 = Config.value("power_taunt_l2", "finisher_button_offset")
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_left = at.x
	offset_top = at.y
	offset_right = at.x + size_
	offset_bottom = at.y + size_
	pressed.connect(func() -> void: power.press_finisher())
	_flames = Control.new()
	_flames.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flames.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flames.show_behind_parent = true
	_flames.draw.connect(_draw_flames)
	add_child(_flames)
	visible = false


func _process(delta: float) -> void:
	if power == null:
		return
	_t += delta
	visible = power.finisher_shown()
	if visible:
		modulate = Color.WHITE if power.finisher_ready() else Color(0.6, 0.6, 0.6, 0.75)
		_flames.queue_redraw()


## Flame tongues round the rim: each flickers in length and sways; a dark
## green outer layer, a bright yellow-green inner one.
func _draw_flames() -> void:
	var c := size / 2.0
	var r := size.x / 2.0
	var n := int(Config.value("power_taunt_l2", "finisher_flames"))
	var height := float(Config.value("power_taunt_l2", "finisher_flame_height"))
	var outer: Color = Config.value("power_taunt_l2", "finisher_flame_color")
	var inner: Color = Config.value("power_taunt_l2", "finisher_flame_core")
	for layer in 2:
		var col := outer if layer == 0 else inner
		var h := height * (1.0 if layer == 0 else 0.55)
		for i in n:
			var a := TAU * (i + 0.5 * layer) / n
			var flick := 0.55 + 0.45 * sin(_t * (7.0 + i % 5) + i * 2.3) * sin(_t * 3.1 + i)
			var len_ := h * (0.6 + 0.6 * absf(flick))
			var sway := sin(_t * 5.0 + i * 1.7) * 0.12
			var dir := Vector2(cos(a), sin(a))
			var tip_dir := Vector2(cos(a + sway), sin(a + sway))
			# Flames lean upwards a little, like fire.
			tip_dir = (tip_dir + Vector2.UP * 0.35).normalized()
			var w := TAU * r / n * 0.6
			var side := Vector2(-dir.y, dir.x) * w * 0.5
			var base := c + dir * (r - 4.0)
			var pts := PackedVector2Array([base - side, base + tip_dir * len_, base + side])
			var cc := col
			cc.a *= 0.75 + 0.25 * flick
			_flames.draw_colored_polygon(pts, cc)
	# A glow ring on the rim.
	var g := outer
	g.a = 0.5 + 0.3 * sin(_t * 6.0)
	_flames.draw_arc(c, r + 2.0, 0.0, TAU, 64, g, 8.0, true)
