class_name D22Stealth
extends Node3D
## Draft 22, step 0: Player 1 in the finished room (D22Hall): the camera at his shoulder
## ([d22_camera]), sneaking and sprinting ([d22_player]), one guard (D22Guard), take down.
## Test scene: scenes/test/palace_room.tscn (F6). Numbers of the camera: docs/draft22/REFERENCE_NOTES.md.

const START := Vector3(-3.4, 0, 9.9)
const ROUNDS := [
	[[Vector3(-7.4, 0, -7.0), 2.5, Vector3(-1, 0, 0.4)], [Vector3(-1.8, 0, -2.0), 1.0, Vector3(1, 0, 1)], [Vector3(2.4, 0, 1.0), 2.5, Vector3(0.3, 0, 1)], [Vector3(10.0, 0, -7.4), 3.0, Vector3(0.4, 0, -1)], [Vector3(9.6, 0, 3.8), 1.5, Vector3(1, 0, 0)], [Vector3(-2.0, 0, 3.4), 1.5, Vector3(-1, 0, 0)]],
]

var hall: D22Hall
var rig: D4Rig
var guards: Array[D22Guard] = []
var cam: Camera3D
var at := START
var running := false
var busy := false
var light := 0.0  # 1 = he stands in the light
var stage := ""  # play, seen
var stick := Vector2.ZERO  # tests
var keyboard := true
var sprint := false  # tests

var _yaw := 0.0
var _pitch := 0.0
var _back := 3.0
var _up := 1.65
var _pivot := Vector3.ZERO
var _facing := Vector3(0, 0, -1)
var _speed := 0.0
var _noise := 0.0
var _untouched := 9.0  # seconds since the camera was turned by hand
var _ui: CanvasLayer
var _touch: TouchControls
var _act: TouchButton
var _run: TouchButton
var _sign: Control
var _hint: Label
var _dark: ColorRect


static func _c(key: String) -> float:
	return float(Config.value("d22_camera", key))


static func _p(key: String) -> float:
	return float(Config.value("d22_player", key))


func begin() -> void:
	hall = D22Hall.new()
	add_child(hall)
	hall.build()
	cam = Camera3D.new()
	cam.environment = hall.air()
	cam.near = 0.08
	cam.far = 70.0
	add_child(cam)
	cam.make_current()
	rig = D4Rig.new()
	rig.setup(HumanoidRig.Look.PLAYER, Config.value("humanoid", "player_shirt_color"), false, Config.value("humanoid", "player_trouser_color"))
	add_child(rig)
	D18Suit.wear(rig)
	D21Moves.give(rig)
	D35Moves.give(rig)
	D22Moves.give(rig)
	hall.shape_light(rig)
	for i in ROUNDS.size():
		var g := D22Guard.new()
		add_child(g)
		g.setup(self, i, ROUNDS[i])
		hall.shape_light(g.rig)
		g.spotted.connect(_seen)
		guards.append(g)
	_build_ui()
	restart()
	print("[D22Stealth] room built (d22_stealth.gd begin, d22_hall.gd; [d22_room] [d22_camera] [d22_guard])")


func restart() -> void:
	at = START
	_facing = Vector3(0, 0, -1)
	_yaw = -0.12
	_pitch = deg_to_rad(_c("tilt"))
	_pivot = at + Vector3.UP * _c("up")
	busy = false
	running = false
	rig.play("pal/low", 1.0, 0.0)
	for g in guards:
		g.reset()
	stage = "play"
	_hint.text = str(Config.value("d22_player", "hint"))


func can_be_seen() -> bool:
	return stage == "play" and not busy


## Bent down a crate hides him, upright only a wall or a column.
func cover_needed() -> float:
	return 1.7 if running else 0.9


# --- walking ------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if stage != "play":
		return
	light = move_toward(light, hall.light_at(at), delta * 5.0)
	_step_walk(delta)
	for g in guards:
		g.step(delta)
	_act.modulate.a = 1.0 if _victim() else 0.3
	_sign.queue_redraw()


func _step_walk(delta: float) -> void:
	if busy:
		return
	var v := stick
	if v == Vector2.ZERO:
		v = _touch.move_vector
	if v == Vector2.ZERO and keyboard:
		v = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var way := Vector3(v.x, 0, v.y).rotated(Vector3.UP, _yaw).limit_length(1.0)
	running = (sprint or _run.held or (keyboard and Input.is_key_pressed(KEY_SHIFT))) and way.length() > 0.2
	_speed = move_toward(_speed, (_p("sprint") if running else _p("sneak")) * way.length(), delta * 14.0)
	var clip := "pal/low"
	if way.length() > 0.12:
		var k := 1.0 - exp(-(9.0 if running else 11.0) * delta)
		_facing = Vector3.FORWARD.rotated(Vector3.UP, lerp_angle(atan2(-_facing.x, -_facing.z), atan2(-way.x, -way.z), k))
		at = hall.ground.push_out(at + way.normalized() * _speed * delta, 0.32)
		clip = D35Moves.jog() if running else "pal/creep"
		_noise -= _speed * delta
		if running and _noise <= 0.0:
			_noise = 1.15
			D22Walk.step_sound()
			for g in guards:
				g.hear(at, _p("sprint_heard"))
	else:
		_speed = 0.0
	if rig.current() != clip:
		rig.play(clip)
	var pace: float = D35Moves.jog_pace() if running else D22Moves.PACE["creep"]
	rig.anim.speed_scale = maxf(_speed / pace, 0.4) if clip != "pal/low" else 1.0
	rig.position = at
	rig.rotation.y = atan2(-_facing.x, -_facing.z)


# --- take down -------------------------------------------------------------------------------------------------

func _victim() -> D22Guard:
	if busy or stage != "play":
		return null
	for g in guards:
		if g.mode in [D22Guard.Mode.DOWN, D22Guard.Mode.SEEN] or g.held:
			continue
		var to := at - g.position
		to.y = 0.0
		if to.length() < _p("reach") and g.ahead().dot(to.normalized()) < 0.2 and hall.ground.sees(at, g.position, 0.5):
			return g
	return null


## One hard short move; the camera stays behind him.
func take_down() -> void:
	var g := _victim()
	if g == null:
		return
	busy = true
	running = false
	g.held = true
	g._icon.visible = false
	g._torch.visible = false
	var way := g.ahead()
	_facing = way
	rig.anim.speed_scale = 1.0
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "at", g.position - way * 0.4, 0.13)
	tw.tween_property(rig, "position", g.position - way * 0.4, 0.13)
	tw.tween_method(func(k: float) -> void: rig.rotation.y = lerp_angle(rig.rotation.y, atan2(-way.x, -way.z), k), 0.3, 1.0, 0.13)
	AudioCues.play("dash_whoosh", 1.2)
	var fast := _p("takedown_speed")
	rig.play("hg/choke", fast, 0.0)
	g.rig.play("hg/choked", fast, 0.0)
	await get_tree().create_timer(0.14).timeout
	AudioCues.play("fin_grab")
	await get_tree().create_timer(0.5 / fast).timeout
	AudioCues.play("grab_grunt", 0.75)
	await get_tree().create_timer(1.35 / fast).timeout
	AudioCues.play("knockdown", 0.6)
	await get_tree().create_timer(0.5 / fast).timeout
	g.put_down()
	at = hall.ground.push_out(at, 0.32)
	busy = false


## Step 4 makes the fight against the 3 to 5 nearest; here only the message.
func _seen(g: D22Guard) -> void:
	if stage != "play":
		return
	stage = "seen"
	running = false
	rig.anim.speed_scale = 1.0
	rig.play("pal/low")
	print("[D22Stealth] seen by %s at %s, light %.1f ([d22_guard] near_seconds, far_seconds, dark_share)" % [g.name, at.snapped(Vector3.ONE * 0.1), light])
	AudioCues.play("heavy_warning", 0.9)
	_hint.text = str(Config.value("d22_player", "seen"))
	await get_tree().create_timer(2.6).timeout
	var tw := create_tween()
	tw.tween_property(_dark, "color:a", 1.0, 0.35)
	tw.tween_callback(restart)
	tw.tween_property(_dark, "color:a", 0.0, 0.5)


# --- the camera ---------------------------------------------------------------------------------------------------

func look(d: Vector2) -> void:
	_yaw -= d.x * _c("drag")
	_pitch = clampf(_pitch - d.y * _c("drag"), deg_to_rad(-48.0), deg_to_rad(28.0))
	_untouched = 0.0


func _process(delta: float) -> void:
	if cam == null:
		return
	delta = minf(delta, 0.1)
	_untouched += delta
	# Left alone for a moment it comes round behind him while he walks.
	if _untouched > _c("alone") and _speed > 0.5 and not busy:
		var off := wrapf(atan2(-_facing.x, -_facing.z) - _yaw, -PI, PI)
		if absf(off) < 2.4:  # (towards the camera: it stays)
			_yaw += clampf(off * 1.6, -1.0, 1.0) * deg_to_rad(_c("follow")) * delta
		_pitch = move_toward(_pitch, deg_to_rad(_c("tilt")), delta * 0.25)
	var bent := not running and stage == "play" and not busy
	_up = lerpf(_up, _c("up_bent") if bent else _c("up"), 1.0 - exp(-5.0 * delta))
	var turn := Basis(Vector3.UP, _yaw)
	_pivot = _pivot.lerp(at + Vector3.UP * _up, 1.0 - exp(-_c("soft") * delta))
	var side := turn.x * _c("side")
	side *= maxf(hall.ground.reach(_pivot, _pivot + side * 1.5, 1.4) - 0.1, 0.0)
	var from := _pivot + side
	var inner := hall.ground.area.grow(-0.2)
	from.x = clampf(from.x, inner.position.x, inner.end.x)
	from.z = clampf(from.z, inner.position.y, inner.end.y)
	var all := Basis.from_euler(Vector3(_pitch, _yaw, 0))
	var long := _c("back") * (_c("run_back") if running else 1.0)
	var free := long * clampf(_free(from, from + all.z * long), 0.02, 1.0)
	_back = free if free < _back else lerpf(_back, free, 1.0 - exp(-4.0 * delta))  # in at once, out softly
	var p := from + all.z * _back
	p.y = clampf(p.y, 0.25, 7.8)
	cam.position = p
	rig.visible = _back > 0.5  # (no room behind him: not into his head)
	hall.rim.basis = Basis.from_euler(Vector3(deg_to_rad(-14.0), _yaw + 1.9, 0))  # from behind what he looks at
	cam.basis = all
	cam.fov = lerpf(cam.fov, _c("fov") + (_c("run_fov") if running else 0.0), 1.0 - exp(-4.0 * delta))


## How much of the way back is free of walls, columns and whatever is higher than the camera there.
func _free(a: Vector3, b: Vector3) -> float:
	var k := 1.0
	for s: Array in hall.ground.solids:
		var h := D21Place._hits(a, b, s, 0.16)
		if h < k and minf(lerpf(a.y, b.y, h), b.y) < float(s[4]) + 0.15:
			k = h
	var box := hall.ground.area.grow(-0.2)
	for i in range(1, 13):
		var q := a.lerp(b, i / 12.0)
		if not box.has_point(Vector2(q.x, q.z)):
			k = minf(k, (i - 1) / 12.0)
			break
	return k


# --- the screen -----------------------------------------------------------------------------------------------------

func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 38
	add_child(_ui)
	_touch = TouchControls.new()
	_ui.add_child(_touch)
	_touch.look_dragged.connect(look)
	_act = _button(str(Config.value("d22_player", "takedown_text")), 200.0, Color(0.75, 0.16, 0.12), Vector2(-280, -280), take_down)
	_run = _button(str(Config.value("d22_player", "sprint_text")), 140.0, Color(0.2, 0.5, 0.28), Vector2(-450, -210), func() -> void: pass)
	_sign = Control.new()
	_sign.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_sign.offset_top = -84
	_sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sign.draw.connect(_draw_sign)
	_ui.add_child(_sign)
	_hint = Label.new()
	AudioCues.hints(_hint)
	_hint.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_hint.offset_top = 40
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override("font_size", 30)
	_hint.add_theme_color_override("font_outline_color", Color.BLACK)
	_hint.add_theme_constant_override("outline_size", 8)
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_hint)
	_dark = ColorRect.new()
	_dark.color = Color(0, 0, 0, 0)
	_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_dark)


## A moon in the dark, a sun in the light.
func _draw_sign() -> void:
	_sign.draw_circle(Vector2.ZERO, 30.0, Color(0, 0, 0, 0.5))
	if light > 0.4:
		var c := Color(1.0, 0.8, 0.3)
		_sign.draw_circle(Vector2.ZERO, 10.0, c)
		for i in 8:
			var d := Vector2.from_angle(TAU * i / 8.0)
			_sign.draw_line(d * 14.0, d * 21.0, c, 3.0, true)
	else:
		var pts := PackedVector2Array()
		for i in 17:
			pts.append(Vector2.from_angle(lerpf(-2.2, 2.2, i / 16.0) + 0.5) * 17.0)
		for i in range(16, -1, -1):
			var a := lerpf(-1.75, 1.75, i / 16.0) + 0.5
			pts.append(Vector2.from_angle(a) * 14.0 - Vector2.from_angle(0.5) * 7.4)
		_sign.draw_colored_polygon(pts, Color(0.7, 0.8, 1.0))


func _button(text: String, size: float, color: Color, offset: Vector2, on_press: Callable) -> TouchButton:
	var b := TouchButton.new()
	b.setup(text, size, color)
	for side: String in ["left", "right", "top", "bottom"]:
		b.set("anchor_" + side, 1.0)
	b.offset_left = offset.x
	b.offset_top = offset.y
	b.offset_right = offset.x + size
	b.offset_bottom = offset.y + size
	b.pressed.connect(on_press)
	_ui.add_child(b)
	return b


func _unhandled_input(event: InputEvent) -> void:
	if keyboard and event is InputEventKey and event.is_action_pressed("attack"):
		take_down()
