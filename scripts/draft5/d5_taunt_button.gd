class_name D5TauntButton
extends TouchButton
## The Taunt button (GDD "HUD": right side, a cooldown ring over 20 s,
## greyed out until ready). Watches a D5Taunt; pressing it calls press().

var taunt: D5Taunt
var _ring: Control
## Draft 7 Milestone 4: the combo number beside the button and the
## recharge speed under it ([d7_combo]).
var _combo_label: Label
var _rate_label: Label
var _state := 1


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
	_build_combo_label()


func _process(_delta: float) -> void:
	if taunt == null:
		return
	# Greyed out until ready.
	modulate = Color.WHITE if taunt.ready_now() else Color(0.55, 0.55, 0.55, 0.8)
	var now := 2 if taunt.charged else (1 if taunt.ready_now() else 0)      # Draft 42: it moves when it is ready or charged
	if now > _state:
		pop(1.0 + 0.8 * now)
	_state = now
	_ring.queue_redraw()
	_update_combo_label()


## The cooldown ring: the part still to wait, shrinking clockwise.
func _draw_ring() -> void:
	if taunt and taunt.charged:
		# Draft 6: charged by an execution: a pulsing glow ring ([d6_taunt]).
		var c: Color = Config.value("d6_taunt", "charged_color")
		c.a = 0.55 + 0.45 * sin(Time.get_ticks_msec() / 1000.0 * TAU * float(Config.value("d6_taunt", "charged_pulse")) / 2.0)
		_ring.draw_arc(size / 2.0, size.x / 2.0 - 2.0, 0.0, TAU, 64, c, 4.0 if glass_on() else 10.0, true)
		return
	if taunt == null or taunt.ready_now() or taunt.no_cooldown:
		return
	var left := taunt.cooldown_left / maxf(taunt.cooldown(), 0.01)
	if left <= 0.0:
		return
	var r := size.x / 2.0
	var start := -PI / 2.0
	_ring.draw_arc(size / 2.0, r - 4.0, start, start + TAU * left, 64, Config.value("d5_taunt", "ring_color"), 4.0 if glass_on() else 8.0, true)


func _build_combo_label() -> void:
	if not bool(Config.value("d7_combo", "enabled")):
		return
	var at: Vector2 = Config.value("d7_combo", "label_offset")
	_combo_label = Label.new()
	_combo_label.position = at
	_combo_label.size = Vector2(100, 44)
	_combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_combo_label.add_theme_font_size_override("font_size", int(Config.value("d7_combo", "label_size")))
	_combo_label.add_theme_color_override("font_color", Config.value("d7_combo", "label_color"))
	_combo_label.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.0))
	_combo_label.add_theme_constant_override("outline_size", 8)
	_combo_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_combo_label)
	_rate_label = Label.new()
	_rate_label.position = at + Vector2(0, 42)
	_rate_label.size = Vector2(100, 24)
	_rate_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_rate_label.add_theme_font_size_override("font_size", int(Config.value("d7_combo", "rate_size")))
	_rate_label.add_theme_color_override("font_color", Config.value("d7_combo", "label_color"))
	_rate_label.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.0))
	_rate_label.add_theme_constant_override("outline_size", 6)
	_rate_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rate_label)


func _update_combo_label() -> void:
	if _combo_label == null or taunt.fight == null or taunt.fight.player == null:
		return
	var n: int = taunt.fight.player.combo
	var show := n >= int(Config.value("d7_combo", "show_from"))
	_combo_label.visible = show
	_rate_label.visible = show
	if show:
		_combo_label.text = "%d" % n
		var rate: float = taunt.recharge_rate() if taunt.has_method("recharge_rate") else 1.0
		_rate_label.text = "x%.2f" % rate
