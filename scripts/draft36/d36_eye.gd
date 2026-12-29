class_name D36Eye
extends CanvasLayer
## Draft 36, M3: looking from the high-rise: the camera, the binoculars (`glass`), the silenced sniper rifle (`rifle`), dragging, tapping
## to zoom, the buttons ZOOM and FIRE, the red rings over guards who are about to see a rebel, words at the top. Laptop: W A S D or the
## mouse, SPACE = zoom, F = fire. It does not know what happens over there (D36Scout, D36Cover do). Numbers: [d36_eye].

signal fired(at: D36Man)      # null = missed

const RED := Color(1.0, 0.1, 0.06)
const GOLD := Color(1.0, 0.8, 0.25)

var scene: D36Scene
var cam: Camera3D
var mode := ""                # "", "glass", "rifle"
var zoomed := false
var free := true              # may he turn it?
var yaw := 0.0
var pitch := 0.0
var men: Array = []           # whom he can hit
var rings: Array = []         # {at: Callable, k: 0..1, color}
var target: D36Man
var shots := 0
var near_ := 7.5              # how wide the picture of the binoculars is
var focus := Vector3.ZERO     # the lamps there shine
var _screen: ColorRect
var _pad: Control
var _draw_on: Control
var _fire: TouchButton
var _zoom: TouchButton
var _said: Label
var _said_t := 0.0
var _big: Label
var _dark: ColorRect
var _wait := 0.0
var _kick := 0.0
var _exposure := 1.0
var _pan := Vector2.INF
var _finger := -1
var _moved := 0.0
var _since := 0.0
var _untouched := 9.0
var _rifle: Node3D
var _step := 0.0
var scope: D42Scope           # Draft 42 (null: black round the glass)
var bullet: D28Bullet
var filming := false          # bullet time
var _fov := 30.0              # of the picture in the glass
var _far_t := 0.0


static func e_(key: String) -> float:
	return float(Config.value("d36_eye", key))


static func t_(key: String) -> String:
	return str(Config.value("d36_eye", key))


func begin(s: D36Scene) -> void:
	scene = s
	layer = 38
	cam = Camera3D.new()
	add_child(cam)
	cam.environment = s.walk.cam.environment
	cam.far = s.walk.cam.far
	cam.near = 0.3
	_exposure = cam.environment.tonemap_exposure
	_screen = ColorRect.new()
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_screen)
	if D42Scope.allowed():
		scope = D42Scope.new()
		add_child(scope)
	_pad = Control.new()
	_pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pad.gui_input.connect(_touched)
	add_child(_pad)
	_draw_on = Control.new()
	_draw_on.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_draw_on.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_draw_on.draw.connect(_draw)
	add_child(_draw_on)
	_fire = _button(t_("text_fire"), e_("fire_size"), Color(0.75, 0.16, 0.12), Vector2(-70, -70), fire)
	_zoom = _button(t_("text_zoom"), 170.0, Color(0.16, 0.36, 0.62), Vector2(-120, -100 - e_("fire_size")), func() -> void: zoom(not zoomed))
	_said = _label(34, 60)
	_big = _label(58, 210)
	_big.add_theme_color_override("font_color", GOLD)
	_dark = ColorRect.new()
	_dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dark.color = Color(0, 0, 0, 0)
	add_child(_dark)
	_rifle = MeshInstance3D.new()
	(_rifle as MeshInstance3D).mesh = D22Sniper._mesh()
	(_rifle as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cam.add_child(_rifle)
	_rifle.position = Vector3(0.2, -0.24, -0.62)
	_rifle.rotation = Vector3(0.03, 0.06, 0)
	stop()
	if scope and D28Bullet.allowed():
		bullet = D28Bullet.new()
		s.add_child(bullet)
		bullet.begin_free(s.walk, s.walk._ray)


func _button(text: String, size: float, color: Color, right_low: Vector2, on: Callable) -> TouchButton:
	var b := TouchButton.new()
	b.setup(text, size, color)
	for side: String in ["left", "right", "top", "bottom"]:
		b.set("anchor_" + side, 1.0)
	b.offset_right = right_low.x
	b.offset_bottom = right_low.y
	b.offset_left = right_low.x - size
	b.offset_top = right_low.y - size
	b.pressed.connect(on)
	add_child(b)
	return b


func _label(size: int, top: float) -> Label:
	var l := Label.new()
	l.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	l.offset_left = 330
	l.offset_right = -330
	l.offset_top = top
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 11)
	add_child(l)
	return l


# --- on and off -------------------------------------------------------------------------------------------------------------------------------

func start(how: String, at: Vector3) -> void:
	mode = how
	visible = true
	get_tree().call_group("d36_signs", "hide")
	cam.position = at
	var walk := scene.walk
	walk.busy = true
	walk.filmed = true
	walk.ui.visible = false
	walk.rig.visible = false
	cam.make_current()
	_screen.material = ShaderMaterial.new()
	(_screen.material as ShaderMaterial).shader = load("res://shaders/d36_glass.gdshader" if how == "glass" else "res://shaders/d22_scope.gdshader")
	_fire.visible = how == "rifle"
	_zoom.visible = how == "rifle"
	zoomed = false
	cam.fov = e_("wide")
	_fov = cam.fov
	_show_zoom()


func stop() -> void:
	mode = ""
	visible = false
	if scope:
		scope.close()
	get_tree().call_group("d36_signs", "show")
	rings.clear()
	target = null
	cam.environment.tonemap_exposure = _exposure
	if scene.walk.filmed:
		scene.walk.filmed = false
		scene.walk.busy = false
		scene.walk.ui.visible = true
		scene.walk.rig.visible = true
		scene.walk.cam.make_current()


func zoom(yes: bool) -> void:
	if mode != "rifle" or yes == zoomed:
		return
	zoomed = yes
	AudioCues.play("fin_joint_crack", 1.5 if yes else 1.2)
	_show_zoom()


func _show_zoom() -> void:
	var through := mode == "glass" or zoomed
	if scope:
		_screen.visible = false
		if through:
			_fov = near_ * 1.6 if mode == "glass" else e_("zoomed") * 1.6
			scope.open(mode, cam, _exposure * e_("bright"))
		else:
			scope.close()
		_rifle.visible = mode == "rifle" and not zoomed
		cam.environment.tonemap_exposure = _exposure * e_("bright_wide")
		return
	_screen.visible = through
	_rifle.visible = mode == "rifle" and not zoomed
	cam.environment.tonemap_exposure = _exposure * (e_("bright") if through else e_("bright_wide"))


func say(who: String, words: String) -> void:
	_said.text = words if who == "" else "%s:  %s" % [who, words]
	_said_t = maxf(3.2, 1.5 + words.length() * 0.06)


func big(words: String, seconds := 2.2) -> void:
	_big.text = words
	await get_tree().create_timer(seconds, false).timeout
	if _big.text == words:
		_big.text = ""


func dark(to: float, seconds: float) -> void:
	var tw := create_tween()
	tw.tween_property(_dark, "color:a", to, seconds)
	await tw.finished


# --- turning ----------------------------------------------------------------------------------------------------------------------------------

static func angles(from: Vector3, to: Vector3) -> Vector2:
	var d := (to - from).normalized()
	return Vector2(atan2(-d.x, -d.z), asin(clampf(d.y, -1, 1)))


## Glides there by itself, so that nobody has to look for the place; a drag ends it.
func pan(to: Vector3) -> void:
	_pan = angles(cam.position, to)
	focus = to


func look(to: Vector3) -> void:
	var a := angles(cam.position, to)
	yaw = a.x
	pitch = a.y
	_pan = Vector2.INF
	focus = to


func turn(d: Vector2) -> void:
	if mode == "" or not free or filming:
		return
	_pan = Vector2.INF
	_untouched = 0.0
	var slow := e_("slow_near") if target and zoomed else 1.0
	var k := deg_to_rad(_fov if scope and scope.on else cam.fov) / _pad.size.y * e_("drag") * slow
	yaw -= d.x * k
	pitch = clampf(pitch - d.y * k, deg_to_rad(-62.0), deg_to_rad(18.0))


func _touched(e: InputEvent) -> void:
	if e is InputEventMouse and e.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if e is InputEventScreenTouch or e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		var id: int = e.index if e is InputEventScreenTouch else 99
		if e.pressed and _finger < 0:
			_finger = id
			_moved = 0.0
			_since = 0.0
		elif not e.pressed and id == _finger:
			_finger = -1
			if _moved < 18.0 and _since < 0.35:
				_tapped(e.position)
	elif e is InputEventScreenDrag and e.index == _finger or e is InputEventMouseMotion and _finger == 99:
		_moved += (e.relative as Vector2).length()
		if _moved > 8.0:
			turn(e.relative)


## A tap in the wide picture: zoom to that place.
func _tapped(p: Vector2) -> void:
	if mode != "rifle" or zoomed or not free:
		return
	var to := cam.position + cam.project_ray_normal(p) * 100.0
	for r: Dictionary in rings:      # (near a ring: right at him)
		var at: Vector3 = (r["at"] as Callable).call()
		if not cam.is_position_behind(at) and cam.unproject_position(at).distance_to(p) < 110.0:
			to = at - Vector3.UP * 0.4
	var a := angles(cam.position, to)
	yaw = a.x
	pitch = a.y
	_pan = Vector2.INF
	zoom(true)


func _process(delta: float) -> void:
	if mode == "":
		return
	_since += delta
	_untouched += delta
	_wait -= delta
	_said_t -= delta
	if _said_t <= 0.0:
		_said.text = ""
	if scene.walk.keyboard and free:
		var v := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		if v != Vector2.ZERO:
			turn(v * delta * e_("keys"))
	if _pan != Vector2.INF:
		var k := 1.0 - exp(-e_("pan") * delta)
		yaw = lerp_angle(yaw, _pan.x, k)
		pitch = lerpf(pitch, _pan.y, k)
		if absf(angle_difference(yaw, _pan.x)) + absf(pitch - _pan.y) < 0.002:
			_pan = Vector2.INF
	target = _in_cross() if mode == "rifle" else null
	if target and zoomed and free and _untouched > 0.12 and _pan == Vector2.INF:      # the slight help
		var on_ := target.position + Vector3.UP * 1.25
		if scope:      # (Draft 42: to his head, if the cross is nearer to that)
			var d := Basis.from_euler(Vector3(pitch, yaw, 0)) * Vector3.FORWARD
			var head := D28Head.mid(target.rig)
			if d.angle_to(head - cam.position) < d.angle_to(on_ - cam.position):
				on_ = head
		var a := angles(cam.position, on_)
		var k := 1.0 - exp(-e_("pull") * delta)
		yaw = lerp_angle(yaw, a.x, k)
		pitch = lerpf(pitch, a.y, k)
	_kick = move_toward(_kick, 0.0, delta * 0.1)
	var w := Time.get_ticks_msec() * 0.001
	var sway := Vector2(sin(w * 0.9), sin(w * 1.3 + 1.0)) * e_("sway") * 0.001
	cam.basis = Basis.from_euler(Vector3(pitch + sway.y + _kick, yaw + sway.x, 0))
	cam.fov = lerpf(cam.fov, near_ if mode == "glass" else e_("zoomed") if zoomed else e_("wide"), 1.0 - exp(-12.0 * delta))
	if scope:
		var k := 1.0 - exp(-12.0 * delta)
		cam.fov = lerpf(cam.fov, D42Scope.n("outside_fov") if mode == "glass" else e_("wide"), k)
		_fov = lerpf(_fov, near_ if mode == "glass" else e_("zoomed") if zoomed else e_("wide"), k)
		if scope.on:
			_far_t -= delta
			if _far_t <= 0.0:
				_far_t = 0.15
				var h: Dictionary = scene.walk._ray(cam.position, cam.position - cam.basis.z * 400.0)
				scope.far_ = cam.position.distance_to(target.position) if target else 0.0 if h.is_empty() else cam.position.distance_to(h["position"])
			scope.follow(cam, _fov, target != null)
	elif zoomed and mode == "rifle":
		(_screen.material as ShaderMaterial).set_shader_parameter("hot", 1.0 if target else 0.0)
	_step += delta
	if _step > 0.1:
		scene.port.step_lights(focus, _step)
		_step = 0.0
	_fire.modulate.a = 1.0 if _wait <= 0.0 else 0.45
	_draw_on.queue_redraw()


## Whom the shot would take: the man nearest to the cross, nothing between.
func _in_cross() -> D36Man:
	var a := cam.position
	var d := Basis.from_euler(Vector3(pitch, yaw, 0)) * Vector3.FORWARD
	var best: D36Man = null
	var least := deg_to_rad(e_("help") if zoomed else e_("help_wide"))
	for m: D36Man in men:
		if not m.alive or not m.visible:
			continue
		for h: float in [0.8, 1.2, 1.6]:
			var to := m.position + Vector3.UP * h
			var off := d.angle_to(to - a)
			if off < least and scene.walk._ray(a, to).is_empty():
				least = off
				best = m
	return best


func fire() -> void:
	if mode != "rifle" or _wait > 0.0 or not free or filming:
		return
	_wait = e_("reload")
	shots += 1
	_kick = 0.012 if zoomed else 0.004
	target = _in_cross()
	var who := target
	AudioCues.play("sc_blowoff_1", 1.7)
	if target:
		var way := Basis.from_euler(Vector3(pitch, yaw, 0)) * Vector3.FORWARD
		var head := scope != null and D42Scope.in_head(target.rig, cam.position, way)
		if bullet and not bullet.on and D42Scope.slow(head):
			await _bullet_time(who, head, way)
			if mode == "":
				return
		else:
			AudioCues.play("hit_cloth", 0.6)
			target.shot()
		print("[D36Eye] %s shot from %d m (d36_eye.gd fire)" % [who.name, int(cam.position.distance_to(who.position))])
	fired.emit(who)


## Draft 42: the picture flies with the bullet ([d28_bullet], [d42_scope] head, chance).
func _bullet_time(who: D36Man, head: bool, way: Vector3) -> void:
	filming = true
	visible = false
	bullet.chest = not head
	await bullet.fly(cam.position + way * 1.0, D28Head.mid(who.rig) if head else who.position + Vector3.UP * 1.25, who.rig)
	if is_instance_valid(who) and who.alive:
		who.shot()
	while bullet.on:
		await get_tree().process_frame
	filming = false
	visible = mode != ""


## Where a place is on the screen; INF = behind him.
func where(p: Vector3) -> Vector2:
	if scope and scope.on:
		return scope.where(p)
	return Vector2.INF if cam.is_position_behind(p) else cam.unproject_position(p)


func _unhandled_key_input(e: InputEvent) -> void:
	if mode != "rifle" or not scene.walk.keyboard or not e.pressed or e.is_echo():
		return
	if (e as InputEventKey).physical_keycode == KEY_SPACE:
		zoom(not zoomed)
	elif e.is_action_pressed("attack"):
		fire()
	else:
		return
	get_viewport().set_input_as_handled()


func _draw() -> void:
	if scope and mode == "rifle" and not zoomed:      # Draft 42: there the scope will look
		D42Scope.cross(_draw_on, _draw_on.size / 2.0, target != null)
	for r: Dictionary in rings:
		var at: Vector3 = (r["at"] as Callable).call()
		var p := where(at)
		if p == Vector2.INF:
			continue
		var far := where(at - cam.basis.y * 0.62).distance_to(p)
		var big_ := maxf(far, e_("ring"))
		var c: Color = r.get("color", RED)
		var mid := cam.get_viewport().get_visible_rect().size / 2.0
		if scope and scope.on:
			if not scope.inside(p):
				continue
		elif zoomed and p.distance_to(mid) > mid.y * 0.9:      # (not outside the glass)
			continue
		_draw_on.draw_arc(p, big_, 0, TAU, 48, Color(0, 0, 0, 0.55), 13.0, true)
		_draw_on.draw_arc(p, big_, 0, TAU, 48, Color(c, 0.4), 5.0, true)
		_draw_on.draw_arc(p, big_, -PI / 2, -PI / 2 + TAU * clampf(r["k"], 0.01, 1.0), 48, c, 9.0, true)
