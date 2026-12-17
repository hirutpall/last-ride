class_name FreeflowDriver
extends CharacterBody3D
## One auto driver (A to F) in the Draft 3 freeflow fight.
##
##  - Waits about 2.4 m from Player 1, circling, facing him.
##  - When his attack is due (about every 2.5 s, x0.7 to x1.3) and he is
##    allowed to attack (`may_attack`, the two-attacker rule from Milestone 6),
##    he moves in and winds up. A warning icon shows above his head for the
##    0.6 s counter window, then he swings.
##  - A strike on him staggers him and pushes him back; it also interrupts
##    his wind-up (his attack is lost).
##  - Knockdowns (GDD "Knockdowns, strike counts and the finisher"): he has
##    his own strike count, which never resets. 6, 5, 4 and 3 strikes knock
##    him down 1st to 4th time. Down 4 s, then 1 s to get up; meanwhile he
##    can't attack or be hit. If he is the last driver left: down 2 s, and
##    Player 1 can hit him on the ground (those strikes count).
##  - One strike from a knockdown he wobbles. Each knockdown leaves him
##    slumping and limping more.
##  - After the 4th knockdown and get-up he is finisher-ready: a gold icon
##    shows above his head. Player 1 tapping Attack towards him plays the 2 s
##    finisher (begin_finished); he reacts, falls and is out for good.
##    (Last driver: he can also be finished lying on the ground.)
##  - stun(): stunned while Player 1 finishes another driver, then resumes.
##  - Driver A only (GDD "The fight sequence"): request_lunge_back() makes
##    him attack at once (a normal attack with the icon); request_call()
##    makes him take out his phone and call for 2 s. He can't be hurt while
##    calling, and the call always completes (after a knockdown, once up).
##  - Not in an attack slot, he circles further out (4.2 m); drivers keep a
##    little space between each other.
## Numbers come from [freeflow_driver], [freeflow], [knockdowns], [finisher].

signal warning_started(driver: FreeflowDriver)
signal warning_ended(driver: FreeflowDriver)
signal attack_landed(driver: FreeflowDriver)
signal attack_missed(driver: FreeflowDriver)
signal struck(driver: FreeflowDriver, heavy: bool)
## His strike count reached the knockdown number (`number` = 1st, 2nd...).
signal knocked_down(driver: FreeflowDriver, number: int)
signal got_up(driver: FreeflowDriver)
## One strike from his next knockdown.
signal wobble_started(driver: FreeflowDriver)
## Finisher-ready icon appears (after his 4th knockdown and get-up).
signal finisher_ready(driver: FreeflowDriver)
## The finisher is over: he is out for good.
signal out(driver: FreeflowDriver)
## His lunge back is over (it landed, missed, was countered or interrupted).
signal lunge_back_done(driver: FreeflowDriver)
signal call_started(driver: FreeflowDriver)
signal call_ended(driver: FreeflowDriver)

enum State { WAIT, MOVE_IN, WINDUP, SWING, STAGGER, DOWN, GETUP, STUNNED, FINISHED, OUT, CALLING }

const SWING_IMPACT := 0.13
const MOVE_IN_TIMEOUT := 3.0

## Letter A to F.
var letter := "A"
var player: Node3D
## The fight he is in (tells him if he is the last driver left).
var fight: Node
## Set by the fight: only drivers in an attack slot may attack.
var may_attack := true
## Debug: never attack.
var passive := false

var rig: HumanoidRig
var state := State.WAIT
var state_time := 0.0
## Every strike that ever counted on him.
var strikes_taken := 0
## Knockdowns so far (0-4). 4 = finisher-ready.
var knockdowns := 0
## Strikes towards his next knockdown (starts again at 0 after each one).
var stage_strikes := 0
## Seconds until his next attack is due.
var attack_in := 0.0

var _walk_speed: float
var _run_speed: float
var _circle_distance: float
var _circle_speed: float
var _attack_distance: float
var _attack_reach: float
var _interval: float
var _interval_min: float
var _interval_max: float
var _hit_stun: float
var _knockback: float
var _window: float
var _needed: Array
var _down_time: float
var _down_time_last: float
var _getup_time: float
var _speed_loss: float
var _down_for := 0.0
var _stun_time := 0.0
var _push := Vector3.ZERO
var _circle_dir := 1.0
var _circle_flip_in := 2.0
## Stage circle and call bubble above his head.
var markers: DriverMarkers
var _icon: Label3D
var _finisher_icon: MeshInstance3D
var _finisher_length := 2.0
var _attack_damage := 10.0
var _lunge_back_pending := false
var _lunging_back := false
var _lunge_scale := 1.6
var _call_pending := false
var _call_time := 2.0
var _waiting_distance := 4.2
var _personal_space := 1.3
var _shape: CollisionShape3D
var _rng := RandomNumberGenerator.new()


## Builds the body for driver `letter_index` (0 = A).
func setup(letter_index: int) -> void:
	var names: Array = Config.value("humanoid", "driver_names")
	var trousers: Array = Config.value("humanoid", "driver_trouser_colors")
	var towels: Array = Config.value("humanoid", "driver_towels")
	letter = str(names[letter_index])
	name = "Driver" + letter
	rig = HumanoidRig.new()
	rig.setup(HumanoidRig.Look.DRIVER, Config.value("humanoid", "driver_shirt_color"),
			towels[letter_index], trousers[letter_index])
	add_child(rig)


func _ready() -> void:
	_walk_speed = Config.value("freeflow_driver", "walk_speed")
	_run_speed = Config.value("freeflow_driver", "run_speed")
	_circle_distance = Config.value("freeflow_driver", "circle_distance")
	_circle_speed = Config.value("freeflow_driver", "circle_speed")
	_attack_distance = Config.value("freeflow_driver", "attack_distance")
	_attack_reach = Config.value("freeflow_driver", "attack_reach")
	_interval = Config.value("freeflow_driver", "attack_interval")
	_interval_min = Config.value("freeflow_driver", "attack_interval_min")
	_interval_max = Config.value("freeflow_driver", "attack_interval_max")
	_hit_stun = Config.value("freeflow_driver", "hit_stun")
	_knockback = Config.value("freeflow_driver", "knockback")
	_window = Config.value("freeflow", "counter_window")
	_needed = Config.value("knockdowns", "strikes_needed")
	_down_time = Config.value("knockdowns", "down_time")
	_down_time_last = Config.value("knockdowns", "down_time_last_driver")
	_getup_time = Config.value("knockdowns", "getup_time")
	_speed_loss = Config.value("knockdowns", "speed_loss_per_knockdown")
	_finisher_length = Config.value("finisher", "length")
	_attack_damage = Config.value("freeflow_driver", "attack_damage")
	_lunge_scale = Config.value("reinforcements", "lunge_back_speed_scale")
	_waiting_distance = Config.value("attackers", "waiting_circle_distance")
	_personal_space = Config.value("attackers", "personal_space")
	_rng.randomize()

	_shape = CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.75
	_shape.shape = capsule
	_shape.position.y = 0.875
	add_child(_shape)

	# The counter warning icon (GDD: flashes above his head for 0.6 s).
	_icon = Label3D.new()
	_icon.text = "!"
	_icon.font_size = 160
	_icon.outline_size = 24
	_icon.modulate = Color(1, 0.2, 0.1)
	_icon.pixel_size = 0.004
	_icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_icon.no_depth_test = true
	_icon.position = Vector3(0, 2.4, 0)
	_icon.visible = false
	add_child(_icon)

	# The finisher-ready icon: a spinning gold diamond above his head.
	_finisher_icon = MeshInstance3D.new()
	var diamond := BoxMesh.new()
	diamond.size = Vector3(0.3, 0.3, 0.3)
	_finisher_icon.mesh = diamond
	var gold := StandardMaterial3D.new()
	gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gold.albedo_color = Color(1.0, 0.78, 0.1)
	gold.no_depth_test = true
	gold.render_priority = 1
	_finisher_icon.material_override = gold
	_finisher_icon.position = Vector3(0, 2.75, 0)
	_finisher_icon.rotation = Vector3(deg_to_rad(45), 0, deg_to_rad(45))
	_finisher_icon.visible = false
	add_child(_finisher_icon)

	# Knockdown-stage circle and the phone-call speech bubble.
	markers = DriverMarkers.new()
	add_child(markers)
	markers.phone = rig.phone
	markers.head = rig.joints["head"]

	if attack_in <= 0.0:  # the fight may have set his first attack already
		_reset_attack_timer()
	if player:
		rig.look_target = player


## Strikes needed for his next knockdown (0 once he is finisher-ready).
func strikes_needed() -> int:
	return int(_needed[knockdowns]) if knockdowns < _needed.size() else 0


## True after his 4th knockdown: the next blow is the finisher (Milestone 4).
func is_finisher_ready() -> bool:
	return knockdowns >= _needed.size()


## One strike from his next knockdown.
func is_wobbling() -> bool:
	return not is_finisher_ready() and stage_strikes == strikes_needed() - 1


func is_down() -> bool:
	return state == State.DOWN or state == State.GETUP


## True if tapping Attack towards him now plays the finisher: finisher-ready
## and on his feet, or (last driver only) lying on the ground.
func can_be_finished() -> bool:
	if not is_finisher_ready():
		return false
	if state in [State.GETUP, State.FINISHED, State.OUT, State.CALLING]:
		return false
	if state == State.DOWN:
		return _is_last_driver()
	return true


func is_calling() -> bool:
	return state == State.CALLING


## True while he is lunging back at Player 1 (Driver A, after the first strike).
func is_lunging_back() -> bool:
	return _lunging_back


## True if he may hold an attack slot now: on his feet, not calling, not out,
## and not passive (debug, or Player 1 defeated).
func can_take_slot() -> bool:
	return not passive and state in [State.WAIT, State.MOVE_IN, State.WINDUP, State.SWING, State.STAGGER, State.STUNNED]


## Driver A: attack Player 1 at once (the lunge back), as soon as he can.
func request_lunge_back() -> void:
	if passive or is_out():
		lunge_back_done.emit.call_deferred(self)
		return
	_lunge_back_pending = true


## Driver A: make the phone call for `time` s, as soon as he is on his feet.
func request_call(time: float) -> void:
	_call_time = time
	_call_pending = true


## True once the finisher has put him out for good.
func is_out() -> bool:
	return state == State.FINISHED or state == State.OUT


## True while the counter window is open (the icon shows).
func is_counterable() -> bool:
	return state == State.WINDUP


## True if a strike can land on him now. On the ground only if he is the
## last driver left; never while getting up.
func can_be_hit() -> bool:
	if state in [State.GETUP, State.FINISHED, State.OUT, State.CALLING]:
		return false
	if state == State.DOWN:
		return _is_last_driver()
	return true


## True if Player 1 may pick him as a target.
func can_be_targeted() -> bool:
	return can_be_hit()


## Player 1 is defeated: he stops attacking and stands watching.
func stand_down() -> void:
	passive = true
	_lunge_back_pending = false
	if state in [State.MOVE_IN, State.WINDUP, State.SWING, State.STUNNED]:
		_end_warning()
		_set_state(State.WAIT)


## Player 1 is finishing another driver: stunned for `time`, his attack (if
## any) is lost, then he resumes. A driver on the ground stays down.
func stun(time: float) -> void:
	if state in [State.DOWN, State.GETUP, State.FINISHED, State.OUT, State.CALLING]:
		return
	_end_warning()
	_set_state(State.STUNNED)
	_stun_time = time
	rig.play("stunned")


## Player 1 starts the finisher on him. He plays the reaction for the 2 s
## move, then lies still, out for good.
func begin_finished(by: Node3D) -> void:
	_end_warning()
	_finisher_icon.visible = false
	var was_down := state == State.DOWN
	_set_state(State.FINISHED)
	_shape.disabled = true
	if by:
		_face(by.global_position - global_position)
	if was_down:
		rig.play("lying")
	else:
		rig.play("finisher_react", rig.length_of("finisher_react") / _finisher_length)


## DEBUG: skips straight to his finisher stage (4 knockdowns done).
func set_finisher_ready() -> void:
	knockdowns = _needed.size()
	stage_strikes = 0
	rig.injury = knockdowns
	if not is_down():
		finisher_ready.emit(self)


## Player 1 countered his wind-up: his attack is lost and he stands stunned
## until the counter's blow lands (take_strike).
func countered() -> void:
	_end_warning()
	_set_state(State.STAGGER)
	_stun_time = 1.0
	rig.play("fight_idle")
	_reset_attack_timer()


## A strike from Player 1 lands. Returns true if it counted.
func take_strike(from: Node3D, heavy: bool) -> bool:
	if not can_be_hit():
		return false
	strikes_taken += 1
	if state == State.WINDUP or state == State.MOVE_IN:
		_reset_attack_timer()  # interrupted: this attack is lost
	_end_warning()

	if not is_finisher_ready():
		stage_strikes += 1
		if stage_strikes >= strikes_needed():
			_knock_down()
			struck.emit(self, true)
			return true
		if is_wobbling():
			wobble_started.emit(self)

	if state == State.DOWN:
		# Last driver, hit on the ground: it counts but he stays down.
		struck.emit(self, heavy)
		return true

	_set_state(State.STAGGER)
	_stun_time = _hit_stun * (1.4 if heavy else 1.0)
	var away := global_position - from.global_position
	away.y = 0.0
	_push = away.normalized() * _knockback * (1.6 if heavy else 1.0) / _stun_time if away.length() > 0.01 else Vector3.ZERO
	rig.play("hit_heavy" if heavy else "hit_light")
	struck.emit(self, heavy)
	return true


## DEBUG: puts him one strike from his next knockdown.
func set_one_from_knockdown() -> void:
	if not is_finisher_ready():
		stage_strikes = strikes_needed() - 1
		wobble_started.emit(self)


func _knock_down() -> void:
	var was_down := state == State.DOWN
	knockdowns += 1
	stage_strikes = 0
	rig.injury = knockdowns
	_set_state(State.DOWN)
	_down_for = _down_time_last if _is_last_driver() else _down_time
	_shape.disabled = true  # Player 1 can step over him
	if not was_down:
		rig.play("knockdown")
	knocked_down.emit(self, knockdowns)


func _physics_process(delta: float) -> void:
	state_time += delta
	if player == null:
		return
	var to := player.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	var dir := to / dist if dist > 0.01 else -global_transform.basis.z
	velocity = Vector3.ZERO
	var speed_scale := 1.0 - _speed_loss * knockdowns

	# The attack rhythm runs from the start of one attack to the start of the
	# next (GDD: about every 2.5 s), so it keeps counting during his swing.
	if not passive and may_attack and state in [State.WAIT, State.MOVE_IN, State.WINDUP, State.SWING]:
		attack_in -= delta

	match state:
		State.WAIT:
			if _call_pending:
				_call_pending = false
				_set_state(State.CALLING)
				rig.play("phone_call", rig.length_of("phone_call") / _call_time)
				markers.show_bubble(_call_time)
				call_started.emit(self)
			elif _lunge_back_pending:
				_lunge_back_pending = false
				_set_state(State.MOVE_IN)
				_lunging_back = true
				rig.play("lunge_back")
			elif attack_in <= 0.0 and may_attack and not passive:
				_set_state(State.MOVE_IN)
				_reset_attack_timer()  # the next attack is due this long after this one starts
			else:
				_keep_distance(dir, dist, delta, speed_scale)
		State.MOVE_IN:
			_face(dir)
			if dist <= _attack_distance:
				_begin_windup()
			elif state_time > MOVE_IN_TIMEOUT or (not _lunging_back and (not may_attack or passive)):
				_reset_attack_timer()
				_set_state(State.WAIT)
			elif _lunging_back:
				velocity = dir * _run_speed * _lunge_scale * speed_scale
			else:
				velocity = dir * _run_speed * speed_scale
				_play_loop("run")
		State.WINDUP:
			_face(dir)
			if state_time >= _window:
				_end_warning()
				_set_state(State.SWING)
				rig.play("attack_strike")
		State.SWING:
			if state_time >= SWING_IMPACT and state_time - delta < SWING_IMPACT:
				_resolve_swing()
			if state_time >= rig.length_of("attack_strike"):
				_set_state(State.WAIT)
		State.STAGGER:
			velocity = _push if state_time < _stun_time * 0.6 else Vector3.ZERO
			if state_time >= _stun_time:
				_set_state(State.WAIT)
		State.DOWN:
			if state_time >= rig.length_of("knockdown") and rig.current() == "knockdown":
				rig.play("lying")
			if state_time >= _down_for:
				_set_state(State.GETUP)
				rig.play("getup", rig.length_of("getup") / _getup_time)
		State.GETUP:
			if state_time >= _getup_time:
				_shape.disabled = false
				_reset_attack_timer()
				_set_state(State.WAIT)
				got_up.emit(self)
				if is_finisher_ready():
					finisher_ready.emit(self)
		State.STUNNED:
			if state_time >= _stun_time:
				_reset_attack_timer()
				_set_state(State.WAIT)
		State.FINISHED:
			if state_time >= _finisher_length:
				_set_state(State.OUT)
				rig.play("lying")
				rig.look_target = null
				out.emit(self)
		State.OUT:
			pass
		State.CALLING:
			_face(dir)
			if state_time >= _call_time:
				_reset_attack_timer()
				_set_state(State.WAIT)
				rig.play("fight_idle")
				call_ended.emit(self)

	markers.update_stage(mini(knockdowns, _needed.size()), is_out(), delta)
	_finisher_icon.visible = can_be_finished() and state != State.FINISHED
	if _finisher_icon.visible:
		_finisher_icon.rotate_y(3.0 * delta)

	velocity.y = 0.0
	move_and_slide()
	global_position.y = 0.0


func _keep_distance(dir: Vector3, dist: float, delta: float, speed_scale: float) -> void:
	_face(dir)
	var idle_anim := "wobble" if is_wobbling() else "circle"
	# Attackers keep close; the others circle further out.
	var ring := _circle_distance if may_attack else _waiting_distance
	var apart := _away_from_others()
	if dist > ring + 0.5:
		var far := dist > ring + 3.0
		velocity = dir * (_run_speed if far else _walk_speed) * speed_scale
		# A wobbling driver staggers along instead of walking normally.
		_play_loop(idle_anim if is_wobbling() else ("run" if far else "walk"))
	elif dist < ring - 0.7:
		velocity = -dir * _walk_speed * 0.7 * speed_scale
		_play_loop(idle_anim)
	else:
		# Circle sideways around Player 1, changing direction now and then.
		_circle_flip_in -= delta
		if _circle_flip_in <= 0.0:
			_circle_dir = -_circle_dir
			_circle_flip_in = _rng.randf_range(1.5, 3.5)
		velocity = dir.cross(Vector3.UP) * _circle_dir * _circle_speed * speed_scale
		_play_loop(idle_anim)
	velocity += apart * _walk_speed * speed_scale


## A push away from other drivers who are too close (zero if none).
func _away_from_others() -> Vector3:
	if fight == null:
		return Vector3.ZERO
	var push := Vector3.ZERO
	for other in fight.drivers:
		if other == self or other.is_down():
			continue
		var away: Vector3 = global_position - other.global_position
		away.y = 0.0
		var d := away.length()
		if d < _personal_space:
			push += (away / d if d > 0.01 else Vector3.RIGHT) * (1.0 - d / _personal_space)
	return push.limit_length(1.0)


func _begin_windup() -> void:
	_set_state(State.WINDUP)
	velocity = Vector3.ZERO
	rig.play("attack_windup", rig.length_of("attack_windup") / _window)
	_icon.visible = true
	warning_started.emit(self)


func _resolve_swing() -> void:
	var to := player.global_position - global_position
	to.y = 0.0
	var in_front := to.normalized().dot(-global_transform.basis.z) > 0.3
	if to.length() <= _attack_reach and in_front and player.take_hit(self, _attack_damage):
		attack_landed.emit(self)
	else:
		attack_missed.emit(self)


func _is_last_driver() -> bool:
	return fight != null and fight.drivers_left() <= 1


func _end_warning() -> void:
	if _icon.visible:
		_icon.visible = false
		warning_ended.emit(self)


func _reset_attack_timer() -> void:
	attack_in = _interval * _rng.randf_range(_interval_min, _interval_max)


func _set_state(s: State) -> void:
	state = s
	state_time = 0.0
	if _lunging_back and s not in [State.MOVE_IN, State.WINDUP, State.SWING]:
		_lunging_back = false
		lunge_back_done.emit(self)


func _play_loop(anim_name: String) -> void:
	if rig.current() != anim_name:
		rig.play(anim_name)


func _face(dir: Vector3) -> void:
	if dir.length() > 0.01:
		rotation.y = atan2(-dir.x, -dir.z)
