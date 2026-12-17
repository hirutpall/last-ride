class_name FreeflowSession
extends Node3D
## One whole Draft 3 freeflow fight, ready to drop into any scene: Player 1,
## Driver A, the fight rules, the camera, the HUD, the reinforcements, and the
## countdown with the police ending. Used by the real game (after the snap)
## and by the test arena.
##
##   start(player_at, driver_at, road_point, road_direction)
##
## It also takes the fight controls (F / Q / Space, the touch buttons and
## stick) and the Draft 3 debug keys (GDD working rule 8):
##   B  Drivers B-F join at once        H  Player 1's health 400/200/100/20
##   K  target one strike from a knockdown   J  target to his finisher stage
##   Z  slow motion x1/0.5/0.25/0.1     P  drivers passive on/off
##   O  countdown -10 s

signal restart_requested

const SLOW_SPEEDS := [1.0, 0.5, 0.25, 0.1]
const DEBUG_HEALTH := [400.0, 200.0, 100.0, 20.0]
const DEBUG_TIME_STEP := 10.0

var fight: FreeflowFight
var player: FreeflowPlayer
var camera: FightCamera
var hud: FreeflowHud
var ending: FreeflowEnding
var reinforcements: FreeflowReinforcements
## False: the debug keys above are ignored.
var debug_keys := true
var slow_index := 0
var running := false

var _health_index := 0


## Builds the fight with Player 1 at `player_at` facing Driver A at
## `driver_at`. The five autos and the police use the road through
## `road_point` running along `road_direction`. The countdown starts now.
func start(player_at: Vector3, driver_at: Vector3, road_point: Vector3, road_direction: Vector3) -> void:
	fight = FreeflowFight.new()
	add_child(fight)
	player = FreeflowPlayer.new()
	player.name = "Player1"
	player.position = Vector3(player_at.x, 0, player_at.z)
	var to_driver := driver_at - player_at
	player.rotation.y = atan2(-to_driver.x, -to_driver.z)
	add_child(player)
	fight.set_player(player)

	var a := FreeflowDriver.new()
	a.setup(0)
	a.position = Vector3(driver_at.x, 0, driver_at.z)
	a.rotation.y = atan2(to_driver.x, to_driver.z)
	fight.add_driver(a)
	add_child(a)

	reinforcements = FreeflowReinforcements.new()
	add_child(reinforcements)
	reinforcements.begin(fight, self, road_point, road_direction)

	camera = FightCamera.new()
	add_child(camera)
	camera.begin(fight)
	player.view = camera

	hud = FreeflowHud.new()
	add_child(hud)
	hud.watch(fight, camera)
	hud.attack_pressed.connect(player.attack)
	hud.counter_pressed.connect(player.counter)
	hud.dodge_pressed.connect(player.dodge)
	hud.touch.look_dragged.connect(camera.add_look)
	hud.restart_pressed.connect(func() -> void: restart_requested.emit())

	ending = FreeflowEnding.new()
	add_child(ending)
	ending.begin(fight, hud, road_point, road_direction)
	running = true


func _process(_delta: float) -> void:
	if running:
		player.stick = hud.touch.move_vector


func _unhandled_input(event: InputEvent) -> void:
	if not running:
		return
	if event.is_action_pressed("attack"):
		player.attack()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("block"):
		player.counter()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("dodge"):
		player.dodge()
		get_viewport().set_input_as_handled()
	elif debug_keys and event is InputEventKey and event.pressed and not event.echo:
		var used := true
		match event.physical_keycode:
			KEY_Z:
				slow_index = (slow_index + 1) % SLOW_SPEEDS.size()
				Engine.time_scale = SLOW_SPEEDS[slow_index]
			KEY_P:
				toggle_passive()
			KEY_B:
				spawn_extra_drivers()
			KEY_K:
				one_from_knockdown()
			KEY_J:
				skip_to_finisher()
			KEY_H:
				cycle_health()
			KEY_O:
				ending.skip_time(DEBUG_TIME_STEP)
			_:
				used = false
		if used:
			get_viewport().set_input_as_handled()


## DEBUG: Drivers B to F join at once, their autos already parked.
func spawn_extra_drivers() -> void:
	reinforcements.arrive_now()


## DEBUG: the current target (or nearest driver) one strike from a knockdown.
func one_from_knockdown() -> void:
	var d := _debug_target()
	if d:
		d.set_one_from_knockdown()


## DEBUG: skip the current target (or nearest driver) to his finisher stage.
func skip_to_finisher() -> void:
	var d := _debug_target()
	if d:
		d.set_finisher_ready()


## DEBUG: sets Player 1's health to the next test value.
func cycle_health() -> void:
	_health_index = (_health_index + 1) % DEBUG_HEALTH.size()
	player.set_health(DEBUG_HEALTH[_health_index])


## DEBUG: every driver stops / starts attacking (not after the fight ends).
func toggle_passive() -> void:
	if ending.is_over or player.is_defeated():
		return
	for d in fight.drivers:
		d.passive = not d.passive


## Debug readout lines: Player 1, every driver, totals, speed, the keys.
func debug_lines() -> Array[String]:
	var s := fight.stats
	var lines: Array[String] = [
		"Countdown %.1f s%s    Player 1: %s   health %d   target: %s   next strike in chain: %d" % [
			ending.time_left, "   (police called)" if ending.is_over else "",
			FreeflowPlayer.State.keys()[player.state], roundi(player.health),
			player.target.letter if player.target else "-", player.chain_index + 1],
	]
	for d in fight.drivers:
		var down := "   down %.1f s" % d.state_time if d.state == FreeflowDriver.State.DOWN else ""
		lines.append("Driver %s: %s   strikes %d/%d to knockdown %d   knockdowns %d   total %d%s%s%s" % [
			d.letter, FreeflowDriver.State.keys()[d.state], d.stage_strikes, d.strikes_needed(), d.knockdowns + 1,
			d.knockdowns, d.strikes_taken, down,
			"   WOBBLING" if d.is_wobbling() else ("   FINISHER-READY" if d.is_finisher_ready() else ""),
			("   PASSIVE" if d.passive else "") + ("   ATTACKER" if fight.attackers.has(d) else "")])
	lines.append_array([
		"Strikes %d   misses %d   counters %d   hits taken %d   dodges %d   his attacks avoided %d" % [
			s.strikes, s.misses, s.counters, s.hits_taken, s.dodges, s.attacks_dodged],
		"Finishers %d   drivers out %d   health regained %d    speed x%s    drivers in the fight: %d%s" % [
			s.finishers, s.drivers_out, s.health_regained, str(SLOW_SPEEDS[slow_index]), fight.drivers_left(),
			"   (last driver: 2 s down, can be hit on the ground)" if fight.drivers_left() == 1 else ""],
		"WASD move  F attack  Q counter (when ! shows)  Space dodge  |  Z slow-mo  P passive  B drivers B-F  K one from knockdown  J finisher stage  H health  O timer -10 s",
	])
	return lines


func _debug_target() -> FreeflowDriver:
	if player.target and fight.drivers.has(player.target):
		return player.target
	return fight.nearest_driver(player.global_position)


func _exit_tree() -> void:
	Engine.time_scale = 1.0
