class_name D33Door
extends Node
## Draft 33: the main gate of the school in the city: who goes in through it (on foot, by car, or lands behind the wall) is taken to
## the school's own area (scenes/school.tscn), so that the phone never has the city and the inside of the school at once.
## D33Scene brings him back before the gate. [d33_school] enabled = false: the school of Draft 29.2, a shell.

const INNER := Rect2(-98.0, -86.0, 134.0, 98.6)      # x, z in the frame of D29School: behind the posts of the gate

var scene: D29Scene
var _f := Transform3D()
var _gone := false


static func on() -> bool:
	return D33School.on()


func begin(s: D29Scene) -> void:
	scene = s
	_f = D29Places.frame_of(D29Plan.site("school"))


## Before the gate, looking to the street.
static func front() -> Dictionary:
	var f := D29Places.frame_of(D29Plan.site("school"))
	return {"at4": f * Vector3(0, 0.05, 19.0), "yaw": atan2(-f.basis.z.x, -f.basis.z.z)}


func _process(_delta: float) -> void:
	if _gone or scene == null or not scene.ready_ or scene.walk.ui == null or scene.watch.arena or scene.jet and scene.jet.on():
		return
	var p := scene.garage.driving.position if scene.garage.driving else scene.walk.at
	var q := _f.affine_inverse() * p
	if q.y > 1.5 or not INNER.has_point(Vector2(q.x, q.z)) or scene.watch.sniper._down or not scene.garage.driving and scene.walk.busy:
		return
	_gone = true
	D29Save.put(front())
	print("[D33Door] through the gate (d33_door.gd)")
	AudioCues.stop_all()
	D22Swap.to(get_tree(), str(Config.value("d33_school", "scene")))
