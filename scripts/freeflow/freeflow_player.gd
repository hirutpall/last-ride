class_name FreeflowPlayer
extends CharacterBody3D
## Player 1 in the Draft 3 freeflow fight (GDD "Freeflow controls").
##
##  - Stick: walk (relative to the camera) and choose a target by direction.
##  - attack(): picks the driver the stick points at (or the nearest), lunges
##    to him if he is up to 5 m away, and strikes. Tapping again chains the
##    strikes: jab, hook, uppercut, kick, jab...
##  - counter(): only works while a driver's warning icon shows: blocks his
##    blow and strikes back (counts as a strike). Otherwise does nothing.
##  - dodge(): a quick roll away from the nearest driver; can't be hit during it.
##  - The finisher: attack() towards a finisher-ready driver lunges to him and
##    plays one 2 s move automatically (no timing). Can't be hit meanwhile.
##  - Health (GDD: 400): each driver hit takes his damage; a finisher gives
##    some back. At 0 he is defeated: he falls and can't act any more.
## Numbers come from [freeflow], [finisher] and [player_health].

signal strike_started(target: Node3D, lunged: bool)
signal strike_landed(driver: Node3D, heavy: bool)
signal strike_missed
signal counter_succeeded(driver: Node3D)
signal dodged
signal hit_taken(driver: Node3D)
signal finisher_started(driver: Node3D)
signal finisher_ended(driver: Node3D)
signal health_changed(health: float, max_health: float)
signal defeated

enum State { FREE, LUNGE, STRIKE, COUNTER, DODGE, STAGGER, FINISHER, DEFEATED }

## The strike chain: animation, the moment the blow connects (s), heavy hit.
const STRIKES := [["punch_1", 0.2, false], ["punch_2", 0.24, false], ["punch_3", 0.28, false], ["kick", 0.28, true]]
const COUNTER_IMPACT := 0.38

## The fight this player is in (gives targets and counterable drivers).
var fight: Node
## Camera used to turn stick input into a world direction.
var view: Node3D
## Stick input from the touch controls (x right, y down), added to the keys.
var stick := Vector2.ZERO
## When false, keyboard movement is ignored (e.g. tests).
var keyboard_enabled := true

var rig: HumanoidRig
var state := State.FREE
## Driver currently attacked (or last attacked).
var target: Node3D
## Next strike in the chain (0-3).
var chain_index := 0
var state_time := 0.0
## False once the fight is over (the police arrived): no more input.
var active := true
var health := 400.0
var max_health := 400.0

var _walk_speed: float
var _turn_speed: float
var _lunge_range: float
var _strike_reach: float
var _lunge_stop: float
var _lunge_speed: float
var _target_cone: float
var _chain_window: float
var _chain_cancel: float
var _dodge_distance: float
var _dodge_time: float
var _dodge_cooldown: float
var _hit_stun: float

var _strike: Array
var _impact_done := false
var _buffered_attack := false
var _since_last_strike := 99.0
var _dodge_dir := Vector3.ZERO
var _dodge_ready_in := 0.0
var _lunge_time_left := 0.0
## The current lunge ends in the finisher rather than a strike.
var _lunge_to_finish := false
var _finisher_length := 2.0


func _ready() -> void:
	_walk_speed = Config.value("freeflow", "walk_speed")
	_turn_speed = Config.value("freeflow", "turn_speed")
	_lunge_range = Config.value("freeflow", "lunge_range")
	_strike_reach = Config.value("freeflow", "strike_reach")
	_lunge_stop = Config.value("freeflow", "lunge_stop_distance")
	_lunge_speed = Config.value("freeflow", "lunge_speed")
	_target_cone = deg_to_rad(Config.value("freeflow", "target_cone"))
	_chain_window = Config.value("freeflow", "chain_window")
	_chain_cancel = Config.value("freeflow", "chain_cancel_after_impact")
	_dodge_distance = Config.value("freeflow", "dodge_distance")
	_dodge_time = Config.value("freeflow", "dodge_time")
	_dodge_cooldown = Config.value("freeflow", "dodge_cooldown")
	_hit_stun = Config.value("freeflow", "hit_stun")
	_finisher_length = Config.value("finisher", "length")
	max_health = Config.value("player_health", "max_health")
	health = max_health

	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.75
	shape.shape = capsule
	shape.position.y = 0.875
	add_child(shape)
	rig = HumanoidRig.new()
	rig.setup(HumanoidRig.Look.PLAYER, Config.value("humanoid", "player_shirt_color"))
	add_child(rig)
	rig.play("fight_idle")


## True while Player 1 can't be hurt (rolling, countering, or finishing).
func is_invulnerable() -> bool:
	return state == State.DODGE or state == State.COUNTER or state == State.FINISHER


## True once his health has run out.
func is_defeated() -> bool:
	return state == State.DEFEATED


## Health back (a driver put out). Never above the maximum.
func heal(amount: float) -> void:
	if is_defeated():
		return
	set_health(health + amount)


## Sets health (also the debug key). 0 or less defeats him.
func set_health(value: float) -> void:
	if is_defeated():
		return
	health = clampf(value, 0.0, max_health)
	health_changed.emit(health, max_health)
	if health <= 0.0:
		_defeat()


func _defeat() -> void:
	state = State.DEFEATED
	state_time = 0.0
	velocity = Vector3.ZERO
	_buffered_attack = false
	rig.play("defeated")
	defeated.emit()


## The police arrived: he stops where he is (unless already down).
func end_fight() -> void:
	active = false
	_buffered_attack = false
	if not is_defeated():
		state = State.FREE
		state_time = 0.0
		velocity = Vector3.ZERO
		rig.play("fight_idle")


## The Attack button.
func attack() -> void:
	if not active:
		return
	match state:
		State.FREE:
			_start_attack()
		State.STRIKE:
			if _impact_done and state_time >= _strike[1] + _chain_cancel:
				_start_attack()
			else:
				_buffered_attack = true
		State.LUNGE, State.COUNTER:
			_buffered_attack = true


## The Counter button: works only while a driver's warning icon shows.
func counter() -> void:
	if not active:
		return
	if state in [State.DODGE, State.STAGGER, State.COUNTER, State.FINISHER, State.DEFEATED]:
		return
	var driver: Node3D = fight.counterable_driver(self)
	if driver == null:
		return  # no icon showing: nothing happens, no penalty (GDD)
	driver.countered()
	target = driver
	_face(driver.global_position - global_position, true)
	state = State.COUNTER
	state_time = 0.0
	_impact_done = false
	_buffered_attack = false
	velocity = Vector3.ZERO
	rig.play("counter")
	counter_succeeded.emit(driver)


## The Dodge button: a roll away from the nearest driver.
func dodge() -> void:
	if not active:
		return
	if state in [State.DODGE, State.STAGGER, State.FINISHER, State.DEFEATED] or _dodge_ready_in > 0.0:
		return
	var nearest: Node3D = fight.nearest_driver(global_position)
	var away := Vector3.ZERO
	if nearest:
		away = global_position - nearest.global_position
	away.y = 0.0
	if away.length() < 0.1:
		away = global_transform.basis.z  # backwards
	_dodge_dir = away.normalized()
	_face(_dodge_dir, true)  # it is a forward roll: face the way he rolls
	state = State.DODGE
	state_time = 0.0
	_buffered_attack = false
	chain_index = 0
	rig.play("dodge_roll", rig.length_of("dodge_roll") / _dodge_time)
	dodged.emit()


## A driver's blow connects for `damage`. Returns false if Player 1 can't
## be hit now.
func take_hit(from: Node3D, damage := 0.0) -> bool:
	if is_invulnerable() or is_defeated():
		return false
	state = State.STAGGER
	state_time = 0.0
	_buffered_attack = false
	chain_index = 0
	velocity = Vector3.ZERO
	_face(from.global_position - global_position, true)
	rig.play("hit_light")
	hit_taken.emit(from)
	set_health(health - damage)
	return true


func _physics_process(delta: float) -> void:
	state_time += delta
	_since_last_strike += delta
	_dodge_ready_in = maxf(_dodge_ready_in - delta, 0.0)
	match state:
		State.FREE:
			_process_free(delta)
		State.LUNGE:
			_process_lunge(delta)
		State.STRIKE:
			_process_strike()
		State.COUNTER:
			velocity = Vector3.ZERO
			if not _impact_done and state_time >= COUNTER_IMPACT:
				_impact_done = true
				if target and target.has_method("take_strike"):
					target.take_strike(self, true)
					strike_landed.emit(target, true)
				_since_last_strike = 0.0
			if state_time >= rig.length_of("counter"):
				_finish_action()
		State.DODGE:
			velocity = _dodge_dir * (_dodge_distance / _dodge_time)
			if state_time >= _dodge_time:
				velocity = Vector3.ZERO
				_dodge_ready_in = _dodge_cooldown
				_finish_action()
		State.STAGGER:
			velocity = Vector3.ZERO
			if state_time >= _hit_stun:
				_finish_action()
		State.DEFEATED:
			velocity = Vector3.ZERO
			if state_time >= rig.length_of("defeated") and rig.current() == "defeated":
				rig.play("lying")
		State.FINISHER:
			velocity = Vector3.ZERO
			if state_time >= _finisher_length:
				var done := target
				chain_index = 0
				_buffered_attack = false
				target = null
				state = State.FREE
				state_time = 0.0
				finisher_ended.emit(done)
	velocity.y = 0.0
	move_and_slide()
	global_position.y = 0.0


func _process_free(delta: float) -> void:
	var dir := move_direction() if active else Vector3.ZERO
	velocity = dir * _walk_speed
	if dir.length() > 0.05:
		_face(dir, false, delta)
		_play_loop("run" if dir.length() > 0.6 else "walk")
	else:
		_play_loop("fight_idle")


func _process_lunge(delta: float) -> void:
	_lunge_time_left -= delta
	if target == null or not is_instance_valid(target):
		_begin_strike()
		return
	var to := target.global_position - global_position
	to.y = 0.0
	_face(to, true)
	if to.length() <= _lunge_stop or _lunge_time_left <= 0.0:
		velocity = Vector3.ZERO
		if _lunge_to_finish and target.can_be_finished():
			_begin_finisher()
		else:
			_begin_strike()
	else:
		velocity = to.normalized() * _lunge_speed


func _process_strike() -> void:
	velocity = Vector3.ZERO
	if target and is_instance_valid(target) and not _impact_done:
		var to := target.global_position - global_position
		to.y = 0.0
		_face(to, true)
		# Step in with the blow, so a driver knocked back by the last strike
		# is still in reach for this one (as long as he is within lunge range).
		var gap := to.length() - _lunge_stop
		if gap > 0.0 and to.length() <= _lunge_range:
			velocity = to.normalized() * minf(_lunge_speed * 0.5, gap / get_physics_process_delta_time())
	if not _impact_done and state_time >= _strike[1]:
		_impact_done = true
		_since_last_strike = 0.0
		if _target_in_reach():
			target.take_strike(self, _strike[2])
			strike_landed.emit(target, _strike[2])
		else:
			strike_missed.emit()
	# A tap made during this strike starts the next one once the blow is out.
	if _impact_done and _buffered_attack and state_time >= _strike[1] + _chain_cancel:
		_buffered_attack = false
		_start_attack()
		return
	if state_time >= rig.length_of(_strike[0]):
		_finish_action()


func _target_in_reach() -> bool:
	if target == null or not is_instance_valid(target) or not target.can_be_hit():
		return false
	var to := target.global_position - global_position
	to.y = 0.0
	return to.length() <= _strike_reach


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


func _start_attack() -> void:
	if _since_last_strike > _chain_window:
		chain_index = 0
	target = fight.pick_target(self, move_direction(), target)
	_lunge_to_finish = target != null and target.can_be_finished()
	if target:
		var to := target.global_position - global_position
		to.y = 0.0
		if _lunge_to_finish and to.length() <= _lunge_stop + 0.2:
			_begin_finisher()
			return
		if to.length() > _strike_reach - 0.15 or _lunge_to_finish:
			state = State.LUNGE
			state_time = 0.0
			_lunge_time_left = _lunge_range / _lunge_speed + 0.15
			_buffered_attack = false
			rig.play("lunge", 1.6)
			strike_started.emit(target, true)
			return
	strike_started.emit(target, false)
	_begin_strike()


## The finisher: one stylised 2 s move, played automatically.
func _begin_finisher() -> void:
	state = State.FINISHER
	state_time = 0.0
	velocity = Vector3.ZERO
	_buffered_attack = false
	_lunge_to_finish = false
	_face(target.global_position - global_position, true)
	rig.play("finisher", rig.length_of("finisher") / _finisher_length)
	target.begin_finished(self)
	finisher_started.emit(target)


func _begin_strike() -> void:
	_strike = STRIKES[chain_index % STRIKES.size()]
	chain_index = (chain_index + 1) % STRIKES.size()
	state = State.STRIKE
	state_time = 0.0
	_impact_done = false
	rig.play(_strike[0])


func _finish_action() -> void:
	state = State.FREE
	state_time = 0.0
	if _buffered_attack:
		_buffered_attack = false
		_start_attack()


func _play_loop(anim_name: String) -> void:
	if rig.current() != anim_name:
		rig.play(anim_name)


## Turns to face `dir` (flat). `instant` snaps, otherwise turns smoothly.
func _face(dir: Vector3, instant: bool, delta := 0.0) -> void:
	dir.y = 0.0
	if dir.length() < 0.01:
		return
	var yaw := atan2(-dir.x, -dir.z)
	rotation.y = yaw if instant else lerp_angle(rotation.y, yaw, clampf(_turn_speed * delta, 0.0, 1.0))
