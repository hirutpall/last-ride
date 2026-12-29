class_name D21Hangar
extends Node3D
## Draft 21: THE HANGAR ([d21_hangar], [d21_guards], [d21_lines]). After the Mafia Boss has
## taken everybody (D20Capture, D19Blockade._end): Player 1 wakes up tied to a chair.
##   wake   the boss speaks and leaves
##   rope   taps while the guard looks away
##   sneak  past the guards to the man with the key (D21Guard, D21Place)
##   key    he has it: to the cage
##   door   the four are free: to the switch of the big door
##   lorry  the door opens, everybody comes: run to the lorry
##   ride   out of the hangar; black; `finished`
##   caught hands up; RETRY from `safe` (the last of these stages)
## No physics. Everybody is a child of this node; places are its own (D21Place).
## Standalone: scenes/test/hangar.tscn (F6).

signal finished
signal stage_changed(stage: String)

const ROUNDS := [  # [[place, seconds there, he looks towards], ...]; the first watches the chair
	[[Vector3(-11.2, 0, 8.4), 1.7, Vector3(-1, 0, 0)], [Vector3(-10.6, 0, 6.2), 0.7, Vector3(1, 0, -0.2)], [Vector3(-10.9, 0, 8.6), 0.8, Vector3(1, 0, 0.3)]],
	[[Vector3(-12.6, 0, 0.6), 2.0, Vector3(0, 0, -1)], [Vector3(-4.2, 0, 0.6), 1.2, Vector3(1, 0, 0)], [Vector3(-3.6, 0, 4.2), 2.0, Vector3(-1, 0, 0.1)]],
	[[Vector3(-5.8, 0, -4.2), 2.2, Vector3(-1, 0, -0.3)], [Vector3(2.6, 0, -4.2), 1.4, Vector3(0, 0, 1)], [Vector3(2.6, 0, 0.8), 2.0, Vector3(1, 0, 0.6)]],
	[[Vector3(8.6, 0, -8.6), 2.6, Vector3(0, 0, -1)], [Vector3(8.4, 0, -4.0), 1.6, Vector3(-1, 0, 0)], [Vector3(14.4, 0, -4.2), 1.8, Vector3(0, 0, 1)]],
	[[Vector3(5.0, 0, 3.0), 1.8, Vector3(0, 0, -1)], [Vector3(12.0, 0, 3.9), 0.6, Vector3(1, 0, 0)], [Vector3(15.6, 0, 6.4), 2.4, Vector3(-1, 0, -0.2)]],
	[[Vector3(-10.4, 0, -10.4), 3.0, Vector3(-1, 0, 0)], [Vector3(-10.4, 0, -4.6), 1.6, Vector3(0, 0, 1)], [Vector3(-13.4, 0, -4.6), 1.2, Vector3(-1, 0, 0.4)]],
]
const CAGE_MAN := 5
const CAGE_ROUND := [[Vector3(-10.4, 0, -4.6), 1.6, Vector3(0, 0, 1)], [Vector3(-13.4, 0, -4.6), 1.6, Vector3(0.3, 0, 1)]]
const KEY_MAN := 3
const CAGED := [Vector3(-14.0, 0, -11.4), Vector3(-15.6, 0, -11.8), Vector3(-16.7, 0, -10.4), Vector3(-15.2, 0, -9.3)]
const CAGED_LOOK := [Vector3(1, 0, 0.5), Vector3(0.6, 0, 1), Vector3(1, 0, 0), Vector3(1, 0, -0.3)]
const SAFE := {"rope": D21Place.CHAIR, "sneak": Vector3(-14.7, 0, 11.3), "key": Vector3(-14.7, 0, 11.3), "door": Vector3(-11.4, 0, -11.6)}

var place: D21Place
var rig: D4Rig
var friends: Array[D4Rig] = []
var guards: Array[D21Guard] = []
var boss: D4Rig
var men: Array[D4Rig] = []
var stage := ""
var safe := ""
var at := D21Place.CHAIR
var running := false
var busy := false  # an action plays: he cannot walk
var rope := 0.0
var has_key := false
var tries := 0
## For tests and touch: like the stick (x right, y down).
var stick := Vector2.ZERO
var keyboard := true
var cam: Camera3D

var _look := 0.0  # the camera's turn
var _facing := Vector3(1, 0, 0)
var _speed := 0.0
var _toss_wait := 0.0
var _noise := 0.0
var _shot := Callable()
var _shot_t := 0.0
var _shake := 0.0
var _friend_way: Array = []
var _ui: CanvasLayer
var _touch: TouchControls
var _goal: Label
var _hint: Label
var _bar: ColorRect
var _bar_back: ColorRect
var _act: TouchButton
var _act_text: Label
var _run: TouchButton
var _toss: TouchButton
var _dark: ColorRect
var _lids: Array[ColorRect] = []
var _films: Array[ColorRect] = []
var _box: D18Box
var _end_box: Control
var _ropes: Array[Node3D] = []
var _hid: Array = []
var _last_us := 0
var _asked := ""
var _bolt: MeshInstance3D
var _built := false


static func on() -> bool:
	return Config.has_value("d21_hangar", "enabled") and bool(Config.value("d21_hangar", "enabled"))


static func _f(key: String) -> float:
	return float(Config.value("d21_hangar", key))


static func _s(key: String) -> String:
	return str(Config.value("d21_hangar", key))


# --- making it ----------------------------------------------------------------------------------------------------

## Hides `others` (the city), makes everything, begins.
func begin(others: Array = []) -> void:
	_last_us = Time.get_ticks_usec()
	_build_ui()
	_dark.color = Color.BLACK
	var scene := get_tree().current_scene
	for n: Variant in others + [scene.get_node_or_null("Sun")]:
		if n is Node3D and is_instance_valid(n) and (n as Node3D).visible:
			(n as Node3D).visible = false
			_hid.append(n)
	D17GameSpeed.reset()
	place = D21Place.new()
	add_child(place)
	place.build()
	cam = Camera3D.new()
	cam.environment = _air()
	cam.near = 0.05
	cam.far = 90.0
	add_child(cam)
	cam.make_current()
	await get_tree().process_frame
	rig = D4Rig.new()
	rig.setup(HumanoidRig.Look.PLAYER, Config.value("humanoid", "player_shirt_color"), false, Config.value("humanoid", "player_trouser_color"))
	add_child(rig)
	D18Suit.wear(rig)
	D21Moves.give(rig)
	D35Moves.give(rig)
	_give_cap(rig)
	for i in 4:
		var f := D4Rig.new()
		f.setup(HumanoidRig.Look.PLAYER, (Config.value("d18_opening", "friend_shirts") as Array)[i], false, (Config.value("d18_opening", "friend_trousers") as Array)[i])
		add_child(f)
		D18Suit.friend(f, i)
		D21Moves.give(f)
		_give_cap(f)
		friends.append(f)
		await get_tree().process_frame
	for i in ROUNDS.size():
		var g := D21Guard.new()
		add_child(g)
		g.setup(self, i, ROUNDS[i], i == KEY_MAN)
		g.spotted.connect(_caught)
		guards.append(g)
		await get_tree().process_frame
	boss = D20Capture.golden_boss()
	add_child(boss)
	_give_cap(boss)
	for i in 2:
		var m := D20Capture.hitman(i + 7)
		add_child(m)
		D20Capture._give_pistol(m)
		_give_cap(m)
		men.append(m)
	_built = true
	print("[D21Hangar] built (d21_hangar.gd begin; [d21_hangar])")
	_sit_friends()
	_wake()


## The clips of D20Capture: hands up, aim, the boss.
func _give_cap(r: D4Rig) -> void:
	var c := D20Capture.new()
	c._give(r)
	c.free()


func _air() -> Environment:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.012, 0.016, 0.028)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.42, 0.52, 0.78)
	e.ambient_light_energy = _f("ambient")
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	if not D19Detail.low():
		e.glow_enabled = true
		e.glow_intensity = 0.5
	D39Grade.look(e, "hangar")
	return e


func _sit_friends() -> void:
	for i in 4:
		friends[i].visible = true
		friends[i].position = CAGED[i]
		_turn(friends[i], CAGED_LOOK[i])
		friends[i].play("hg/wait", 0.7 + 0.1 * i, 0.3 * i)


func _exit_tree() -> void:
	D17GameSpeed.clear("d21")
	for n: Variant in _hid:
		if is_instance_valid(n):
			(n as Node3D).visible = true


func _turn(who: Node3D, way: Vector3, share := 1.0) -> void:
	who.rotation.y = lerp_angle(who.rotation.y, atan2(-way.x, -way.z), share)


func _set_stage(s: String) -> void:
	stage = s
	stage_changed.emit(s)
	var goals: Dictionary = Config.value("d21_hangar", "goals")
	_goal.text = str(goals.get(s, ""))
	var play := s in ["rope", "sneak", "key", "door", "lorry"]
	for c: Control in [_touch, _act, _run, _toss, _goal, _hint]:
		c.visible = play
	if s == "rope":
		_touch.visible = false
		_run.visible = false
		_toss.visible = false
	_bar_back.visible = s == "rope"
	for b in _films:
		b.visible = s in ["wake", "ride"]
	if s in ["rope", "sneak", "key", "door"]:
		safe = s
	print("[D21Hangar] stage %s (d21_hangar.gd)" % s)


# --- 1: waking up -----------------------------------------------------------------------------------------------------

func _line(key: String) -> void:
	var l: Array = Config.value("d21_lines", key)
	_box.say(str(l[0]), str(l[1]), float(l[2]))
	await _box.done


func _wake() -> void:
	_set_stage("wake")
	at = D21Place.CHAIR
	rig.position = at
	_turn(rig, Vector3(1, 0, 0))
	rig.play("hg/out", 1.0, 0.0)
	_tie(true)
	boss.visible = true
	boss.position = Vector3(-12.3, 0, 8.4)
	_turn(boss, Vector3(-1, 0, 0))
	boss.play("cap/stand", 1.0, 0.0)
	for i in 2:
		men[i].visible = true
		men[i].position = Vector3(-11.4, 0, 7.2 + i * 2.3)
		_turn(men[i], Vector3(-1, 0, 0.12 - 0.24 * i))
		men[i].play("cap/aim", 1.0, 0.5)
	for g in guards:
		g.set_process(false)
		g.visible = g.number > 0
	# Through his eyes: the lids open twice.
	rig.visible = false
	_film(func(t: float) -> Array:
		var wake := smoothstep(0.0, 3.0, t)
		return [Vector3(-14.25, 1.12 + 0.02 * sin(t * 1.3), 8.4), Vector3(-12.3, lerpf(0.5, 1.5, wake), 8.4 + 0.25 * sin(t * 0.8) * (1.0 - wake)), 58.0, 12.0 * (1.0 - wake)])
	_dark.color = Color(0, 0, 0, 0)
	_lid(1.0)
	AudioCues.play("intro_drone")
	AudioCues.play("intro_heartbeat")
	await _pass(1.0)
	await _lid_to(0.55, 0.5)
	await _lid_to(1.0, 0.25)
	await _pass(0.35)
	AudioCues.play("intro_heartbeat")
	await _lid_to(0.0, 0.9)
	if stage != "wake":
		return
	await _line("boss_1")
	if stage != "wake":
		return
	rig.visible = true
	rig.play("hg/wakes", 1.0, 0.0)
	_film(func(t: float) -> Array:  # past the boss's arm on Player 1
		return [Vector3(-10.8 - t * 0.05, 1.72, 7.7), Vector3(-14.2, 0.95, 8.55), 36.0, -4.0])
	await _line("boss_2")
	if stage != "wake":
		return
	_film(func(t: float) -> Array:
		return [Vector3(-13.05, 1.0 + t * 0.015, 8.95), Vector3(-14.3, 1.12, 8.4), 40.0, 5.0])
	await _line("you_1")
	if stage != "wake":
		return
	boss.play("cap/order", 0.0, 0.5)
	_film(func(t: float) -> Array:
		return [Vector3(-14.3, 1.05, 9.5 - t * 0.04), Vector3(-12.3, 1.42, 8.4), 44.0, 6.0])
	await _line("boss_3")
	if stage != "wake":
		return
	boss.play("cap/order", 1.0, 0.3)
	await _line("boss_4")
	if stage != "wake":
		return
	# They leave.
	var t0 := 0.0
	boss.play("cap/stroll")
	for m in men:
		m.play("hg/round" if m.anim.has_animation("hg/round") else "cap/stand")
	_film(func(t: float) -> Array:
		return [Vector3(-15.6, 1.5 + t * 0.12, 10.6), Vector3(-12.0 + t * 0.5, 1.1, 8.0), 55.0, 3.0])
	while t0 < 2.6 and stage == "wake":
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t0 += dt
		boss.position.x += 1.05 * dt
		_turn(boss, Vector3(1, 0, 0), 1.0 - exp(-6.0 * dt))
		for i in 2:
			men[i].position.x += 1.2 * dt
			_turn(men[i], Vector3(1, 0, 0), 1.0 - exp(-6.0 * dt))
	if stage != "wake":
		return
	await _fade(1.0, 0.35)
	if stage == "wake":
		_start_from("rope")
		_fade(0.0, 0.5)


## Rope round his chest and the back of the chair.
func _tie(yes: bool) -> void:
	for r in _ropes:
		r.queue_free()
	_ropes.clear()
	if not yes:
		return
	for i in 3:
		var t := TorusMesh.new()
		t.inner_radius = 0.215
		t.outer_radius = 0.245
		t.rings = 20
		t.ring_segments = 6
		var m := MeshInstance3D.new()
		m.mesh = t
		m.material_override = place._mats["rope"]
		m.scale = Vector3(1.0, 1.0, 0.86)
		m.position = D21Place.CHAIR + Vector3(0.0, 0.82 + i * 0.08, 0)
		m.rotation = Vector3(0.05 * (i - 1), PI / 2.0, 0.06)
		add_child(m)
		_ropes.append(m)


## Everybody at his place for stage `s` (new, or after CAUGHT).
func _start_from(s: String) -> void:
	busy = false
	running = false
	rope = 0.0
	_shot = Callable()
	_lid(0.0)
	boss.visible = false
	for m in men:
		m.visible = false
	place.open_door(0.0)
	place.lorry.position = D21Place.LORRY
	for g in guards:
		g.visible = true
		if g.mode != D21Guard.Mode.DOWN:
			g.new_round(CAGE_ROUND if s == "door" and g.number == CAGE_MAN else ROUNDS[g.number])
			for k in 3:  # nobody begins with him in his light
				g.reset(k)
				if s == "rope" or not g.in_sight(SAFE[s], 1.0):
					break
	at = SAFE[s]
	rig.visible = true
	rig.position = at
	_facing = Vector3(1, 0, 0)
	_turn(rig, _facing)
	if s == "rope":
		rig.play("hg/tied", 1.0, 0.0)
		_tie(true)
	else:
		_tie(false)
		rig.play("hg/wait", 1.0, 0.0)
	if s in ["rope", "sneak", "key"]:
		place.close_cage()
		_sit_friends()
	else:
		_free_friends(false)
	_set_stage(s)
	_say_hint({"rope": "hint_rope", "sneak": "hint_sneak", "key": "hint_key", "door": "hint_door"}[s])


# --- every frame ----------------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not _built:
		return
	match stage:
		"rope":
			_step_rope(delta)
		"sneak", "key", "door", "lorry":
			_step_walk(delta)
			_step_friends(delta)
			if stage == "lorry":
				_step_lorry(delta)
	if stage in ["rope", "sneak", "key", "door", "lorry"]:
		for g in guards:
			g.step(delta)
			if not (stage in ["rope", "sneak", "key", "door", "lorry"]):
				break
		_choose_action()


func _process(_delta: float) -> void:
	if cam == null:
		return
	var now := Time.get_ticks_usec()
	var real := clampf((now - _last_us) / 1000000.0, 0.0, 0.1)
	_last_us = now
	_step_camera(real)
	place.shades.visible = _shot.is_valid()
	if stage in ["sneak", "key", "door", "lorry"]:  # nothing over a close look
		for c: Control in [_touch, _act, _run, _toss, _hint]:
			c.visible = not _shot.is_valid()


func can_be_seen() -> bool:
	return stage in ["sneak", "key", "door"]


## How high a thing must be to hide him: bent down a crate is enough.
func cover_needed() -> float:
	return 1.7 if running else 1.0


func _wish() -> Vector3:
	var v := stick
	if v == Vector2.ZERO and _touch:
		v = _touch.move_vector
	if v == Vector2.ZERO and keyboard:
		v = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	return Vector3(v.x, 0, v.y).rotated(Vector3.UP, _look).limit_length(1.0)


func _step_walk(delta: float) -> void:
	_toss_wait = maxf(_toss_wait - delta, 0.0)
	_toss.modulate.a = 0.35 if _toss_wait > 0.0 else 1.0
	if busy:
		return
	var way := _wish()
	var pushed := D28Stick.push(way.length()) if _touch and _touch.move_vector != Vector2.ZERO else 0.0   # (Draft 28: right through = he runs)
	running = (_run.held or (keyboard and Input.is_action_pressed("dodge")) or _asked == "run" or stage == "lorry" or pushed > D28Stick.JOG) and way.length() > 0.2
	var speed := (_f("run") if running else _f("sneak")) * way.length()
	if pushed > 0.0 and pushed < 1.0 and running and not _run.held:
		speed = lerpf(_f("sneak"), _f("run"), pushed)
	_speed = move_toward(_speed, speed, delta * 22.0)
	if way.length() > 0.12:
		_facing = _facing.slerp(way.normalized(), 1.0 - exp(-14.0 * delta)) if _facing.dot(way.normalized()) > -0.98 else way.normalized()
		_facing = Vector3(_facing.x, 0, _facing.z).normalized()
		at = place.push_out(at + way.normalized() * _speed * delta, _f("wide"))
		if D28Solid.on("people"):  # Draft 28: not through the guards
			var room := _f("wide") + D28Solid.f("wide")
			for g in guards:
				var off := (at - g.position) * Vector3(1, 0, 1)
				if g.mode != D21Guard.Mode.DOWN and not g.held and g.visible and off.length() < room and off.length() > 0.01:
					at = place.push_out(g.position + off.normalized() * room + Vector3(0, at.y - g.position.y, 0), _f("wide"))
		var clip := D35Moves.jog() if running else "hg/sneak"
		if rig.current() != clip:
			rig.play(clip)
		rig.anim.speed_scale = maxf(_speed / (D35Moves.jog_pace() if running else float(D21Moves.PACE["sneak"])), 0.35)
		_noise -= _speed * delta
		if running and _noise <= 0.0:
			_noise = 1.1
			AudioCues.play("footstep", randf_range(0.95, 1.1))
			if stage != "lorry":
				for g in guards:
					g.hear(at, _f("run_heard"))
	else:
		_speed = 0.0
		rig.anim.speed_scale = 1.0
		if rig.current() != "hg/wait":
			rig.play("hg/wait")
	rig.position = at
	_turn(rig, _facing)


# --- 2: the rope --------------------------------------------------------------------------------------------------------------

func _looked_at() -> bool:
	var g := guards[0]
	return g.mode != D21Guard.Mode.DOWN and g.ahead().dot((at - g.position).normalized()) > 0.35


func _step_rope(delta: float) -> void:
	rope = maxf(rope - delta * _f("rope_back"), 0.0)
	_bar.size.x = (_bar_back.size.x - 6.0) * rope
	var watched := _looked_at()
	_bar.color = Color(0.9, 0.2, 0.12) if watched else Color(0.3, 0.8, 0.35)
	_hint.text = _s("hint_rope_no" if watched else "hint_rope")
	if rig.current() == "":
		rig.play("hg/tied")


func _tap_rope() -> void:
	if busy:
		return
	rig.play("hg/strain", 1.3, 0.0)
	AudioCues.play("hit_cloth", randf_range(1.2, 1.5))
	if _looked_at():
		rope = 0.0
		var g := guards[0]
		D16Bubble.say(self, g.rig, str((Config.value("d21_lines", "still") as Array)[0]), str((Config.value("d21_lines", "still") as Array)[1]), 1.6)
		AudioCues.play("driver_mumble", 0.8)
		busy = true
		await _pass(1.0)
		busy = false
		return
	rope += 1.0 / _f("rope_taps")
	if rope >= 1.0:
		busy = true
		_tie(false)
		AudioCues.play("fin_grab")
		_bar_back.visible = false
		rig.play("hg/free", 1.0, 0.0)
		await _pass(0.55)
		if stage != "rope":
			return
		var tw := create_tween()
		tw.tween_property(self, "at", SAFE["sneak"], 0.5)
		tw.parallel().tween_property(rig, "position", SAFE["sneak"], 0.5)
		await _pass(0.75)
		if stage != "rope":
			return
		busy = false
		_set_stage("sneak")
		_say_hint("hint_sneak")


# --- the one action button --------------------------------------------------------------------------------------------------------

## What F / the red button does here: "", tap, down, cage, switch.
func action() -> String:
	if stage == "rope":
		return "tap"
	if busy:
		return ""
	if _victim():
		return "down"
	if stage == "key" and at.distance_to(D21Place.CAGE_DOOR + Vector3(0.6, 0, 0)) < 1.3:
		return "cage"
	if stage == "door" and at.distance_to(D21Place.SWITCH) < 1.7:
		return "switch"
	return ""


func _victim() -> D21Guard:
	if stage == "lorry":
		return null
	for g in guards:
		if g.mode == D21Guard.Mode.DOWN or g.held:
			continue
		var to := at - g.position
		to.y = 0.0
		if to.length() < _f("grab_reach") and g.ahead().dot(to.normalized()) < 0.25 and place.sees(at, g.position, 0.5):
			return g
	return null


func _choose_action() -> void:
	var a := action()
	_act.modulate.a = 1.0 if a != "" else 0.3
	_act_text.text = _s("do_" + a) if a != "" else _s("do_none")


func act() -> void:
	match action():
		"tap":
			_tap_rope()
		"down":
			_take_down(_victim())
		"cage":
			_open_cage()
		"switch":
			_open_big_door()


## The arm round the neck, from behind.
func _take_down(g: D21Guard) -> void:
	busy = true
	running = false
	g.held = true
	g._icon.visible = false
	if g._key:
		g._key.visible = false
	g.hide_sight()
	var way := g.ahead()
	_facing = way
	rig.anim.speed_scale = 1.0
	var tw := create_tween()
	tw.tween_property(self, "at", place.push_out(g.position - way * 0.4, 0.2), 0.14)
	tw.parallel().tween_property(rig, "position", g.position - way * 0.4, 0.14)
	tw.parallel().tween_method(func(k: float) -> void: _turn(rig, way, k), 0.3, 1.0, 0.14)
	AudioCues.play("dash_whoosh", 1.2)
	rig.play("hg/choke", 1.0, 0.0)
	g.rig.play("hg/choked", 1.0, 0.0)
	var side := way.cross(Vector3.UP) * (1.0 if randf() < 0.5 else -1.0)
	var mid := g.position
	if place.clear(mid + side * 2.2 + way * 1.4, 0.2):  # a close look, if there is room for the camera
		_film(func(t: float) -> Array:
			return [mid + side * (2.1 - t * 0.12) + way * (1.4 - t * 0.2) + Vector3.UP * 1.25, mid + Vector3.UP * (1.35 - 0.3 * smoothstep(1.4, 2.2, t)), 46.0, 5.0])
	await _pass(0.16)
	AudioCues.play("fin_grab")
	await _pass(0.4)
	AudioCues.play("grab_grunt", 0.75)
	await _pass(1.45)
	AudioCues.play("knockdown", 0.6)
	await _pass(0.5)
	g.put_down()
	g.rig.play("hg/asleep")
	if stage == "caught":
		return
	_shot = Callable()
	busy = false
	at = place.push_out(at, _f("wide"))
	if g.has_key and stage == "sneak":
		has_key = true
		AudioCues.play("level_sting")
		_set_stage("key")
		_say_hint("hint_key")


func throw_bolt() -> void:
	if busy or _toss_wait > 0.0 or not stage in ["sneak", "key", "door"]:
		return
	_toss_wait = _f("bolt_wait")
	busy = true
	rig.anim.speed_scale = 1.0
	rig.play("hg/toss", 1.0, 0.0)
	await _pass(0.28)
	if not stage in ["sneak", "key", "door"]:
		return
	var from := at + Vector3.UP * 1.3
	var to := at + _facing * _f("bolt_far")
	to = at + _facing * _f("bolt_far") * maxf(place.reach(at, to, 1.7) - 0.05, 0.1)
	to.x = clampf(to.x, -17.6, 17.6)
	to.z = clampf(to.z, -12.6, 12.6)
	AudioCues.play("dash_whoosh", 1.6)
	if _bolt == null:
		_bolt = MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.03
		c.bottom_radius = 0.03
		c.height = 0.12
		c.radial_segments = 6
		_bolt.mesh = c
		_bolt.material_override = place._mats["steel"]
		add_child(_bolt)
	_bolt.visible = true
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		_bolt.position = from.lerp(to + Vector3.UP * 0.04, k) + Vector3.UP * sin(PI * k) * 1.0
		_bolt.rotation = Vector3(k * 20.0, k * 9.0, 0), 0.0, 1.0, 0.5)
	await _pass(0.3)
	busy = false
	await _pass(0.2)
	AudioCues.play("blade_catch", 1.5)
	AudioCues.play("stick_take", 1.7)
	_ring_at(to)
	for g in guards:
		g.hear(to, _f("bolt_heard"))


## A ring on the floor: how far it is heard.
func _ring_at(p: Vector3) -> void:
	var t := TorusMesh.new()
	t.inner_radius = 0.96
	t.outer_radius = 1.0
	t.rings = 40
	t.ring_segments = 3
	var m := MeshInstance3D.new()
	m.mesh = t
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.9, 0.5, 0.7)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.position = p + Vector3.UP * 0.05
	m.scale = Vector3(0.2, 0.2, 0.2)
	var tw := create_tween()
	tw.tween_property(m, "scale", Vector3(_f("bolt_heard"), 0.2, _f("bolt_heard")), 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.6)
	tw.tween_callback(m.queue_free)


# --- the friends --------------------------------------------------------------------------------------------------------------------

func _open_cage() -> void:
	busy = true
	_facing = Vector3(-1, 0, 0)
	_turn(rig, _facing)
	rig.anim.speed_scale = 1.0
	rig.play("hg/use", 1.0, 0.0)
	await _pass(0.6)
	if stage != "key":
		return
	AudioCues.play("blade_take", 0.8)
	place.open_cage()
	AudioCues.play("shop_door")
	await _pass(0.5)
	if stage != "key":
		return
	busy = false
	_free_friends(true)
	guards[CAGE_MAN].new_round(CAGE_ROUND)
	_set_stage("door")
	_say_hint("hint_door")
	var l: Array = Config.value("d21_lines", "arjun")
	D16Bubble.say(self, friends[0], str(l[0]), str(l[1]), float(l[2]))
	AudioCues.play("level_sting")


## They come out and wait bent down beside the cage, out of the guards' sight.
func _free_friends(walking: bool) -> void:
	if not walking:
		place.open_cage()
	_friend_way.clear()
	for i in 4:
		var spot := Vector3(-13.4 - i * 1.05, 0, -7.3 + 0.35 * (i % 2))
		friends[i].visible = true
		if walking:
			var points: Array[Vector3] = [D21Place.CAGE_DOOR + Vector3(0.9, 0, 0)]
			points.append_array(place.way(points[0], spot))
			_friend_way.append([friends[i], points, 0.5 * i, _f("sneak") * 1.1, "sneak"])
		else:
			friends[i].position = spot
			_turn(friends[i], Vector3(1, 0, 0.2))
			friends[i].anim.speed_scale = 1.0
			friends[i].play("hg/wait", 1.0, 0.2 * i)


func _step_friends(delta: float) -> void:
	for e: Array in _friend_way.duplicate():
		var f: D4Rig = e[0]
		e[2] -= delta
		if e[2] > 0.0:
			continue
		var points: Array = e[1]
		if points.is_empty():
			_friend_way.erase(e)
			f.anim.speed_scale = 1.0
			f.play("hg/wait")
			continue
		var to: Vector3 = points[0] - f.position
		to.y = 0.0
		if to.length() < float(e[3]) * delta + 0.02:
			points.pop_front()
			continue
		f.position += to.normalized() * float(e[3]) * delta
		_turn(f, to, 1.0 - exp(-12.0 * delta))
		if f.current() != "hg/" + str(e[4]):
			f.play("hg/" + str(e[4]))
			f.anim.speed_scale = float(e[3]) / float(D21Moves.PACE[e[4]])


# --- 6 and 7: the big door, the lorry ---------------------------------------------------------------------------------------------------

func _open_big_door() -> void:
	busy = true
	_facing = Vector3(1, 0, 0)
	_turn(rig, _facing)
	rig.anim.speed_scale = 1.0
	rig.play("hg/use", 1.0, 0.0)
	await _pass(0.45)
	if stage != "door":
		return
	AudioCues.play("choice_tick", 0.6)
	AudioCues.play("sc_scrape", 0.6)
	AudioCues.play("heavy_warning", 0.8)
	_shake = 0.05
	busy = false
	_set_stage("lorry")
	_say_hint("hint_lorry")
	var t := create_tween()
	t.tween_method(place.open_door, 0.0, 1.0, _f("door_seconds"))
	# The four run round to the lorry; who stands far comes a little faster.
	_friend_way.clear()
	for i in 4:
		var side := D21Place.LORRY + Vector3(-4.3 - 0.5 * (i / 2), 0, -0.5 + 1.0 * (i % 2))
		var points := place.way(friends[i].position, side)
		var long := 0.0
		var from := friends[i].position
		for p in points:
			long += from.distance_to(p)
			from = p
		_friend_way.append([friends[i], points, 0.0, clampf(long / _f("friends_seconds"), 4.0, 7.5), "run"])
	for g in guards:
		g.chase()


func _step_lorry(_delta: float) -> void:
	for g in guards:
		if g.mode == D21Guard.Mode.CHASE and g._t > D21Guard._f("react") and g.position.distance_to(at) < _f("catch_reach"):
			_caught(g)
			return
	if at.distance_to(D21Place.LORRY + Vector3(2.6, 0, -1.6)) < _f("lorry_reach") or at.distance_to(D21Place.LORRY + Vector3(2.6, 0, 1.7)) < _f("lorry_reach"):
		_ride()


## Everybody on it, out through the big door.
func _ride() -> void:
	_set_stage("ride")
	AudioCues.play("door_slam")
	await _fade(1.0, 0.18)
	if stage != "ride":
		return
	place.open_door(1.0)
	_friend_way.clear()
	var l := place.lorry
	# Arjun drives; Player 1 and the others on the back, looking behind them.
	var seats := [Vector3(0.45, 1.02, -3.0), Vector3(-0.6, 1.0, 1.0), Vector3(0.65, 1.0, 1.9), Vector3(-0.5, 1.0, 2.8)]
	rig.position = l.transform * Vector3(0.35, 1.0, 3.1)
	_turn(rig, Vector3(-1, 0, 0))
	rig.anim.speed_scale = 1.0
	rig.play("hg/wait", 1.0, 0.0)
	var riders: Array[Node3D] = [rig]
	riders.append_array(friends)
	var i2 := 0
	for g in guards:
		g.hide_sight()
		if g.mode != D21Guard.Mode.DOWN:
			g.mode = D21Guard.Mode.STILL
			g._icon.visible = false
			g.position = Vector3(1.5 + 1.1 * (i2 % 3), 0, 9.6 + 1.1 * (i2 % 2) - (1.2 if i2 > 2 else 0.0))
			g.position = place.push_out(g.position, 0.4)
			g.rotation.y = D21Guard._yaw(Vector3(1, 0, 0))
			g.rig.play("hg/run", 1.0, 0.1 * i2)
			i2 += 1
	boss.visible = true
	boss.position = Vector3(3.4, 0, 11.4)
	_turn(boss, Vector3(1, 0, -0.15))
	boss.play("cap/stand", 1.0, 0.0)
	# The four come running and jump on.
	for i in 4:
		friends[i].position = Vector3(1.6 + 0.75 * i, 0, 8.4 + 0.62 * ((i * 2) % 3))
		_turn(friends[i], Vector3(1, 0, 0))
		friends[i].play("hg/run", 1.15, 0.13 * i)
	_film(func(t: float) -> Array:
		return [Vector3(7.2 + t * 0.4, 2.5, 11.9), Vector3(3.6 + t * 3.0, 0.9, 8.9), 50.0, -5.0])
	AudioCues.play("sc_start", 0.6)
	_fade(0.0, 0.12)
	var t1 := 0.0
	while t1 < 0.95 and stage == "ride":
		await get_tree().process_frame
		t1 += get_process_delta_time()
		for f in friends:
			f.position.x += 5.2 * get_process_delta_time()
	if stage != "ride":
		return
	AudioCues.play("door_slam", 0.9)
	for i in 4:
		friends[i].position = l.transform * (seats[i] as Vector3)
		_turn(friends[i], Vector3(1, 0, 0) if i == 0 else Vector3(-1, 0, 0.1 * i))
		friends[i].play("hg/drive" if i == 0 else "hg/wait", 1.0, 0.2 * i)
	_film(func(t: float) -> Array:  # beside the big door, low: it comes at the lens and past it
		var x := l.position.x
		return [Vector3(21.8, 0.6, 11.3 - t * 0.05), Vector3(x + 1.2, 1.5, 9.0), 58.0, 7.0])
	AudioCues.play("engine_rev", 0.55)
	_fade(0.0, 0.2)
	var t2 := 0.0
	var v := 0.0
	var shot2 := false
	var said := false
	while t2 < _f("ride_seconds") and stage == "ride":
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t2 += dt
		v = minf(v + (2.0 if t2 < 0.7 else 7.0) * dt, 13.0) if t2 > 0.35 else 0.0
		l.position.x += v * dt
		l.position.y = 0.03 * absf(sin(t2 * 17.0)) * clampf(v / 4.0, 0.0, 1.0)
		for r in riders:
			r.position.x += v * dt
		for g in guards:
			if g.mode == D21Guard.Mode.STILL:
				if t2 < 1.9:
					g.position.x += 3.6 * dt
				elif g.rig.current() != "cap/aim":
					g.rig.play("cap/aim")
		if t2 > 2.3 and not shot2:
			shot2 = true
			boss.position = Vector3(14.6, 0, 9.0)
			_turn(boss, Vector3(1, 0, 0))
			boss.play("cap/order", 1.0, 0.0)
			_film(func(t: float) -> Array:  # behind the boss: the lights go out into the night
				return [Vector3(12.4 + t * 0.1, 1.75, 10.2), Vector3(17.0, 1.35, 9.0), 56.0, -4.0])
		if t2 > 2.8 and not said:
			said = true
			var line: Array = Config.value("d21_lines", "boss_5")
			D16Bubble.say(self, boss, str(line[0]), str(line[1]), float(line[2]))
			AudioCues.play("driver_yell", 0.62)
	if stage != "ride":
		return
	await _fade(1.0, 0.8)
	if stage == "ride":
		_over()


func _over() -> void:
	_set_stage("end")
	_dark.color = Color.BLACK
	finished.emit()


# --- caught --------------------------------------------------------------------------------------------------------------------------------

func _caught(g: D21Guard) -> void:
	if not stage in ["sneak", "key", "door", "lorry"]:
		return
	_set_stage("caught")
	print("[D21Hangar] caught by %s at %s; RETRY goes to '%s' (d21_hangar.gd _caught; [d21_guards] near_seconds, far_seconds)" % [g.name, at.snapped(Vector3.ONE * 0.1), safe])
	AudioCues.play("heavy_warning", 0.9)
	AudioCues.play("driver_yell", 0.8)
	busy = true
	rig.anim.speed_scale = 1.0
	_friend_way.clear()
	for o in guards:
		o.held = false
		if o.mode != D21Guard.Mode.DOWN:
			o.aim(at)
	_facing = (g.position - at).normalized() if g.position.distance_to(at) > 0.1 else _facing
	_turn(rig, _facing)
	rig.play("cap/giveup", 1.0, 0.0)
	var side := _facing.cross(Vector3.UP)
	var me := at
	var look := _facing
	var far := maxf(g.position.distance_to(at) + 0.9, 3.2)
	if place.clear(me + look * far + side * 0.6, 0.15) and place.sees(me + look * far + side * 0.6, me, 1.7):  # over the guard's shoulder
		_film(func(t: float) -> Array:
			return [me + look * (far - t * 0.06) + side * 0.6 + Vector3.UP * 1.95, me + Vector3.UP * 1.15, 44.0, -5.0])
	await _pass(1.3, true)
	if stage != "caught":
		return
	_show_end(_s("caught_title"), _s("caught_text"))


func _show_end(title: String, text: String) -> void:
	_end_box = Control.new()
	_end_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.add_child(_end_box)
	var back := ColorRect.new()
	back.color = Color(0, 0, 0, 0.55)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_box.add_child(back)
	for l: Array in [[title, 110, 300, Color(1.0, 0.25, 0.15)], [text, 40, 450, Color.WHITE]]:
		var t := _text(l[0], l[1], l[3])
		t.offset_top = l[2]
		t.get_parent().remove_child(t)
		_end_box.add_child(t)
	var b := Button.new()
	b.name = "Retry"
	b.text = _s("retry_text")
	b.add_theme_font_size_override("font_size", 42)
	b.anchor_left = 0.5
	b.anchor_right = 0.5
	b.offset_left = -190
	b.offset_right = 190
	b.offset_top = 600
	b.offset_bottom = 710
	b.pressed.connect(retry)
	_end_box.add_child(b)


func retry() -> void:
	if stage != "caught":
		return
	tries += 1
	if _end_box:
		_end_box.queue_free()
		_end_box = null
	var from := safe if safe != "" else "rope"
	_start_from(from)


## SKIP AREA: the next stage; from the last one the end.
func skip() -> void:
	if not _built or stage in ["end", ""]:
		return
	if _end_box:
		_end_box.queue_free()
		_end_box = null
	var was := stage if stage != "caught" else safe
	stage = "skip"  # (so that whatever still waits does not go on)
	if _box.speaking:
		_box._shown = 99.0
		_box.next()
	_dark.color = Color(0, 0, 0, 0)
	match was:
		"wake":
			_start_from("rope")
		"rope":
			_start_from("sneak")
		"sneak":
			guards[KEY_MAN].put_down()
			guards[KEY_MAN].rig.play("hg/asleep")
			has_key = true
			_start_from("key")
		"key":
			_start_from("door")
		"door", "lorry":
			_ride()
		"ride":
			_over()


# --- the camera ------------------------------------------------------------------------------------------------------------------------------

func _film(shot: Callable) -> void:
	_shot = shot
	_shot_t = 0.0


func _step_camera(dt: float) -> void:
	_shake = maxf(_shake - dt * 0.1, 0.0)
	var off := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake
	if _shot.is_valid():
		_shot_t += dt
		var s: Array = _shot.call(_shot_t)
		var from: Vector3 = s[0]
		var to: Vector3 = s[1]
		cam.position = from + off
		if from.distance_to(to) > 0.05:
			cam.look_at(global_transform * (to + off), Vector3.UP.rotated((to - from).normalized(), deg_to_rad(float(s[3]))))
		cam.fov = s[2]
		place.see_through(Vector3.ZERO, Vector3(0, 0.1, 0))
		return
	var back := Vector3(0, _f("cam_up"), _f("cam_back")).rotated(Vector3.UP, _look)
	var goal := at + _facing * (_f("cam_ahead") if stage != "rope" else 0.6)
	var want := goal + back * (0.72 if stage == "rope" else 1.0)
	var k := 1.0 - exp(-6.0 * dt)
	if cam.position.distance_to(want) > 9.0 or cam.has_meta("cut"):
		k = 1.0
	cam.position = cam.position.lerp(want, k) + off
	cam.basis = Basis.looking_at(-back.normalized() + Vector3(0, 0.05, 0), Vector3.UP)
	cam.fov = _f("cam_fov")
	place.see_through(cam.position, at + Vector3.UP * 0.7)


func _lid(shut: float) -> void:
	var h := _dark.size.y if _dark.size.y > 0.0 else 1080.0
	_lids[0].offset_bottom = h * 0.5 * shut
	_lids[1].offset_top = -h * 0.5 * shut


func _lid_to(shut: float, seconds: float) -> void:
	var h := _dark.size.y
	var tw := create_tween()
	tw.tween_method(_lid, _lids[0].offset_bottom / maxf(h * 0.5, 1.0), shut, seconds).set_trans(Tween.TRANS_SINE)
	await tw.finished


func _fade(to: float, seconds: float) -> void:
	var tw := create_tween()
	tw.tween_property(_dark, "color", Color(0, 0, 0, to), seconds)
	await tw.finished


## Game seconds (`also`: after being caught too).
func _pass(seconds: float, _also := false) -> void:
	var t := 0.0
	while t < seconds and is_inside_tree():
		await get_tree().process_frame
		t += get_process_delta_time()


## A cue as loud as it is near.
func sound_at(cue: String, p: Vector3, pitch: float, far: float) -> void:
	if p.distance_to(at) < far:
		AudioCues.play(cue, pitch * randf_range(0.95, 1.05))


# --- the screen ----------------------------------------------------------------------------------------------------------------------------------

func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 38
	add_child(_ui)
	for i in 2:
		var b := ColorRect.new()
		b.color = Color.BLACK
		b.set_anchors_preset(Control.PRESET_TOP_WIDE if i == 0 else Control.PRESET_BOTTOM_WIDE)
		b.offset_bottom = 64.0 if i == 0 else 0.0
		b.offset_top = 0.0 if i == 0 else -64.0
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.visible = false
		_ui.add_child(b)
		_films.append(b)
	_touch = TouchControls.new()
	_ui.add_child(_touch)
	_touch.look_dragged.connect(func(d: Vector2) -> void: _look -= d.x * 0.005)
	_act = _button(_s("do_none"), 210.0, Color(0.85, 0.2, 0.15), Vector2(-290, -290), act)
	for c in _act.get_children():
		if c is Label:
			_act_text = c
	_act_text.add_theme_font_size_override("font_size", 28)
	_run = _button(_s("run_text"), 150.0, Color(0.25, 0.6, 0.3), Vector2(-250, -470), func() -> void: pass)
	_toss = _button(_s("throw_text"), 150.0, Color(0.85, 0.6, 0.1), Vector2(-470, -220), throw_bolt)
	_goal = _text("", 38, Color(1.0, 0.85, 0.4))
	_goal.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_goal.offset_left = 44
	_goal.offset_top = 34
	_hint = _text("", 34, Color.WHITE)
	AudioCues.hints(_hint)
	_hint.anchor_top = 1.0
	_hint.anchor_bottom = 1.0
	_hint.offset_top = -120
	_hint.offset_bottom = -60
	_hint.offset_left = 480
	_hint.offset_right = -520
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bar_back = ColorRect.new()
	_bar_back.color = Color(0, 0, 0, 0.65)
	_bar_back.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_bar_back.offset_left = -260
	_bar_back.offset_right = 260
	_bar_back.offset_top = 150
	_bar_back.offset_bottom = 186
	_bar_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_bar_back)
	_bar = ColorRect.new()
	_bar.position = Vector2(3, 3)
	_bar.size = Vector2(0, 30)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar_back.add_child(_bar)
	for i in 2:
		var lid := ColorRect.new()
		lid.color = Color(0.02, 0.0, 0.0)
		lid.set_anchors_preset(Control.PRESET_TOP_WIDE if i == 0 else Control.PRESET_BOTTOM_WIDE)
		lid.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ui.add_child(lid)
		_lids.append(lid)
	_dark = ColorRect.new()
	_dark.color = Color(0, 0, 0, 0)
	_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_dark)
	_box = D18Box.new()
	add_child(_box)
	for c: Control in [_touch, _act, _run, _toss, _goal, _hint, _bar_back]:
		c.visible = false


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


func _text(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.set_anchors_preset(Control.PRESET_TOP_WIDE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 10)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(l)
	return l


func _say_hint(key: String) -> void:
	_hint.text = _s(key)


func _unhandled_input(event: InputEvent) -> void:
	if not keyboard or not _built or event is InputEventMouse or event is InputEventScreenTouch:
		return
	if stage == "caught":
		if _end_box and event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_R, KEY_ENTER]:
			retry()
	elif stage in ["rope", "sneak", "key", "door", "lorry"]:
		if event.is_action_pressed("attack"):
			act()
		elif event.is_action_pressed("block"):
			throw_bolt()
