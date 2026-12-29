extends "check.gd"
## The driver snaps, the fight in the yard begins, one hit lands, one counter works.

var hits := 0
var counters := 0


func _go() -> void:
	skip_the_start()
	change_scene_to_file("res://scenes/main.tscn")
	if not await until(func() -> bool: return current_scene and current_scene.get("ride") and current_scene.ride._auto, 20.0):
		done(false, "the street did not load")
		return
	await secs(3.0)
	var main := current_scene
	main.ride.force_snap()
	if not await until(func() -> bool: return main.d4 != null and main.d4.fight and main.d4.fight.player, 60.0):
		done(false, "the fight did not start")
		return
	fight(main.d4.fight, true)


## Also for the rooftop: attack until a hit lands, then (with_counter) wait for an attack and counter it.
func fight(f: Node, with_counter: bool) -> void:
	var p: Node = f.player
	p.keyboard_enabled = false
	p.max_health = 1e6
	p.set_health(1e6)
	if not await until(func() -> bool:
		if p.locked and Engine.get_physics_frames() % 20 == 0:
			p.attack()   # after the driver's kick the game waits for ATTACK
		return not p.locked and f.drivers.size() > 0, 60.0):
		done(false, "Player 1 stays locked, or no enemy came")
		return
	f.strike_landed.connect(func(_d: Node3D, _heavy: bool) -> void: hits += 1)
	f.counter_landed.connect(func(_d: Node3D, _place: int) -> void: counters += 1)
	var hit := await until(func() -> bool:
		if Engine.get_physics_frames() % 20 == 0:
			p.attack()
		return hits > 0, 40.0)
	if not hit:
		done(false, "no hit landed in 40 seconds")
		return
	if not with_counter:
		done(true, "it started and a hit landed")
		return
	var ok := await until(func() -> bool:
		if p._counterable() != null:
			p.counter()
		return counters > 0, 90.0)
	done(ok, "it started, a hit landed, a counter worked" if ok else "a hit landed, but no counter in 90 seconds")
