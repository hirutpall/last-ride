class_name Fighter
extends Node
## Combat component. Put it as a child of a character (Player, Driver, and
## later other characters) that has a "Model" node facing -Z.
##
## It owns health and the combat state (attack, block, dodge, stagger,
## knocked down). The character's movement script asks it:
##   can_move(), move_multiplier()  and adds  push_velocity  (knockback/dodge).
## All numbers come from one section of data/draft4.cfg (stats_section).
##
## Placeholder visuals (no animations yet): a fist box punches forward, a
## guard box appears while blocking, the body leans back when staggered and
## lies flat when knocked down.

## Started a punch (lets the other fighter react, e.g. the AI may block).
signal attack_started
## Took a hit: how much health was lost, and whether it was blocked.
signal hit_received(damage: float, blocked: bool)
## Health reached 0.
signal knocked_out

enum State { IDLE, WINDUP, STRIKE, RECOVER, BLOCK, DODGE, STAGGER, DOWN }

## Which section of the data file holds this fighter's numbers.
@export var stats_section := "fight_player"
## Colour of the fist / guard placeholder boxes.
@export var limb_color := Color(0.15, 0.25, 0.6)

var state := State.IDLE
## True while the fight is on (input and AI only act then).
var enabled := false
var health: Meter
## The other fighter (set when the fight starts).
var opponent: Fighter
## Extra velocity from knockback or a dodge; the body adds it to its movement.
var push_velocity := Vector3.ZERO
## The character this component belongs to.
var body: CharacterBody3D
var attack_range: float

var _model: Node3D
var _damage: float
var _attack_angle: float
var _windup: float
var _strike_time: float
var _recover: float
var _block_multiplier: float
var _block_push: float
var _block_move_multiplier: float
var _stagger_time: float
var _knockback: float
var _push_decay: float
var _poise_time: float
var _dodge_speed: float
var _dodge_time: float
var _dodge_cooldown: float

var _state_time := 0.0
var _block_held := false
var _cooldown_left := 0.0
var _poise_left := 0.0
var _fist: MeshInstance3D
var _guard: MeshInstance3D


func _ready() -> void:
	body = get_parent()
	_model = body.get_node("Model")
	var s := stats_section
	health = Meter.new("Health", 0.0, Config.value(s, "max_health"))
	health.set_value(health.max_value)
	_damage = Config.value(s, "attack_damage")
	attack_range = Config.value(s, "attack_range")
	_attack_angle = Config.value(s, "attack_angle")
	_windup = Config.value(s, "windup")
	_strike_time = Config.value(s, "strike_time")
	_recover = Config.value(s, "recover")
	_block_multiplier = Config.value(s, "block_damage_multiplier")
	_block_push = Config.value(s, "block_push")
	_block_move_multiplier = Config.value(s, "block_move_multiplier")
	_stagger_time = Config.value(s, "stagger_time")
	_knockback = Config.value(s, "knockback")
	_push_decay = Config.value(s, "push_decay")
	_poise_time = Config.value(s, "poise_time")
	_dodge_speed = Config.value(s, "dodge_speed")
	_dodge_time = Config.value(s, "dodge_time")
	_dodge_cooldown = Config.value(s, "dodge_cooldown")
	_build_placeholders()
	_update_visuals()


func start_fight() -> void:
	enabled = true
	health.set_value(health.max_value)
	state = State.IDLE
	push_velocity = Vector3.ZERO
	_update_visuals()


func stop_fight() -> void:
	enabled = false
	_block_held = false
	push_velocity = Vector3.ZERO
	if state != State.DOWN:
		state = State.IDLE
	_update_visuals()


func is_down() -> bool:
	return state == State.DOWN


func can_move() -> bool:
	return state == State.IDLE or state == State.BLOCK


func move_multiplier() -> float:
	return _block_move_multiplier if state == State.BLOCK else 1.0


## Which way the character faces (flat, length 1).
func forward() -> Vector3:
	var f := -_model.global_transform.basis.z
	f.y = 0.0
	return f.normalized()


func attack() -> void:
	if not enabled or state != State.IDLE:
		return
	_enter(State.WINDUP, _windup)
	attack_started.emit()


func set_block(on: bool) -> void:
	_block_held = on
	if not enabled:
		return
	if on and state == State.IDLE:
		state = State.BLOCK
	elif not on and state == State.BLOCK:
		state = State.IDLE


## Quick dash in `direction` (flat). No direction = dash backwards.
func dodge(direction: Vector3) -> void:
	if not enabled or _cooldown_left > 0.0:
		return
	if not (state == State.IDLE or state == State.BLOCK or state == State.RECOVER):
		return
	direction.y = 0.0
	if direction.length() < 0.1:
		direction = -forward()
	push_velocity = direction.normalized() * _dodge_speed
	_cooldown_left = _dodge_cooldown
	_enter(State.DODGE, _dodge_time)


## Called by the opponent's punch when it lands within reach.
func receive_hit(damage: float, from_position: Vector3) -> void:
	if not enabled or state == State.DOWN or state == State.DODGE:
		return  # a dodge makes you untouchable
	var away := body.global_position - from_position
	away.y = 0.0
	away = away.normalized()
	# A block only works against hits from the front.
	var blocked := state == State.BLOCK and forward().dot(-away) > 0.0
	var amount := damage * (_block_multiplier if blocked else 1.0)
	health.add(-amount)
	push_velocity = away * (_block_push if blocked else _knockback)

	if health.value <= health.min_value:
		state = State.DOWN
		push_velocity = away * _knockback
		hit_received.emit(amount, blocked)
		_update_visuals()
		knocked_out.emit()
		return
	if not blocked and _poise_left <= 0.0:
		_enter(State.STAGGER, _stagger_time)
		_poise_left = _stagger_time + _poise_time
	hit_received.emit(amount, blocked)


func _physics_process(delta: float) -> void:
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)
	_poise_left = maxf(_poise_left - delta, 0.0)
	if state != State.DODGE:
		push_velocity = push_velocity.move_toward(Vector3.ZERO, _push_decay * delta)

	if state == State.WINDUP or state == State.STRIKE or state == State.RECOVER \
			or state == State.STAGGER or state == State.DODGE:
		_state_time -= delta
		if _state_time <= 0.0:
			_advance()
	_update_visuals()


func _advance() -> void:
	match state:
		State.WINDUP:
			_enter(State.STRIKE, _strike_time)
			_try_hit()
		State.STRIKE:
			_enter(State.RECOVER, _recover)
		_:
			if state == State.DODGE:
				push_velocity = Vector3.ZERO
			state = State.BLOCK if (_block_held and enabled) else State.IDLE


func _enter(new_state: State, duration: float) -> void:
	state = new_state
	_state_time = duration


func _try_hit() -> void:
	if opponent == null:
		return
	var to_target := opponent.body.global_position - body.global_position
	to_target.y = 0.0
	if to_target.length() > attack_range:
		return
	if rad_to_deg(forward().angle_to(to_target)) > _attack_angle:
		return
	opponent.receive_hit(_damage, body.global_position)


# --- Placeholder visuals ---------------------------------------------------

func _build_placeholders() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = limb_color

	_fist = MeshInstance3D.new()
	var fist_mesh := BoxMesh.new()
	fist_mesh.size = Vector3(0.18, 0.18, 0.22)
	fist_mesh.material = mat
	_fist.mesh = fist_mesh
	_model.add_child(_fist)

	_guard = MeshInstance3D.new()
	var guard_mesh := BoxMesh.new()
	guard_mesh.size = Vector3(0.7, 0.5, 0.12)
	guard_mesh.material = mat
	_guard.mesh = guard_mesh
	_guard.position = Vector3(0.0, 1.35, -0.48)
	_model.add_child(_guard)


func _update_visuals() -> void:
	if _fist == null:
		return
	match state:
		State.WINDUP:
			_fist.position = Vector3(0.3, 1.3, 0.05)  # pulled back
		State.STRIKE:
			_fist.position = Vector3(0.12, 1.35, -0.95)  # punch out
		_:
			_fist.position = Vector3(0.3, 1.2, -0.3)  # rest
	_fist.visible = enabled and state != State.BLOCK and state != State.DOWN
	_guard.visible = enabled and state == State.BLOCK
	match state:
		State.STAGGER:
			_model.rotation.x = 0.3  # lean back
		State.DOWN:
			_model.rotation.x = PI / 2.0  # flat on the back
		_:
			_model.rotation.x = 0.0
