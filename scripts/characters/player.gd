class_name Player
extends CharacterBody3D
## The player on foot: the Draft 3 jointed humanoid (HumanoidBody), the same
## Player 1 who fights in the freeflow fight.
##
## Moves with the left virtual stick (touch) or W A S D (keyboard), relative
## to where the follow camera is looking, and turns to face where it walks.
## In the fight it always faces the driver (lock-on, easier on a phone) and
## uses its Fighter component: Attack (F), Block (hold Q), Dodge (Space), or
## the on-screen buttons.
## While riding in the auto the player is switched off (hidden, no collision)
## and the auto shows its own seated humanoid instead.

## The on-screen stick. Set by the main scene.
var controls: TouchControls
## The camera whose direction "forward" means. Set by the main scene.
var view: FollowCamera
## True while the player is walking around (not riding).
var active := false
## False freezes the player's input (e.g. once the police have arrived).
var input_enabled := true
## Draft 10 Y2: when not zero, the player walks this way on their own (the
## pending snap's walk back to the auto); set with input_enabled = false.
var guide_direction := Vector3.ZERO

var _walk_speed: float
var _turn_speed: float
var _gravity: float
var _touch_block := false
var _dodge_requested := false
var _rig: Node3D  # HumanoidRig or D4Rig (HumanoidBody)
var _flat := Vector3.ZERO
var _go := Vector3.ZERO  # Draft 28: where he wants to go (a wall stops him, not his wish)

@onready var fighter: Fighter = $Fighter
@onready var _model: Node3D = $Model
@onready var _shape: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	_walk_speed = Config.value("on_foot", "walk_speed")
	_turn_speed = Config.value("on_foot", "turn_speed")
	_gravity = Config.value("on_foot", "gravity")
	_rig = HumanoidBody.dress(_model, HumanoidBody.Who.PLAYER)
	D28Solid.player(self)
	D28People.follow(self, self)
	if _rig is D4Rig:      # Draft 28: hands on walls, feet on kerbs, his eyes
		var calm := func() -> bool: return active and not fighter.enabled and not fighter.is_down()
		D28Limbs.of(_rig, self, D28Solid.TOUCH, D28Solid.STAND, calm, func() -> Vector3: return _go)
		D28Gaze.crowd(self, _rig, calm)
		D28Posture.of(_rig, self, calm)
	set_active(false)


## Switches the walking player on (visible, collides, takes input) or off.
func set_active(on: bool) -> void:
	active = on
	visible = on
	_shape.disabled = not on
	velocity = Vector3.ZERO
	_flat = Vector3.ZERO
	set_physics_process(on)


## Puts the player at a spot, facing a direction (radians, like rotation.y).
func place(at: Vector3, facing_yaw: float) -> void:
	global_position = at
	_model.rotation.y = facing_yaw


## The on-screen BLOCK button is held down (true) or let go (false).
func set_touch_block(on: bool) -> void:
	_touch_block = on


## The on-screen DODGE button was tapped.
func request_dodge() -> void:
	_dodge_requested = true


func _physics_process(delta: float) -> void:
	var input := Vector2.ZERO
	if input_enabled:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		if controls:
			input += controls.move_vector
		input = input.limit_length(1.0)

	var yaw := view.yaw if view else 0.0
	var direction := Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, yaw)
	if guide_direction != Vector3.ZERO:
		direction = Vector3(guide_direction.x, 0.0, guide_direction.z).normalized()

	var fighting := fighter.enabled
	if fighting and input_enabled:
		if Input.is_action_just_pressed("attack"):
			fighter.attack()
		fighter.set_block(Input.is_action_pressed("block") or _touch_block)
		if Input.is_action_just_pressed("dodge") or _dodge_requested:
			fighter.dodge(direction)
	_dodge_requested = false

	var speed := _walk_speed
	if fighting:
		speed *= fighter.move_multiplier()
		if not fighter.can_move():
			direction = Vector3.ZERO
	if fighter.is_down():
		direction = Vector3.ZERO
	velocity.x = direction.x * speed + fighter.push_velocity.x
	velocity.z = direction.z * speed + fighter.push_velocity.z
	_go = Vector3(velocity.x, 0, velocity.z)
	if D28Posture.on() and not fighting:      # Draft 28: he starts and stops within a step, not at once
		_flat = _flat.move_toward(_go, (D28Posture.f("push_off") * 1.6 if _go.length() > _flat.length() else D28Posture.f("stop")) * delta)
		velocity.x = _flat.x
		velocity.z = _flat.z
	else:
		_flat = _go
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= _gravity * delta
	move_and_slide()
	HumanoidBody.animate(_rig, velocity)

	# Facing: lock onto the opponent in a fight, otherwise face the walk.
	var face := direction
	if fighting and fighter.opponent and not fighter.is_down():
		face = fighter.opponent.body.global_position - global_position
		face.y = 0.0
	if face.length() > 0.1 and not fighter.is_down():
		var target_yaw := atan2(-face.x, -face.z)
		_model.rotation.y = lerp_angle(_model.rotation.y, target_yaw,
				minf(_turn_speed * delta, 1.0))
