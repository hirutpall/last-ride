class_name PoliceCar
extends Node3D
## Placeholder police car: a white box with flashing red / blue light boxes
## and a siren. arrive() drives it in from behind and stops it next to the
## fight, then emits `arrived`. Built in code from grey-box shapes.

signal arrived

const FLASH_INTERVAL := 0.25

var _red: StandardMaterial3D
var _blue: StandardMaterial3D
var _flash_time := 0.0
var _flash_on := false
var _siren: AudioStreamPlayer


func _ready() -> void:
	visible = false
	var real := D27Traffic.on()   # Draft 27: a white SUV with the lights on its roof
	if real:
		add_child(D27Traffic.make("suv", Color(0.9, 0.9, 0.88)))
	else:
		_box(Vector3(1.9, 0.9, 4.4), Vector3(0, 0.75, 0), _flat(Color(0.95, 0.95, 0.95)))
		_box(Vector3(1.7, 0.6, 2.2), Vector3(0, 1.5, 0.2), _flat(Color(0.15, 0.2, 0.35)))
	_red = _flat(Color(1, 0, 0))
	_blue = _flat(Color(0, 0.3, 1))
	_box(Vector3(0.5, 0.12 if real else 0.2, 0.22 if real else 0.3), Vector3(-0.3, 1.8 if real else 1.9, 0.1), _red)
	_box(Vector3(0.5, 0.12 if real else 0.2, 0.22 if real else 0.3), Vector3(0.3, 1.8 if real else 1.9, 0.1), _blue)

	var lettering := Label3D.new()
	lettering.text = "POLICE"
	lettering.font_size = 64
	lettering.pixel_size = 0.005 if real else 0.012
	lettering.position = Vector3(0, 0.93, 2.19) if real else Vector3(0, 0.8, 2.25)
	lettering.modulate = Color(0.08, 0.12, 0.4) if real else Color.WHITE
	lettering.outline_size = 0 if real else 12
	add_child(lettering)

	_siren = AudioStreamPlayer.new()
	_siren.stream = PlaceholderSounds.siren()
	_siren.volume_db = -14.0
	_siren.bus = AudioCues.BUS
	add_child(_siren)


## Drives from `from_position` to `to_position` (world) in `seconds`, facing
## the way it drives, then emits `arrived`.
func arrive(from_position: Vector3, to_position: Vector3, seconds: float) -> void:
	visible = true
	global_position = from_position
	var heading := to_position - from_position
	rotation.y = atan2(-heading.x, -heading.z)
	_siren.play()
	var tween := create_tween()
	tween.tween_property(self, "global_position", to_position, seconds) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void: arrived.emit())


func _process(delta: float) -> void:
	if not visible:
		return
	_flash_time -= delta
	if _flash_time <= 0.0:
		_flash_time = FLASH_INTERVAL
		_flash_on = not _flash_on
		_red.emission_enabled = _flash_on
		_blue.emission_enabled = not _flash_on


func _box(size: Vector3, pos: Vector3, mat: StandardMaterial3D) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = mat
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	add_child(instance)


func _flat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission = color
	mat.emission_energy_multiplier = 3.0
	return mat
