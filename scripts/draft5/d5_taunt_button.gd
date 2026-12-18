class_name D5TauntButton
extends TouchButton
## The Taunt button (GDD "HUD": right side, a cooldown ring over 20 s,
## greyed out until ready). Watches a D5Taunt; pressing it calls press().

var taunt: D5Taunt
var _ring: Control


func watch(t: D5Taunt) -> void:
	taunt = t
	var size_: float = Config.value("d5_taunt", "button_size")
	setup("TAUNT", size_, Config.value("d5_taunt", "button_color"))
	var at: Vector2 = Config.value("d5_taunt", "button_offset")
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_left = at.x
	offset_top = at.y
	offset_right = at.x + size_
	offset_bottom = at.y + size_
	pressed.connect(func() -> void: taunt.press())
	_ring = Control.new()
	_ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.draw.connect(_draw_ring)
	add_child(_ring)


func _process(_delta: float) -> void:
	if taunt == null:
		return
	# Greyed out until ready.
	modulate = Color.WHITE if taunt.ready_now() else Color(0.55, 0.55, 0.55, 0.8)
	_ring.queue_redraw()


## The cooldown ring: the part still to wait, shrinking clockwise.
func _draw_ring() -> void:
	if taunt and taunt.charged:
		# Draft 6: charged by an execution: a pulsing glow ring ([d6_taunt]).
		var c: Color = Config.value("d6_taunt", "charged_color")
		c.a = 0.55 + 0.45 * sin(Time.get_ticks_msec() / 1000.0 * TAU * float(Config.value("d6_taunt", "charged_pulse")) / 2.0)
		_ring.draw_arc(size / 2.0, size.x / 2.0 - 2.0, 0.0, TAU, 64, c, 10.0, true)
		return
	if taunt == null or taunt.ready_now() or taunt.no_cooldown:
		return
	var left := taunt.cooldown_left / maxf(taunt.cooldown(), 0.01)
	if left <= 0.0:
		return
	var r := size.x / 2.0
	var start := -PI / 2.0
	_ring.draw_arc(size / 2.0, r - 4.0, start, start + TAU * left, 64, Config.value("d5_taunt", "ring_color"), 8.0, true)
