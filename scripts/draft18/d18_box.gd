class_name D18Box
extends CanvasLayer
## Draft 18: the conversation box of the cinematics ([d18_box] in
## data/draft4.cfg): the speaker's name and his line at the bottom of the
## screen. A tap anywhere (or Enter / Space) goes on; with `seconds` > 0 it
## also goes on by itself. Real time: slow motion and pause do not stop it.
##
##   var box := D18Box.new(); add_child(box)
##   box.say("Arjun", "Bro!", 3.0); await box.done
##
## show_caller() / hide_caller(): the incoming-call card at the top.

signal done

var speaking := false
var _root: Control
var _panel: PanelContainer
var _who: Label
var _line: Label
var _hint: Label
var _caller: PanelContainer
var _left := 0.0
var _shown := 0.0


static func _c(key: String) -> Variant:
	return Config.value("d18_box", key)


func _ready() -> void:
	layer = 114
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			next())
	add_child(_root)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", _style(_c("fill"), _c("border")))
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.anchor_left = float(_c("left"))
	_panel.anchor_right = float(_c("right"))
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_bottom = -float(_c("bottom"))
	_panel.offset_top = -float(_c("bottom"))
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.visible = false
	_root.add_child(_panel)
	var v := VBoxContainer.new()
	_panel.add_child(v)
	_who = _label(int(_c("name_size")), _c("name_color"))
	v.add_child(_who)
	_line = _label(int(_c("text_size")), Color.WHITE)
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_line)
	_hint = _label(20, Color(1, 1, 1, 0.55))
	AudioCues.hints(_hint)
	_hint.text = str(_c("hint"))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(_hint)


func _style(fill: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(4)
	s.set_corner_radius_all(16)
	s.content_margin_left = 34
	s.content_margin_right = 34
	s.content_margin_top = 16
	s.content_margin_bottom = 14
	return s


func _label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func say(who: String, text: String, seconds := 0.0) -> void:
	_who.text = who
	D25Hero.speak(who, clampf(text.length() * 0.06, 0.8, seconds if seconds > 0.0 else 4.0))
	_line.text = text
	_left = seconds
	_shown = 0.0
	speaking = true
	_panel.visible = true
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.offset_left = 0.0
	_panel.offset_right = 0.0
	_panel.offset_top = -float(_c("bottom"))  # (it grows upwards to fit)
	_panel.modulate.a = 0.0
	create_tween().set_ignore_time_scale(true).tween_property(_panel, "modulate:a", 1.0, 0.18)
	AudioCues.play("intro_line")


func text() -> String:
	return _line.text if speaking else ""


## The line is over (a tap, a key or its time).
func next() -> void:
	if not speaking or _shown < float(_c("tap_after")):
		return
	speaking = false
	_panel.visible = false
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	done.emit()


func _process(delta: float) -> void:
	if not speaking or get_tree().paused:
		return
	var real := delta / maxf(Engine.time_scale, 0.001)
	_shown += real
	if _left > 0.0:
		_left -= real
		if _left <= 0.0:
			next()


func _input(event: InputEvent) -> void:
	if speaking and event is InputEventKey and event.pressed and not event.echo \
			and event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		next()
		get_viewport().set_input_as_handled()


func show_caller(who: String, status: String) -> void:
	hide_caller()
	_caller = PanelContainer.new()
	_caller.add_theme_stylebox_override("panel", _style(_c("call_fill"), _c("call_border")))
	_caller.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caller.anchor_left = 0.5
	_caller.anchor_right = 0.5
	_caller.offset_left = -260
	_caller.offset_right = 260
	_caller.offset_top = 36
	_root.add_child(_caller)
	var v := VBoxContainer.new()
	_caller.add_child(v)
	for item: Array in [[status, 24, _c("call_border")], [who, 42, Color.WHITE]]:
		var l := _label(item[1], item[2])
		l.text = item[0]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)


func caller_status(status: String) -> void:
	if _caller:
		(_caller.get_child(0).get_child(0) as Label).text = status


func hide_caller() -> void:
	if _caller:
		_caller.queue_free()
		_caller = null
