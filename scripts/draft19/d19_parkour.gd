class_name D19Parkour
extends Node3D
## Draft 19 parkour ([d19_parkour] in data/draft4.cfg), a part of D19Highrise
## (highrise.parkour), after the mafia came out on the first roof:
##   look    all five run to the edge and look if they can jump
##   play    the player guides with the direction control and holds RUN; what is
##           in the way he does by himself (D19Runner on D19Course, the moves:
##           D19Moves). Before every jump to the next building or through a
##           window the JUMP button comes up for `jump_seconds`
##   missed  too late: he falls between the houses -> GAME OVER
##   caught  he stood still or was slow: thrown off the roof -> GAME OVER
##   last    the last roof: nowhere to go, the mafia picks up sticks and
##           machetes, the leader comes up the stairs; then the end card
## RETRY and R start the run again from the first roof.

signal state_changed(state: String)
signal jump_shown(seconds: float)
signal jump_pressed

const FRIEND_TRICKS := [["frontflip", "spinkick", "fly", "splitkick"], ["gainer", "sideflip", "frontflip", "leap"], ["fly", "splitkick", "sideflip", "frontflip"], ["sideflip", "gainer", "frontflip", "spinkick"]]
const FRIEND_GAP := [8.4, 6.0, 3.8, 1.8]  # metres before the player: he sees their tricks
const FRIEND_LANE := [-4.6, 5.2, -2.4, 2.8]
const START := [Vector3(4.6, 0, 4.6), Vector3(5.9, 0, 10.6), Vector3(3.2, 0, 8.6), Vector3(6.6, 0, 7.0), Vector3(3.0, 0, 5.8)]
## How much further ahead the friends are at the wall of the alley, so that nobody climbs into another.
const ALLEY_GAP := [11.0, 12.5, 7.0, 8.0]
const PACK_START := [Vector3(-2.9, 0, 2.2), Vector3(-1.8, 0, 1.2), Vector3(-3.2, 0, 3.4), Vector3(-0.8, 0, 1.9), Vector3(-3.1, 0, 0.8), Vector3(0.3, 0, 0.8)]
const STAND := [Vector2(0.2, 312.6), Vector2(2.0, 313.4), Vector2(-1.6, 313.6), Vector2(3.8, 314.4), Vector2(-3.3, 314.6)]

var highrise: D19Highrise
var course: D19Course
var roof: D20Roof  # Draft 20: the fight on the last roof (null = off: the end card)
var state := ""
var player: D19Runner
var friends: Array[D19Runner] = []
var pack: Array[D19Runner] = []  # the mafia men
var slow: Array[D19Runner] = []  # drivers and the local
var clock := 0.0  # seconds of this run
var running := false  # RUN is held
var jump := {}  # the jump whose button is up
var jump_left := 0.0
var jump_total := 1.0
var nearest := 99.0  # metres to the closest mafia man
var _t := 0.0
var _shot := ""
var _floor := {}
var _slowed := false
var _was_space := false
var _holders: Array[D19Runner] = []
var _edge := 1.0
var _fling := Vector3.ZERO
var _box: D18Box
var _lines := []
var _light: OmniLight3D
# camera
var _focus := Vector3.ZERO
var _yaw := 0.0
var _far := 5.0
var _up := 1.5
var _fov := 66.0
var _drag := 0.0
var _drag_rest := 0.0
var _still := []  # [from, at, fov] of a scene, [] = behind the player
var _run_cam: D19RunCam  # (null = the plain one)
var _blur: ColorRect  # speed at the sides of the screen (null = none)
# on the screen
var _ui: CanvasLayer
var _stick: TouchControls
var _run_button: TouchButton
var _jump_button: TouchButton
var _ring: Ring
var _gap: Label
var _hint: Label
var _step_way := 0.0
var _feet := D34Steps.Feet.new()
var _edge_s := 0.0  # where he missed the jump
var _idle := 0.0  # seconds without RUN
var _yell := 4.0
var _rush := 0.0
var _look_back := 3.0
var _auto := false  # he runs by himself until RUN is held or the first jump is over
var _from_cam := []  # [place, basis, fov, seconds left]: the scene's camera glides behind him
var _was_cam := Basis()
var _swing := Vector2.ZERO
var _moving := 0.0
var _trail: D19Trail
var _hit := 0.0  # how hard the last landing still shows
var _crash := 0.0  # the blow of the water, 1..0
var _dug := false
var _splashed := 0.0
var _stroke := 0


## The time left to press JUMP, round the button.
class Ring extends Control:
	var share := 1.0
	var color := Color(1, 0.85, 0.2)

	func _draw() -> void:
		var c := size / 2.0
		draw_arc(c, size.x / 2.0 - 8.0, 0.0, TAU, 48, Color(0, 0, 0, 0.55), 16.0, true)
		draw_arc(c, size.x / 2.0 - 8.0, -PI / 2.0, -PI / 2.0 + TAU * share, 48, color, 14.0, true)


static func on() -> bool:
	return Config.has_value("d19_parkour", "enabled") and bool(Config.value("d19_parkour", "enabled"))


static func _c(key: String) -> Variant:
	return Config.value("d19_parkour", key)


static func _f(key: String) -> float:
	return float(_c(key))


# --- making it (while the lane scene plays) -----------------------------------------------------------

func build(h: D19Highrise) -> void:
	highrise = h
	visible = false
	await D19Moves.prepare(h.blockade.people[0], get_tree())
	course = D19Course.new()
	add_child(course)
	await course.build(h)
	for i in h.blockade.people.size():
		var r := D19Runner.new(h.blockade.people[i], course, _strong(i))
		if i == 0:
			player = r
		else:
			r.tricks = FRIEND_TRICKS[i - 1]
			friends.append(r)
	if h.blockade.mafia:
		for i in range(1, h.blockade.mafia.gang.size()):
			pack.append(D19Runner.new(h.blockade.mafia.gang[i], course, _strong(4 + i)))
			await get_tree().process_frame
		for r in h.blockade.mafia.others:
			slow.append(D19Runner.new(r, course, _strong(99)))
			await get_tree().process_frame
	for r in pack + slow:
		r.plain = true
	if D19RunCam.on():
		_run_cam = D19RunCam.new()
	if D20Roof.on() and h.blockade.mafia:
		roof = D20Roof.new()
		roof.name = "Roof"
		add_child(roof)
		roof.won.connect(_fight_won)
	player.phase_began.connect(_player_phase)
	player.landed.connect(_player_landed)
	player.stepped.connect(func() -> void: AudioCues.play("pk_step" if bool(_c("landing_sounds")) else "footstep", randf_range(0.92, 1.1)))
	_light = OmniLight3D.new()
	_light.light_color = Color(0.93, 0.93, 1.0)
	_light.light_energy = _f("follow_light")
	_light.omni_range = 15.0
	if D39Lamps.on():
		_light.light_specular = D39Lamps.n_("glint")
	_light.visible = false
	add_child(_light)
	player.kicked.connect(_player_kicked)
	if bool(_c("trails")) and not D19Detail.low():
		_trail = D19Trail.make(player.rig, self)
	_build_ui()


## Has body `i` muscles? (0 the player, 1-4 friends, 5.. the mafia)
static func _strong(i: int) -> bool:
	return bool(_c("muscles")) and i < int(D19Detail.value("parkour_muscles"))


func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 41
	_ui.visible = false
	add_child(_ui)
	if D19Detail.value("parkour_blur") > 0.0:
		_blur = ColorRect.new()
		_blur.set_anchors_preset(Control.PRESET_FULL_RECT)
		_blur.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/d19_speed_blur.gdshader")
		m.set_shader_parameter("clear", _f("blur_clear"))
		_blur.material = m
		_blur.visible = false
		_ui.add_child(_blur)
	_stick = TouchControls.new()
	_ui.add_child(_stick)
	_stick.look_dragged.connect(func(way: Vector2) -> void:
		_drag = clampf(_drag - way.x * 0.006, -PI, PI)
		_drag_rest = 0.7)
	_run_button = _button(str(_c("run_button")), 250.0, Color(0.15, 0.55, 0.3), Vector2(-310, -320), 1.0)
	_jump_button = _button(str(_c("jump_button")), 270.0, Color(0.95, 0.45, 0.05), Vector2(-720, -170), 0.5)
	# RUN is held with the right thumb: JUMP comes up under the left one, above the stick.
	var left := bool(_c("jump_left_side"))
	if left:
		_side(_jump_button, float(_c("jump_left")), 270.0)
	_jump_button.pressed.connect(press_jump)
	_ring = Ring.new()
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_ring.offset_left = -755
	_ring.offset_top = -205
	_ring.offset_right = -415
	_ring.offset_bottom = 135
	if left:
		_side(_ring, float(_c("jump_left")) - 35.0, 340.0)
	_ui.add_child(_ring)
	if not DisplayServer.is_touchscreen_available():
		for e: Array in [[str(_c("run_key")), -310, 1.0, -62], [str(_c("jump_key")), -720, 0.5, 140]]:
			var l := _label(26, e[2], e[3])
			l.text = e[0]
			l.anchor_left = 1.0
			l.offset_left = e[1]
			l.offset_right = int(e[1]) + 260
			if e[2] == 0.5:
				l.reparent(_ring, false)
				l.anchor_left = 0.0
				l.anchor_right = 1.0
				l.anchor_top = 1.0
				l.offset_left = 0
				l.offset_right = 0
				l.offset_top = 4
	_gap = _label(34, 0.0, 26)
	_hint = _label(52, 0.0, 250)
	AudioCues.hints(_hint)
	_show_jump(false)


static func _side(c: Control, x: float, wide: float) -> void:
	c.anchor_left = 0.0
	c.anchor_right = 0.0
	c.offset_left = x
	c.offset_right = x + wide


func _button(text: String, wide: float, color: Color, at: Vector2, down: float) -> TouchButton:
	var b := TouchButton.new()
	b.setup(text, wide, color)
	b.anchor_left = 1.0
	b.anchor_right = 1.0
	b.anchor_top = down
	b.anchor_bottom = down
	b.offset_left = at.x
	b.offset_top = at.y
	b.offset_right = at.x + wide
	b.offset_bottom = at.y + wide
	_ui.add_child(b)
	return b


func _label(size: int, down: float, top: float) -> Label:
	var l := Label.new()
	l.anchor_right = 1.0
	l.anchor_top = down
	l.anchor_bottom = down
	l.offset_top = top
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 12)
	_ui.add_child(l)
	return l


# --- from part to part ----------------------------------------------------------------------------------

func active() -> bool:
	return state != ""


func _set_state(to: String) -> void:
	state = to
	_t = 0.0
	state_changed.emit(to)


func begin() -> void:
	transform = Transform3D.IDENTITY
	course.transform = highrise.site
	visible = true
	highrise._lamp.visible = false
	highrise.blockade.race.drive.cam.far = 900.0
	course.reset()
	_light.visible = true
	_look_down()


func reset() -> void:
	_dry()
	_dig(false)
	_no_slow()
	state = ""
	visible = false
	_ui.visible = false
	_light.visible = false
	_show_jump(false)
	_no_box()
	for r in _all():
		r.feel(false)
		r.rig.skeleton.visible = true
		r.phases.clear()
		r.grip.holds = []
		r.rig.in_air = false
		r.rig.anim.speed_scale = 1.0
	course.lay_weapons()


## The street behind the second hallway is much deeper: the ground sinks while he is indoors.
func _dig(yes: bool) -> void:
	if yes == _dug:
		return
	_dug = yes
	highrise.blockade.race.drive.ground.position.y += -D19Course.DIG if yes else D19Course.DIG
	D42Roofs.street(highrise._tower.global_position.y - (D19Course.DIG if yes else 0.0))


## Who goes through the pool: the five and the six who hunt them.
func _wet_ones() -> Array[D4Rig]:
	var list: Array[D4Rig] = [player.rig]
	for r in friends + pack:
		list.append(r.rig)
	return list


func _dry() -> void:
	for r in _wet_ones():
		D19Wet.dry(r)


func _all() -> Array[D19Runner]:
	var list: Array[D19Runner] = [player]
	list.append_array(friends)
	list.append_array(pack)
	list.append_array(slow)
	return list


func _no_box() -> void:
	if is_instance_valid(_box):
		_box.queue_free()
	_box = null
	_lines = []


## Lines one after the other, then `then`.
func _talk(lines: Array, then: Callable) -> void:
	_no_box()
	_lines = lines.duplicate()
	_box = D18Box.new()
	add_child(_box)
	_say_next(then)


func _say_next(then: Callable) -> void:
	if _lines.is_empty():
		_no_box()
		then.call()
		return
	var l: Array = _lines.pop_front()
	_box.done.connect(_say_next.bind(then), CONNECT_ONE_SHOT)
	_box.say(str(l[0]), str(l[1]), float(l[2]))


## The five come running to the edge of the first roof, look down and across; behind
## them the mafia comes out of the door.
func _look_down() -> void:
	_set_state("look")
	highrise._runs.clear()
	for r in highrise.gang():
		highrise._hide(r)
	for i in 5:
		var x: float = [4.6, 5.8, 3.4, 7.0, 2.3][i]
		highrise._start(highrise.blockade.people[i], [_on_first(x - 1.3, 15.4 - 0.5 * i), _on_first(x, 21.1)], 7.0, 0.0, _peek)
	var others := highrise.gang()
	for i in others.size():
		var last := highrise.blockade.mafia != null and others[i] == highrise.blockade.mafia.gang[0]
		highrise._start(others[i], [_on_first(-5.9, 13.0), _on_first(-4.6, 13.0), _on_first(-2.6 + 0.9 * (i % 4), 13.4 + 1.1 * (i % 3))], 2.4 if last else 5.2, 0.7 + 0.16 * i, "")
	_view(Vector3(7.4, 1.5, 26.0), Vector3(3.9, 0.95, 20.0), 58.0, Vector3(4.6, 3.6, 23.6))
	_shot = "faces"
	AudioCues.play("driver_yell", 0.9)
	_talk(_c("edge_lines"), start_play)


func _on_first(x: float, s: float) -> Vector3:
	return Vector3(x, D19Highrise.TOP + 0.05, -s)


func _peek(r: D4Rig) -> void:
	r.rotation.y = highrise.site.basis.get_euler().y
	r.play("pk/peek")
	r.anim.seek(randf() * 0.7)


## The run (again) from the first roof.
func start_play() -> void:
	_dry()
	_no_slow()
	_no_box()
	highrise._runs.clear()
	course.reset()
	for i in highrise.blockade.people.size():
		var h := D19Hurt.of(highrise.blockade.people[i])
		if h:  # the marks stay, but now he runs for his life
			h.aching = false
			h.weight = 0.0
		highrise.blockade.people[i].injury = 0
	var scene := state == "look"
	player.place(START[0])
	player.v = 6.5
	for i in friends.size():
		friends[i].place(START[i + 1])
		friends[i].v = 7.0
	for i in pack.size():
		pack[i].place(PACK_START[i])
	for i in slow.size():
		slow[i].place(Vector3(8.0 + 0.9 * i, 0, 1.0 + 0.6 * i))
	if highrise.blockade.mafia:
		highrise._hide(highrise.blockade.mafia.gang[0])
	clock = 0.0
	_idle = 0.0
	jump = {}
	nearest = 99.0
	_yell = 2.5
	_floor = D19Course.FLOORS[0]
	_still = []
	_drag = 0.0
	_focus = player.p + Vector3(0, 1.3, 0)
	_yaw = 0.0
	_far = 6.0
	_up = 1.8
	if _run_cam:
		_run_cam.start(player.p)
	_auto = true
	_moving = 0.0
	_swing = Vector2.ZERO
	if _trail:
		_trail.clear()
	var cam := highrise.blockade.race.drive.cam
	_from_cam = [cam.position, cam.basis, cam.fov, 0.45] if scene and _shot == "gap" else []
	_show_jump(false)
	_ui.visible = true
	_stick.release()
	_hint.text = str(_c("hint"))
	_hint.modulate.a = 1.0
	_set_state("play")


func retry() -> bool:
	if state == "fight" and highrise.blockade.stage != "end":  # Draft 20: only the rooftop fight again
		roof.retry()
		return true
	if state == "" or highrise.blockade.stage == "end":
		return false
	var race := highrise.blockade.race
	if race._end_ui:
		race._end_ui.queue_free()
		race._end_ui = null
	race.over = false
	start_play()
	return true


## SKIP AREA: the scene -> the run -> the last roof -> the end card. False = over.
func skip() -> bool:
	match state:
		"look":
			start_play()
		"play", "missed", "caught", "over":
			var race := highrise.blockade.race
			if race._end_ui:
				race._end_ui.queue_free()
				race._end_ui = null
			race.over = false
			race.drive._black.color.a = 0.0
			_last_roof()
		"last" when roof != null:
			_begin_fight()
		"fight" when roof != null:
			roof.skip()
		_:
			_no_box()
			return false
	return true


# --- every frame ----------------------------------------------------------------------------------------------

func step(delta: float) -> void:
	_t += delta
	var race := highrise.blockade.race
	if state != "over":
		if not race.drive.over:
			race.drive._black.color.a = move_toward(race.drive._black.color.a, 0.0, delta * 3.0)
	race._flash.color.a = move_toward(race._flash.color.a, 0.0, delta * 0.8)
	match state:
		"look":
			if _shot == "faces" and _t > _f("faces_seconds"):
				_shot = "gap"
				_view(Vector3(2.2, 2.7, 14.6), Vector3(5.0, -1.4, 25.6), 66.0, Vector3(4.6, 3.8, 21.5))
		"play":
			_step_play(delta)
		"missed":
			player.step(delta)
			for r in friends + pack:
				r.step(delta)
			if _t > _f("fall_seconds"):
				_game_over(str(_c("fell_text")))
		"caught":
			_step_caught(delta)
		"over":
			if player.busy():
				player.step(delta)
		"last":
			_step_last(delta)
		"fight":
			_step_fight()
	_dig(state in ["last", "fight"] or state != "look" and player.p.z > 269.0)
	_step_camera(delta)
	_step_blur(delta)


## The sides rush past, stronger and closer round him in a move; the picture smears
## the way the camera swings; speed lines; wisps behind his hands and feet.
func _step_blur(delta: float) -> void:
	var real := delta / maxf(Engine.time_scale, 0.05)
	var cam := highrise.blockade.race.drive.cam
	var fast := 0.0
	var move := 0.0
	var roll := 0.0
	var fall := 0.0
	if state == "play":
		fast = clampf((player.v - 4.0) / (_f("run_speed") - 4.0), 0.0, 1.0)
		if player.busy():
			var climbs: bool = player._climbing and not player.phases[0].get("alley", false)
			fast = 0.25 if climbs else 1.0
			move = 0.35 if climbs else 1.0
			if player.phases[0].get("sunk", false):  # (from high above the whole pool is to be seen, sharp)
				fast = 0.0
				move = 0.0
			if player.phases[0].get("dive", false):  # the long fall: more and more, less again just before the water
				var u := player.k * 0.18 if player.phases[0].has("jump") else 0.18 + 0.82 * player.k
				fall = smoothstep(0.12, 0.45, u) * (1.0 - 0.6 * smoothstep(0.8, 0.95, u))
			if player.phases[0].get("how", "") == "boxspin":  # the roll over the crate: round him the picture turns too
				move = 0.7
				roll = smoothstep(0.12, 0.26, player.k) * (1.0 - smoothstep(0.7, 0.84, player.k))
	_rush = move_toward(_rush, fast, real * 4.0)
	_moving = move_toward(_moving, move, real * 6.0)
	_hit = move_toward(_hit, 0.0, real * 3.5)
	_crash = move_toward(_crash, 0.0, real * 1.5)
	if _trail:
		_trail.visible = state == "play"
		_trail.on = _moving
		_trail.step(delta, cam.global_position)
	if _blur == null:
		return
	# How far the picture moved on the screen since the last frame, for a shutter of 1/60 s.
	var ahead := cam.global_basis.inverse() * -_was_cam.z
	_was_cam = cam.global_basis
	var to := Vector2.ZERO
	if ahead.z < -0.9 and state == "play":  # (more is a cut to another view)
		var high := 2.0 * tan(deg_to_rad(cam.fov) / 2.0)
		to = Vector2(ahead.x / (high * 16.0 / 9.0), -ahead.y / high) * minf(0.0167 / maxf(real, 0.004), 1.5)
	to = (to * _f("move_blur") * (0.6 + 0.9 * _moving)).limit_length(0.045)
	_swing = _swing.lerp(to, 1.0 - exp(-22.0 * real))
	var power := _rush * _f("blur") * (1.0 + 0.7 * _moving) + _hit * 0.05 + fall * _f("pool_blur") + _crash * 0.12
	_blur.visible = power > 0.001 or _swing.length() > 0.001 or roll > 0.001
	var m := _blur.material as ShaderMaterial
	m.set_shader_parameter("strength", power)
	m.set_shader_parameter("clear", _f("blur_clear") - 0.18 * _moving - 0.2 * maxf(fall, _crash))
	m.set_shader_parameter("streaks", _rush * _f("streaks") * (0.45 + 0.55 * _moving) * (1.0 + 2.2 * fall))
	m.set_shader_parameter("swing", _swing)
	m.set_shader_parameter("warp", _moving * _f("warp") + fall * _f("pool_warp") + _crash * 0.1)
	m.set_shader_parameter("ripple", maxf(_hit, _crash))
	m.set_shader_parameter("ripple_power", _f("warp_hit") * (1.0 + 2.6 * _crash))
	m.set_shader_parameter("roll", roll * _f("roll_blur"))
	if roll > 0.0:
		var at := player.rig.skeleton.global_transform * player.rig.skeleton.get_bone_global_pose(player.rig.skeleton.find_bone(D19Moves.B + "Spine2")).origin
		var view := cam.get_viewport().get_visible_rect().size
		m.set_shader_parameter("roll_at", cam.unproject_position(at) / view)
		# (His arm is about 0.95 m.)
		m.set_shader_parameter("roll_size", 0.95 / (2.0 * tan(deg_to_rad(cam.fov) / 2.0) * maxf(cam.global_position.distance_to(at), 0.5)))


func _input_now() -> void:
	var x := _stick.move_vector.x
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		x += 1.0
	player.steer = clampf(x, -1.0, 1.0)
	running = _run_button.held
	for key: Key in [KEY_SHIFT, KEY_W, KEY_UP]:
		if Input.is_physical_key_pressed(key):
			running = true
	if running or player.p.z > 21.0:
		_auto = false
	running = running or _auto
	var space := Input.is_physical_key_pressed(KEY_SPACE)
	if space and not _was_space:
		press_jump()
	_was_space = space


func _step_play(delta: float) -> void:
	clock += delta
	_input_now()
	var top := _f("run_speed")
	_step_jump()
	var going := running or not jump.is_empty()  # with the button up there is no way back
	if going:
		player.want = top
	else:
		player.want = _f("jog_speed") if _stick.move_vector.y < -0.35 else 0.0
	player.paused = not going
	var flies := player.busy() and not player._climbing  # nobody is caught in the middle of a jump
	if going or flies:
		_idle = maxf(_idle - delta * 2.0, 0.0)
	else:
		_idle += delta
	player.step(delta)
	if state != "play":
		return
	if player.v > 2.0 and not player.busy():
		_step_way += player.v * delta
		if D34Steps.on():      # Draft 34: when a foot comes down
			_step_way = 0.0
			var side := _feet.seen(player.rig, player.v * delta, delta)
			if side >= 0:
				D34Steps.step(_surface(), side, true, 1.0, D34Steps.f("roof_db"))
		elif _step_way > 1.5:
			_step_way = 0.0
			AudioCues.play("footstep", randf_range(0.9, 1.1))
	if running:
		_hint.modulate.a = move_toward(_hint.modulate.a, 0.0, delta * 2.0)
	var f := D19Course.floor_of(player.p)
	if not f.is_empty() and not str(f.name) in ["hut", "hall", "scaffold", "alley", "hall2"] and not player.busy():
		_floor = f
	_step_friends(delta, top)
	# Now and then he looks back at them, like in the video.
	_look_back -= delta
	if _look_back < 0.0:
		_look_back = randf_range(3.0, 5.0)
	player.loose.look = move_toward(player.loose.look, 1.0 if _look_back < 0.75 and nearest < 7.0 and not player.busy() and jump.is_empty() else 0.0, delta * 5.0)
	_step_pack(delta, top, _idle < _f("catch_grace"))
	for r in _all():
		_through_glass(r)
		_in_pool(r)
	course.pool.step(delta, player)
	if player.p.z >= D19Course.FINISH and not player.busy():
		_last_roof()


func _step_friends(delta: float, top: float) -> void:
	var early := smoothstep(26.0, 48.0, player.p.z) * (1.0 - smoothstep(101.0, 135.0, player.p.z))
	for i in friends.size():
		var r := friends[i]
		var gap: float = player.gone() + float(FRIEND_GAP[i]) + float(ALLEY_GAP[i]) * early - r.gone()
		r.want = top * clampf(1.0 + gap * 0.16, 0.0, 1.45)
		if gap < -5.0:
			r.want = 0.0
		r.pace = clampf(1.0 + gap * 0.1, 0.7, 1.7)
		r.paused = gap < -6.0
		if r.busy() and r._climbing and _above(r) < 2.2:  # not into the feet of the one above him
			r.pace = 0.35
		r.pool_x = [-5.2, 5.2, -3.9, 3.9][i]
		var lane := float(FRIEND_LANE[i])
		var j := D19Course.jump_after(r.p.z)
		if (j.has("glass") or j.has("shed")) and float(j.s) - r.p.z < 16.0:  # the player has a pane of his own to break
			lane = ((clampi(roundi(player.p.x / 2.44) + 1, 0, 2) + 1 + i % 2) % 3 - 1) * 2.4
		if str(j.get("clip", "")) == "tall" and float(j.s) - r.p.z < 24.0:  # a part of the wall of his own
			lane = _own_column(r, i)
			if float(j.s) - r.p.z < 3.0 and _above(r) < 2.4:  # somebody just started up there: he waits below
				r.want = 0.0
		if j.get("beam", false) and float(j.s) - r.p.z < 20.0:  # a beam of his own
			var his := D19Course.lane(j, player.p.x)
			lane = [[-4.5, 0.0], [4.5, 0.0], [-4.5, 0.0], [4.5, 0.0]][i][1 if is_equal_approx([-4.5, 4.5, -4.5, 4.5][i], his) else 0]
		var x := lane - r.p.x
		var off := r.p.x - player.p.x
		if absf(off) < 1.3 and absf(r.p.z - player.p.z) < 3.0:  # out of the player's way
			x = signf(off if absf(off) > 0.05 else lane) * 3.0
		if _in_alley(r):
			x = (_player_side() if i % 2 == 0 else -_player_side()) * 1.5 - r.p.x
			if _wall_taken(r, signf(x + r.p.x)):
				r.want = 0.0
		r.steer = clampf(x * 0.5, -1.0, 1.0)
		r.step(delta)


## Between the crates and the wall at the end of the alley: two ways up, left and right.
func _in_alley(r: D19Runner) -> bool:
	return not r.busy() and r.p.y < -5.0 and r.p.z > 88.0 and r.p.z < 101.0


func _player_side() -> float:
	return -1.0 if player.p.x <= 0.35 else 1.0


## Has somebody just started up on that side, or is one waiting before him? (Then he waits.)
func _wall_taken(r: D19Runner, side: float) -> bool:
	if r.p.z < 95.5:
		return false
	for o in _all():
		if o == r or signf(o.p.x) != side or o == player and player.paused:
			continue
		if o.busy() and o.phases[0].get("alley", false) and o.phases.size() >= (4 if pack.has(r) else 5):
			return true
		if o != player and _in_alley(o) and o.p.z > 95.5 and (o.gone() > r.gone() or o.gone() == r.gone() and pack.find(o) < pack.find(r)):
			return true
	return false


## How far the nearest friend ahead on the same part of the brick wall is above him (99: nobody).
func _above(r: D19Runner) -> float:
	var least := 99.0
	if r.column.y == 0.0:
		return least
	for o in friends:
		if o != r and (o.column == r.column or o.column.x == r.column.x and o.column.y != 0.0 and o.p.y < -5.5) and o.gone() > r.gone() and absf(o.p.z - r.p.z) < 6.0:
			least = minf(least, o.p.y - r.p.y)
	return least


## Where friend `i` climbs the brick wall: never where the player goes up.
func _own_column(r: D19Runner, i: int) -> float:
	var mid := clampf(roundf(player.p.x / 5.0), -1.0, 1.0) * 5.0
	var his := mid + (2.5 if player.p.x >= mid else -2.5)
	var free := []
	for c: Array in [[-7.5, -5.0], [-2.5, -5.0 if mid == 0.0 else 0.0], [2.5, 5.0 if mid == 0.0 else 0.0], [7.5, 5.0]]:
		if not is_equal_approx(c[0], his):
			free.append(c)
	var mine: Array = free[[0, 2, 1, 0][i]]
	if i == 3:  # close to the player: the nearest, or he would cross his way
		for c: Array in free:
			if absf(float(c[0]) - r.p.x) < absf(float(mine[0]) - r.p.x):
				mine = c
	r.column = Vector2(mine[1], signf(float(mine[0]) - float(mine[1])))
	return float(mine[1]) + r.column.y * 0.2


## Where mafia man `i` goes up a wall. The first one is always right below the player
## (he is the one who catches him), the others take the parts beside him.
func _pack_lane(r: D19Runner, i: int, up: String) -> float:
	if up == "last":
		return clampf(player.p.x + [0.0, 1.9, -1.9, 3.8, -3.8, 5.7][i], -7.4, 7.4)
	var his := player.wall
	if his.y == 0.0:
		var mid := clampf(roundf(player.p.x / 5.0), -1.0, 1.0) * 5.0
		his = Vector2(mid, 1.0 if player.p.x >= mid else -1.0)
	if r.column.y == 0.0 or not r._climbing:
		r.column = his
		if i % 4 > 0:
			var top := his.x + his.y * 2.5
			var free := []
			for c: Array in [[-7.5, -5.0], [-2.5, -5.0 if his.x == 0.0 else 0.0], [2.5, 5.0 if his.x == 0.0 else 0.0], [7.5, 5.0]]:
				if not is_equal_approx(c[0], top):
					free.append(c)
			free.sort_custom(func(a: Array, b: Array) -> bool: return absf(float(a[0]) - top) < absf(float(b[0]) - top))
			var mine: Array = free[i % 4 - 1]
			r.column = Vector2(mine[1], signf(float(mine[0]) - float(mine[1])))
	return r.column.x + r.column.y * 0.2


## Is somebody at `x` less than `room` metres above mafia man `i`, or before him at the wall?
## (The first man only comes up to the player when he does not hold RUN.)
func _in_the_way(r: D19Runner, i: int, x: float, room: float) -> bool:
	for o in _all():
		if o == r or i == 0 and o == player and player.paused or absf(o.p.x - x) > 0.95 or absf(o.p.z - r.p.z) > 3.5:
			continue
		var ahead := o.gone() - r.gone()
		if (ahead > 0.0 or ahead == 0.0 and pack.find(o) < i) and o.p.y - r.p.y < room:
			return true
	return false


## They keep right behind him; only who does not hold RUN is ever caught.
func _step_pack(delta: float, top: float, going: bool) -> void:
	nearest = 99.0
	var ready := clock > _f("pack_wait")
	for i in pack.size():
		var r := pack[i]
		if clock < _f("pack_wait") * 0.5 + 0.15 * i:
			r.step(delta)
			continue
		var gap := player.gone() - r.gone()
		r.pool_x = clampf(player.p.x + [-1.5, 1.6, -3.1, 3.2, 0.2, -4.6][i], -6.0, 6.0)
		var slot := _f("pack_gap") + (0.0 if i < 2 else 3.6 + i * 0.7)  # two at his heels, the others behind the camera
		if r.p.z > float(D19Course.STRIP[0]) - 16.0 and r.p.z < float(D19Course.STRIP[1]) + 1.0:  # one behind the other
			slot = _f("pack_gap") + 1.35 * i
		var wall_near := D19Course.jump_after(r.p.z)
		if i < 2 and (_in_alley(r) or str(wall_near.get("up", "")) == "tall" and float(wall_near.s) - r.p.z < 20.0):
			slot += 2.2  # not into his back at a wall
		elif player.p.z > 285.0 and player.p.z < 321.0:  # the pool has to be seen too
			slot += 3.0
		elif r.p.y < -5.0 and r.p.z > 70.0 and r.p.z < 88.0:
			slot += 2.6  # the spin over the crates has to be seen
		if going and player.v > top * 0.6 or going and player.busy():
			r.want = top * clampf(1.0 + (gap - slot) * 0.14, 0.45, 1.5)
			r.pace = clampf(1.0 + (gap - slot) * 0.14, 0.45, 1.9)
			if gap < 1.6:
				r.want = minf(r.want, player.v * 0.6)
		else:
			r.want = top * 1.12
			r.pace = 1.5
			if gap < 0.9 * float(i / 2):
				r.want = 0.0
		var x: float = player.p.x + ([-2.2, 2.3, -1.2, 1.4, 0.1, -2.6] if going else [-0.5, 0.6, -1.6, 1.7, 0.1, -2.6])[i] - r.p.x
		var j := D19Course.jump_after(r.p.z)
		var at_wall := str(j.get("up", "")) in ["tall", "last"] and float(j.s) - r.p.z < 24.0
		if at_wall and (i > 0 or player._climbing or not going):
			x = _pack_lane(r, i, str(j.up)) - r.p.x
		var taken := false
		if _in_alley(r):
			x = (-_player_side() if i % 2 == 0 else _player_side()) * 1.5 - r.p.x
			taken = _wall_taken(r, signf(x + r.p.x))
		r.steer = clampf(x * 0.5, -1.0, 1.0)
		r.paused = going and gap < 1.7
		if taken:
			r.want = 0.0
		if r._climbing and r.busy() and r.phases[0].get("alley", false):
			r.pace = maxf(r.pace, 0.9)  # the next one is waiting below
		if r._climbing and not r.phases[0].get("alley", false) and _in_the_way(r, i, r.p.x, 2.1):
			r.pace = 0.12
		elif at_wall and not r.busy() and float(j.s) - r.p.z < 3.2 and _in_the_way(r, i, r.p.x + x, 2.4):
			r.want = 0.0  # he waits below until there is room
		if gap > 40.0 and r.rig.visible:  # far behind: nobody sees him
			r.rig.visible = false
		elif gap < 38.0:
			r.rig.visible = true
		r.step(delta)
		var far := (r.p - player.p).length()
		nearest = minf(nearest, far)
		if ready and not going and far < (1.8 if player.busy() else 1.25) and not player.fell and state == "play":
			_catch(r)
			return
	for i in slow.size():
		var r := slow[i]
		var gap := player.gone() - r.gone()
		r.want = _f("slow_speed") * (1.0 - 0.08 * i) if clock > 0.8 + 0.4 * i else 0.0
		r.pace = 0.62
		r.steer = clampf((1.5 * i - r.p.x) * 0.3, -1.0, 1.0)
		var seen := gap < 45.0
		if r.rig.visible != seen:
			r.rig.visible = seen
			r.rig.process_mode = Node.PROCESS_MODE_INHERIT if seen else Node.PROCESS_MODE_DISABLED
		if seen:
			r.step(delta)
	_gap.text = "" if pack.is_empty() or nearest > 40.0 else str(_c("gap_text")) % maxi(roundi(nearest), 1)
	_gap.add_theme_color_override("font_color", Color(1, 0.25, 0.15) if nearest < 3.2 else (Color(1, 0.8, 0.25) if nearest < 6.0 else Color.WHITE))
	if nearest < 5.0 and _idle > 0.1:
		highrise.blockade.race._flash.color = Color(1, 0.05, 0.02, 0.22 + 0.08 * sin(clock * 12.0))
	_yell -= delta
	if _yell <= 0.0 and nearest < 12.0:
		_yell = randf_range(3.5, 6.5)
		AudioCues.play("driver_yell", randf_range(0.8, 1.05))


## The shed's roof and the floor under it, when someone comes down on them.
func _break_down(r: D19Runner) -> void:
	var w := int(r.phases[0].breaks)
	if r.p.y > D19Course.PANES[w].y + 0.35 or not course.smash(w, r.p.x):
		return
	if absf(r.p.z - player.p.z) < 25.0:
		AudioCues.play("wood_break", randf_range(0.85, 1.1))
	if r == player:
		_hit = 1.0
		if _run_cam:
			_run_cam.landed(true)


func _through_glass(r: D19Runner) -> void:
	if r.busy() and r.phases[0].has("breaks"):
		_break_down(r)
	if not r.busy() or not r.phases[0].has("jump") or not (r.phases[0].jump as Dictionary).has("glass"):
		return
	var w := int((r.phases[0].jump as Dictionary).glass)
	if r.p.z + 0.35 >= D19Course.PANES[w].x and course.smash(w, r.p.x) and absf(r.p.z - player.p.z) < 25.0:
		AudioCues.play("glass_break", 0.55 if r == player and D17GameSpeed.factors.has("parkour") else randf_range(0.92, 1.1))
		if r == player:
			_hit = 1.0


## The hotel's pool: splash, sounds, the guests.
func _in_pool(r: D19Runner) -> void:
	if not r.busy():
		return
	var m := r.phases[0]
	var his := r == player
	if m.has("splash"):
		var size := float(m.splash)
		m.erase("splash")
		D19Wet.soak(r.rig)
		course.pool.splash(r.p, size if his else size * 0.75)
		course.pool.react(his)
		if his:
			AudioCues.play("pool_splash", randf_range(0.95, 1.03))
			_hit = 1.0
			_crash = 1.0
			AudioCues.stop("pool_fall")
			AudioCues.play("pk_land_heavy", 0.7)
			AudioCues.play("pool_boom")
			highrise.blockade.race._slow("parkour", _f("pool_slow"), _f("pool_slow_seconds"))
			highrise.blockade.race._flash.color = Color(0.85, 0.97, 1.0, 0.5)
			if _run_cam:
				_run_cam.crashed()
		elif absf(r.p.z - player.p.z) < 22.0 and clock - _splashed > 0.14:
			_splashed = clock
			AudioCues.play("pool_splash_2", randf_range(0.9, 1.15))
	elif m.has("strokes") and his:
		var n := int(player.k * float(m.strokes) + 0.75)
		if n != _stroke:
			_stroke = n
			AudioCues.play("pool_stroke", randf_range(0.9, 1.1))
			if player.k > 0.5:  # close under the surface: it moves
				course.pool.splash(player.p, 0.14)
	elif m.get("wet", false) and not m.has("out"):
		m["out"] = true
		if m.clip == "pk/grab":  # his head comes up
			D19Wet.pour(r.rig)
			course.pool.splash(r.p, 0.32)
			if his:
				_stroke = 0
				AudioCues.play("pool_up", randf_range(0.95, 1.05))


# --- the JUMP button ----------------------------------------------------------------------------------------------

func _step_jump() -> void:
	if not jump.is_empty():
		jump_left = (float(jump.s) - player.p.z) / _f("run_speed")
		_ring.share = clampf(jump_left / jump_total, 0.0, 1.0)
		_ring.color = Color(1, 0.85, 0.2).lerp(Color(1, 0.15, 0.05), 1.0 - _ring.share)
		_ring.queue_redraw()
		if player.busy():  # he is off (or down)
			jump = {}
			_show_jump(false)
		return
	if player.busy() or not (running or player.v > 2.0):
		return
	var j := D19Course.jump_after(player.p.z)
	if j.is_empty() or float(j.s) - player.p.z > _f("run_speed") * _f("jump_seconds") * float(j.get("long", 1.0)):
		return
	jump = j
	player.can_jump = false
	jump_total = maxf((float(j.s) - player.p.z) / _f("run_speed"), 0.05)
	jump_left = jump_total
	_show_jump(true)
	AudioCues.play("counter_warning")
	jump_shown.emit(jump_total)


func press_jump() -> void:
	if state != "play" or jump.is_empty() or player.can_jump or player.busy():
		return
	player.can_jump = true
	_show_jump(false)
	AudioCues.play("counter_success")
	jump_pressed.emit()


func _show_jump(yes: bool) -> void:
	_jump_button.visible = yes
	_ring.visible = yes
	if yes:
		_ring.share = 1.0
		_ring.queue_redraw()


# --- the player's moves: sound, slow motion ---------------------------------------------------------------------------

func _player_phase(m: Dictionary) -> void:
	_slowed = false
	if _run_cam:
		_run_cam.phase(m)
	if m.get("clip", "") == "pk/grab" and bool(_c("landing_sounds")):  # his weight falls into his hands
		AudioCues.play("pk_catch", randf_range(0.92, 1.08))
	if m.get("dive", false) and not m.has("jump"):
		AudioCues.play("pool_fall")
	if m.has("cue"):
		AudioCues.play(str(m.cue), randf_range(0.92, 1.08))
	if m.get("fall", false):
		_ui.visible = false
		_show_jump(false)
		_edge_s = player.p.z - 0.5
		jump = {}
		AudioCues.play("player_death", 0.9)
		_set_state("missed")


## Draft 34: what he runs on.
func _surface() -> String:
	return {"scaffold": "wood", "alley": "road", "site": "gravel", "yard": "gravel"}.get(str(D19Course.floor_of(player.p).get("name", "")), "concrete")


func _player_landed(hard: bool) -> void:
	if hard and D34Steps.on() and _surface() == "gravel":
		AudioCues.play("step_land_gravel", 1.0, D34Steps.f("land_db"))
	if _run_cam:
		_run_cam.landed(hard)
	_hit = 1.0 if hard else 0.55
	course.puff(player.p, 1.0 if hard else 0.5)
	if bool(_c("landing_sounds")):
		AudioCues.play("pk_land_heavy" if hard else "pk_land", randf_range(0.93, 1.06))
		if hard:  # it knocks the air out of him
			AudioCues.play("grab_grunt", 0.8)
	else:
		AudioCues.play("knockdown" if hard else "hit_cloth", 1.2 if hard else 0.9)


## A foot against a wall.
func _player_kicked(_at: Vector3) -> void:
	AudioCues.play("pk_step", randf_range(0.85, 1.0))
	course.puff(player.p + Vector3(signf(player.p.x) * 0.3, 0.1, 0), 0.4)
	_hit = 0.4
	if _run_cam:
		_run_cam.landed(false)


## Like in the video: at the top of the jump, in his best pose.
func _slow_motion() -> void:
	if not player.busy():
		return
	var m := player.phases[0]
	if not m.get("slow", false) or _slowed:
		return
	var from: float = {"pk/sideflip": 0.3, "pk/spinkick": 0.32, "pk/splitkick": 0.2, "pk/crash": 0.34, "pk/plunge": 0.3}.get(m.clip, 0.4)
	if player.k >= from:
		_slowed = true
		_slow_sound(m)
		highrise.blockade.race._slow("parkour", _f("slow"), _f("slow_seconds"))


## Time slows down: a deep fall, air and heart beats, what he does right now slowed
## down too, and a snap back shortly before the speed is normal again.
func _slow_sound(m: Dictionary) -> void:
	if not bool(_c("slow_sounds")):
		AudioCues.play("slowmo_engage")
		return
	AudioCues.play("pk_slow_in", randf_range(0.95, 1.05))
	AudioCues.play("pk_slow_air")
	var clip := str(m.clip)
	if clip in ["pk/crash", "pk/crashout"]:  # (the glass itself: _through_glass)
		AudioCues.play("glass_break", 0.55)
	elif clip.begins_with("pk/sideleap"):
		AudioCues.play("climb_grunt", 0.6)
		AudioCues.play("dash_whoosh", 0.5)
	else:
		AudioCues.play("heavy_swing", 0.5)
		AudioCues.play("dash_whoosh", 0.45)
	get_tree().create_timer(maxf(_f("slow_seconds") - 0.2, 0.05), false, false, true).timeout.connect(func() -> void:
		if state == "play" and D17GameSpeed.factors.has("parkour"):
			AudioCues.play("pk_slow_out", randf_range(0.95, 1.05)))


## Skipped, caught, over: quiet, and normal speed.
func _no_slow() -> void:
	D17GameSpeed.clear("parkour")
	for cue in ["pk_slow_in", "pk_slow_air", "pk_slow_out", "pool_fall"]:
		AudioCues.stop(cue)


# --- caught, and down ------------------------------------------------------------------------------------------------------

func _catch(by: D19Runner) -> void:
	for r in _all():
		r.rig.skeleton.visible = true
	var list := pack.duplicate()
	list.sort_custom(func(a: D19Runner, b: D19Runner) -> bool: return (a.p - player.p).length() < (b.p - player.p).length())
	_holders.assign(list.slice(0, 2))
	var hangs := player.busy()
	_ui.visible = false
	_show_jump(false)
	jump = {}
	_no_slow()
	for r in _holders + [player]:
		r.phases.clear()
		r.grip.holds = []
		r.rig.in_air = false
		r.rig.anim.speed_scale = 1.0
	AudioCues.play("grab_grunt")
	AudioCues.play("driver_yell", 0.85)
	_edge = 1.0 if player.p.x >= 0.0 else -1.0
	_set_state("caught")
	_shot = "seized"
	if hangs:
		_to_the_edge()
		return
	player.play("pk/seized", 1.6)
	for i in 2:
		var x := -0.42 if i == 0 else 0.42
		_holders[i].put(player.p + Vector3(x, 0, -0.42), 0.0)
		_holders[i].play("pk/holding", 1.3)
	player.put(player.p, 0.0)
	_view(player.p + Vector3(1.7, 1.55, 3.0), player.p + Vector3(0, 1.05, -0.2), 52.0, player.p + Vector3(1.0, 3.2, 1.6))


func _to_the_edge() -> void:
	_shot = "edge"
	_t = 0.0
	var f := _floor
	if player.p.z > 69.0 and player.p.z < 103.5:  # out of the alley: from the roof at its end
		f = D19Course.floor_named("site")
	if f.has("rim"):
		_edge = signf(float(f.rim))
	var x := _edge * (_rim(f) + 0.05)
	var s := clampf(player.p.z, float(f.s0) + 3.0, float(f.s1) - 3.0)
	if str(f.name) == "first":
		s = 9.0
		_edge = 1.0
		x = float(f.x1) - 0.2
	player.p = Vector3(x, f.y, s)
	var turn := -PI / 2.0 * _edge
	player.put(player.p, turn)
	player._turn = turn
	player.play("pk/seized", 1.6)
	for r in friends + pack + slow:
		if not r in _holders:
			r.rig.visible = false
	for i in 2:
		_holders[i].put(player.p + Vector3(-_edge * 0.55, 0, -0.4 if i == 0 else 0.4), turn)
		_holders[i].rig.visible = true
		_holders[i].play("pk/holding", 1.3)
	_view(player.p + Vector3(_edge * 4.6, 1.5, 2.6), player.p + Vector3(0, 0.9, 0), 55.0, player.p + Vector3(_edge * 2.0, 3.0, 1.0))


## How far from the middle the side of this roof is.
func _rim(f: Dictionary) -> float:
	return absf(float(f.get("rim", f.x1)))


func _step_caught(delta: float) -> void:
	match _shot:
		"seized":
			if _t > _f("seized_seconds"):
				_to_the_edge()
		"edge":
			if _t > 0.9:
				_shot = "heave"
				_t = 0.0
				for r in _holders:
					r.play("pk/heave", 1.15)
				AudioCues.play("heavy_swing")
		"heave":
			if _t > 0.38:
				_shot = "thrown"
				_t = 0.0
				_fling = Vector3(_edge * 3.4, 2.4, 0)
				player.rig.in_air = true
				player.play("pk/fall", 1.0, 0.0)
				AudioCues.play("player_death", 0.9)
		"thrown", "down":
			_fling.y -= 11.0 * delta
			player.p += _fling * delta
			player.put(player.p, -PI / 2.0 * _edge)
			if _shot == "thrown" and _t > 0.55:
				_shot = "down"
				var e := Vector3(_edge * (_rim(_floor) + 1.3), float(_floor.y) + 2.0, player.p.z - 1.2)
				_still = [e, player.p, 62.0]
			if _shot == "down":
				_still[1] = player.p
			if _t > _f("fall_seconds"):
				_game_over(str(_c("caught_text")))


func _game_over(text: String) -> void:
	_set_state("over")
	player.rig.visible = false
	player.phases.clear()
	highrise.blockade.race.show_game_over(str(_c("over_title")), text)


# --- the last roof -----------------------------------------------------------------------------------------------------------

func _on_last(x: float, s: float) -> Vector3:
	return D19Course.at(Vector3(x, 8.4, s) + D19Course.END)


func _last_roof() -> void:
	_no_slow()
	_ui.visible = false
	_show_jump(false)
	jump = {}
	_set_state("last")
	highrise._runs.clear()
	if roof:
		roof.prepare()
	course.lay_weapons()
	for r: D4Rig in _wet_ones():  # (after SKIP too: he was in the pool)
		D19Wet.soak(r)
		D19Wet.pour(r)
	for r in _all():
		r.rig.skeleton.visible = true
		r.phases.clear()
		r.grip.holds = []
		r.rig.in_air = false
		r.rig.anim.speed_scale = 1.0
		highrise._hide(r.rig)
	_shot = "wall"
	for i in 5:
		var x: float = [0.0, 1.5, -1.5, 3.0, -3.0][i]
		highrise._start(highrise.blockade.people[i], [_on_last(x * 1.2, 309.0 - 0.8 * i), _on_last(x, 317.3)], 6.0, 0.0, _peek)
	_view_last(Vector3(3.4, 10.7, 322.4), Vector3(0.0, 9.2, 316.6), 55.0, Vector3(0.5, 12.0, 319.6))
	_talk(_c("last_lines"), _arm)


func _s0(s: float) -> float:
	return s - D19Course.END.z


func _view_last(from: Vector3, to: Vector3, fov: float, lamp: Vector3) -> void:
	_view(from + D19Course.END, to + D19Course.END, fov, lamp + D19Course.END)


## The mafia men are there too: each takes what lies nearest.
func _arm() -> void:
	_shot = "arms"
	_t = 0.0
	for i in 5:
		_stand(highrise.blockade.people[i], STAND[i], true)
		if D19Hurt.of(highrise.blockade.people[i]):
			D19Hurt.of(highrise.blockade.people[i]).start(1)
	for i in pack.size():
		var w: Array = D19Course.WEAPONS[i]
		highrise._start(pack[i].rig, [_on_last(float(w[0]) * 1.1, 288.5 - 0.5 * (i % 3)), _on_last(float(w[0]) - 0.15, _s0(w[1]) - 0.6)], 6.2, 0.08 * i, _take.bind(i))
	_view_last(Vector3(5.6, 9.75, 304.0), Vector3(0.6, 8.95, 298.9), 58.0, Vector3(1.0, 11.6, 301.6))
	AudioCues.play("driver_yell", 0.8)


func _take(r: D4Rig, i: int) -> void:
	r.rotation.y = highrise.site.basis.get_euler().y
	r.play("pk/pickup", 1.0, 0.0)
	get_tree().create_timer(0.55, false).timeout.connect(func() -> void:
		if state == "last" and r.current() == "pk/pickup":
			course.hand_over(i, r)
			AudioCues.play("grab_grunt", randf_range(0.9, 1.1)))


func _stand(r: D4Rig, where: Vector2, back: bool) -> void:
	highrise._show(r, _on_last(where.x, where.y))
	r.rotation.y = highrise.site.basis.get_euler().y + (PI if back else 0.0)
	r.play("fight_idle")
	r.anim.seek(randf() * r.length_of("fight_idle"), true)


func _armed() -> void:
	for i in pack.size():
		var r := pack[i].rig
		course.hand_over(i, r)
		var w: Array = D19Course.WEAPONS[i]
		highrise._show(r, _on_last(float(w[0]), _s0(w[1]) + 0.4))
		r.rotation.y = highrise.site.basis.get_euler().y
		r.play("pk/armed")
		r.anim.seek(randf(), true)


func _step_last(_delta: float) -> void:
	if _shot == "arms" and _t > _f("arms_seconds"):
		_shot = "leader"
		_t = 0.0
		highrise._runs.clear()
		_armed()
		var boss := highrise.blockade.mafia.gang[0] if highrise.blockade.mafia else null
		if boss == null:
			_face_off()
			return
		AudioCues.play("door_slam")
		var door := D19Course.DOOR
		highrise._start(boss, [_on_last(door.x - 0.6, _s0(D19Course.DOOR.z)), _on_last(door.x + 3.4, _s0(D19Course.DOOR.z) + 0.6)], _f("leader_speed"), 0.0, _boss_stands)
		if roof:  # Draft 20: his eight men come out behind him
			for i in highrise.blockade.mafia.newcomers.size():
				var z := _s0(D19Course.DOOR.z)
				highrise._start(highrise.blockade.mafia.newcomers[i], [_on_last(door.x - 0.6, z), _on_last(door.x + 1.4, z + 0.2 * (i % 3 - 1)), _on_last(door.x + float(NEW_AT[i].x), z + float(NEW_AT[i].y))], D20Roof._f("newcomers_speed"), D20Roof._f("newcomers_apart") * (i + 1), _boss_stands)
		_view_last(Vector3(door.x + 7.4, 10.15, _s0(D19Course.DOOR.z) + 2.0), Vector3(door.x + 1.0, 9.55, _s0(D19Course.DOOR.z)), 46.0, Vector3(door.x + 3.6, 11.6, _s0(D19Course.DOOR.z) + 2.4))
		_talk(_c("leader_lines"), _face_off)
	elif _shot == "face" and _t > _f("face_seconds") and highrise.blockade.stage == "run":
		_begin_fight()
	if _shot in ["arms", "leader"]:
		for i in pack.size():
			var r := pack[i].rig
			if not r.anim.is_playing() and r.visible:
				r.play("pk/armed")


## Where the mini boss's eight men stop: metres from the stairs' door; and in the picture of all.
const NEW_AT := [Vector2(2.3, -1.3), Vector2(1.9, 1.9), Vector2(2.9, -2.6), Vector2(1.5, 3.1), Vector2(1.3, -3.6), Vector2(2.9, 3.0), Vector2(2.3, -4.4), Vector2(2.4, 4.3)]
const NEW_FACE := [Vector2(-4.6, 298.0), Vector2(-2.0, 297.6), Vector2(-5.6, 299.4), Vector2(-6.4, 297.7), Vector2(-3.6, 296.5), Vector2(-7.4, 299.0), Vector2(-5.2, 296.4), Vector2(-0.8, 296.6)]


func _boss_stands(r: D4Rig) -> void:
	r.rotation.y = highrise.site.basis.get_euler().y - PI * 0.75
	D18Stand.play(r)


## All against all: here the fight begins.
func _face_off() -> void:
	_no_box()
	_shot = "face"
	_t = 0.0
	highrise._runs.clear()
	_armed()
	for i in 5:
		_stand(highrise.blockade.people[i], STAND[i], true)
	for i in pack.size():  # they come closer
		var w: Array = D19Course.WEAPONS[i]
		highrise._run(pack[i].rig, [_on_last(float(w[0]) * 0.9, 307.4 + 0.5 * (i % 2))], 1.7, 0.1 * i, func(r: D4Rig) -> void: r.play("pk/armed"))
	if highrise.blockade.mafia:
		highrise._show(highrise.blockade.mafia.gang[0], _on_last(-3.2, 298.6))
		D18Stand.play(highrise.blockade.mafia.gang[0])
		highrise.blockade.mafia.gang[0].rotation.y = highrise.site.basis.get_euler().y
	if roof:
		for i in highrise.blockade.mafia.newcomers.size():
			var n: D4Rig = highrise.blockade.mafia.newcomers[i]
			highrise._show(n, _on_last(NEW_FACE[i].x, NEW_FACE[i].y))
			n.rotation.y = highrise.site.basis.get_euler().y
			n.play("fight_idle")
	AudioCues.play("fight_start")
	_view_last(Vector3(3.6, 10.7, 317.2), Vector3(-0.6, 9.1, 304.0), 58.0, Vector3(0.0, 13.0, 309.5))


## Draft 20: the fight on this roof (D20Roof), or the end card. The fight scripts keep
## everybody at height 0, so the whole city is moved up or down until the roof lies there.
func _begin_fight() -> void:
	if roof == null or roof.state != "":
		if roof == null:
			highrise.blockade._end()
		return
	_no_box()
	_set_state("fight")
	highrise._runs.clear()
	var mafia := highrise.blockade.mafia
	for r: D4Rig in mafia.gang + mafia.others + mafia.newcomers:
		if r != mafia.gang[0]:
			highrise._hide(r)
	highrise._hide(player.rig)
	var middle := Transform3D(Basis(), D19Course.at(Vector3(0, 8.4, 297.0) + D19Course.END))
	highrise.blockade.race.drive.global_position.y -= (course.global_transform * middle).origin.y
	var people: Array[D4Rig] = []
	for i: int in [2, 1, 3, 4]:  # Arjun first, as in every list of names (D19Blockade: Vikram sits first)
		people.append(highrise.blockade.people[i])
	roof.begin((course.global_transform * middle).orthonormalized(), mafia.gang[0], people)


func _step_fight() -> void:
	if roof.session and roof.session.player:  # his light goes with him
		_light.global_position = roof.session.player.global_position + Vector3(0.0, 4.2, 0.0)


func _fight_won() -> void:
	if roof.capture:  # Draft 20 step 7: the picture is black already
		highrise.blockade._end(1.0)
		roof.capture.queue_free()
		return
	await get_tree().create_timer(1.2).timeout
	if roof.session:
		roof.session.hud.visible = false
		roof.session.running = false
	highrise.blockade._end()

# --- the camera ----------------------------------------------------------------------------------------------------------------

func _view(from: Vector3, to: Vector3, fov: float, lamp: Vector3) -> void:
	_still = [from, to, fov]
	_light.position = course.transform * D19Course.at(lamp)


func _step_camera(delta: float) -> void:
	var cam := highrise.blockade.race.drive.cam
	_clear_view(cam)
	if state == "play":
		_slow_motion()
	if not _still.is_empty() and state != "play":
		_still[0] = (_still[0] as Vector3).move_toward(_still[1], delta * 0.12)
		_put_cam(cam, _still[0], _still[1], _still[2])
		return
	var real := delta / maxf(Engine.time_scale, 0.05)
	if state == "missed" or state == "over":  # it stays at the edge and looks after him
		cam.fov = lerpf(cam.fov, 62.0, 1.0 - exp(-3.0 * delta))
		if player.fell:  # over the gap, so that the roof is not in the way
			var j := D19Course.jump_after(_edge_s)
			var out := course.transform * D19Course.at(Vector3(player.p.x + 1.3, float(_floor.y) + 2.6, lerpf(float(j.edge[0]), float(j.edge[1]), 0.3)))
			cam.position = cam.position.lerp(out, 1.0 - exp(-7.0 * delta))
		_aim_cam(cam, player.p + Vector3(0, 0.8, 0))
		return
	if _run_cam and state == "play":
		_drag_rest -= real
		if _drag_rest <= 0.0:
			_drag = lerpf(_drag, 0.0, 1.0 - exp(-4.0 * real))
		_run_cam.step(player, _drag, delta, real)
		_focus = _run_cam.focus
		_put_cam(cam, _free(_run_cam.from), _run_cam.to, _run_cam.fov)
		cam.rotate_object_local(Vector3.BACK, _run_cam.tilt_now())
		course.moon.visible = _run_cam.front
		if not _from_cam.is_empty():  # it glides out of the scene
			_from_cam[3] = float(_from_cam[3]) - real
			var k := smoothstep(0.0, 1.0, clampf(float(_from_cam[3]) / 0.45, 0.0, 1.0))
			cam.position = cam.position.lerp(_from_cam[0], k)
			cam.basis = Basis(cam.basis.get_rotation_quaternion().slerp((_from_cam[1] as Basis).get_rotation_quaternion(), k))
			cam.fov = lerpf(cam.fov, _from_cam[2], k)
			if k <= 0.0:
				_from_cam = []
		_follow_light()
		return
	var busy := player.busy()
	var m: Dictionary = player.phases[0] if busy else {}
	var yaw := 0.0
	var far := 5.3
	var up := 1.45
	var fov := 66.0
	var ahead := 1.6
	if player._climbing:
		far = 6.4
		up = -0.3 if player.p.y < 1.5 else 0.8
		yaw = 0.42 * (1.0 if player.p.x < 0.0 else -1.0)
		fov = 62.0
		ahead = 0.0
	elif busy and m.get("slow", false):
		yaw = {"pk/sideflip": 0.65, "pk/spinkick": -0.5, "pk/splitkick": 0.95, "pk/crash": 0.0}.get(m.clip, 0.4)
		far = 4.3
		up = 0.35
		fov = 60.0
		ahead = 0.0
	if D19Course.inside(player.p.z):
		far = 4.0
		up = 0.9
		yaw = 0.0
	_drag_rest -= real
	if _drag_rest <= 0.0:
		_drag = lerpf(_drag, 0.0, 1.0 - exp(-4.0 * real))
	var want := player.p + Vector3(0, 1.25, 0)
	_focus.x = lerpf(_focus.x, want.x, 1.0 - exp(-9.0 * delta))
	_focus.z = lerpf(_focus.z, want.z, 1.0 - exp(-16.0 * delta))
	_focus.y = lerpf(_focus.y, want.y, 1.0 - exp(-7.0 * delta))
	var soft := 1.0 - exp(-4.5 * lerpf(delta, real, 0.35))
	_yaw = lerpf(_yaw, yaw, soft)
	_far = lerpf(_far, far, soft)
	_up = lerpf(_up, up, soft)
	_fov = lerpf(_fov, fov, soft)
	var a := _yaw + _drag
	var from := _focus + Vector3(sin(a) * _far, _up, -cos(a) * _far)
	_put_cam(cam, _free(from), _focus + Vector3(0, 0.1, ahead * cos(_drag)), _fov)
	_follow_light()


## Not through walls: the hallways, the alley, the brick wall he climbs.
func _free(from: Vector3) -> Vector3:
	var h: Array = D19Course.HALLS[0]
	if from.z > float(h[0]) - 0.2 and from.z < float(h[1]) + 0.3 and _focus.z > float(h[0]) - 0.2:
		from.x = clampf(from.x, -3.3, 3.3)
		from.y = minf(from.y, -1.55)
	h = D19Course.HALLS[1]
	if player.p.z > float(h[0]) + 0.6 and from.z < float(h[1]) and player.p.y < 3.6:  # under the shed
		from.x = clampf(from.x, -3.3, 3.3)
		from.z = maxf(from.z, float(h[0]) + 0.35)
		if from.z > 269.8:
			from.y = minf(from.y, 0.05)
	if player.p.z > 291.5 and player.p.z < 337.0:
		if from.y < -3.5:  # not into the house he jumped out of, nor into the hotel
			from.z = maxf(from.z, 292.7)
		if from.y < D19Pool.DECK + 0.25:
			from.y = D19Pool.DECK + 0.25
	var a: Array = D19Course.ALLEY
	if player.p.z > 71.0 and from.z > 66.0 and from.z < float(a[1]) and player.p.y < -3.1:
		from.x = clampf(from.x, 0.35 - float(a[2]), float(a[2]) - 0.35)
		from.z = maxf(from.z, 69.0)
		from.y = maxf(from.y, -7.25)
	if from.y > -9.4 and from.z > D19Course.TALL - 0.6 and player.p.y < 3.0 and player.p.z > 200.0 and player.p.z < D19Course.TALL + 0.5 and from.z < D19Course.TALL + 26.0:
		from.z = D19Course.TALL - 0.6
	return from


func _follow_light() -> void:
	var lamp_at := _focus + Vector3(1.2, 1.6 if D19Course.inside(_focus.z) else 3.6, 1.8)
	if D19Course.inside(_focus.z) or _focus.y < -4.0 and _focus.z > 70.0 and _focus.z < 102.0:  # not behind the wall beside him
		lamp_at.x = clampf(lamp_at.x, -2.0, 2.0)
	_light.position = course.transform * D19Course.at(lamp_at)


## Nobody stands right before the camera while he runs.
func _clear_view(cam: Camera3D) -> void:
	if state in ["last", "caught", "look", "fight"]:
		return
	var ahead := -cam.global_basis.z
	for r in friends + pack:
		if not r.rig.visible:
			r.rig.skeleton.visible = true
			continue
		var to := r.rig.global_position + Vector3.UP - cam.global_position
		var deep := to.dot(ahead)
		r.rig.skeleton.visible = not (to.length() < 1.5 or deep > 0.0 and deep < 3.4 and (to - ahead * deep).length() < 1.0)


func _put_cam(cam: Camera3D, from: Vector3, to: Vector3, fov: float) -> void:
	cam.position = course.transform * D19Course.at(from)
	cam.fov = fov
	_aim_cam(cam, to)


func _aim_cam(cam: Camera3D, to: Vector3) -> void:
	var at := highrise.blockade.race.drive.to_global(course.transform * D19Course.at(to))
	if (at - cam.global_position).cross(Vector3.UP).length() > 0.01:
		cam.look_at(at, Vector3.UP)
