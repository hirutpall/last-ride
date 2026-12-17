extends PanelContainer
## DEBUG ONLY: a small panel (top-right) to set rage and tokens to any value,
## so each rule can be tested without replaying the whole ride.
## Toggle it with F1. Type a number or use the arrows; changes apply at once.
## The rage box sets exactly what you type, even above the "99 until shop 1"
## cap (debug only). The tick box switches that cap off / on.

const RAGE_DEBUG_MAX := 150.0  # rage may go above 100 (worked examples reach 115)

var _rage_box: SpinBox
var _tokens_box: SpinBox
var _shop_done_box: CheckBox


func _ready() -> void:
	visible = false
	# Stick to the top-right corner and grow to the left.
	anchor_left = 1.0
	anchor_right = 1.0
	offset_left = -48.0
	offset_right = -48.0
	offset_top = 200.0
	grow_horizontal = Control.GROW_DIRECTION_BEGIN

	var rows := VBoxContainer.new()
	add_child(rows)

	var title := Label.new()
	title.text = "DEBUG METERS (F1)"
	rows.add_child(title)

	_rage_box = _add_row(rows, "Rage", Meters.rage.min_value, RAGE_DEBUG_MAX)
	_rage_box.value_changed.connect(func(v: float) -> void: Meters.rage.set_value(v, true))
	_tokens_box = _add_row(rows, "Tokens", Meters.tokens.min_value, Meters.tokens.max_value)
	_tokens_box.value_changed.connect(func(v: float) -> void: Meters.tokens.set_value(v))

	_shop_done_box = CheckBox.new()
	_shop_done_box.text = "Shop 1 done (rage cap off)"
	_shop_done_box.toggled.connect(func(on: bool) -> void: Meters.set_first_shop_done(on))
	rows.add_child(_shop_done_box)

	var reset_button := Button.new()
	reset_button.text = "Reset to start values"
	reset_button.pressed.connect(Meters.reset)
	rows.add_child(reset_button)

	# Keep the boxes in step when meters change for any other reason.
	# (Plain methods, not lambdas: Godot disconnects them when this panel is
	# freed, e.g. on restart, because Meters lives on.)
	Meters.rage.changed.connect(_on_rage_changed)
	Meters.tokens.changed.connect(_on_tokens_changed)
	Meters.rage_cap_changed.connect(_on_rage_cap_changed)
	_rage_box.set_value_no_signal(Meters.rage.value)
	_tokens_box.set_value_no_signal(Meters.tokens.value)
	_shop_done_box.set_pressed_no_signal(Meters.first_shop_done)


func _on_rage_cap_changed(capped: bool) -> void:
	_shop_done_box.set_pressed_no_signal(not capped)


func _on_rage_changed(new_value: float, _old_value: float) -> void:
	_rage_box.set_value_no_signal(new_value)


func _on_tokens_changed(new_value: float, _old_value: float) -> void:
	_tokens_box.set_value_no_signal(new_value)


func toggle() -> void:
	visible = not visible
	if not visible:
		# Give keyboard focus back to the game so debug keys work again.
		get_viewport().gui_release_focus()


func _add_row(rows: VBoxContainer, label_text: String, min_value: float, max_value: float) -> SpinBox:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(90, 0)
	row.add_child(label)
	var box := SpinBox.new()
	box.min_value = min_value
	box.max_value = max_value
	box.step = 1.0
	box.custom_minimum_size = Vector2(160, 0)
	row.add_child(box)
	rows.add_child(row)
	return box
