class_name TutorialUI
extends CanvasLayer
## Draft 14 U4: the tutorial's screen pieces ([tutorial] in data/draft4.cfg):
##  - the subtitle box at the bottom with the speaker's name (Driver A);
##  - a hint line above it (after hint_after failed tries);
##  - "Skip tutorial" (top right, always): asks "Skip the tutorial?" Yes / No,
##    with the game paused while it asks;
##  - "Skip this lesson" (after skip_after failed tries);
##  - a pulsing ring round the control being taught (the real touch button,
##    the stick, or the clock);
##  - the OK button of the last lesson, and the fade at the end.
## Control names come from the touch buttons on a phone and from the input
## map on a computer (fill()): no key name is written in the code.

signal skip_tutorial_confirmed
signal skip_lesson_pressed

## {token} -> [the touch button's name, the input map actions]
const CONTROLS := {
	"attack": ["ATTACK", ["attack"]],
	"counter": ["COUNTER", ["block"]],
	"dash": ["DASH", ["dodge"]],
	"taunt": ["TAUNT", ["taunt"]],
	"execute": ["EXECUTE", ["execute"]],
	"finisher": ["FINISHER", ["finisher"]],  # Draft 15: the Level 2 FINISHER button (key: D15PowerL2.add_key)
	"move": ["the stick", ["move_forward", "move_left", "move_back", "move_right"]],
}

var mode: Node
var session: Node
var highlighted := ""
var _box: PanelContainer
var _name: Label
var _text: Label
var _hint: Label
var _skip: Button
var _skip_lesson: Button
var _ask: PanelContainer
var _ok: Button
var _ring: Ring
var _fade: ColorRect
var _was_paused := false


func setup(m: Node, s: Node) -> void:
	mode = m
	session = s
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_ring = Ring.new()
	_ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.color = Config.value("tutorial", "highlight_color")
	_ring.speed = float(Config.value("tutorial", "highlight_pulse"))
	root.add_child(_ring)

	# The subtitle box: bottom middle, between the stick and the buttons.
	_box = PanelContainer.new()
	_box.anchor_left = _z("box_left", 0.29)
	_box.anchor_right = _z("box_right", 0.61)
	_box.anchor_top = 1.0
	_box.anchor_bottom = 1.0
	_box.offset_top = -150.0
	_box.offset_bottom = -14.0
	_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.05, 0.06, 0.82)
	style.border_color = Color(1, 0.85, 0.2, 0.9)
	style.set_border_width_all(int(_z("box_border", 2)))
	if TutorialMode._d17():
		style.bg_color = Config.value("d17_tutorial", "box_fill")
		style.shadow_color = Color(1, 0.8, 0.1, 0.35)
		style.shadow_size = 14
	style.set_corner_radius_all(10)
	if Config.has_value("d42_hint", "enabled") and bool(Config.value("d42_hint", "enabled")):      # Draft 42: the same glass
		style.bg_color = Config.value("d42_hint", "fill")
		style.border_color = Config.value("d42_hint", "line")
		style.set_border_width_all(int(Config.value("d42_hint", "line_width")))
		style.set_corner_radius_all(int(Config.value("d42_hint", "round")))
		style.shadow_size = 0
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 10
	style.content_margin_bottom = 12
	_box.add_theme_stylebox_override("panel", style)
	root.add_child(_box)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(v)
	_name = Label.new()
	_name.add_theme_color_override("font_color", Color(1, 0.82, 0.25))
	_name.add_theme_font_size_override("font_size", int(_z("name_size", 18)))
	v.add_child(_name)
	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_font_size_override("font_size", int(_z("text_size", 21)))
	_text.custom_minimum_size = Vector2(300, 0)
	v.add_child(_text)
	_box.visible = false

	_hint = Label.new()
	AudioCues.hints(_hint)
	_hint.anchor_left = _z("box_left", 0.29)
	_hint.anchor_right = _z("box_right", 0.61)
	_hint.anchor_top = 1.0
	_hint.anchor_bottom = 1.0
	_hint.offset_top = _z("hint_top", -205.0)
	_hint.offset_bottom = _z("hint_bottom", -160.0)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_hint.add_theme_color_override("font_color", Color(1, 0.9, 0.45))
	_hint.add_theme_color_override("font_outline_color", Color.BLACK)
	_hint.add_theme_constant_override("outline_size", 6)
	_hint.add_theme_font_size_override("font_size", int(_z("hint_size", 18)))
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_hint)

	_skip = _button("Skip tutorial", root)
	_skip.anchor_left = 1.0
	_skip.anchor_right = 1.0
	_skip.offset_left = -_z("skip_width", 226.0) - 24.0
	_skip.offset_right = -24.0
	_skip.offset_top = 240.0
	_skip.offset_bottom = 240.0 + _z("skip_height", 50.0)
	_skip.add_theme_font_size_override("font_size", int(_z("skip_size", 20)))
	_skip.pressed.connect(_ask_skip)
	if TutorialMode._d17():
		for b: Button in [_skip]:
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0.08, 0.08, 0.09, 0.85)
			sb.border_color = Color(1, 1, 1, 0.85)
			sb.set_border_width_all(3)
			sb.set_corner_radius_all(10)
			b.add_theme_stylebox_override("normal", sb)
			b.add_theme_stylebox_override("hover", sb)
			b.add_theme_color_override("font_color", Color.WHITE)

	_skip_lesson = _button("Skip this lesson", root)
	_skip_lesson.anchor_left = 1.0
	_skip_lesson.anchor_right = 1.0
	_skip_lesson.offset_left = -_z("skip_width", 226.0) - 24.0
	_skip_lesson.offset_right = -24.0
	_skip_lesson.offset_top = 250.0 + _z("skip_height", 50.0)
	_skip_lesson.offset_bottom = 250.0 + 2.0 * _z("skip_height", 50.0)
	_skip_lesson.add_theme_font_size_override("font_size", int(_z("skip_size", 20)))
	_skip_lesson.pressed.connect(func() -> void:
		set_skip_lesson(false)
		skip_lesson_pressed.emit())
	_skip_lesson.visible = false

	# "Skip the tutorial?" Yes / No
	_ask = PanelContainer.new()
	_ask.set_anchors_preset(Control.PRESET_CENTER)
	_ask.offset_left = -200.0
	_ask.offset_right = 200.0
	_ask.offset_top = -80.0
	_ask.offset_bottom = 80.0
	_ask.add_theme_stylebox_override("panel", style)
	root.add_child(_ask)
	var av := VBoxContainer.new()
	av.alignment = BoxContainer.ALIGNMENT_CENTER
	av.add_theme_constant_override("separation", 18)
	_ask.add_child(av)
	var q := Label.new()
	q.text = "Skip the tutorial?"
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	q.add_theme_font_size_override("font_size", int(_z("skip_size", 26)) + 6)
	av.add_child(q)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	av.add_child(row)
	var yes := _button("Yes", row)
	yes.custom_minimum_size = Vector2(130, 54)
	yes.pressed.connect(func() -> void:
		_ask.visible = false
		skip_tutorial_confirmed.emit())
	var no := _button("No", row)
	no.custom_minimum_size = Vector2(130, 54)
	no.pressed.connect(func() -> void:
		_ask.visible = false
		get_tree().paused = _was_paused)
	_ask.visible = false

	_ok = _button("OK", root)
	_ok.set_anchors_preset(Control.PRESET_CENTER)
	_ok.offset_left = -120.0
	_ok.offset_right = 120.0
	_ok.offset_top = 40.0
	_ok.offset_bottom = 115.0
	_ok.add_theme_font_size_override("font_size", 30)
	_ok.visible = false

	if TutorialMode._d17():
		_build_banner(root)

	_fade = ColorRect.new()
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_fade)


func _button(text: String, parent: Control) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", int(_z("button_size", 20)))
	parent.add_child(b)
	return b


func _ask_skip() -> void:
	if _ask.visible:
		return
	_was_paused = get_tree().paused
	get_tree().paused = true
	_ask.visible = true


## Tests: the dialog is showing.
func asking() -> bool:
	return _ask.visible


func show_line(speaker: String, text: String) -> void:
	_name.text = speaker
	_text.text = text
	_box.visible = true
	_hint.text = ""


func line() -> String:
	return _text.text if _box.visible else ""


func show_hint(text: String) -> void:
	_hint.text = text


func set_skip_lesson(on: bool) -> void:
	_skip_lesson.visible = on


func skip_lesson_showing() -> bool:
	return _skip_lesson.visible


## The OK button of the last lesson: returns when it is pressed.
func ask_ok() -> void:
	_ok.visible = true
	await _ok.pressed
	_ok.visible = false


## Tests: press the OK button.
func press_ok() -> void:
	if _ok.visible:
		_ok.pressed.emit()


func fade_out(time: float) -> void:
	var t := create_tween()
	t.tween_property(_fade, "color:a", 1.0, time)
	await t.finished


# --- Control names -----------------------------------------------------------------

static func touch_device() -> bool:
	return OS.has_feature("android") or OS.has_feature("ios")


## The line with {attack} etc. replaced by the real controls.
func fill(text: String) -> String:
	for token: String in CONTROLS:
		var tag := "{%s}" % token
		if text.contains(tag):
			text = text.replace(tag, label_for(token))
	return text


static func label_for(token: String) -> String:
	if token == "finisher":
		D15PowerL2.add_key()
	var c: Array = CONTROLS[token]
	if touch_device():
		return c[0]
	var keys: Array = []
	for action: String in c[1]:
		var k := key_of(action)
		if k != "":
			keys.append(k)
	if token == "move":
		return " ".join(keys) if not keys.is_empty() else str(c[0])
	return "%s (%s)" % [c[0], ", ".join(keys)] if not keys.is_empty() else str(c[0])


## The first key bound to `action` in the input map ("" if none).
static func key_of(action: String) -> String:
	if not InputMap.has_action(action):
		return ""
	for e: InputEvent in InputMap.action_get_events(action):
		if e is InputEventKey:
			var k := e as InputEventKey
			var code := k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode
			return OS.get_keycode_string(code)
		if e is InputEventMouseButton:
			return "Mouse %d" % (e as InputEventMouseButton).button_index
	return ""


# --- The highlight -----------------------------------------------------------------

func highlight(key: String) -> void:
	highlighted = key


func _process(_delta: float) -> void:
	var c := _target_control(highlighted)
	if c and c.is_visible_in_tree():
		var r := c.get_global_rect()
		_ring.at = r.get_center()
		_ring.radius = minf(maxf(r.size.x, r.size.y) / 2.0, 70.0) + 12.0  # (a wide label: round its middle)
		_ring.on = true
	else:
		_ring.on = false
	_ring.queue_redraw()


func _target_control(key: String) -> Control:
	if key == "" or session == null:
		return null
	var hud: Node = session.get("hud")
	match key:
		"taunt":
			return session.get("taunt_button")
		"execute":
			return session.get("execute_button")
		"finisher":
			var l2: Variant = session.get("power_l2")
			return l2.finisher_button if l2 else null
		"move":
			var t: Node = hud.get("touch") if hud else null
			return t.get("_stick_base") if t else null
		"clock":
			return hud.get("countdown_label") if hud else null
	if hud == null or not CONTROLS.has(key):
		return null
	var name_: String = CONTROLS[key][0]
	for b: Node in hud.find_children("*", "TouchButton", true, false):
		for l: Node in b.get_children():
			if l is Label and (l as Label).text == name_:
				return b
	return null


## The pulsing ring round the control being taught.
class Ring extends Control:
	var on := false
	var at := Vector2.ZERO
	var radius := 60.0
	var color := Color(1, 0.85, 0.2)
	var speed := 4.0
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta

	func _draw() -> void:
		if not on:
			return
		var pulse := 0.5 + 0.5 * sin(_t * speed)
		var c := color
		c.a = 0.45 + 0.55 * pulse
		draw_arc(at, radius + 6.0 * pulse, 0.0, TAU, 64, c, 6.0, true)
		c.a *= 0.35
		draw_arc(at, radius + 14.0 + 10.0 * pulse, 0.0, TAU, 64, c, 3.0, true)


# --- Draft 17: sizes, the phase banner and the goal line --------------------------

## A [d17_tutorial] size when it is on, else the Draft 14 value `old`.
func _z(key: String, old: float) -> float:
	if TutorialMode._d17() and Config.has_value("d17_tutorial", key):
		return float(Config.value("d17_tutorial", key))
	return old


var _banner: Label
var _goal: Label


func _build_banner(root: Control) -> void:
	_banner = Label.new()
	_banner.anchor_left = 0.2
	_banner.anchor_right = 0.8
	_banner.offset_top = 18.0
	_banner.offset_bottom = 18.0 + _z("banner_size", 44) + 16.0
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.add_theme_font_size_override("font_size", int(_z("banner_size", 44)))
	_banner.add_theme_color_override("font_color", Config.value("d17_tutorial", "banner_color"))
	_banner.add_theme_color_override("font_outline_color", Color.BLACK)
	_banner.add_theme_constant_override("outline_size", 12)
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_banner)
	_goal = Label.new()
	_goal.anchor_left = 0.2
	_goal.anchor_right = 0.8
	_goal.offset_top = _banner.offset_bottom + 2.0
	_goal.offset_bottom = _goal.offset_top + _z("goal_size", 34) + 14.0
	_goal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_goal.add_theme_font_size_override("font_size", int(_z("goal_size", 34)))
	_goal.add_theme_color_override("font_color", Color.WHITE)
	_goal.add_theme_color_override("font_outline_color", Color.BLACK)
	_goal.add_theme_constant_override("outline_size", 10)
	_goal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_goal)
	D42Hint.attach(_banner, [_goal])      # Draft 42: one box round both


## "PHASE 3 / 14 · COUNTER", popped in.
func set_phase(n: int, total: int, title: String) -> void:
	if _banner == null:
		return
	_banner.text = "PHASE %d / %d  ·  %s" % [n, total, title.to_upper()]
	_banner.pivot_offset = _banner.size / 2.0
	_banner.scale = Vector2.ONE * 1.35
	var t := create_tween().set_ignore_time_scale(true)
	t.tween_property(_banner, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK)


func set_goal(text: String) -> void:
	if _goal and _goal.text != text:
		_goal.text = text


## Tests and pictures: the banner's text.
func banner_text() -> String:
	return _banner.text if _banner else ""
