class_name Boarding
extends Node
## Moves the player between "seated in the auto" and "on foot", and swaps
## the camera and on-screen controls to match. Used by the shop visit and
## the confrontation, so getting in and out always works the same way.

@export var auto_path: NodePath
@export var player_path: NodePath
@export var hud_path: NodePath
@export var follow_camera_path: NodePath
@export var chase_camera_path: NodePath

var _auto: AutoRickshaw
var _player: Player
var _hud: Hud
var _follow_camera: FollowCamera
var _chase_camera: ChaseCamera


func _ready() -> void:
	_auto = get_node(auto_path)
	_player = get_node(player_path)
	_hud = get_node(hud_path)
	_follow_camera = get_node(follow_camera_path)
	_chase_camera = get_node(chase_camera_path)


## True while the player is walking around (not seated in the auto).
func player_is_out() -> bool:
	return _player.active


## Where a spot beside the auto is in the world. `local` is in the auto's own
## space: -X = its left (shop / shoulder side), -Z = its front.
func beside_auto(local: Vector3) -> Vector3:
	return _auto.global_transform * local


## The player steps out at `local_exit` (auto space), facing `facing_yaw`,
## and the third-person camera and on-foot controls take over.
func get_out(local_exit: Vector3, facing_yaw: float) -> void:
	if _player.active:
		return
	_auto.set_passenger_visible(false)
	_player.place(beside_auto(local_exit), facing_yaw)
	_player.set_active(true)
	_follow_camera.begin(_player, facing_yaw)
	_hud.set_on_foot_controls(true)


## The player sits back in the auto; the chase camera takes over.
func get_in() -> void:
	_player.set_active(false)
	_auto.set_passenger_visible(true)
	_hud.set_on_foot_controls(false)
	_hud.set_interact("")
	_chase_camera.snap_to_target()
	_chase_camera.make_current()
