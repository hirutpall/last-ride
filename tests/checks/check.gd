extends SceneTree
## What all checks share. A check overrides _go() and ends with done(true or false, reason).
## Time is game time: secs(1.0) = 60 physics frames.

var config: Node


func _initialize() -> void:
	if not "/.godot/quick_test/" in OS.get_user_data_dir().replace("\\", "/"):
		print("Start this with tests/run.sh: it would use the real saves.")
		quit(3)
		return
	await process_frame
	config = root.get_node("Config")
	_go()


func _go() -> void:
	pass


func done(ok: bool, why: String) -> void:
	print("CHECK|%s|%s" % ["PASS" if ok else "FAIL", why])
	quit(0 if ok else 1)


func secs(t: float) -> void:
	for i in int(t * 60.0):
		await physics_frame


## Waits until what() is true; false = not within t seconds of game time.
func until(what: Callable, t: float) -> bool:
	for i in int(t * 60.0):
		if what.call():
			return true
		await physics_frame
	return what.call()


## The answers and films a new player would have to click through are taken as done (only in this test's own save folder).
func skip_the_start() -> void:
	load("res://scripts/draft18/d18_age.gd")._known = "adult"
	load("res://scripts/draft16/d16_location_menu.gd").shown = true
	load("res://scripts/draft16/d16_intro.gd").played = true
	load("res://scripts/draft24/d24_save.gd").put("story", true)
	config.override("tutorial", "enabled", false)
	config.override("d28_checkpoint", "enabled", false)
	config.override("d22_first", "enabled", false)
	config.override("d23_wake", "enabled", false)


## Palace, island, Gauhati: loads, he stands on the floor and can walk.
func open_area(scene: String) -> void:
	skip_the_start()
	change_scene_to_file(scene)
	if not await until(func() -> bool: return current_scene and current_scene.get("walk") and current_scene.walk.ui and current_scene.get("ready_") != false, 60.0):
		done(false, "the place did not finish loading")
		return
	await secs(1.0)
	var w: Node = current_scene.walk
	w.keyboard = false
	var floor_y: float = w._floor(w.at + Vector3.UP * 0.1, 1.0, 3.0)
	if floor_y == -INF or absf(w.at.y - floor_y) > 0.3:
		done(false, "Player 1 does not stand on the floor: he is at %s, the floor at %s" % [w.at, floor_y])
		return
	var best := 0.0
	for turn in 4:   # one way may be blocked by a wall
		var from: Vector3 = w.at
		w.yaw = turn * PI / 2.0
		w.stick = Vector2(0, -1)
		await secs(1.5)
		w.stick = Vector2.ZERO
		await secs(0.3)
		best = maxf(best, Vector2(w.at.x - from.x, w.at.z - from.z).length())
		if w.at.y < floor_y - 1.0:
			done(false, "Player 1 fell through the floor at %s" % w.at)
			return
	done(best > 1.0, "stands on the floor, walked %.1f m" % best if best > 1.0 else "Player 1 cannot move (%.1f m)" % best)
