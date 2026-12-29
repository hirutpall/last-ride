extends "check.gd"
## The ride starts, the auto moves, he stops at the first shop with the STOP button and drives on.


func _go() -> void:
	skip_the_start()
	change_scene_to_file("res://scenes/main.tscn")
	if not await until(func() -> bool: return current_scene and current_scene.get("ride") and current_scene.ride._auto, 20.0):
		done(false, "the street did not load")
		return
	var ride: Node = current_scene.ride
	var auto: Node = current_scene.auto
	await secs(1.0)
	var from: float = auto.distance
	if not await until(func() -> bool: return auto.distance > from + 5.0, 15.0):
		done(false, "the auto does not move")
		return
	if not await until(func() -> bool: return ride.prompt == ride.Prompt.STOP, 90.0):
		done(false, "no STOP button came up (the auto is at %.0f m)" % auto.distance)
		return
	ride.press_stop()
	if not await until(func() -> bool: return ride.state == ride.State.AT_SHOP, 40.0):
		done(false, "the auto did not stop at the shop")
		return
	var shop: float = auto.distance
	ride.resume_ride()
	var on := await until(func() -> bool: return auto.distance > shop + 5.0, 15.0)
	done(on, "drove, stopped at the shop at %.0f m, drove on" % shop if on else "the auto does not drive on after the stop")
