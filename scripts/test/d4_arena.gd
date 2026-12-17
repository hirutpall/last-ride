extends Node3D
## Draft 4 test scene, Milestones 2-9: Player 1's freeflow moves against
## five drivers (Driver A always Fat, B to E random builds) run by the
## driver brain: at most three attack at once (circling, attacking,
## retreating); the rest wait on the outer ring, and block or counter
## some of Player 1's strikes. Milestone 3's hit flash,
## sparks, shake, hit freeze, trails and afterimages are on.
## Open scenes/test/d4_arena.tscn and press F6.
##
## Controls:  WASD / left stick   move (and choose the target by direction)
##            F / ATTACK          strike the nearest driver in the direction
##                                pressed, at any distance: dash or glide
##                                over, snap to face him and strike; tap
##                                again to chain
##            Q / COUNTER         while a "!" (heavy attack) shows over a
##                                driver: dodge back, auto-dodge up to three
##                                more heavy attackers in the chain window,
##                                then counter-strike each one. While a
##                                glowing spark (light attack) shows: dodge
##                                and counter him alone
##            Space / DASH        quick burst in the stick direction (back
##                                with the stick untouched)
##            drag the right side of the screen to turn the camera
## Debug:     B                   driver brain on / off (off: they stand)
##            K                   knock the nearest driver down (4 s + 1 s,
##                                no strike count) to watch helpers and a
##                                waiting driver taking his slot
##            J                   put the nearest driver out for good
##                                (stand-in for Milestone 8's finisher)
##            G / H               every standing driver throws a heavy /
##                                light punch now
##            T / Y               add / remove a driver (up to six)
##            V                   driver defence (block / counter) on / off
##            O                   practice: Driver A alone, brain and
##                                defence off
##            1 / 2 / 3           Driver A becomes Fat / Normal / Thin
##            X                   impact effects and blur on / off (compare)
##            Z                   slow motion (x1, x0.5, x0.25, x0.1)
##            L                   Player 1's health to 200, 50, 10, then 800
##                                (Milestone 9: test the red bar and defeat)
##            N                   (fight start) the five autos and B-F now
##            P                   countdown -10 s
##            R                   restart

## Milestone 10: start as the real fight does (scenes/test/d4_fight_start.tscn):
## Driver A alone by a road; Player 1's first strike on him brings the call
## and the five autos. Off (d4_arena.tscn): five drivers from the start.
@export var start_with_call := false

const SPEEDS := [1.0, 0.5, 0.25, 0.1]
const LETTERS := ["A", "B", "C", "D", "E", "F"]

var fight: D4Fight
var player: D4Player
var camera: D4Camera
var hud: D4Hud
var impact: D4Impact
var blur: D4Blur
## Milestone 9: the police ending.
var ending: D4Ending
const TEST_HEALTH := [200.0, 50.0, 10.0, 800.0]
var _health_step := -1
var reinforcements: D4Reinforcements
var nav: D4Navigation
var audio: D4Audio
var effects_on := true
var _speed := 0
var _last_event := ""
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	Engine.time_scale = 1.0
	_build_world()
	fight = D4Fight.new()
	add_child(fight)
	player = D4Player.new()
	fight.set_player(player)
	var builds := D4Builds.pick_for_fight(_rng)
	if start_with_call:
		_build_road()
		add_driver("A", builds[0], Vector3(0, 0, -float(Config.value("d4_arena", "driver_a_distance"))))
	else:
		for i in 5:
			add_driver(LETTERS[i], builds[i], _ring_spot(i, 5))
	# Milestone 10: the parked autos are obstacles (baked when they park).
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
	hud.attack_pressed.connect(player.attack)
	hud.dash_pressed.connect(player.dash)
	hud.counter_pressed.connect(player.counter)
	hud.fight = fight
	hud.touch.look_dragged.connect(camera.add_look)
	hud.restart_pressed.connect(_restart)
	# Milestone 9: health, defeat, the police and the end screen.
	ending = D4Ending.new()
	add_child(ending)
	ending.begin(fight, hud, camera)
	if start_with_call:
		reinforcements = D4Reinforcements.new()
		add_child(reinforcements)
		var road_z := -float(Config.value("d4_arena", "road_distance"))
		reinforcements.begin(fight, add_driver, Vector3(0, 0, road_z), Vector3.RIGHT, builds.slice(1))
		reinforcements.call_started.connect(func() -> void: _last_event = "Driver A is CALLING")
		reinforcements.autos_arriving.connect(func() -> void: _last_event = "the autos are coming")
		reinforcements.arrived.connect(func() -> void: _last_event = "Drivers B-F are in")
	# Milestone 11: the fight's sounds.
	audio = D4Audio.new()
	add_child(audio)
	audio.watch(fight, ending, reinforcements)
	fight.player_defeated.connect(func() -> void: _last_event = "PLAYER 1 DEFEATED")
	ending.police_called.connect(func(why: String) -> void: _last_event = "POLICE CALLED (%s)" % why)
	# Milestone 3: impact feel and blur.
	impact = D4Impact.new()
	add_child(impact)
	impact.watch(fight, camera)
	blur = D4Blur.new()
	blur.player = player
	add_child(blur)
	fight.strike_landed.connect(func(d: Node3D, heavy: bool) -> void:
		_last_event = "%s hit Driver %s%s" % [player.move, d.letter, "  BIG HIT" if heavy else ""])
	fight.strike_missed.connect(func() -> void: _last_event = player.move + " missed")
	fight.player_hit.connect(func(d: Node3D) -> void: _last_event = "Driver %s hit Player 1" % d.letter)
	fight.dashed.connect(func() -> void: _last_event = "dash")
	fight.counter_started.connect(func(d: Node3D) -> void: _last_event = "COUNTER on Driver " + d.letter)
	fight.chain_dodged.connect(func(d: Node3D) -> void: _last_event = "chain dodge: Driver " + d.letter)
	fight.counter_landed.connect(func(d: Node3D, place: int) -> void: _last_event = "counter-strike %d landed on Driver %s" % [place + 1, d.letter])
	fight.counter_blocked.connect(func(d: Node3D) -> void: _last_event = "Driver %s blocked the 3rd counter-strike" % d.letter)
	fight.strike_blocked.connect(func(d: Node3D) -> void: _last_event = "Driver %s BLOCKED %s" % [d.letter, player.move])
	fight.strike_countered.connect(func(d: Node3D) -> void: _last_event = "Driver %s COUNTERED %s and hit Player 1" % [d.letter, player.move])
	fight.counter_countered.connect(func(d: Node3D) -> void: _last_event = "Driver %s blocked the 4th counter-strike and hit back" % d.letter)


func add_driver(letter: String, build: int, at: Vector3) -> D4Driver:
	var names: Array = Config.value("humanoid", "driver_names")
	var i := maxi(names.find(letter), 0)
	var d := D4Driver.new()
	d.setup(letter, build, Config.value("humanoid", "driver_trouser_colors")[i], Config.value("humanoid", "driver_towels")[i])
	d.position = at
	fight.add_driver(d)
	return d


func _build_world() -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	ground.mesh = plane
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.42, 0.41, 0.38)
	ground.material_override = gm
	add_child(ground)
	# A few marks on the ground so movement reads.
	for x in range(-3, 4):
		for z in range(-3, 4):
			var mark := MeshInstance3D.new()
			var m := PlaneMesh.new()
			m.size = Vector2(0.2, 0.2)
			mark.mesh = m
			var mm := StandardMaterial3D.new()
			mm.albedo_color = Color(0.32, 0.31, 0.29)
			mark.material_override = mm
			mark.position = Vector3(x * 4.0, 0.005, z * 4.0)
			add_child(mark)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.7, 0.85)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.7, 0.75)
	env.environment.ambient_light_energy = 0.6
	add_child(env)


func _process(_delta: float) -> void:
	player.stick = hud.touch.move_vector
	var lines: Array[String] = []
	lines.append("Player 1: %s   move: %s   chain step %d   target: %s" % [
		D4Player.State.keys()[player.state], player.move, player.chain_step % 9 + 1,
		("Driver " + player.target.letter) if player.target else "none"])
	for d: D4Driver in fight.drivers:
		lines.append("Driver %s (%s): %s%s%s   %s   strikes taken %d   knockdowns %d (%s)   punches %d (hit %d, cut short %d)" % [d.letter, D4Builds.name_of(d.build), "OUT" if d.out else (D4Driver.Mind.keys()[d.mind] + (" " + d.helping.letter if d.helping else "")), " (HEAVY)" if d.is_attacking() and d.heavy else (" (light)" if d.is_attacking() else ""), "  [ATTACKER]" if d.has_slot else "", D4Driver.State.keys()[d.state], d.strikes_taken, d.knockdowns, ("FINISHER READY" if d.finisher_ready() else "finisher only") if d.needs_finisher() else "%d to next" % d.strikes_to_knockdown(), d.punches, d.punches_landed, d.punches_interrupted])
	var s := player.stats
	lines.append("Driver defence %s: blocked %d   countered %d (of %d strikes that reached a driver)" % ["on" if fight.drivers_defend else "OFF", s.blocked, s.countered, s.landed - s.counters_landed + s.blocked + s.countered])
	lines.append("Strikes %d   landed %d   missed %d   glides %d   switch dashes %d   dashes %d   hits taken %d (damage %d)   attackers %d" % [s.strikes, s.landed, s.missed, s.lunges, s.switch_dashes, s.dashes, s.hits_taken, s.damage_taken, fight.brain.attackers().size()])
	lines.append("Last: " + _last_event + ("   SLOW x%s" % SPEEDS[_speed] if _speed > 0 else ""))
	var hv := 0
	var lt := 0
	for d: D4Driver in fight.drivers:
		hv += d.heavies
		lt += d.lights
	lines.append("Driver attacks: heavy %d   light %d (%d%% heavy)   heavy waves %d" % [hv, lt, roundi(100.0 * hv / maxf(hv + lt, 1)), fight.brain.waves])
	lines.append("Counters %d   chain dodges %d   counter-strikes landed %d   blocked %d   countered %d" % [s.counters, s.chain_dodges, s.counters_landed, s.counters_blocked, s.counters_countered])
	lines.append("Health %d / %d   finishers %d   health regained %d%s%s" % [player.health, player.max_health, s.finishers, int(s.healed), "   FINISHER PLAYING" if fight.finisher_running else "", "   FIGHT OVER" if fight.over else ""])
	lines.append("Countdown %s%s   %s   nudges %d" % [D4Hud.clock(ending.time_left), " (paused)" if fight.finisher_running and ending.counting else ("" if ending.counting else " (stopped)"), ("reinforcements: " + D4Reinforcements.Phase.keys()[reinforcements.phase]) if reinforcements else "", fight.drivers.reduce(func(t, x): return t + x.nudges, 0)])
	lines.append("WASD move  F attack  Q counter  Space dash  |  B brain %s  K knock down  J put out  G/H heavy/light punch  T/Y add/remove driver  V defence  O practice  1/2/3 build A  X effects %s  Z slow-mo  L health  P clock -10 s  N autos now  R restart" % ["on" if fight.brain.enabled else "OFF", "on" if effects_on else "OFF"])
	hud.debug_label.text = "\n".join(lines)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("attack"):
		player.attack()
	elif event.is_action_pressed("block"):
		player.counter()
	elif event.is_action_pressed("dodge"):
		player.dash()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1, KEY_2, KEY_3:
				_rebuild_driver(event.keycode - KEY_1)
			KEY_G, KEY_H:
				for d: D4Driver in fight.drivers:
					if d.state == D4Driver.State.IDLE:
						d.heavy = event.keycode == KEY_G
						d.swing()
			KEY_B:
				fight.brain.enabled = not fight.brain.enabled
			KEY_K:
				var near: Node3D = fight.nearest_driver(player.global_position)
				if near:
					near.knock_down()
			KEY_J:
				var target: Node3D = fight.nearest_driver(player.global_position)
				if target:
					target.put_out()
			KEY_Y:
				if fight.drivers.size() > 1:
					fight.remove_driver(fight.drivers[-1])
			KEY_V:
				fight.drivers_defend = not fight.drivers_defend
			KEY_O:
				practice()
			KEY_T:
				if fight.drivers.size() < 6:
					add_driver(LETTERS[fight.drivers.size()], _rng.randi_range(0, 2), player.global_position + Vector3(4.0, 0, -2.0))
			KEY_X:
				_toggle_effects()
			KEY_Z:
				_speed = (_speed + 1) % SPEEDS.size()
				if impact.frozen:
					impact._saved_speed = SPEEDS[_speed]  # applied when the freeze ends
				else:
					Engine.time_scale = SPEEDS[_speed]
			KEY_N:
				if reinforcements:
					reinforcements.arrive_now()
			KEY_P:
				ending.skip_time(10.0)
			KEY_L:
				_health_step = (_health_step + 1) % TEST_HEALTH.size()
				player.set_health(TEST_HEALTH[_health_step])
			KEY_R:
				_restart()


## Debug: swap Driver A's build, keeping where he stands.
func _rebuild_driver(build: int) -> void:
	var old: D4Driver = fight.drivers[0]
	var at := old.global_position
	fight.remove_driver(old)
	var d := add_driver("A", build, at)
	fight.drivers.erase(d)
	fight.drivers.insert(0, d)


func _exit_tree() -> void:
	Engine.time_scale = 1.0


## Debug: switch the Milestone 3 effects (flash, sparks, shake, freeze,
## trails, afterimages) off and on, to compare.
func _toggle_effects() -> void:
	effects_on = not effects_on
	if effects_on:
		impact.watch(fight, camera)
		blur.player = player
	else:
		fight.strike_landed.disconnect(impact._on_strike_landed)
		fight.player_hit.disconnect(impact._on_player_hit)
		fight.counter_strike_started.disconnect(impact._on_counter_strike)
		fight.driver_knocked_down.disconnect(impact._on_knocked_down)
		fight.finisher_started.disconnect(impact._on_finisher_started)
		fight.finisher_landed.disconnect(impact._on_finisher_landed)
		fight.finisher_ended.disconnect(impact._on_finisher_ended)
		blur.player = null


## Spot `i` of `count` on a ring 4.5 m from Player 1's start, Driver A
## straight ahead of the camera.
func _ring_spot(i: int, count: int) -> Vector3:
	var angle := TAU * float(i) / float(count)
	return Vector3(sin(angle) * 4.5, 0.0, -cos(angle) * 4.5)


## Practice (and the Milestone 2-5 tests): Driver A alone, 4 m ahead of
## Player 1, brain and driver defence off.
func practice() -> void:
	fight.brain.enabled = false
	fight.drivers_defend = false
	while fight.drivers.size() > 1:
		fight.remove_driver(fight.drivers[-1])
	player.global_position = Vector3.ZERO
	player.rotation.y = 0.0
	fight.drivers[0].global_position = Vector3(0, 0, -4.0)


func _restart() -> void:
	Engine.time_scale = 1.0
	get_tree().reload_current_scene()


## Milestone 10: a road across the view, [d4_arena] road_distance metres in
## front of Player 1's start, for the autos.
func _build_road() -> void:
	var road := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, float(Config.value("d4_arena", "road_width")))
	road.mesh = plane
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.22, 0.22, 0.24)
	road.material_override = m
	road.position = Vector3(0, 0.01, -float(Config.value("d4_arena", "road_distance")))
	add_child(road)
	var line := MeshInstance3D.new()
	var lp := PlaneMesh.new()
	lp.size = Vector2(60, 0.15)
	line.mesh = lp
	var lm := StandardMaterial3D.new()
	lm.albedo_color = Color(0.9, 0.85, 0.5)
	line.material_override = lm
	line.position = road.position + Vector3(0, 0.005, 0)
	add_child(line)
