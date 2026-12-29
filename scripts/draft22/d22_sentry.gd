class_name D22Sentry
extends Node3D
## Draft 22, step 4: one of the 80 guards (D22Watch makes and moves them). He walks his round on
## any floor or roof, sees far in the light and little in the dark, hears running, comes to look,
## finds bodies, and hunts for a while after one is found. `position` is in the palace's own metres.
##   ROUND  LOOK "?"  GO  SEARCH  HUNT  SEEN "!"  DOWN
## Numbers: [d22_guard] (sight, walking), [d22_watch] (all of them together).

enum Mode { ROUND, LOOK, GO, SEARCH, HUNT, SEEN, DOWN, SHOOT }  # SHOOT: D22Shootout moves him

var watch: D22Watch
var number := 0
var house := -1        # D22Plan.HOUSES, -1 = in the courts
var level := 0
var rig: D4Rig         # made when Player 1 first comes near
var mode := Mode.ROUND
var notice := 0.0
var held := false      # in a take down, or in the fight
var lured := false     # whistled in (D22Calls): he does not notice Player 1 in his cover before he has looked round inside
var gone := false      # (a body) taken away, Player 1 is far off (D22Watch._take_away)
var found := false     # (a body) somebody has seen it
var careful := 0.0     # seconds he stays awake after a body was found in his house
var lamp := false      # always with his torch on (roofs)
var roused := false     # he sat or slept and has heard something: from now on he stands
var shown := false
var armed := true      # false: Player 1 threw his gun at him, his own one lies on the floor
var weapon := "gun"    # what he fights with: "gun", "stick", "machete", "fists" ([d22_melee] hands)
var hits := 0          # bullets in his body (D22Pistol.strike)
var surprised := false # the first one came before he knew of him
var stun := 0.0        # seconds he can do nothing (hit in the body)
var corpse: Node3D     # from the fight: the enemy who lies there instead of `rig`

var task := Callable()      # Draft 41 (D41Alarm): moves him while he hunts
var rush := 0.0             # Draft 41: so fast he runs while he hunts (0 = as always)

var _round: Array = []  # [place, seconds, look towards, what he does there (D22Doings)]
var _at := 0
var _way: Array = []    # [level, place]
var _t := 0.0
var _hunt := 0.0
var _spot := Vector3.ZERO
var _spot_level := 0
var _base := 0.0
var _steps := 0.0
var _owed := 0.0        # seconds not yet stepped (far away)
var _icon: Label3D
var _torch: Node3D
var _beam: SpotLight3D
var _cone: MeshInstance3D
var _fit := 0.0
var _saw := Vector3.INF     # Draft 28: where he last saw something of him
var _saw_level := 0


func setup(w: D22Watch, i: int, house_: int, level_: int, round_: Array) -> void:
	watch = w
	number = i
	house = house_
	_round = round_
	_level0 = level_
	name = "Sentry%02d" % (i + 1)
	add_to_group(D28People.GROUP)
	if Config.has_value("d22_melee", "enabled") and bool(Config.value("d22_melee", "enabled")):
		var hands: Array = Config.value("d22_melee", "hands")
		weapon = str(hands[number % hands.size()])
	reset()

var _level0 := 0


## Back to the start of his round, on his feet.
func reset() -> void:
	if is_instance_valid(corpse):
		corpse.queue_free()
	corpse = null
	gone = false
	lured = false
	task = Callable()
	rush = 0.0
	for k: String in ["silent", "d41_there"]:
		if has_meta(k):
			remove_meta(k)
	mode = Mode.ROUND
	held = false
	found = false
	notice = 0.0
	_saw = Vector3.INF
	D28Meter.hide_on(self)
	careful = 0.0
	roused = false
	stun = 0.0
	hits = 0
	if rig and rig.has_meta("cut"):     # Draft 28: the katana: he needs a whole body
		rig.queue_free()
		rig = null
		shown = false
	D22Wounds.clear(rig)
	D22Env.whole(rig)
	if has_meta("pool"):
		if is_instance_valid(get_meta("pool")):
			(get_meta("pool") as Node).queue_free()
		remove_meta("pool")
	arm(true)
	_hunt = 0.0
	_at = 0
	level = _level0
	position = _round[0][0]
	_arrive()
	rotation = Vector3(0, _base, 0)
	if _icon:
		_icon.visible = false


## His body (about 80 of them at once would take long).
func make() -> void:
	rig = D22Guard._man(number)
	add_child(rig)
	D20Capture._give_pistol(rig)
	arm(armed)
	D20Moves.give_armed(rig)
	if weapon in ["stick", "machete"]:
		D22Arena.give_weapon(rig, weapon)
	D21Moves.give(rig)
	D19Moves.give(rig)
	var c := D20Capture.new()
	c._give(rig)
	c.free()
	watch.palace.shape_light(rig)
	if _icon == null:
		_icon = Label3D.new()
		_icon.font_size = 90
		_icon.outline_size = 22
		_icon.pixel_size = 0.0042
		_icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_icon.no_depth_test = true
		_icon.position.y = 2.2
		add_child(_icon)
		var t := D22Guard.torch(self)
		_torch = t[0]
		_beam = t[1]
		for n in _torch.get_children():
			if n is MeshInstance3D and _cone == null:
				_cone = n
	D22Doings.give(rig)
	D22Moves.give(rig)
	D22Hands.give(rig)
	if weapon == "gun" and D22Reload.allowed() and not self is D22SniperMan and D22Reload._f("smg_every") > 0.0 and number % int(D22Reload._f("smg_every")) == 0:
		D22Reload.give_smg(rig)
	_icon.visible = false
	_torch.visible = false
	if watch.instinct and watch.instinct.on:
		watch.instinct.paint(self)
	if mode == Mode.DOWN:
		rig.play("hg/asleep")


## Drawn or not (D22Watch decides); an unseen one costs nothing.
func show_him(yes: bool) -> void:
	if gone:
		return
	if yes and rig == null and corpse == null:
		if not watch.may_make():
			return
		make()
	if shown == yes and rig != null:
		return
	shown = yes
	visible = yes
	if rig:
		rig.process_mode = Node.PROCESS_MODE_INHERIT if yes else Node.PROCESS_MODE_DISABLED


## His body, the blood under it: away. reset() brings him back.
func vanish() -> void:
	gone = true
	shown = false
	visible = false
	if rig:
		rig.queue_free()
		rig = null
	if is_instance_valid(corpse):
		corpse.queue_free()
	corpse = null
	if has_meta("pool"):
		if is_instance_valid(get_meta("pool")):
			(get_meta("pool") as Node).queue_free()
		remove_meta("pool")


## The light of his torch ends at the wall before him, it does not come out behind it.
func _fit_torch() -> void:
	var tip := position + basis * _torch.position
	var b := basis * _torch.basis
	var far := 13.0
	var cone := 5.0
	var start := position + Vector3.UP * _torch.position.y
	var h := watch.ray(start, tip)
	if not h.is_empty():  # the lamp itself is in the wall
		far = 0.1
		cone = 0.0
	else:
		for e: Vector2 in [Vector2.ZERO, Vector2(0.144, 0), Vector2(-0.144, 0), Vector2(0, 0.144), Vector2(0, -0.144)]:  # its middle and its edges
			var d := (b * Vector3(e.x, e.y, -1.0))
			var w := watch.ray(tip, tip + d * (13.0 if e == Vector2.ZERO else 5.0))
			if not w.is_empty():
				var m: float = -(b.inverse() * (w["position"] - tip)).z
				cone = minf(cone, m)
				if e == Vector2.ZERO:
					far = m + 0.25
	_beam.spot_range = far
	_beam.visible = cone > 0.0
	_cone.visible = cone > 0.15
	_cone.scale = Vector3.ONE * maxf(cone, 0.1) / 5.0


func alive() -> bool:
	return mode != Mode.DOWN


## Flat on his belly behind his cover (D22Shootout "prone").
func lying() -> bool:
	return rig != null and str(rig.anim.assigned_animation).begins_with("pal/prone")


func ahead() -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.UP, rotation.y)


func eye() -> Vector3:
	return position + Vector3.UP * 1.6


## What he is doing at his place: "stand", "check", "smoke", "phone", "talk", "tv", "doze".
func doing() -> String:
	return str(_round[_at][3]) if mode == Mode.ROUND and _way.is_empty() and not awake() and not roused else ""


func awake() -> bool:
	return mode == Mode.HUNT or careful > 0.0


## Draft 28: [d28_notice] has the wider and longer sight; off = [d22_guard] as before.
static func _n(key: String) -> float:
	return D28Meter.f(key) if D28Meter.on() else D22Guard._f(key)


## Far in the light, a third of it in the dark; in the beam of his torch as in the light.
func range_() -> float:
	var lit := watch.light
	if _torch and _torch.visible and ahead().dot((watch.walk.at - position).normalized()) > 0.96:
		lit = 1.0
	return _n("sight") * lerpf(_n("dark_share"), 1.0, lit) * (D22Watch._f("awake_sight") if awake() else 1.0)


func in_sight() -> bool:
	var to := watch.walk.at - position
	var d := to.length()
	var new := D28Meter.on()
	if d > range_() and not (new and d < D28Meter.f("near_front")):
		return false
	var flat := Vector3(to.x, 0, to.z)
	if absf(to.y) > flat.length() * 1.5 + 1.0:
		return false
	var before := ahead().dot(flat.normalized())
	if before < cos(deg_to_rad(_n("angle") / 2.0)) and d > 0.8:
		if not new or d > D28Meter.f("near"):
			return false
		# Right beside him he is noticed too; behind him only when he runs. Bent low he is not.
		var w := watch.walk
		if w.bent and not w.running or before < -0.35 and not w.running:
			return false
	return watch.sees_player(eye())


func step(delta: float) -> void:
	if mode == Mode.DOWN or held or mode == Mode.SHOOT:
		D28Meter.hide_on(self)
	if mode == Mode.DOWN or held:
		if _torch:
			_torch.visible = false
			_icon.visible = false
		return
	if mode == Mode.SHOOT:
		if _torch:
			_torch.visible = false
		return
	if stun > 0.0:
		stun -= delta
		return
	_t += delta
	careful = maxf(careful - delta, 0.0)
	if _torch:
		_torch.visible = lamp or awake() or mode in [Mode.GO, Mode.SEARCH] or watch.palace.light_at(position) < 0.25 and doing() not in ["smoke", "phone", "tv", "doze", "talk"]
	if _torch and _torch.visible and shown:
		_fit -= delta
		if _fit <= 0.0:
			_fit = 0.12
			_fit_torch()
	if mode == Mode.SEEN:
		_face(_to(watch.walk.at), delta, 9.0)
		return
	if not watch.blind:
		_watch(delta)
		if mode == Mode.SEEN:
			return
	match mode:
		Mode.ROUND:
			if _way.is_empty():
				_do(delta)
				if _round.size() > 1 and _t > float(_round[_at][1]) * (0.4 if awake() else 1.0):
					_at = (_at + 1) % _round.size()
					_go_to(_level0, _round[_at][0])
					if _way.is_empty():
						_arrive()
			elif _walk(delta):
				_arrive()
		Mode.LOOK:
			_face(_to(_spot), delta, 5.0)
			_clip("alert")
			if _t > D22Guard._f("think"):
				mode = Mode.GO
				_t = 0.0
				_go_to(_spot_level, _spot)
		Mode.GO:
			if _way.is_empty() or _walk(delta) or position.distance_to(_spot) < 0.9:
				_look_round()
		Mode.SEARCH:
			_face(_base + sin(_t * 1.4) * 1.2, delta, 3.0)
			_clip("alert")
			if _t > D22Guard._f("search"):
				_back()
		Mode.HUNT:
			_step_hunt(delta)


func _do(delta: float) -> void:
	if awake():
		_rouse()
	var what := doing()
	if D22Doings.CLIPS.has(what):
		_face(_base + (0.0 if what in D22Doings.STILL else sin(_t * 0.7) * 0.25), delta, 4.0)
		if rig and shown and rig.current() != "do/" + what:
			rig.play("do/" + what, 1.0 + 0.04 * (number % 5))
			rig.anim.seek(fmod(number * 1.37, 3.0), true)
			D22Doings.hold(rig, what)
		return
	var keen := awake() or what == "check"
	_face(_base + sin(_t * (1.8 if awake() else 1.0)) * (0.95 if keen else 0.4), delta, 2.5)
	_clip("alert" if keen else "watch")


func _look_round() -> void:
	mode = Mode.SEARCH
	_t = 0.0
	_base = rotation.y


func _back() -> void:
	if _hunt > 0.0:
		mode = Mode.HUNT
		_t = 9.0
		return
	mode = Mode.ROUND
	_t = 0.0
	_go_to(_level0, _round[_at][0])
	if _way.is_empty():  # (no way back: he stays about here)
		_base = rotation.y


# --- a body was found: he looks for whoever did it ---------------------------------------------------------------

## Up from his chair: he steps in front of it, or he would walk through it.
func _rouse() -> void:
	if not roused and str(_round[_at][3]) in D22Doings.SITTING:
		roused = true
		var p := position + ahead() * 0.6
		var c := watch.palace.routes.cell(level, p, 3)
		if c.x != 9999:
			position = watch.palace.routes.place(level, c)
			_round = [[position, 60.0, ahead(), "stand"]]
			_at = 0


func hunt(p: Vector3, seconds: float) -> void:
	if mode in [Mode.DOWN, Mode.SEEN, Mode.SHOOT] or held:
		return
	_rouse()
	_hunt = seconds
	_spot = p
	_spot_level = D22Routes.level_of(p.y)
	mode = Mode.HUNT
	_t = 0.0
	_go_to(_spot_level, p)


## From place to place round the body, now and then towards where Player 1 really is.
func _step_hunt(delta: float) -> void:
	if task.is_valid():
		task.call(self, delta)
		return
	_hunt -= delta
	if not _way.is_empty():
		if _walk(delta):
			_t = 0.0
			_base = rotation.y
		return
	_face(_base + sin(_t * 3.0) * 1.3, delta, 5.0)
	_clip("alert")
	if _hunt <= 0.0:
		rush = 0.0
		careful = maxf(careful, D22Watch._f("careful"))
		_back()
	elif _t > D22Watch._f("hunt_look") * (0.4 if rush > 0.0 else 1.0):
		_t = 0.0
		var c := _spot
		if randf() < D22Watch._f("hunt_nose") and watch.walk.at.distance_to(_spot) < D22Watch._f("hunt_radius") * 1.5:
			c = watch.walk.at
		var to := watch.random_near(level, position, c, D22Watch._f("hunt_step"))
		if to != Vector3.INF:
			_go_to(level, to)


# --- noticing -----------------------------------------------------------------------------------------------------

func _watch(delta: float) -> void:
	var what := doing()
	if lured and not (mode in [Mode.LOOK, Mode.GO] or mode == Mode.SEARCH and _t < float(Config.value("d22_calls", "unaware"))):
		lured = false
	if not (lured and watch.walk.cover.on) and what != "doze" and watch.can_be_seen() and in_sight():
		var k := clampf(position.distance_to(watch.walk.at) / range_(), 0.0, 1.0)
		var quick := (1.5 if watch.walk.running else 1.0) * (D22Watch._f("awake_quick") if awake() else 0.55 if what in ["tv", "phone", "talk"] else 1.0)
		notice = minf(notice + delta / lerpf(_n("near_seconds"), _n("far_seconds"), k) * quick, 1.0)
		_saw = watch.walk.at
		_saw_level = watch.walk.level()
		if notice >= 1.0:
			mode = Mode.SEEN
			_way.clear()
			_clip("alert")
			_show("!", Color(1.0, 0.12, 0.08), 1.4)
			D28Meter.show_on(self, 1.0, 2.2)
			watch.spotted(self)
			return
		if notice > _n("suspect"):
			if mode in [Mode.ROUND, Mode.SEARCH, Mode.HUNT]:
				puzzle(watch.walk.at)
			else:
				_spot = watch.walk.at
				_spot_level = watch.walk.level()
	else:
		if D28Meter.on() and _saw != Vector3.INF and notice > D28Meter.f("checks_from") and mode == Mode.ROUND:   # gone again: he comes and looks
			puzzle(_saw)
			_spot_level = _saw_level
			_saw = Vector3.INF
		notice = maxf(notice - delta * _n("forget"), 0.0)
	if _icon == null:
		return
	D28Meter.show_on(self, notice, 2.2)
	if _hunt > 0.0:
		_show("?", Color(1.0, 0.35, 0.08), 1.25)
	elif what == "doze":
		_show("z", Color(0.7, 0.8, 1.0, 0.8), 0.45 + 0.1 * sin(_t * 1.8))
	elif notice > 0.05 or mode != Mode.ROUND:
		var big := 0.6 + 0.6 * notice
		if D28Meter.on():     # (inside the ring)
			var cam := get_viewport().get_camera_3d()
			big = 0.8 * D28Meter.f("size") / 0.6 * D28Meter.far_size(cam.global_position.distance_to(global_position) if cam else 5.0)
		_show("?", Color(1.0, 0.9, 0.4).lerp(Color(1.0, 0.35, 0.1), notice), big)
	else:
		_icon.visible = false


func puzzle(p: Vector3) -> void:
	if mode in [Mode.DOWN, Mode.SEEN, Mode.SHOOT] or held:
		return
	_rouse()
	if mode in [Mode.ROUND, Mode.SEARCH] and watch.walk.at.distance_to(position) < 15.0:
		AudioCues.play("choice_tick", 0.7)
	_spot = p
	_spot_level = D22Routes.level_of(p.y)
	mode = Mode.LOOK
	_way.clear()
	_t = 0.0


func ear() -> float:
	return 1.3 if awake() else {"doze": 0.55, "tv": 0.7, "phone": 0.8, "talk": 0.85}.get(doing(), 1.0)


func _show(text: String, color: Color, size: float) -> void:
	if _icon == null:
		return
	_icon.text = text
	_icon.modulate = color
	_icon.scale = Vector3.ONE * size
	_icon.visible = true


func arm(yes: bool) -> void:
	armed = yes and weapon == "gun"
	var gun := rig.find_child("Pistol", true, false) as Node3D if rig else null
	if gun:
		gun.visible = armed


func put_down() -> void:
	mode = Mode.DOWN
	held = false
	notice = 0.0
	D28Meter.hide_on(self)
	_way.clear()
	if _icon:
		_icon.visible = false
		_torch.visible = false


# --- walking ------------------------------------------------------------------------------------------------------

func _arrive() -> void:
	_t = 0.0
	_way.clear()
	var v: Vector3 = _round[_at][2]
	_base = atan2(-v.x, -v.z)


func _go_to(l: int, p: Vector3) -> void:
	_way = watch.way(level, position, l, p)


func _to(p: Vector3) -> float:
	var v := p - position
	return atan2(-v.x, -v.z) if Vector2(v.x, v.z).length() > 0.1 else rotation.y


func _face(y: float, delta: float, speed: float) -> void:
	rotation.y = lerp_angle(rotation.y, y, 1.0 - exp(-speed * delta))


func _clip(clip: String, speed := 1.0) -> void:
	if rig and shown and rig.current() != "hg/" + clip:
		D22Doings.hold(rig, "")
		rig.play("hg/" + clip, speed)


func _walk(delta: float) -> bool:
	if _way.is_empty():
		return true
	var hurried := mode == Mode.HUNT or awake() and mode == Mode.GO
	var runs := rush > 0.0 and mode == Mode.HUNT
	var speed := rush if runs else D22Watch._f("hunt_walk") if hurried else D22Guard._f("walk")
	var go := speed * delta
	while go > 0.0:
		var to: Vector3 = _way[0][1] - position
		var flat := Vector3(to.x, 0, to.z)
		if to.length() <= go + 0.02:
			go -= to.length()
			position = _way[0][1]
			level = _way[0][0]
			_way.pop_front()
			if _way.is_empty():
				return true
			continue
		if flat.length() > 0.01:
			_face(atan2(-flat.x, -flat.z), delta, 7.0)
			go *= clampf(ahead().dot(flat.normalized()), 0.15, 1.0)
		position += to.normalized() * go
		break
	var clip := "run" if runs else "search" if hurried or mode == Mode.GO else "round"
	_clip(clip, speed / float(D21Moves.PACE[clip]))
	_steps -= speed * delta
	if _steps < 0.0:
		_steps = 0.75
		if shown and position.distance_to(watch.walk.at) < 10.0:
			AudioCues.play("footstep", D22Walk._w("step_pitch") * randf_range(0.95, 1.05))
	return false
