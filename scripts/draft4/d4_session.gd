class_name D4Session
extends Node3D
## One whole Draft 4 fight, ready to drop into any scene: Player 1, Driver A,
## the brain, the camera, the HUD, impact and blur, the call and the five
## autos parked in a line (with navigation round them), the 180 s countdown
## with the police ending, and the sounds. Used by the real game after the
## snap ([draft4] fight = true).
##
##   start(player_at, driver_at, road_point, road_direction)
##
## It takes the fight controls (F / Q / Space and the touch buttons and
## stick). Debug keys: N the five autos now, P countdown -10 s, L Player 1's
## health 200 / 50 / 10 / 800.

signal restart_requested

const LETTERS := ["A", "B", "C", "D", "E", "F"]
const TEST_HEALTH := [200.0, 50.0, 10.0, 800.0]

var fight: D4Fight
var player: D4Player
var camera: D4Camera
var hud: D4Hud
var impact: D4Impact
var blur: D4Blur
var ending: D4Ending
var reinforcements: D4Reinforcements
var oops_bubble: D16Bubble  # Draft 16: Player 1's line at the call (tests read it)
var nav: D4Navigation
var audio: D4Audio
var running := false

var _rng := RandomNumberGenerator.new()
var _health_step := -1


## Builds the fight with Player 1 at `player_at` facing Driver A at
## `driver_at`. The five autos and the police use the road through
## `road_point` along `road_direction`. The countdown starts now.
func start(player_at: Vector3, driver_at: Vector3, road_point: Vector3, road_direction: Vector3) -> void:
	_rng.randomize()
	fight = D4Fight.new()
	add_child(fight)
	player = D4Player.new()
	player.name = "Player1"
	fight.set_player(player)
	player.global_position = Vector3(player_at.x, 0.0, player_at.z)
	var to_driver := driver_at - player_at
	to_driver.y = 0.0
	player.rotation.y = atan2(-to_driver.x, -to_driver.z)
	var builds := D4Builds.pick_for_fight(_rng)
	var a := add_driver("A", builds[0], Vector3(driver_at.x, 0.0, driver_at.z))
	a.rotation.y = atan2(to_driver.x, to_driver.z)
	nav = D4Navigation.new()
	add_child(nav)
	fight.nav = nav

	camera = D4Camera.new()
	add_child(camera)
	player.view = camera
	camera.begin(fight)
	hud = D4Hud.new()
	add_child(hud)
	hud.player = player
	hud.fight = fight
	hud.attack_pressed.connect(player.attack)
	hud.dash_pressed.connect(player.dash)
	hud.counter_pressed.connect(player.counter)
	hud.touch.look_dragged.connect(camera.add_look)
	D28View.Swap.on_screen(hud.touch)
	hud.restart_pressed.connect(func() -> void: restart_requested.emit())
	impact = D4Impact.new()
	add_child(impact)
	impact.watch(fight, camera)
	blur = D4Blur.new()
	blur.player = player
	add_child(blur)

	ending = D4Ending.new()
	add_child(ending)
	ending.begin(fight, hud, camera)
	reinforcements = D4Reinforcements.new()
	add_child(reinforcements)
	reinforcements.begin(fight, add_driver, road_point, road_direction, builds.slice(1))
	if not D18Fight.on() and Config.has_value("d16_lines", "enabled") and bool(Config.value("d16_lines", "enabled")):
		reinforcements.call_started.connect(_say_oops)  # Draft 16
	audio = D4Audio.new()
	add_child(audio)
	audio.watch(fight, ending, reinforcements)
	running = true


## Adds driver `letter` with `build` at `at` (the reinforcements use it too).
func add_driver(letter: String, build: int, at: Vector3) -> D4Driver:
	var names: Array = Config.value("humanoid", "driver_names")
	var i := maxi(names.find(letter), 0)
	var d := D4Driver.new()
	d.setup(letter, build, Config.value("humanoid", "driver_trouser_colors")[i], Config.value("humanoid", "driver_towels")[i])
	fight.add_driver(d)
	d.global_position = Vector3(at.x, 0.0, at.z)
	return d


func _process(_delta: float) -> void:
	if running:
		player.stick = hud.touch.move_vector


func _unhandled_input(event: InputEvent) -> void:
	if not running:
		return
	if event.is_action_pressed("attack"):
		player.attack()
	elif event.is_action_pressed("block"):
		player.counter()
	elif event.is_action_pressed("dodge"):
		player.dash()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_N:
				reinforcements.arrive_now()
			KEY_P:
				ending.skip_time(10.0)
			KEY_L:
				_health_step = (_health_step + 1) % TEST_HEALTH.size()
				player.set_health(TEST_HEALTH[_health_step])


## The fight's lines for the debug readout.
func debug_lines() -> Array[String]:
	var s := player.stats
	var lines: Array[String] = [
		"Countdown %s%s   Player 1: %s   health %d / %d   combo %d   target: %s" % [
			D4Hud.clock(ending.time_left), "   (police called)" if ending.is_over else "",
			D4Player.State.keys()[player.state], roundi(player.health), roundi(player.max_health), player.combo,
			("Driver " + player.target.letter) if player.target else "none"],
		"Drivers left %d   reinforcements: %s   strikes %d landed %d   hits taken %d   counters %d   finishers %d" % [
			fight.drivers_left(), D4Reinforcements.Phase.keys()[reinforcements.phase], s.strikes, s.landed,
			s.hits_taken, s.counters, s.finishers],
		"F attack  Q counter  Space dash  |  N autos now  P clock -10 s  L health",
	]
	for d: D4Driver in fight.drivers:
		lines.append("Driver %s (%s): %s %s   knockdowns %d" % [d.letter, D4Builds.name_of(d.build),
			"OUT" if d.out else D4Driver.Mind.keys()[d.mind], D4Driver.State.keys()[d.state], d.knockdowns])
	return lines


func _exit_tree() -> void:
	D17GameSpeed.reset()


## Designer change (Draft 6): other solid vehicles already at the fight (the
## auto Player 1 rode in, from main.gd): the navigation steers round them at
## once, and the five autos park clear of them (D4Reinforcements.keep_clear).
func keep_clear_of(vehicles: Array) -> void:
	reinforcements.keep_clear = vehicles
	fight.nav.bake(player.global_position, vehicles)


## Draft 16 ([d16_lines]): Driver A starts his call after the first hit, and
## Player 1 says his line in a speech bubble over his head.
func _say_oops() -> void:
	await get_tree().create_timer(float(Config.value("d16_lines", "oops_delay"))).timeout
	if not is_instance_valid(player) or fight.over:
		return
	oops_bubble = D16Bubble.say(self, player, str(Config.value("d16_lines", "oops_speaker")),
			str(Config.value("d16_lines", "oops_line")), float(Config.value("d16_lines", "oops_time")))
