class_name D22Shield
extends Node
## Draft 22, step 5: the human shield. Keep the take down button pressed while his arm is round the
## guard's neck: he holds him before himself, the pistol over the guard's shoulder, walks slowly and
## shoots. Whoever shoots from the front hits the guard. F: letting go finishes him. The button on the
## screen: once held he keeps him, the next press finishes him (one needs the thumb for aiming).
## D22Take calls wanted() and hold(). Numbers: [d22_shield].

var pistol: D22Pistol
var watch: D22Watch
var walk: D22Walk
var guard: D22Sentry
var by_button := false
var hits := 0
var hold_test := false   # tests: as if the button were kept pressed

var _end := false


static func _f(key: String) -> float:
	return float(Config.value("d22_shield", key))


static func allowed() -> bool:
	return Config.has_value("d22_shield", "enabled") and bool(Config.value("d22_shield", "enabled"))


func begin(p: D22Pistol) -> void:
	pistol = p
	watch = p.watch
	walk = p.walk


func _key() -> bool:
	return walk.keyboard and Input.is_action_pressed("attack")


## Asked when his arm is round the neck.
func wanted() -> bool:
	return pistol.has and watch.arena == null and (hold_test or _key() or watch.take._button.held)


func hold(g: D22Sentry) -> void:
	by_button = not _key()
	guard = g
	hits = 0
	_end = false
	walk.busy = false
	pistol.aim(true)
	D22Doings.hold(g.rig, "")
	g.rig.play("pal/shielded")
	var gun := g.rig.find_child("Pistol", true, false)
	if gun:
		gun.queue_free()  # (it has fallen out of his hand)
	AudioCues.play("grab_grunt", 0.6)
	if watch.sniper:
		watch.sniper.say(str(Config.value("d22_shield", "hint_button" if by_button else "hint_key")))
	while not _end:
		await get_tree().physics_frame
		if not is_instance_valid(guard):
			break
		_step(1.0 / Engine.physics_ticks_per_second)
		if not by_button and not _key() and not hold_test:
			_end = true
	guard = null
	pistol._held_mouse = false
	pistol.aim(false)
	walk.busy = true
	g.level = walk.level()


func let_go() -> void:
	_end = true


func _step(delta: float) -> void:
	var f := Vector3.FORWARD.rotated(Vector3.UP, walk.rig.rotation.y)
	# The guard needs room before him: he gives way backwards.
	var h := watch.ray(walk.at + Vector3.UP * 1.0, walk.at + Vector3.UP * 1.0 + f * 0.8)
	if not h.is_empty():
		var short: float = 0.8 - walk.at.distance_to(Vector3(h["position"].x, walk.at.y, h["position"].z))
		walk.body.move_and_collide(-f * minf(short, 2.0 * delta))
		walk.rig.position = walk.at
	guard.position = walk.at + f * _f("before") - f.cross(Vector3.UP) * _f("beside")
	guard.rotation.y = walk.rig.rotation.y
	guard.level = walk.level()
	if guard.rig:
		var clip := "pal/shielded_go" if walk.rig.current() == "pal/shield_go" else "pal/shielded"
		if guard.rig.current() != clip:
			guard.rig.play(clip)
	guard.show_him(true)


## Does he stop a bullet that comes from `from`?
func stops(from: Vector3) -> bool:
	if guard == null:
		return false
	var d := from - walk.at
	d.y = 0.0
	return d.normalized().dot(walk.facing) > cos(deg_to_rad(_f("degrees")))


func hit() -> void:
	hits += 1
	AudioCues.play("driver_hurt", 0.8)
	pistol._blood(D22Pistol.chest(guard))
	if hits >= int(_f("holds")):
		guard.set_meta("d22_shot", true)
		_end = true
