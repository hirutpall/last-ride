class_name D33Talk
extends Node3D
## Draft 33: Maleeka Ma'am, a teacher in a light blue saree on the corridor beside the first court. An invented person: no likeness of
## anybody and of no drawn figure. TALK (blue button), then Player 1 chooses what he asks (touch, or 1 2 3 4): he calls her ma'am.
## Everything that is said: [d33_talk] first, questions, bye.   box() is the window for words and choices, D33Hoops uses it too.

signal chosen(i: int)

var scene: D33Scene
var her: D4Rig
var stand := Node3D.new()
var on_ := false
var asked := 0               # tests
var _box: CanvasLayer
var _choices: VBoxContainer
var _turn := 0.0
var _home := 0.0
var _cam: Camera3D           # over his shoulder at her while they talk
var _label: Label3D


static func s_(key: String) -> String:
	return str(Config.value("d33_talk", key))


func begin(s: D33Scene) -> void:
	scene = s
	add_child(stand)
	stand.position = Config.value("d33_talk", "at")
	_home = deg_to_rad(float(Config.value("d33_talk", "turn")))
	_turn = _home
	stand.add_to_group(D28People.GROUP)
	her = D4Rig.new()
	her.setup(0, Color.WHITE)
	stand.add_child(her)
	D27People.dress(her, int(Config.value("d33_talk", "look")), "school")
	D33Poses.give(her)
	her.play("sc/chat", 0.0, 0.8)
	var l := Label3D.new()
	l.text = s_("name")
	l.font_size = 40
	l.pixel_size = 0.0032
	l.position.y = 1.95
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = Color(0.82, 0.92, 1.0)
	l.outline_size = 10
	l.visibility_range_end = 9.0
	stand.add_child(l)
	_label = l


func offer() -> Dictionary:
	if on_ or absf(scene.walk.at.y - stand.position.y) > 1.0 or scene.walk.at.distance_to(stand.position) > 2.3:
		return {}
	return {"kind": "do", "text": s_("button"), "do": talk}


func _process(delta: float) -> void:
	if scene == null or scene.walk == null:
		return
	var to := scene.walk.at - stand.position
	var want := atan2(to.x, to.z) if to.length() < 4.0 and absf(to.y) < 1.0 else _home
	_turn = lerp_angle(_turn, want, 1.0 - exp(-4.0 * delta))
	stand.rotation.y = _turn + PI
	stand.visible = to.length() < 45.0


func talk() -> void:
	if on_:
		return
	on_ = true
	var walk := scene.walk
	walk.busy = true
	walk.ui.visible = false
	var to := (stand.position - walk.at) * Vector3(1, 0, 1)
	walk.facing = to.normalized()
	walk.rig.rotation.y = atan2(-to.x, -to.z)
	walk.rig.play("idle", 0.2)
	AudioCues.play("convo_start")
	_look_at_her(walk)
	var me := s_("you")
	var name_ := s_("name")
	for l: Array in Config.value("d33_talk", "first"):
		await box(self, me if l[0] == "you" else name_, l[1], [s_("next")])
	var left: Array = (Config.value("d33_talk", "questions") as Array).duplicate()
	var last := s_("anything")
	while true:
		var names: Array = left.map(func(q: Array) -> String: return q[0])
		names.append(s_("bye_button"))
		var i: int = await box(self, name_, last, names)
		if i >= left.size():
			break
		asked += 1
		await box(self, me, left[i][1], [s_("next")])
		last = left[i][2]
		left.remove_at(i)
		if left.is_empty():
			await box(self, name_, last, [s_("next")])
			break
	for l: Array in Config.value("d33_talk", "bye"):
		await box(self, me if l[0] == "you" else name_, l[1], [s_("next")])
	_close()
	walk.filmed = false
	walk.cam.make_current()
	_cam.queue_free()
	_label.visible = true
	walk.ui.visible = true
	walk.busy = false
	on_ = false


func _look_at_her(walk: D22Walk) -> void:
	walk.filmed = true
	_label.visible = false
	_cam = Camera3D.new()
	_cam.environment = scene.school.env
	_cam.fov = 40.0
	_cam.far = walk.cam.far
	add_child(_cam)
	_cam.global_transform = walk.cam.global_transform
	_cam.make_current()
	var way := walk.facing
	var side := way.cross(Vector3.UP)
	var end := Transform3D(Basis(), stand.position - way * 1.75 + side * 0.75 + Vector3.UP * 1.62).looking_at(stand.position + side * 0.05 + Vector3.UP * 1.12)
	var tw := _cam.create_tween()
	tw.tween_property(_cam, "global_transform", end, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Words with choices under them at the bottom of the picture; gives the number of the chosen one. `who` waits for it.
func box(_by: Node, who: String, words: String, choices: Array) -> int:
	_close()
	_box = CanvasLayer.new()
	_box.layer = 40
	add_child(_box)
	var p := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.03, 0.05, 0.07, 0.88)
	st.border_color = Color(0.45, 0.65, 0.8, 0.9)
	st.set_border_width_all(2)
	st.set_corner_radius_all(14)
	st.set_content_margin_all(22)
	p.add_theme_stylebox_override("panel", st)
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	p.offset_bottom = -34
	p.custom_minimum_size = Vector2(940, 0)
	_box.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	for k in 2:
		var l := Label.new()
		l.text = [who, words][k]
		l.add_theme_font_size_override("font_size", [25, 31][k])
		l.add_theme_color_override("font_color", [Color(0.6, 0.82, 1.0), Color(0.96, 0.96, 0.94)][k])
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 890
		l.visible = l.text != ""
		v.add_child(l)
	_choices = VBoxContainer.new()
	_choices.add_theme_constant_override("separation", 9)
	v.add_child(_choices)
	for i in choices.size():
		var b := Button.new()
		b.text = str(choices[i])
		b.custom_minimum_size = Vector2(0, 62)
		b.add_theme_font_size_override("font_size", 27)
		b.pressed.connect(func() -> void: chosen.emit(i))
		_choices.add_child(b)
	AudioCues.play("choice_tick")
	return await chosen


func _close() -> void:
	if is_instance_valid(_box):
		_box.queue_free()
	_box = null
	_choices = null


## (also from the tests)
func choose(i: int) -> void:
	if is_instance_valid(_choices) and i < _choices.get_child_count():
		chosen.emit(i)


func _unhandled_key_input(e: InputEvent) -> void:
	if not is_instance_valid(_choices) or not e.is_pressed() or e.is_echo() or get_tree().paused:
		return
	var k := (e as InputEventKey).physical_keycode
	if k == KEY_SPACE:
		get_viewport().set_input_as_handled()
		if _choices.get_child_count() == 1:
			choose(0)
	elif k >= KEY_1 and k <= KEY_9:
		get_viewport().set_input_as_handled()
		choose(k - KEY_1)
