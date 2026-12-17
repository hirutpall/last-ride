class_name D4Player
extends CharacterBody3D
## Player 1 in the Draft 4 freeflow fight (GDD "Player 1 moves").
##
##  - Stick: walks or runs (relative to the camera). Its direction also
##    picks the target.
##  - attack(): picks a target (D4Fight.pick_target), glides to him (a Tween)
##    while the strike plays, and the blow counts at the strike's hit moment
##    (set on each Mixamo clip), only on that target. Tapping again chains
##    nine different strikes that loop; a long glide ends in a reaching move
##    (kick, cross, roundhouse). He can't walk while a strike plays.
##  - Switching target (designer change): when attack() picks a different
##    driver than the last strike's, further than a short hop away, he
##    dashes across to him instead (the dash move, can't be hit), snaps to
##    face him on arrival and strikes.
##  - dash(): a short burst in the stick direction; can't be hit meanwhile.
##    Ends facing the nearest driver in front of the camera.
##  - take_hit(): a driver's blow: a flinch, and the combo is broken.
##  - Milestone 6: at each ordinary strike's blow the driver may block it
##    (20%: it doesn't count) or counter it (30%: it doesn't count, and
##    Player 1 takes his damage). Counter-strikes skip that roll.
##  - counter() (Milestone 5): while a counter icon shows, dodge back out of
##    that punch, auto-dodge up to three more attackers in the chain window
##    (0.6 s after the first dodge, 0.4 s after the next ones),
##    then counter-strike each in turn (the third may block it, 50%; the
##    fourth may block and hit back, 50%).
## Numbers: [d4_freeflow], [d4_reactions] and [d4_counter] in the data file.

enum State { FREE, STRIKE, DASH, HIT, DASH_IN, COUNTER }

var fight: D4Fight
## Camera used to turn stick input into a world direction.
var view: Node3D
## Stick input from the touch controls (x right, y down), added to the keys.
var stick := Vector2.ZERO
var keyboard_enabled := true

var rig: D4Rig
var state := State.FREE
var state_time := 0.0
## Driver attacked by the current (or last) strike.
var target: Node3D
## The current (or last) strike's animation.
var move := ""
## Strikes in the chain so far (the next strike is chain[chain_step % 9]).
var chain_step := 0
## Strikes landed in a row without being hit (the HUD's combo counter).
var combo := 0
## For tests and the debug readout.
var stats := {"strikes": 0, "landed": 0, "missed": 0, "dashes": 0, "hits_taken": 0, "lunges": 0, "switch_dashes": 0, "damage_taken": 0.0,
		"counters": 0, "chain_dodges": 0, "counter_strikes": 0, "counters_landed": 0, "counters_blocked": 0, "counters_countered": 0,
		"blocked": 0, "countered": 0}

var _n := {}
var _chain: Array = []
var _lunge_moves: Array = []
var _lunge_turn := 0
var _hit_at := 0.0
var _impact_done := false
var _heavy := false
var _buffered_attack := false
var _since_last_strike := 99.0
var _dash_dir := Vector3.ZERO
var _dash_ready_in := 0.0
var _tween: Tween
## The driver the last strike went to (a new one means a switch dash).
var _last_target: Node3D
var _dash_in_time := 0.0
## Milestone 5: the chain being dodged (drivers in order), those still to
## be dodged, what is left of the chain window, and the counter-strikes
## still to come ([driver, place in the chain, heavy chain]).
## A light counter also auto-dodges the other light attacks under way
## (`_light_pending`, designer change); they get no counter-strike.
var chain: Array = []
## The chain started on a heavy attack (others can join); false: a light
## attack, countered alone.
var chain_heavy := true
var _pending: Array = []
var _window_left := 0.0
var _counter_queue: Array = []
## The current strike is a counter-strike (on chain place `_counter_place`).
var _counter_move := false
var _counter_place := 0
var _counter_heavy := true
## Counter-strikes left over from a chain that a new counter cut into: they
## come after the new chain's own (and keep their knockdowns).
var _leftover: Array = []
var _light_pending: Array = []
## Dodges so far in this chain (picks the next chain window).
var _dodges := 0
var _c := {}


func _ready() -> void:
	for key: String in ["walk_speed", "run_speed", "run_from_stick", "turn_speed", "min_reach", "body_gap",
			"lunge_speed", "strike_reach", "windup", "strike_speed", "cooldown", "recovery",
			"chain_window", "long_lunge", "dash_distance", "dash_time", "dash_cooldown",
			"dash_clip_from", "dash_clip_to", "hit_stun", "switch_dash_min", "switch_dash_speed",
			"switch_dash_max_time"]:
		_n[key] = float(Config.value("d4_freeflow", key))
	_n.reaction_speed = float(Config.value("d4_reactions", "reaction_speed"))
	_chain = Config.value("d4_freeflow", "chain")
	_lunge_moves = Config.value("d4_freeflow", "lunge_moves")
	for key: String in ["dodge_distance", "dodge_time", "dodge_clip_speed", "chain_max",
			"dodge_lead", "third_block_chance", "fourth_counter_chance"]:
		_c[key] = float(Config.value("d4_counter", key))
	_c.chain_windows = Config.value("d4_counter", "chain_windows")
	_c.heavy_counter_knockdowns = Config.value("d4_knockdown", "heavy_counter_knockdowns")

	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.75
	shape.shape = capsule
	shape.position.y = 0.875
	add_child(shape)
	rig = D4Rig.new()
	rig.setup(HumanoidRig.Look.PLAYER, Config.value("humanoid", "player_shirt_color"))
	add_child(rig)
	rig.play("fight_idle")


## True while he can't be hurt (dashing, dashing across to a target, or
## dodging in a counter).
func is_invulnerable() -> bool:
	return state == State.DASH or state == State.DASH_IN or state == State.COUNTER


## The Attack button.
func attack() -> void:
	match state:
		State.FREE:
			_start_strike()
		State.STRIKE:
			if _impact_done and state_time >= _hit_at + _n.cooldown:
				_start_strike()
			else:
				_buffered_attack = true
		State.DASH, State.DASH_IN, State.COUNTER:
			_buffered_attack = true


## The Dash button.
func dash() -> void:
	if state == State.DASH or state == State.DASH_IN or state == State.HIT or state == State.COUNTER or _dash_ready_in > 0.0:
		return
	if state == State.STRIKE and not _impact_done:
		return  # mid-swing: the blow comes out first
	_stop_tween()
	var dir := move_direction()
	if dir.length() < 0.05:
		dir = global_transform.basis.z  # stick untouched: straight back
	dir.y = 0.0
	_dash_dir = dir.normalized()
	_end_counter()
	state = State.DASH
	state_time = 0.0
	_buffered_attack = false
	var clip: float = _n.dash_clip_to - _n.dash_clip_from
	rig.play("dash", clip / _n.dash_time, _n.dash_clip_from)
	stats.dashes += 1
	fight.dashed.emit()


## A driver's blow connects for `damage`. Returns false if he can't be hit.
func take_hit(from: Node3D, damage := 0.0, force := false) -> bool:
	if is_invulnerable() and not force:
		return false
	_stop_tween()
	state = State.HIT
	state_time = 0.0
	_buffered_attack = false
	chain_step = 0
	combo = 0
	velocity = Vector3.ZERO
	_face(from.global_position - global_position)
	rig.play("hit_head", _n.reaction_speed, 0.0)
	stats.hits_taken += 1
	stats.damage_taken += damage  # health comes with Milestone 9
	_end_counter()
	fight.player_hit.emit(from)
	return true


## Where the stick (or WASD) points, in the world, relative to the camera.
func move_direction() -> Vector3:
	var input := stick
	if keyboard_enabled:
		input += Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	input = input.limit_length(1.0)
	if input.length() < 0.05:
		return Vector3.ZERO
	var basis := view.global_transform.basis if view else Basis.IDENTITY
	var forward := -basis.z
	forward.y = 0.0
	var right := basis.x
	right.y = 0.0
	return (right.normalized() * input.x + forward.normalized() * -input.y).limit_length(1.0)


func _physics_process(delta: float) -> void:
	state_time += delta
	_since_last_strike += delta
	_dash_ready_in = maxf(_dash_ready_in - delta, 0.0)
	match state:
		State.FREE:
			_process_free(delta)
		State.STRIKE:
			_process_strike()
		State.DASH:
			velocity = _dash_dir * (_n.dash_distance / _n.dash_time)
			if state_time >= _n.dash_time:
				velocity = Vector3.ZERO
				_dash_ready_in = _n.dash_cooldown
				# End facing the nearest driver in front of the camera.
				var forward := -view.global_transform.basis.z if view else -global_transform.basis.z
				var next := fight.nearest_in_front(global_position, forward)
				if next:
					_face(next.global_position - global_position)
				_finish()
		State.DASH_IN:
			velocity = Vector3.ZERO
			if state_time >= _dash_in_time:
				_arrive()
		State.COUNTER:
			_process_counter(delta)
		State.HIT:
			velocity = Vector3.ZERO
			if state_time >= _n.hit_stun:
				_finish()
	if state != State.STRIKE:
		velocity.y = 0.0
		move_and_slide()
	global_position.y = 0.0


func _process_free(delta: float) -> void:
	var dir := move_direction()
	var running: bool = dir.length() > _n.run_from_stick
	velocity = dir.normalized() * (_n.run_speed if running else _n.walk_speed) if dir.length() > 0.05 else Vector3.ZERO
	if dir.length() > 0.05:
		var yaw := atan2(-dir.x, -dir.z)
		rotation.y = lerp_angle(rotation.y, yaw, clampf(_n.turn_speed * delta, 0.0, 1.0))
		_play_loop("run" if running else "walk")
	else:
		_play_loop("fight_idle")


func _start_strike() -> void:
	if _since_last_strike > _n.chain_window:
		chain_step = 0
	_stop_tween()
	var dir := move_direction()
	target = fight.pick_target(self, dir, view)
	move = _chain[chain_step % _chain.size()]
	var glide := 0.0
	var to := Vector3.ZERO
	if target:
		to = target.global_position - global_position
		to.y = 0.0
		glide = to.length() - _stop_distance(move)
		# Dash across to a new target beyond a short hop, or to any target far
		# away; otherwise glide in while the strike plays.
		var far: bool = glide > _n.long_lunge
		var dash_in: bool = far or (target != _last_target and glide > _n.switch_dash_min)
		if far:
			move = _lunge_moves[_lunge_turn % _lunge_moves.size()]
			_lunge_turn += 1
			glide = to.length() - _stop_distance(move)
		if dash_in:
			_begin_dash_in(to)
			return
	_begin_strike(dir, to, glide)


## A new target further than a short hop, or any target far away: dash
## across to him (can't be hit), then snap to face him and strike
## (`_arrive`).
func _begin_dash_in(to: Vector3) -> void:
	state = State.DASH_IN
	state_time = 0.0
	_buffered_attack = false
	velocity = Vector3.ZERO
	_face(to)
	var stop: Vector3 = target.global_position - to.normalized() * _stop_distance(move)
	stop.y = 0.0
	var travel := flat_distance(global_position, stop)
	_dash_in_time = clampf(travel / _n.switch_dash_speed, 0.08, _n.switch_dash_max_time)
	var clip: float = _n.dash_clip_to - _n.dash_clip_from
	rig.play("dash", clip / _dash_in_time, _n.dash_clip_from)
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.tween_property(self, "global_position", stop, _dash_in_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	stats.switch_dashes += 1
	fight.dashed.emit()


## End of the dash across: snap to face the target (he may have moved)
## and strike, with a small glide if he is no longer at striking distance.
func _arrive() -> void:
	if target == null or not is_instance_valid(target) or not target.can_be_hit():
		_finish()
		return
	var to := target.global_position - global_position
	to.y = 0.0
	var tapped := _buffered_attack  # a tap during the dash: the next strike
	_begin_strike(Vector3.ZERO, to, to.length() - _stop_distance(move))
	_buffered_attack = tapped


## Plays the chosen strike (`move`) at `target`: faces him, glides `glide`
## metres to striking distance, and the blow lands after the windup.
func _begin_strike(dir: Vector3, to: Vector3, glide: float) -> void:
	_stop_tween()
	_last_target = target
	if _counter_move:
		_heavy = false
		stats.counter_strikes += 1
		fight.counter_strike_started.emit(target)
	else:
		chain_step += 1
		_heavy = chain_step % _chain.size() == 0  # the chain's last strike
	# Cut the clip in so its hit moment lands `windup` seconds from now.
	var hit_time := D4Animations.hit_time(move)
	var windup: float = minf(_n.windup, hit_time / _n.strike_speed)
	rig.play(move, _n.strike_speed, hit_time - windup * _n.strike_speed)
	state = State.STRIKE
	state_time = 0.0
	_hit_at = windup
	_impact_done = false
	_buffered_attack = false
	velocity = Vector3.ZERO
	stats.strikes += 1
	if target:
		_face(to)
		if absf(glide) > 0.05:
			# Glide to striking distance (in, or a touch back if he is too close for
			# a kick), arriving before the blow lands.
			var stop: Vector3 = target.global_position - to.normalized() * _stop_distance(move)
			stop.y = 0.0
			var time: float = clampf(absf(glide) / _n.lunge_speed, 0.05, maxf(windup - 0.02, 0.05))
			_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
			_tween.tween_property(self, "global_position", stop, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			if glide > 0.05:
				stats.lunges += 1
	elif dir.length() > 0.05:
		_face(dir)
	fight.strike_started.emit(target, move)


func _process_strike() -> void:
	velocity = Vector3.ZERO
	if not _impact_done and state_time >= _hit_at:
		_impact_done = true
		_since_last_strike = 0.0
		if _counter_move and _target_in_reach():
			_land_counter()
			return
		if _target_in_reach():
			# Milestone 6: he may block or counter it (no warning).
			match target.defend_roll():
				"block":
					target.block_strike(self)
					stats.blocked += 1
					fight.strike_blocked.emit(target)
					return
				"counter":
					var hitter := target
					var damage: float = hitter.counter_back(self)
					stats.countered += 1
					fight.strike_countered.emit(hitter)
					take_hit(hitter, damage, true)
					return
			target.take_strike(self, move, _heavy)
			stats.landed += 1
			combo += 1
			fight.strike_landed.emit(target, _heavy)
		else:
			stats.missed += 1
			fight.strike_missed.emit()
	if _counter_move:
		if _impact_done and state_time >= _hit_at + _n.cooldown:
			_next_counter()  # the next chained driver, or done
		return
	if _impact_done and _buffered_attack and state_time >= _hit_at + _n.cooldown:
		_start_strike()
		return
	if _impact_done and state_time >= _hit_at + _n.recovery:
		_finish()


## The Counter button (GDD "Counter and chain dodge"). Only while a counter
## icon shows above a driver (his heavy punch's last 0.6 s of wind-up) or
## a light attack's spark (countered alone, no chain); otherwise
## nothing happens. He dodges back out of that driver's punch (can't be
## hit), and the chain window opens: any other driver who attacks within
## it is auto-dodged too (up to four in all), and each dodge restarts the
## window. When it closes he counter-strikes each of them in turn.
func counter() -> void:
	if state == State.HIT or state == State.COUNTER or state == State.DASH:
		return
	var d := _counterable()
	if d == null:
		return
	_stop_tween()
	# Counter-strikes still owed from the chain being cut into wait for the
	# new chain's, keeping their places (and knockdowns).
	var owed: Array = []
	if _counter_move and not _impact_done and is_instance_valid(target):
		owed.append([target, _counter_place, _counter_heavy])
	owed.append_array(_counter_queue)
	owed.append_array(_leftover)
	_end_counter()
	_leftover = owed
	state = State.COUNTER
	state_time = 0.0
	_buffered_attack = false
	velocity = Vector3.ZERO
	chain = [d]
	chain_heavy = d.heavy
	_dodges = 0
	d.dodged = true
	_dodge_from(d)
	if not chain_heavy:
		_window_left = 0.0  # a light attack is countered alone, but the other
		_add_light_dodges()  # light attacks under way are dodged too
	stats.counters += 1
	fight.counter_started.emit(d)


## The driver whose "!" (heavy) or spark (light) shows with the blow
## nearest, or null.
func _counterable() -> Node3D:
	var best: Node3D = null
	for d: Node3D in fight.drivers:
		if d.counter_open() and (best == null or d.time_to_blow() < best.time_to_blow()):
			best = d
	if best:
		return best  # a heavy "!" comes first (designer change)
	for d: Node3D in fight.drivers:
		if d.light_open() and (best == null or d.time_to_blow() < best.time_to_blow()):
			best = d
	return best


## Light counter: every other light attack under way is dodged in turn.
func _add_light_dodges() -> void:
	for d: Node3D in fight.drivers:
		if not chain.has(d) and not _light_pending.has(d) and d.light_open():
			_light_pending.append(d)
			d.dodged = true


## Driver `d` waits for a counter-strike from Player 1 (in the chain being
## dodged or still owed one): he starts no new attack meanwhile.
func is_queued(d: Node3D) -> bool:
	if state == State.COUNTER and chain.has(d):
		return true
	if _counter_move and target == d and not _impact_done:
		return true
	for e: Array in _counter_queue + _leftover:
		if e[0] == d:
			return true
	return false


## A step back away from `d`, facing him; the window restarts (0.6 s after
## the 1st dodge, 0.4 s after the 2nd and 3rd).
func _dodge_from(d: Node3D) -> void:
	var away := global_position - d.global_position
	away.y = 0.0
	if away.length() < 0.01:
		away = global_transform.basis.z
	_face(-away)
	rig.play("dodge_back", _c.dodge_clip_speed, 0.0)
	_stop_tween()
	var to: Vector3 = global_position + away.normalized() * _c.dodge_distance
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.tween_property(self, "global_position", to, _c.dodge_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var windows: Array = _c.chain_windows
	_window_left = float(windows[mini(_dodges, windows.size() - 1)])
	_dodges += 1


## While dodging: join other attackers to the chain and dodge each just
## before his blow; when the window closes, start the counter-strikes.
func _process_counter(delta: float) -> void:
	velocity = Vector3.ZERO
	# Heavy chains only: another driver who starts a heavy attack (walking up
	# or winding up) while the window is open joins the chain.
	if chain_heavy and _window_left > 0.0:
		for d: Node3D in fight.drivers:
			if chain.size() >= int(_c.chain_max):
				break
			if not chain.has(d) and d.heavy_attacking() and not d.dodged:
				chain.append(d)
				_pending.append(d)
	for d: Node3D in _pending.duplicate():
		if not is_instance_valid(d) or not d.heavy_attacking():
			# He gave up or was stopped before his blow: out of the chain.
			_pending.erase(d)
			chain.erase(d)
		elif d.is_winding_up() and d.time_to_blow() <= _c.dodge_lead:
			_pending.erase(d)
			d.dodged = true
			_dodge_from(d)
			stats.chain_dodges += 1
			fight.chain_dodged.emit(d)
		elif d.is_winding_up():
			d.dodged = true  # no icon: he is already in the chain
	# Light counters (designer change): other light attacks that start
	# meanwhile are dodged too, each just before his blow; they get no
	# counter-strike.
	if not chain_heavy:
		_add_light_dodges()
	for d: Node3D in _light_pending.duplicate():
		if not is_instance_valid(d) or d.heavy or not d.is_winding_up():
			_light_pending.erase(d)
		elif d.time_to_blow() <= _c.dodge_lead:
			_light_pending.erase(d)
			_dodge_from(d)
			_window_left = 0.0
			stats.chain_dodges += 1
			fight.chain_dodged.emit(d)
	_window_left -= delta
	if _pending.is_empty() and _light_pending.is_empty() and _window_left <= 0.0 and state_time >= _c.dodge_time:
		_counter_queue.clear()
		for i in chain.size():
			_counter_queue.append([chain[i], i, chain_heavy])
		_counter_queue.append_array(_leftover)
		_leftover.clear()
		_next_counter()


## The next counter-strike in the chain, or back to normal when done.
func _next_counter() -> void:
	while not _counter_queue.is_empty():
		var next: Array = _counter_queue.pop_front()
		var d: Node3D = next[0]
		if not is_instance_valid(d) or not d.can_be_hit():
			continue
		_counter_move = true
		_counter_place = next[1]
		_counter_heavy = next[2]
		target = d
		move = "counter_strike"
		var to := d.global_position - global_position
		to.y = 0.0
		var glide := to.length() - _stop_distance(move)
		if glide > _n.long_lunge:
			_begin_dash_in(to)
		else:
			_begin_strike(Vector3.ZERO, to, glide)
		return
	var tapped := _buffered_attack
	_end_counter()
	_buffered_attack = tapped
	_finish()


## A counter-strike's blow. The first two chained drivers can't block or
## counter it. Designer change: the third may block it (no damage, the
## strike doesn't count); the fourth may block it and hit back.
func _land_counter() -> void:
	var d := target
	if _counter_place == 2 and randf() < _c.third_block_chance:
		d.block_strike(self)
		stats.counters_blocked += 1
		fight.counter_blocked.emit(d)
		return
	if _counter_place >= 3 and randf() < _c.fourth_counter_chance:
		var damage: float = d.counter_back(self)
		stats.counters_countered += 1
		fight.counter_countered.emit(d)
		take_hit(d, damage, true)
		return
	# Designer change: a countered heavy knocks the first two of the chain
	# (the one who started it and the next) down at once.
	var knock: bool = _counter_heavy and _counter_place < int(_c.heavy_counter_knockdowns)
	d.take_strike(self, move, false, knock)
	stats.landed += 1
	stats.counters_landed += 1
	combo += 1
	fight.strike_landed.emit(d, false)
	fight.counter_landed.emit(d, _counter_place)


## A heavy counter chain is under way (dodging, or its counter-strikes):
## light attacks are harmless and new ones wait (designer change).
func heavy_chain_running() -> bool:
	return chain_heavy and not chain.is_empty() and (state == State.COUNTER or _counter_move)


## Drivers outside the heavy chain are slowed: from the counter until its
## last counter-strike lands (designer change).
func slow_others() -> bool:
	return heavy_chain_running() and not (_counter_move and _impact_done and _counter_queue.is_empty() and _leftover.is_empty())


func _end_counter() -> void:
	chain.clear()
	_pending.clear()
	_counter_queue.clear()
	_leftover.clear()
	_light_pending.clear()
	_counter_move = false


func _target_in_reach() -> bool:
	if target == null or not is_instance_valid(target) or not target.can_be_hit():
		return false
	var to := target.global_position - global_position
	to.y = 0.0
	return to.length() <= _n.strike_reach


func _finish() -> void:
	state = State.FREE
	state_time = 0.0
	if _buffered_attack:
		_buffered_attack = false
		_start_strike()


func _stop_tween() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = null


func _play_loop(anim_name: String) -> void:
	if rig.current() != anim_name:
		rig.play(anim_name)


## Turns at once to face `dir` (flat).
func _face(dir: Vector3) -> void:
	dir.y = 0.0
	if dir.length() > 0.01:
		rotation.y = atan2(-dir.x, -dir.z)


## How far from the target's centre he stops for `strike`: its reach at the
## hit moment (at least min_reach) plus a gap for the target's body.
func _stop_distance(strike: String) -> float:
	var a := D4Animations.library().get_animation(strike)
	var reach: float = a.get_meta("reach", 0.0) if a else 0.0
	return maxf(reach, _n.min_reach) + _n.body_gap


static func flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Driver `d` leaves the fight: out of the chain and every list.
func forget(d: Node3D) -> void:
	chain.erase(d)
	_pending.erase(d)
	_light_pending.erase(d)
	_counter_queue = _counter_queue.filter(func(e: Array) -> bool: return e[0] != d)
	_leftover = _leftover.filter(func(e: Array) -> bool: return e[0] != d)
	if target == d:
		target = null
