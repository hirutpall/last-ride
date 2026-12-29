class_name D20RoofSession
extends D5Session
## Draft 20: one try of the rooftop fight, made by D20Roof: the yard's combat (D5Session)
## without the call, the autos, the clock and the police, plus the stick (D20Weapon) and
## the new feel (D20Feel). `roof` says where everybody stands.

var roof: D20Roof
var weapon: D20Weapon
var feel: D20Feel
var finish: D20Finish
var parkour: D20Parkour
var friends: D20Friends
var help: D28RoofHelp     # Draft 28: a friend on his knee who waits for Player 1 (null = off)
var rage: D20Rage
var team: D20Team
var gags: D20Taunt
var flurry: D35Flurry      # Draft 35 (null: he does not own SUPER SPRINT)


func start_roof(r: D20Roof, player_at: Vector3, look_at_: Vector3) -> void:
	roof = r
	_rng.randomize()
	fight = D4Fight.new()
	add_child(fight)
	player = D4Player.new()
	player.name = "Player1"
	fight.set_player(player)
	player.global_position = player_at
	var to := look_at_ - player_at
	player.rotation.y = atan2(-to.x, -to.z)
	nav = D4Navigation.new()  # (nothing baked: D20Roof keeps them off what stands there)
	add_child(nav)
	fight.nav = nav
	camera = D4Camera.new()
	add_child(camera)
	player.view = camera
	if Config.has_value("d20_roof", "camera") and bool(Config.value("d20_roof", "camera")):  # nearer and a little lower than in the yard
		camera._distance = D20Roof._f("cam_distance")
		camera._height = D20Roof._f("cam_height")
		camera._turn_smoothing = D20Roof._f("cam_turn")
		camera._pull_back = D20Roof._f("cam_pull_back")
		camera._current_distance = camera._distance
		camera.behind = bool(Config.value("d20_roof", "cam_behind"))
		camera._far_smoothing = D20Roof._f("cam_turn_far")
		camera._run_turn = D20Roof._f("cam_run_turn")
		camera._side_angle = D20Roof._f("cam_finisher_angle")
		camera.drag_too = bool(Config.value("d20_roof", "cam_drag"))
	player.hold_way = bool(Config.value("d20_roof", "hold_way"))
	for k: String in ["inner_radius", "outer_radius", "min_gap"]:  # more room than in the yard
		fight.spacing[k] = D20Roof._f(k)
	camera.begin(fight)
	hud = D4Hud.new()
	add_child(hud)
	hud.player = player
	hud.fight = fight
	hud.left_text = str(Config.value("d20_roof", "left_text"))
	hud.attack_pressed.connect(player.attack)
	hud.dash_pressed.connect(player.dash)
	hud.counter_pressed.connect(player.counter)
	hud.touch.look_dragged.connect(camera.add_look)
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
	ending.counting = false  # no clock and no police on the roof
	hud.countdown_label.visible = false
	ending.story_end = roof.over
	audio = D4Audio.new()
	add_child(audio)
	audio.watch(fight, ending)
	add_parts(player_at + Vector3(0, 0, 60), Vector3.RIGHT)
	D42Words.along = Vector3.ZERO      # Draft 42: no road up here
	joins.stand_down_on_last_driver = false
	weapon = D20Weapon.new()
	add_child(weapon)
	weapon.watch(fight, camera, hud, roof.stick_places())
	weapon.onlookers = roof.friends
	if D20Finish.on():
		finish = D20Finish.new()
		add_child(finish)
		finish.watch(self)
	if D20Feel.on():
		feel = D20Feel.new()
		add_child(feel)
		feel.watch(fight, camera)
	if D20Parkour.on():
		parkour = D20Parkour.new()
		add_child(parkour)
		parkour.watch(player, roof)
	if D20Friends.on() and roof.wants("friends"):
		friends = D20Friends.new()
		add_child(friends)
		friends.begin(roof, self)
		weapon.onlookers = []  # (they are slow by themselves: D20Friend._slow_now)
		help = D28RoofHelp.start(self)
	if D20Rage.on() and roof.wants("rage"):
		rage = D20Rage.new()
		add_child(rage)
		rage.watch(self)
	if D20Team.on() and friends:
		team = D20Team.new()
		add_child(team)
		team.watch(self)
	if D20Taunt.on() and roof.wants("gags"):
		gags = D20Taunt.new()
		add_child(gags)
		gags.watch(self)
	if D35Flurry.on(roof):      # Draft 35: the quick punches of SUPER SPRINT
		flurry = D35Flurry.new()
		add_child(flurry)
		flurry.watch(self)
	player.watch_near = D20Roof._f("watch_near")
	running = true


func debug_lines() -> Array[String]:
	return ["ROOFTOP FIGHT   active %d   reserves waiting %d   enemies left %d" % [roof.active(), roof.waiting.size(), fight.drivers_left()]]
