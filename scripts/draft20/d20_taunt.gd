class_name D20Taunt
extends Node3D
## Draft 20 step 5: what the taunt is on the roof ([d20_taunt]). The timeline stays that of
## D7Taunt; here is what is new:
##  - the enemies swing recklessly for `reckless` seconds after it, the next one is ready
##    after `wait` seconds (D7Taunt.own);
##  - one of `lines` is spoken, and the nearest friend answers with another one;
##  - the first counter that lands in it fills a quarter of Groom's Rage (`rage`);
##  - every counter in it takes the enemy's weapon (D20Weapon.disarm);
##  - a stick (designer): he spins it (clip stick/whirl), turns round and throws it; it flies
##    spinning through every countered man (nobody countered: the nearest) and comes back; he
##    raises his hand just before that and catches it. In every taunt (D7Taunt._start_chain),
##    power-up or not. `throws` = false: as before (it breaks after the taunt; power-up: blows
##    of the stick against the chest, D6LegStrike asks `kicks`);
##  - a machete: the power-up sends it round in a circle (D6LegStrike asks `circle`). It
##    goes through every countered man, one after the other, and comes back into his hand.
##   var t := D20Taunt.new(); session.add_child(t); t.watch(session)

signal circled(hits: int)

var session: D20RoofSession
var taunt: D7Taunt
var fight: D4Fight
var player: D4Player
var weapon: D20Weapon
## For tests.
var counts := {"lines": 0, "good": 0, "circles": 0, "circle_hits": 0}
var said: Array = []
var _good := false
var _say_in := []  # [seconds, who, name, line]
var _last_line := -1
# the circle
var _model: MeshInstance3D
var _swish: D20Swish
var _done: Array = []
var _next: D4Driver
var _angle := 0.0  # round him, from where he looks, to his left
var _far := 0.6
var _high := 1.3
var _leg := {}  # this piece of the way: t, long, angle, far, high (where it began), to_angle
var _turned := 0.0
var _whir := 0.0
var _clock := 0.0
var _is_stick := false
var _hand_up := false


static func on() -> bool:
	return Config.has_value("d20_taunt", "enabled") and bool(Config.value("d20_taunt", "enabled"))


static func _f(key: String) -> float:
	return float(Config.value("d20_taunt", key))


## The one of this fight (null in the yard).
static func of(f: D4Fight) -> D20Taunt:
	var s := f.get_parent()
	return s.gags if s is D20RoofSession else null


func watch(s: D20RoofSession) -> void:
	name = "RoofTaunt"
	session = s
	taunt = s.taunt as D7Taunt
	fight = s.fight
	player = s.player
	weapon = s.weapon
	process_physics_priority = 10
	if taunt == null:
		return
	taunt.own = {"ability_time": 3.0 + _f("reckless"), "cooldown": _f("wait")}
	taunt.taunted.connect(_on_taunt)
	fight.counter_landed.connect(func(_d: Node3D, _place: int) -> void: _worked())


# --- the words ------------------------------------------------------------------------------------

func _on_taunt() -> void:
	_good = false
	if not bool(Config.value("d20_taunt", "talk")):
		return
	var lines: Array = Config.value("d20_taunt", "lines")
	_last_line = (_last_line + randi_range(1, lines.size() - 1)) % lines.size() if _last_line >= 0 else randi() % lines.size()
	_say_in = [[_f("say_after"), player, str(Config.value("d20_taunt", "you")), str(lines[_last_line])]]
	if session.friends == null:
		return
	var best: D20Friend = null
	var near := _f("friend_near")
	for f: D20Friend in session.friends.list:
		var d := D4Player.flat_distance(f.global_position, player.global_position)
		if d < near and not f.on_knee():
			near = d
			best = f
	if best:
		var names: Array = Config.value("d20_taunt", "friends")
		var other: int = (_last_line + randi_range(1, lines.size() - 1)) % lines.size()
		_say_in.append([_f("friend_after"), best, str(names[best.number % names.size()]), str(lines[other])])


func _process(delta: float) -> void:
	for e: Array in _say_in.duplicate():
		e[0] -= delta
		if e[0] <= 0.0:
			_say_in.erase(e)
			if is_instance_valid(e[1]) and not fight.over:
				D16Bubble.say(session, e[1], e[2], e[3], _f("say_seconds"))
				counts.lines += 1
				said.append("%s: %s" % [e[2], e[3]])


## A counter of the taunt landed: it worked.
func _worked() -> void:
	if _good or not fight.taunt_chain:
		return
	_good = true
	counts.good += 1
	if session.rage:
		session.rage.add(_f("rage"))


# --- the power-up -----------------------------------------------------------------------------------

## The clips instead of D6LegStrike's kicks ([] = the kicks).
func kicks() -> Array:
	return Config.value("d20_taunt", "stick_strikes") if weapon and weapon.stick_held() else []


## One of the power-up's blows meets him (D6LegStrike._kick): with a counter on him it counts as
## that counter (his weapon, the Rage bar).
func power_blow(d: D4Driver) -> void:
	if taunt.countered.has(d):
		weapon.disarm(d)
		_worked()


## A blow of the stick against his chest (D6LegStrike._kick).
func chest_blow(d: D4Driver) -> void:
	AudioCues.play("stick_hit_heavy", randf_range(0.85, 1.0))
	var at := chest(d)
	if session.feel and bool(Config.value("d20_clash", "enabled")):
		session.feel._flash(d)
		session.feel.clash(at + at.direction_to(player.global_position + Vector3.UP * 1.3) * 0.2, 1.2)


static func chest(d: D4Driver) -> Vector3:
	var j: Node3D = d.rig.joints.get("chest")
	return j.global_position if j else d.global_position + Vector3.UP * 1.25


## The stick is thrown in the taunt.
static func throws() -> bool:
	return on() and bool(Config.value("d20_taunt", "throws")) and D20Staff.on()


func stick_flies() -> bool:
	return throws() and weapon != null and weapon.stick_held()


func circling() -> bool:
	return _model != null


## The machete (or the stick) leaves his hand. True: it flies (D6LegStrike does not kick then).
func circle() -> bool:
	if taunt == null or weapon == null or not (weapon.kind == "machete" or stick_flies()) or not weapon.armed() or circling() or player.state != D4Player.State.FREE:
		return false
	_done.clear()
	_next = null
	if _pick() == null:
		return false
	_is_stick = weapon.kind == "stick"
	_hand_up = false
	var first := _pick()
	if first and _is_stick:
		player._face(first.global_position - player.global_position)
	var clip := "stick/fling" if _is_stick else "blade/throw"
	player.start_execute(clip)
	player.rig.play(clip, 1.0, 0.0)
	player._execute_length = INF
	_model = D20Stick.make_model(_long()) if _is_stick else D20Machete.blade_model()
	fight.add_child(_model)
	_model.visible = false
	_swish = D20Swish.new()
	fight.add_child(_swish)
	_clock = 0.0
	_angle = 0.0
	_turned = 0.0
	_far = 0.75
	_high = 1.35
	_leg = {}
	counts.circles += 1
	return true


func _long() -> float:
	return float(Config.value("d20_stick", "long"))


## The next man on its way round: those with a counter; if there is none, whoever is nearest.
func _pick() -> D4Driver:
	var all := taunt.countered.filter(_can)
	if all.is_empty() and _done.is_empty():
		var near: D4Driver = taunt.leg_target()
		if near and _can(near):
			all = [near]
	var best: D4Driver = null
	var least := INF
	for d: D4Driver in all:
		var a := _round_to(d.global_position)
		if a < least:
			least = a
			best = d
	return best


func _can(d: Variant) -> bool:
	return is_instance_valid(d) and d is D4Driver and not d.out and d.state != D4Driver.State.DOWN and not _done.has(d) and D4Player.flat_distance(d.global_position, player.global_position) < _f("circle_far")


## How far round (radians, to his left) from where the blade is now.
func _round_to(at: Vector3) -> float:
	var to := player.global_basis.inverse() * (at - player.global_position)
	return fposmod(atan2(-to.x, -to.z) - _angle, TAU)


func _physics_process(delta: float) -> void:
	if _model == null:
		return
	_clock += delta
	if player.is_defeated() or fight.over or _clock > 6.0:
		if not player.is_defeated() and _clock > 6.0:
			_caught()
			return
		var at := _model.global_position
		_gone()
		if _is_stick:
			weapon.use_up()
		else:
			weapon.lose()
			weapon.lay_blade(at)
		return
	if not _model.visible:
		if _clock < (D20Staff.FLING if _is_stick else 0.24):
			return
		_model.visible = true
		weapon.away = true
		weapon.stick.model.visible = false
		AudioCues.play("stick_swing" if _is_stick else "blade_throw", 0.75 if _is_stick else 1.0)
		if _is_stick:
			AudioCues.play("grab_grunt", 1.0)
			if session.camera:
				session.camera.shake(0.05)
	if _leg.is_empty():
		_begin_leg()
	_leg.t += delta
	var k := clampf(float(_leg.t) / float(_leg.long), 0.0, 1.0)
	if _next and not _can(_next):
		_next = null
		_begin_leg()
		return
	var end_far := 0.45
	var end_high := 1.3
	if _is_stick:  # into the raised hand
		end_far = 0.2
		end_high = 2.05
		if _next == null and not _hand_up and float(_leg.long) - float(_leg.t) < _f("hand_up"):
			_hand_up = true
			player.rig.play("stick/raise", 1.0, 0.0)
	if _next:
		_leg.to_angle = float(_leg.angle) + float(_leg.part)
		end_far = D4Player.flat_distance(_next.global_position, player.global_position)
		end_high = chest(_next).y - player.global_position.y
	var bow := sin(PI * k) * minf(float(_leg.part) * 0.5, 2.0 if _is_stick else 1.3)
	_angle = lerpf(_leg.angle, _leg.to_angle, k)
	_far = lerpf(_leg.far, end_far, k) + bow
	_high = lerpf(_leg.high, end_high, k)
	var way := player.global_basis * Vector3(-sin(_angle), 0, -cos(_angle))
	_model.global_position = player.global_position + way * _far + Vector3.UP * _high
	# It lies flat and turns.
	_turned += delta * TAU * _f("circle_turns")
	if _is_stick:  # flat, a little aslant
		_model.global_basis = Basis(Vector3(0.22, 1, 0.1).normalized(), _turned)
		_swish.draw(_model.global_transform, _long(), delta)
	else:
		_model.global_basis = Basis(Vector3.UP, _turned) * Basis(Vector3.BACK, PI * 0.5)
		var mid := _model.global_transform
		mid.origin += mid.basis.z * 0.3
		_swish.draw(mid, 0.8, delta)
	_whir -= delta
	if _whir <= 0.0 and _is_stick:
		_whir = 0.12
		AudioCues.play("stick_swing", randf_range(1.15, 1.35))
	elif not _is_stick and not AudioCues.is_playing("blade_spin"):      # Draft 34: the turning machete, as in D20Throw
		AudioCues.play("blade_spin")
	if not _hand_up and (player.rig.current() == "" or _clock > (1.0 if _is_stick else 0.7)):
		player._play_loop("fight_idle")
	if k >= 1.0:
		if _next:
			_cut(_next, way)
			_begin_leg()
		else:
			_caught()


func _begin_leg() -> void:
	_next = _pick()
	var part := _round_to(_next.global_position) if _next else TAU - fposmod(_angle, TAU)
	var far := D4Player.flat_distance(_next.global_position, player.global_position) if _next else 0.45
	var long := Vector2(part * (far + _far) * 0.5, far - _far).length() + minf(part * 0.5, 1.3)
	_leg = {"t": 0.0, "long": maxf(long / _f("stick_speed" if _is_stick else "circle_speed"), 0.1), "angle": _angle, "to_angle": _angle + part, "part": part, "far": _far, "high": _high}


func _cut(d: D4Driver, way: Vector3) -> void:
	_done.append(d)
	counts.circle_hits += 1
	weapon.disarm(d)
	if _is_stick:
		_knock(d)
		return
	var along := way.cross(Vector3.UP) * -1.0
	weapon.wound(d, chest(d), along, "chest", 3)
	d.dodged = true
	d.take_strike(player, "blade/circle", true, true)
	player.stats.landed += 1
	player.combo += 1
	AudioCues.play("blade_hit", randf_range(0.92, 1.1))
	fight.strike_landed.emit(d, true)
	fight.counter_landed.emit(d, _done.size() - 1)
	if session.camera:
		session.camera.shake(_f("circle_shake"))


## The stick hits him in the air and spins on.
func _knock(d: D4Driver) -> void:
	d.dodged = true
	d.take_strike(player, "stick/circle", true, true)
	player.stats.landed += 1
	player.combo += 1
	AudioCues.play("stick_hit_heavy", randf_range(0.9, 1.05))
	if session.feel and bool(Config.value("d20_clash", "enabled")):
		session.feel._flash(d)
		session.feel.clash(_model.global_position, 1.3)
	fight.strike_landed.emit(d, true)
	fight.counter_landed.emit(d, _done.size() - 1)
	if session.camera:
		session.camera.shake(_f("circle_shake"))


func _caught() -> void:
	var hits := _done.size()
	_gone()
	weapon.away = false
	if weapon.stick:
		weapon.stick.model.visible = true
	AudioCues.play("stick_take" if _is_stick else "blade_catch")
	if player.state == D4Player.State.EXECUTE:
		player.rig.play("stick/caught" if _is_stick else "blade/catch", 1.0, 0.0)
		player._execute_length = player.state_time + (0.5 if _is_stick else 0.3)
	circled.emit(hits)
	print("[D20Taunt] the %s went round and hit %d (d20_taunt.gd; [d20_taunt] circle_*, stick_speed)" % ["stick" if _is_stick else "machete", hits])


func _gone() -> void:
	if not _is_stick:
		AudioCues.stop("blade_spin")
	for n: Node in [_model, _swish]:
		if is_instance_valid(n):
			n.queue_free()
	_model = null
	_swish = null
