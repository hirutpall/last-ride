class_name D16Intro
extends Node
## Draft 16: the opening cinematic before the ride ([d16_intro] in
## data/draft4.cfg). Automated until Player 1 sits in the auto:
##   1 "exit"   Player 1 walks out of his office typing on his phone, stops
##              at the kerb and waits;
##   2 "auto"   the auto arrives and stops beside him;
##   3 "call"   his phone rings; he answers, tense;
##   4 "line"   the driver: "Banni saar, ..." (speech bubble);
##   5 "story"  slow motion (Engine.time_scale = slowmo), the slow-mo sound,
##              the driver screaming in slow motion, letterbox bars and the
##              narration, one line at a time with NEXT (Enter also works);
##   6 "board"  back to full speed; he walks to the auto and gets in; the
##              chase camera and the HUD come back; signal finished.
## SKIP (top right) jumps to the end. Played once per launch (static played).

signal finished

static var played := false

var main: Node
var stage := ""
var line_index := -1
var actor: D4Rig
var cam: Camera3D
var office: Node3D
var _t := 0.0  # real seconds in the stage
var _auto: AutoRickshaw
var _driver_rig: Node3D
var _mouth: MeshInstance3D
var _bubble: D16Bubble
var _ui: CanvasLayer
var _bars: Array[ColorRect] = []
var _shade: Control
var _card: PanelContainer
var _card_text: Label
var _count: Label
var _next: Button
var _skip: Button
var _cam_from: Transform3D
var _cam_to: Transform3D
var _cam_time := 1.0
var _walk_from := Vector3.ZERO
var _walk_to := Vector3.ZERO
var _walk_time := 1.0
var _driver_yaw := 0.0
var _ended := false
var phone: D17Phone  # Draft 17: the booking app while it shows
var _debug_was := true


## True when the intro should play now: enabled, not yet played this launch,
## and not under a test script ([d16_intro] skip_in_scripts).
static func wanted() -> bool:
	if not (Config.has_value("d16_intro", "enabled") and bool(Config.value("d16_intro", "enabled"))):
		return false
	if played:
		return false
	return not (bool(Config.value("d16_intro", "skip_in_scripts")) and scripted())


## The game was started by a test script (--script on the command line).
static func scripted() -> bool:
	return OS.get_cmdline_args().has("--script") or OS.get_cmdline_user_args().has("--script")


func _f(key: String) -> float:
	return float(Config.value("d16_intro", key))


func _v(key: String) -> Variant:
	return Config.value("d16_intro", key)


func begin(m: Node) -> void:
	main = m
	played = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	_auto = main.auto
	_driver_rig = _auto.get_node_or_null("DriverSeat/DriverPlaceholder/Humanoid")
	if _driver_rig:
		_driver_yaw = _driver_rig.rotation.y
	main.hud.visible = false
	_debug_was = main.get_node("DebugOverlay").visible
	main.get_node("DebugOverlay").visible = false
	_auto.set_passenger_visible(false)
	var at := _f("office_at")
	_auto.distance = maxf(at - _f("auto_from_behind"), 0.0)
	_auto._place()
	office = _build_office(at)
	main.add_child(office)
	actor = HumanoidBody.make(HumanoidBody.Who.PLAYER)
	actor.name = "IntroPlayer1"
	main.add_child(actor)
	actor.global_position = Track.point(at, _f("office_front") + 0.9)
	_face(actor, Track.point(at, 0.0) - actor.global_position)
	cam = Camera3D.new()
	cam.name = "IntroCamera"
	cam.fov = _f("fov")
	main.add_child(cam)
	cam.make_current()
	_build_ui()
	_go("exit")


# --- stages --------------------------------------------------------------------

func _go(s: String) -> void:
	stage = s
	_t = 0.0
	var at := _f("office_at")
	var stand := Track.point(at, _f("stand_side"))
	match s:
		"exit":
			_shot("shot_exit", 0.0)
			_walk(actor.global_position, stand, _f("walk_speed"))
			actor.play("walk")
			actor.phone.visible = true  # typing on his phone
		"phone":
			# Draft 17: the SHAPIDO booking app; the player presses BOOK AUTO.
			actor.play("idle")
			actor.phone.visible = true
			_face(actor, Track.point(at, 0.0) - actor.global_position)
			_shot("shot_phone", 0.0)
			phone = D17Phone.new()
			add_child(phone)
			var hand := actor.global_position + Vector3.UP * 1.2
			phone.zoom_to = cam.unproject_position(hand) * (Vector2(1920, 1080) / get_viewport().get_visible_rect().size)
			phone.closed.connect(func() -> void:
				phone = null
				if stage == "phone":
					_go("wait"))
		"wait":
			actor.play("idle")
			actor.phone.visible = true
			_face(actor, Track.point(at - 10.0, 0.0) - actor.global_position)  # looks down the road
			_shot("shot_wait", 0.0)
			_auto.pull_over(at + _f("auto_stop_ahead"), main.ride._road.parking_side())
		"call":
			AudioCues.play("intro_ring")
			var sc: Array = _v("shot_call")
			_face(actor, Track.point(at + (sc[0] as Vector3).x, (sc[0] as Vector3).y) - actor.global_position)
			_shot("shot_call", _f("call_push"))
		"line":
			actor.play("phone_call")
			_shot("shot_line", 0.0)
			_turn_driver(true)
			_bubble = D16Bubble.say(self, _driver_rig if _driver_rig else _auto, str(_v("driver_name")), str(_v("driver_line")), 0.0)
			AudioCues.play("driver_yell")
		"story":
			_slowmo(true)
			_shot("shot_story", _f("story_push"))
			_story_ui(true)
			_next_line()
		"board":
			_slowmo(false)
			_story_ui(false)
			if _bubble:
				_bubble.free_bubble()
				_bubble = null
			_turn_driver(false)
			_shot("shot_board", 0.0)
			var door := _auto.global_transform * Vector3(-1.1, 0.0, 0.1)
			door.y = 0.0
			_walk(actor.global_position, door, _f("board_speed"))
			actor.play("walk")
			actor.phone.visible = false


func _process(delta: float) -> void:
	if stage == "" or _ended:
		return
	var real := delta / maxf(Engine.time_scale, 0.001)
	if get_tree().paused:
		return
	_t += real
	_move_camera()
	_update_mouth()
	match stage:
		"exit":
			if _step_walk():
				_go("phone" if _phone_on() else "wait")
		"wait":
			if not _auto.driving and _t > 0.5:
				_go("call")
		"call":
			if _t >= _f("ring_time") and actor.current() != "phone_call":
				actor.play("phone_call")
				AudioCues.stop("intro_ring")
			if _t >= _f("ring_time") + _f("call_time"):
				_go("line")
		"line":
			if _t >= _f("line_time"):
				_go("story")
		"story":
			if actor.current() != "phone_call" or not actor.anim.is_playing():
				actor.play("phone_call", 1.0, 0.6)
			if _driver_rig:  # screaming, shaking with it (game time: slowed)
				_driver_rig.rotation.x = sin(_t * Engine.time_scale * 40.0) * deg_to_rad(_f("scream_shake"))
		"board":
			if _step_walk():
				_end()


func _input(event: InputEvent) -> void:
	if stage != "story" or _ended:
		return
	if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER):
		next()
		get_viewport().set_input_as_handled()


## NEXT: the next narration line, or (after the last) on to boarding.
func next() -> void:
	if stage != "story":
		return
	AudioCues.play("choice_tick")
	_next_line()


## SKIP: straight to Player 1 in the auto.
func skip() -> void:
	if _ended:
		return
	_slowmo(false)
	if _bubble:
		_bubble.free_bubble()
	_turn_driver(false)
	AudioCues.stop("intro_ring")
	_end()


func _next_line() -> void:
	var lines: Array = _v("narration")
	line_index += 1
	if line_index >= lines.size():
		_go("board")
		return
	AudioCues.play("intro_line")
	_count.text = "%d / %d" % [line_index + 1, lines.size()]
	_card_text.text = String(lines[line_index])
	_next.text = str(_v("next_text")) if line_index < lines.size() - 1 else str(_v("last_text"))
	_card.modulate.a = 0.0
	var styles: Array = _v("card_colors")
	var st := _card.get_theme_stylebox("panel") as StyleBoxFlat
	st.border_color = styles[line_index % styles.size()]
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_property(_card, "modulate:a", 1.0, 0.6)


func _end() -> void:
	if _ended:
		return
	_ended = true
	stage = "done"
	if is_instance_valid(phone):
		phone.queue_free()
	Engine.time_scale = 1.0
	AudioCues.stop("intro_drone")
	AudioCues.stop("intro_heartbeat")
	AudioCues.stop("intro_scream_slow")
	if is_instance_valid(actor):
		actor.queue_free()
	_auto.set_passenger_visible(true)
	main.hud.visible = true
	main.get_node("DebugOverlay").visible = _debug_was
	main.chase_camera.snap_to_target()
	main.chase_camera.make_current()
	if is_instance_valid(cam):
		cam.queue_free()
	if _ui:
		_ui.queue_free()
	if _mouth:
		_mouth.queue_free()
	_auto.pull_out()  # back into the lane and on down the road
	finished.emit()


# --- slow motion and the driver's scream ----------------------------------------

func _slowmo(on: bool) -> void:
	if on:
		Engine.time_scale = _f("slowmo")
		AudioCues.play("intro_slowmo_in")
		AudioCues.play("intro_drone")
		AudioCues.play("intro_heartbeat")
		AudioCues.play("intro_scream_slow")
		if _bubble:
			_bubble.shake(9999.0, _f("bubble_shake"))
		if _mouth:
			_mouth.visible = true
	else:
		if Engine.time_scale < 1.0:
			AudioCues.play("intro_slowmo_out")
		Engine.time_scale = 1.0
		AudioCues.stop("intro_drone")
		AudioCues.stop("intro_heartbeat")
		AudioCues.stop("intro_scream_slow")
		if _mouth:
			_mouth.visible = false
		if _driver_rig:
			_driver_rig.rotation.x = 0.0


func _turn_driver(on: bool) -> void:
	if _driver_rig == null:
		return
	_driver_rig.rotation.y = _driver_yaw + (deg_to_rad(_f("driver_turn")) if on else 0.0)
	if on and _mouth == null:
		_mouth = MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = _v("mouth_size")
		_mouth.mesh = box
		var m := StandardMaterial3D.new()
		m.albedo_color = _v("mouth_color")
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mouth.material_override = m
		_mouth.visible = false
		main.add_child(_mouth)


## The open mouth sits on the front of the driver's head.
func _update_mouth() -> void:
	if _mouth == null or not _mouth.visible or _driver_rig == null:
		return
	var joints: Dictionary = _driver_rig.get("joints")
	if not joints.has("head"):
		return
	var head: Node3D = joints["head"]
	var fwd := -_driver_rig.global_transform.basis.z
	var off: Vector3 = _v("mouth_offset")
	_mouth.global_position = head.global_position + fwd * off.z + Vector3.UP * off.y
	_mouth.global_rotation = _driver_rig.global_rotation


# --- moving people and the camera -------------------------------------------------

func _walk(from: Vector3, to: Vector3, speed: float) -> void:
	_walk_from = from
	_walk_to = to
	_walk_time = maxf(from.distance_to(to) / maxf(speed, 0.1), 0.2)
	_face(actor, to - from)


## Moves the actor along the walk (game time); true when there.
func _step_walk() -> bool:
	var k := clampf(_t / _walk_time, 0.0, 1.0)
	actor.global_position = _walk_from.lerp(_walk_to, k)
	return k >= 1.0


func _face(n: Node3D, dir: Vector3) -> void:
	dir.y = 0.0
	if dir.length() > 0.01:
		n.rotation.y = atan2(-dir.x, -dir.z)


## Camera shot `key`: [from (d offset, side, height), look at (d offset,
## side, height)], d offsets from office_at. `push` > 0 moves the camera that
## many metres towards what it looks at over the stage (real time).
func _shot(key: String, push: float) -> void:
	var s: Array = _v(key)
	var at := _f("office_at")
	var a: Vector3 = s[0]
	var b: Vector3 = s[1]
	var from := Track.point(at + a.x, a.y, a.z)
	var look := Track.point(at + b.x, b.y, b.z)
	_cam_from = Transform3D.IDENTITY.translated(from).looking_at(look, Vector3.UP)
	_cam_from.origin = from
	_cam_to = _cam_from
	_cam_to.origin = from + (look - from).normalized() * push
	_cam_time = maxf(float(s[2]) if s.size() > 2 else 6.0, 0.1)
	cam.global_transform = _cam_from


func _move_camera() -> void:
	if cam == null or not is_instance_valid(cam):
		return
	var k := smoothstep(0.0, 1.0, clampf(_t / _cam_time, 0.0, 1.0))
	cam.global_transform = _cam_from.interpolate_with(_cam_to, k)


# --- the narration screen -------------------------------------------------------

func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 115
	_ui.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_ui)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(root)
	# Dark vignette with a red tint (shown in the narration).
	_shade = Control.new()
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.modulate.a = 0.0
	root.add_child(_shade)
	var tint := ColorRect.new()
	tint.color = _v("story_tint")
	tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.add_child(tint)
	var vig := TextureRect.new()
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 1.0)
	var grad := Gradient.new()
	grad.set_color(0, Color(0, 0, 0, 0))
	grad.set_color(1, Color(0, 0, 0, _f("vignette")))
	g.gradient = grad
	vig.texture = g
	vig.stretch_mode = TextureRect.STRETCH_SCALE
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.add_child(vig)
	for top in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.anchor_right = 1.0
		if top:
			bar.anchor_bottom = 0.0
		else:
			bar.anchor_top = 1.0
			bar.anchor_bottom = 1.0
		root.add_child(bar)
		_bars.append(bar)
	_set_bars(0.0)
	# The narration card.
	_card = PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = _v("card_fill")
	st.border_width_left = 6
	st.border_color = Color.WHITE
	st.content_margin_left = 40
	st.content_margin_right = 40
	st.content_margin_top = 26
	st.content_margin_bottom = 26
	_card.add_theme_stylebox_override("panel", st)
	_card.anchor_left = 0.5
	_card.anchor_right = 0.5
	_card.anchor_top = 1.0
	_card.anchor_bottom = 1.0
	_card.offset_top = -_f("bar_height") - 40.0
	_card.offset_bottom = -_f("bar_height") - 40.0
	_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_card.offset_left = -_f("card_width") / 2.0
	_card.offset_right = _f("card_width") / 2.0
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.visible = false
	root.add_child(_card)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 10)
	_card.add_child(cv)
	_count = Label.new()
	_count.add_theme_font_size_override("font_size", 22)
	_count.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
	cv.add_child(_count)
	_card_text = Label.new()
	_card_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_text.add_theme_font_size_override("font_size", int(_f("line_size")))
	_card_text.add_theme_color_override("font_color", _v("line_color"))
	_card_text.add_theme_constant_override("outline_size", 6)
	_card_text.add_theme_color_override("font_outline_color", Color.BLACK)
	_card_text.add_theme_constant_override("line_spacing", 6)
	cv.add_child(_card_text)
	_next = _button(str(_v("next_text")), 300)
	_next.anchor_left = 1.0
	_next.anchor_right = 1.0
	_next.anchor_top = 1.0
	_next.anchor_bottom = 1.0
	_next.offset_left = -360
	_next.offset_right = -60
	_next.offset_top = -_f("bar_height") + 25.0
	_next.offset_bottom = -25.0
	_next.visible = false
	_next.pressed.connect(next)
	root.add_child(_next)
	_skip = _button(str(_v("skip_text")), 180)
	_skip.anchor_left = 1.0
	_skip.anchor_right = 1.0
	_skip.offset_left = -220
	_skip.offset_right = -40
	_skip.offset_top = 30
	_skip.offset_bottom = 90
	_skip.add_theme_font_size_override("font_size", 24)
	_skip.modulate.a = 0.75
	_skip.visible = bool(_v("skip_button"))
	_skip.pressed.connect(skip)
	root.add_child(_skip)
	# Fade in from black.
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(black)
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_property(black, "modulate:a", 0.0, _f("fade_in"))
	tw.tween_callback(black.queue_free)


func _button(text: String, width: float) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(width, 60)
	b.add_theme_font_size_override("font_size", 34)
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0, 0, 0, 0.55)
	s.border_color = Color(1, 1, 1, 0.8)
	s.set_border_width_all(2)
	s.set_corner_radius_all(6)
	b.add_theme_stylebox_override("normal", s)
	var h := s.duplicate() as StyleBoxFlat
	h.bg_color = Color(0.3, 0.05, 0.04, 0.8)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", h)
	return b


func _set_bars(px: float) -> void:
	_bars[0].offset_bottom = px
	_bars[1].offset_top = -px


func _story_ui(on: bool) -> void:
	_card.visible = on
	_next.visible = on
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_method(_set_bars, _bars[0].offset_bottom, _f("bar_height") if on else 0.0, 0.7)
	tw.parallel().tween_property(_shade, "modulate:a", 1.0 if on else 0.0, 0.9)


# --- the office ------------------------------------------------------------------

## A plain office block facing the road at `d` (front at office_front m to
## the left): glass ground floor with the door, window bands above, a
## canopy and the company sign.
func _build_office(d: float) -> Node3D:
	var o := Node3D.new()
	o.name = "IntroOffice"
	var front := _f("office_front")
	var depth := _f("office_depth")
	var width := _f("office_width")
	var height := _f("office_height")
	var door := _f("door_width")
	var ground := 3.2
	var x0 := -front  # (Track: side s is at x = -s; the road is at x > x0)
	var wall := _mat(_v("office_wall"))
	var glass := _mat(_v("office_glass"))
	glass.roughness = 0.08
	glass.metallic = 0.6
	var dark := _mat(_v("office_lobby"))
	# The body behind the ground-floor glass line.
	_box(o, Vector3(depth - 1.2, height, width), Vector3(x0 - 1.2 - (depth - 1.2) / 2.0, height / 2.0, -d), wall)
	# Upper floors flush with the front.
	_box(o, Vector3(1.2, height - ground, width), Vector3(x0 - 0.6, ground + (height - ground) / 2.0, -d), wall)
	var floors := int((height - ground) / 3.0)
	for i in floors:
		_box(o, Vector3(0.06, 1.4, width - 1.0), Vector3(x0 + 0.02, ground + 1.0 + 3.0 * i + 0.7, -d), glass)
	# Ground floor: glass either side of the door; the dark lobby through it.
	var side_w := (width - door) / 2.0
	for k in [-1.0, 1.0]:
		_box(o, Vector3(0.12, ground, side_w), Vector3(x0 - 0.06, ground / 2.0, -d + k * (door / 2.0 + side_w / 2.0)), glass)
	_box(o, Vector3(0.05, ground - 0.4, door), Vector3(x0 - 1.15, (ground - 0.4) / 2.0, -d), dark)
	_box(o, Vector3(1.2, 0.02, door), Vector3(x0 - 0.6, 0.01, -d), dark)  # lobby floor
	# Canopy and sign.
	_box(o, Vector3(2.0, 0.18, door + 1.6), Vector3(x0 + 0.6, ground - 0.1, -d), _mat(_v("office_canopy")))
	var sign := Label3D.new()
	sign.text = str(_v("office_sign"))
	sign.font_size = 96
	sign.pixel_size = 0.006
	sign.modulate = _v("office_sign_color")
	sign.outline_size = 0
	sign.position = Vector3(x0 + 0.08, ground + 0.45, -d)
	sign.rotation.y = PI / 2.0  # faces the road (+x)
	o.add_child(sign)
	# A step down to the footpath.
	_box(o, Vector3(0.6, 0.1, door + 1.0), Vector3(x0 + 0.3, 0.05, -d), _mat(_v("office_canopy")))
	return o


func _box(parent: Node3D, size: Vector3, at: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = m
	mi.position = at
	parent.add_child(mi)


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	return m


## Draft 17 ([d17_phone]): the booking app comes before the auto arrives.
static func _phone_on() -> bool:
	return Config.has_value("d17_phone", "enabled") and bool(Config.value("d17_phone", "enabled"))
