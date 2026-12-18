class_name D5Drag
extends Node
## One NPC pulling a knocked-down driver away by his wrists (Draft 5 GDD
## "Pulling a knocked-down driver away"; designer request: the hands must
## really meet). The puller walks backwards ("drag") and the driver lies on
## his back ("dragged", lowered to the floor), head towards the puller.
##
## The clips alone don't meet (the puller's hands are about 1 m up), so
## every frame:
##  - the puller bends forward and the driver's chest lifts a little
##    ([d5_drag] puller_lean / dragged_lean);
##  - the puller is placed so the gap between his shoulders and the driver's
##    is reach_share of their two arm lengths: both arms can then reach;
##  - each side's meeting point is on the line between the two shoulders,
##    split by arm length, and both wrists bend to it (D5Reach). Left holds
##    left: they face the same way, the driver lying face up.
##
##   var drag := D5Drag.new(); add_child(drag); drag.begin(npc_rig, driver_rig)
##   drag.moving = true   # walk back at [d5_drag] speed

## The bodies that move (default: the rigs themselves, as in the showcase;
## in a fight, the NPC and the driver whose rigs these are).
var puller_body: Node3D
var driver_body: Node3D
var puller: D5Rig
var driver: D5Rig
var moving := false
## Drag speed (m/s); <= 0: [d5_drag] speed. The puller's clip plays faster
## to match (the clip walks at [d5_drag] speed).
var speed := 0.0


func begin(who_pulls: D5Rig, who_lies: D5Rig, pulls_body: Node3D = null, lies_body: Node3D = null) -> void:
	puller_body = pulls_body if pulls_body else who_pulls
	driver_body = lies_body if lies_body else who_lies
	puller = who_pulls
	driver = who_lies
	puller.play("drag")
	if speed > 0.0:
		puller.anim.speed_scale = speed / float(Config.value("d5_drag", "speed"))
		driver.anim.speed_scale = puller.anim.speed_scale
	driver.play("dragged")
	puller.reach.lean = Config.value("d5_drag", "puller_lean")
	driver.reach.lean = Config.value("d5_drag", "dragged_lean")
	puller.reach.elbow_hint = Config.value("d5_drag", "puller_elbow_hint")
	driver.reach.elbow_hint = Config.value("d5_drag", "dragged_elbow_hint")
	_place()


## Lets go: both bodies play on unbent.
func end() -> void:
	for r: D5Rig in [puller, driver]:
		if is_instance_valid(r):
			r.reach.lean = {}
			r.reach.hand_targets = {}
			r.anim.speed_scale = 1.0
	puller = null
	driver = null


func _process(delta: float) -> void:
	if puller == null or not is_instance_valid(puller) or not is_instance_valid(driver):
		return
	if moving:
		driver_body.global_position += _away() * (speed if speed > 0.0 else float(Config.value("d5_drag", "speed"))) * delta
	_place()


## The way the puller walks: from the driver's feet towards his head.
func _away() -> Vector3:
	var back := driver.global_basis.z  # Godot faces -Z; he lies head behind
	back.y = 0.0
	return back.normalized()


func _place() -> void:
	var away := _away()
	# Face the same way as the driver (towards his feet).
	puller_body.rotation.y = atan2(away.x, away.z)
	var sp := _mid(puller, "l_shoulder", "r_shoulder")
	var sd := _mid(driver, "l_shoulder", "r_shoulder")
	var lp := _arm(puller)
	var ld := _arm(driver)
	var span := (lp + ld) * float(Config.value("d5_drag", "reach_share"))
	var rise := sp.y - sd.y
	var across := sqrt(maxf(span * span - rise * rise, 0.0))
	# Where the puller's shoulders should be (horizontally), then move his
	# root by the difference.
	var want := Vector3(sd.x, sp.y, sd.z) + away * across
	var shift := want - sp
	shift.y = 0.0
	puller_body.global_position += shift
	for side in ["Left", "Right"]:
		var j := "l_shoulder" if side == "Left" else "r_shoulder"
		var a: Vector3 = puller.joints[j].global_position + shift
		var b: Vector3 = driver.joints[j].global_position
		var meet := a + (b - a) * (lp / (lp + ld))
		puller.reach.hand_targets[side] = meet
		driver.reach.hand_targets[side] = meet


func _mid(r: D5Rig, a: String, b: String) -> Vector3:
	return (r.joints[a].global_position + r.joints[b].global_position) / 2.0


## Shoulder to elbow to wrist, plus a little for the hand.
func _arm(r: D5Rig) -> float:
	var s: Vector3 = r.joints["l_shoulder"].global_position
	var e: Vector3 = r.joints["l_elbow"].global_position
	var w: Vector3 = r.joints["l_wrist"].global_position
	return s.distance_to(e) + e.distance_to(w)
