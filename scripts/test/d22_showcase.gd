class_name D22Showcase
extends Node
## The new gun moves to look at in peace, one after the other, again and again (testing only). In the palace
## test scene: button MOVES or the key M; or open scenes/test/gun_arena.tscn and press F6.
## Left: which move. Bottom: how fast, from which side; drag the mouse or a finger to go round them,
## the wheel to come nearer. TRY IT starts a real shoot-out near cover (then TAUNT, key E). BACK: the game.
## The moves themselves: D22Reload.MOVES, D22Rush.CLIPS and KILLS. Texts: [d22_test] show_*.

const AT := Vector3(0, 0, 40)
## Name, who, what: "r" reload (who, kind, his clip), "k" kill, "c" clip, "s" shots, "try" the real thing.
const SHOW := [
	["PLAYER RELOAD, STANDING", "r", "me", "player", "rush/fight"],
	["PLAYER RELOAD, CROUCHING", "r", "me", "player", "pal/low"],
	["PLAYER RIFLE RELOAD", "r", "me_rifle", "rifle", "rush/fight"],
	["GUARD / FRIEND: PISTOL", "r", "guard", "pistol", "pal/aim2"],
	["GUARD: PISTOL IN COVER", "r", "guard", "pistol", "pal/duck"],
	["GUARD: SUBMACHINE GUN", "r", "smg", "smg", "pal/aim2"],
	["SNIPER: NEW MAGAZINE", "r", "sniper", "rifle", "hg/alert"],
	["SNIPER: BOLT AFTER A SHOT", "r", "sniper", "bolt", "hg/alert"],
	["TAUNT", "c", "me", "rush/call"],
	["KILL 1: BY THE COLLAR", "k", "hip"],
	["KILL 2: GUN HAND CAUGHT", "k", "ward"],
	["KILL 3: DOWN TO THE FLOOR", "k", "throw"],
	["KILL 4: UNDER HIS GUN", "k", "chin"],
	["GUN FIGHT: STANDING", "c", "me", "rush/fight"],
	["GUN FIGHT: WALKING", "c", "me", "rush/fight_go"],
	["GUN FIGHT: RUNNING", "c", "me", "rush/rush"],
	["SHOOTING", "s"],
	["TRY IT: SHOOT-OUT", "try"],
]
const SPEEDS := [1.0, 0.5, 0.2]
const SIDES := {"LEFT": -90.0, "FRONT": -160.0, "RIGHT": 90.0, "BEHIND": 20.0}

var walk: D22Walk
var watch: D22Watch
var pistol: D22Pistol
var on := false
var now := 0
var round_ := 0          # how often the present one has been played (tests)
var _next := -1
var _speed := 0
var _yaw := -90.0
var _tilt := -6.0
var _far := 3.6
var _cam: Camera3D
var _light: OmniLight3D
var _ui: CanvasLayer
var _buttons: Array[Button] = []
var _speeds: Array[Button] = []
var _guard: D22Sentry
var _smg: D22Sentry
var _rifle: Node3D
var _was := {}
var _lamps := 0.0


func begin(w: D22Walk) -> void:
	walk = w
	watch = w.gun.watch
	pistol = w.gun


func toggle() -> void:
	if on:
		close()
	else:
		open()


func open() -> void:
	if on or pistol == null or walk.busy or walk.scoped or watch.arena or watch.shootout or pistol.lesson or watch.sniper.carrying:
		return
	on = true
	if not pistol.has:
		pistol.take(false)
	D22Reload.of(walk.rig).stop()
	_was = {"at": walk.at, "yaw": walk.yaw, "blind": watch.blind, "free": pistol.free}
	walk.cover.leave()
	pistol.drop_all()
	walk.put(AT, 0.0)
	walk.busy = true
	walk.filmed = true
	walk.ui.visible = false
	watch.blind = true
	pistol.free = true
	pistol.set_process(false)
	for g in watch.guards:
		if g == watch.sniper.man or not g.alive() or g.held:
			continue
		var fast := D22Reload._f("smg_every") > 0.0 and g.number % int(D22Reload._f("smg_every")) == 0
		if fast:
			_smg = g
		else:
			_guard = g
	for g: D22Sentry in [_guard, _smg]:
		g.held = true
		if g.rig == null:
			g.make()
		D22Rush.give(g.rig)
	_cam = Camera3D.new()
	_cam.fov = 40.0
	add_child(_cam)
	_cam.make_current()
	_light = OmniLight3D.new()
	_light.light_energy = 2.2
	_light.omni_range = 9.0
	add_child(_light)
	_make_ui()
	_run()


func close() -> void:
	if not on:
		return
	on = false
	_end_move()
	Engine.time_scale = 1.0
	_ui.queue_free()
	_cam.queue_free()
	_light.queue_free()
	for g: D22Sentry in [_guard, _smg]:
		_away(g)
		g.reset()
	pistol.set_process(true)
	pistol.free = _was["free"]
	watch.blind = _was["blind"]
	walk.cam.make_current()
	walk.filmed = false
	walk.ui.visible = true
	walk.rig.visible = true
	walk.rig.anim.speed_scale = 1.0
	walk.put(_was["at"], _was["yaw"])
	walk._after()


func pick(i: int) -> void:
	if SHOW[i][1] == "try":
		_try_it()
		return
	_next = i
	D22Reload.of(walk.rig).stop()
	for g: D22Sentry in [_guard, _smg]:
		D22Reload.of(g.rig).stop()


func _try_it() -> void:
	close()
	var r := walk.palace.routes
	for q: Vector3 in [Vector3(8, 0, 30), Vector3(-8, 0, 30), Vector3(4, 0, 36), Vector3(0, 0, 26), AT]:
		walk.put(r.place(0, r.cell(0, q, 9)), 0.0)
		if D22Shootout.cover_near(watch, 4.0):
			break
	var list := watch.nearest(walk.at, 40.0)
	if list.is_empty():
		return
	watch.blind = false
	var was := D22Shootout.always
	D22Shootout.always = true
	pistol.spare = maxi(pistol.spare, 16)
	watch.spotted(list[0])
	D22Shootout.always = was


# --- one move after the other -------------------------------------------------------------------------------------------

func _wait(s: float) -> void:
	var t := 0.0
	while t < s and on and _next < 0:
		await get_tree().process_frame
		t += get_process_delta_time()


func _run() -> void:
	while on:
		if _next >= 0:
			now = _next
			_next = -1
			round_ = 0
		for i in _buttons.size():
			_buttons[i].modulate = Color(1.0, 0.85, 0.3) if i == now else Color.WHITE
		var e: Array = SHOW[now]
		Engine.time_scale = SPEEDS[_speed]
		_place(e)
		match e[1]:
			"r":
				await _reload(e)
			"k":
				await _kill(e[2])
			"c":
				_clip(walk.rig, e[3])
				await _wait(1.3 if e[3] == "rush/call" else 2.8)
			"s":
				_clip(walk.rig, "pal/one2")
				await _wait(0.5)
				for i in 3:
					if on and _next < 0:
						pistol._fire({"kind": "wall"}, walk.at + Vector3.UP * 1.4, Vector3.FORWARD)
					await _wait(0.4)
		round_ += 1
		if on:
			_end_move()


func _end_move() -> void:
	for r: D4Rig in [walk.rig, _guard.rig, _smg.rig]:
		if r:
			D22Reload.of(r).stop()
			D22Reload.of(r).let_go()
	if is_instance_valid(_rifle):
		_rifle.get_parent().remove_child(_rifle)
		_rifle.queue_free()
		for r: D4Rig in [walk.rig, _guard.rig]:
			(r.find_child("Pistol", true, false) as Node3D).visible = true


func _clip(r: D4Rig, clip: String) -> void:
	r.anim.speed_scale = 1.0
	r.play(clip)


func _away(g: D22Sentry) -> void:
	g.position = AT + Vector3(0, 0, 60)
	g.visible = false


func _bring(g: D22Sentry, p: Vector3) -> void:
	if not g.alive():
		g.reset()
		g.held = true
	g.position = p
	g.level = 0
	g.rotation.y = 0.0
	g.visible = true
	g.show_him(true)
	g._icon.visible = false
	g.stun = 0.0
	(g.rig.find_child("Pistol", true, false) as Node3D).visible = true
	D22Hands.give(g.rig)
	if g == _smg:
		D22Hands.pose(g.rig, 0, "cup")
	D22Doings.hold(g.rig, "")


func _place(e: Array) -> void:
	var me: bool = e[1] != "r" or str(e[2]).begins_with("me")
	walk.at = AT
	walk.rig.position = AT
	walk.rig.rotation.y = 0.0
	walk.facing = Vector3.FORWARD
	walk.rig.visible = me
	pistol._gun.visible = true
	_away(_guard)
	_away(_smg)
	if e[1] == "k":
		walk.at = AT + Vector3(0, 0, 1.2)
		walk.rig.position = walk.at
		_bring(_guard, AT - Vector3(0, 0, 0.45))
	elif e[1] == "r" and not me:
		_bring(_smg if e[2] == "smg" else _guard, AT)


func _reload(e: Array) -> void:
	var rig: D4Rig = walk.rig if str(e[2]).begins_with("me") else (_smg if e[2] == "smg" else _guard).rig
	var gun := rig.find_child("Pistol", true, false) as MeshInstance3D
	if e[2] in ["sniper", "me_rifle"]:
		gun.visible = false
		D22Sniper.give_rifle(rig)
		gun = rig.find_child("Rifle", true, false) as MeshInstance3D
		_rifle = gun
	_clip(rig, e[4])
	await _wait(0.5)
	if not on or _next >= 0:
		return
	var re := D22Reload.of(rig)
	re.start(e[3], gun, D22Reload._f("rifle_quick" if e[2] == "me_rifle" else e[3]))
	while re.on and on and _next < 0:
		await get_tree().process_frame
	await _wait(0.6)


func _kill(how: String) -> void:
	_clip(walk.rig, "rush/fight")
	_clip(_guard.rig, "pal/aim2")
	await _wait(0.6)
	if not on or _next >= 0:
		return
	await pistol.rush.kill(_guard, how)
	if on:
		_clip(walk.rig, "rush/fight")
	await _wait(1.2)


# --- camera and buttons -----------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if not on:
		return
	var real := delta / maxf(Engine.time_scale, 0.05)
	pistol.recoil.step(real)
	pistol._wait = 0.0
	_lamps += real
	if _lamps > 0.1:
		walk.palace.step_lights(AT, _lamps)
		_lamps = 0.0
	var mid := AT + Vector3.UP * 1.0
	var b := Basis.from_euler(Vector3(deg_to_rad(_tilt), deg_to_rad(_yaw), 0))
	_cam.position = mid + b.z * _far
	_cam.basis = b
	_cam.h_offset = -0.5
	_light.position = mid + b.z * 3.0 + b.x * 1.2 + Vector3.UP * 1.6


func _button(text: String, size: Vector2, what: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = size
	b.add_theme_font_size_override("font_size", 20)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT if size.x > 300 else HORIZONTAL_ALIGNMENT_CENTER
	b.pressed.connect(what)
	return b


func _make_ui() -> void:
	_buttons.clear()
	_speeds.clear()
	_ui = CanvasLayer.new()
	_ui.layer = 39
	add_child(_ui)
	var back := Control.new()  # takes the dragging
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.gui_input.connect(_drag)
	_ui.add_child(back)
	var list := VBoxContainer.new()
	list.position = Vector2(24, 20)
	list.add_theme_constant_override("separation", 6)
	_ui.add_child(list)
	for i in SHOW.size():
		var b := _button(SHOW[i][0], Vector2(370, 50), pick.bind(i))
		list.add_child(b)
		_buttons.append(b)
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	row.offset_right = -24
	row.offset_bottom = -24
	row.add_theme_constant_override("separation", 10)
	_ui.add_child(row)
	for i in SPEEDS.size():
		var b := _button("%d %%" % int(SPEEDS[i] * 100), Vector2(100, 64), func() -> void: _pace(i))
		row.add_child(b)
		_speeds.append(b)
	for k: String in SIDES:
		row.add_child(_button(k, Vector2(120, 64), func() -> void:
			_yaw = SIDES[k]
			_tilt = -6.0))
	row.add_child(_button("BACK", Vector2(140, 64), close))
	_pace(_speed)


func _pace(i: int) -> void:
	_speed = i
	Engine.time_scale = SPEEDS[i]
	for n in _speeds.size():
		_speeds[n].modulate = Color(1.0, 0.85, 0.3) if n == i else Color.WHITE


func _drag(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_yaw -= event.relative.x * 0.3
		_tilt = clampf(_tilt - event.relative.y * 0.2, -50.0, 12.0)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_far = maxf(_far - 0.3, 1.4)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_far = minf(_far + 0.3, 7.0)
