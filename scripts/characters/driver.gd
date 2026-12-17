class_name Driver
extends CharacterBody3D
## The auto driver on foot: the Draft 3 jointed humanoid (HumanoidBody),
## dressed as Driver A of the freeflow fight.
##
## Milestone 6: gets out of the auto, walks a few steps onto open ground and
## turns to face the player.
## Milestone 7: fight AI. He walks up to the player, punches at intervals
## (with a slow, readable wind-up), sometimes blocks when the player starts
## a punch, and backs off if crowded. Combat itself is his Fighter component.
## While driving he is switched off and the auto shows its own seated
## humanoid instead.

## Emitted when he reaches the spot given to walk_to().
signal reached_walk_target

## Who to face when standing still (the player). Set by the main scene.
var look_target: Node3D
## True while he is out of the auto.
var active := false

var _walk_speed: float
var _turn_speed: float
var _gravity: float
var _walk_target := Vector3.ZERO
var _walking := false

# Fight AI
var _run_speed: float
var _attack_interval: float
var _attack_jitter: float
var _block_chance: float
var _block_time: float
var _keep_distance: float
var _attack_timer := 0.0
var _block_timer := 0.0
# Getting unstuck: if he wants to move but can't, sidestep for a moment.
var _stuck_time := 0.0
var _sidestep_time := 0.0
var _sidestep_sign := 1.0
var _rig: Node3D  # HumanoidRig or D4Rig (HumanoidBody)

@onready var fighter: Fighter = $Fighter
@onready var _model: Node3D = $Model
@onready var _shape: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	_walk_speed = Config.value("driver", "walk_speed")
	_turn_speed = Config.value("driver", "turn_speed")
	_gravity = Config.value("driver", "gravity")
	_run_speed = Config.value("fight_driver", "run_speed")
	_attack_interval = Config.value("fight_driver", "attack_interval")
	_attack_jitter = Config.value("fight_driver", "attack_interval_jitter")
	_block_chance = Config.value("fight_driver", "block_chance")
	_block_time = Config.value("fight_driver", "block_time")
	_keep_distance = Config.value("fight_driver", "keep_distance")
	_rig = HumanoidBody.dress(_model, HumanoidBody.Who.DRIVER_A)
	set_active(false)


func set_active(on: bool) -> void:
	active = on
	visible = on
	_shape.disabled = not on
	velocity = Vector3.ZERO
	_walking = false
	set_physics_process(on)


func place(at: Vector3, facing_yaw: float) -> void:
	global_position = at
	_model.rotation.y = facing_yaw


## Walks in a straight line to `point`, then emits reached_walk_target.
func walk_to(point: Vector3) -> void:
	_walk_target = point
	_walking = true


func is_walking() -> bool:
	return _walking


## Called when the fight starts (after fighter.opponent has been set).
func begin_fight() -> void:
	_walking = false
	_attack_timer = 1.0  # a moment before the first punch
	_block_timer = 0.0
	if fighter.opponent and not fighter.opponent.attack_started.is_connected(_on_opponent_attack):
		fighter.opponent.attack_started.connect(_on_opponent_attack)


func _physics_process(delta: float) -> void:
	var direction := Vector3.ZERO
	var speed := _walk_speed
	if fighter.enabled:
		direction = _fight_ai(delta)
		speed = _run_speed * fighter.move_multiplier()
		if not fighter.can_move():
			direction = Vector3.ZERO
		direction = _avoid_getting_stuck(direction, delta)
	elif _walking:
		var to_target := _walk_target - global_position
		to_target.y = 0.0
		if to_target.length() < 0.2:
			_walking = false
			reached_walk_target.emit()
		else:
			direction = to_target.normalized()

	velocity.x = direction.x * speed + fighter.push_velocity.x
	velocity.z = direction.z * speed + fighter.push_velocity.z
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= _gravity * delta
	move_and_slide()
	HumanoidBody.animate(_rig, velocity)

	if fighter.is_down():
		return
	# In a fight always face the player; otherwise face the walk, then the player.
	var face := direction
	if (fighter.enabled or face == Vector3.ZERO) and look_target and look_target.visible:
		face = look_target.global_position - global_position
		face.y = 0.0
	if face.length() > 0.01:
		var target_yaw := atan2(-face.x, -face.z)
		_model.rotation.y = lerp_angle(_model.rotation.y, target_yaw,
				minf(_turn_speed * delta, 1.0))


## Decides where to move this frame, and when to punch.
func _fight_ai(delta: float) -> Vector3:
	if _block_timer > 0.0:
		_block_timer -= delta
		if _block_timer <= 0.0:
			fighter.set_block(false)

	var opponent := fighter.opponent
	if opponent == null or opponent.is_down():
		return Vector3.ZERO
	var to_player := opponent.body.global_position - global_position
	to_player.y = 0.0
	var dist := to_player.length()

	_attack_timer -= delta
	if dist <= fighter.attack_range and _attack_timer <= 0.0 and fighter.state == Fighter.State.IDLE:
		fighter.attack()
		_attack_timer = _attack_interval + randf() * _attack_jitter

	if dist > fighter.attack_range * 0.8:
		return to_player.normalized()  # close in
	if dist < _keep_distance:
		return -to_player.normalized()  # too close: step back
	return Vector3.ZERO


## If he has been trying to walk but barely moving (something in the way,
## e.g. a shop counter), walk sideways for a moment to get round it.
func _avoid_getting_stuck(direction: Vector3, delta: float) -> Vector3:
	if _sidestep_time > 0.0:
		_sidestep_time -= delta
		var side := Vector3(-direction.z, 0.0, direction.x) * _sidestep_sign
		return (direction * 0.3 + side).normalized() if direction != Vector3.ZERO else side
	var moved := Vector2(get_real_velocity().x, get_real_velocity().z).length()
	if direction != Vector3.ZERO and moved < 0.3:
		_stuck_time += delta
		if _stuck_time > 0.4:
			_stuck_time = 0.0
			_sidestep_time = 0.7
			_sidestep_sign = -_sidestep_sign
	else:
		_stuck_time = 0.0
	return direction


## The player started a punch: maybe block it.
func _on_opponent_attack() -> void:
	if not fighter.enabled or fighter.state != Fighter.State.IDLE:
		return
	var dist := global_position.distance_to(fighter.opponent.body.global_position)
	if dist <= fighter.opponent.attack_range + 1.0 and randf() < _block_chance:
		fighter.set_block(true)
		_block_timer = _block_time
