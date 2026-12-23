extends Node3D
## Draft 20 step 2: the rooftop fight by itself. Open scenes/test/roof_arena.tscn, press F6.
##   F strike  Q block / counter  Space dash  E taunt  G finisher (as in the fight)
## Keys only for testing:
##   7  a machete into his hands   8  Level 2 is ready   9  the nearest is ready for the finisher   Z  throw
##   5  Rage is full      4  a friend holds his man now   3  the taunt is ready (again: a power-up)
##   B  the duel with the mini boss now    N  he is down to 15 %: the quick time event
##   M  the Mafia Boss comes now
##   J  the nearest enemy is out     K  knock him down     6  a stick into his hands
##   L  Player 1's health 200 / 50 / 10 / 800             R  the fight again

var roof: D20Roof
var course: D19Course
var info: Label
var fps_low := 999.0


func _ready() -> void:
	D17GameSpeed.reset()
	D18Story.suit = true
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.07, 0.09, 0.17)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.55, 0.62, 0.85)
	env.environment.ambient_light_energy = 0.75
	add_child(env)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-52, 38, 0)
	moon.light_color = Color(0.75, 0.82, 1.0)
	moon.light_energy = 0.9
	moon.shadow_enabled = true
	add_child(moon)
	course = D19Course.new()  # only its last roof
	course.set_process(false)
	add_child(course)
	course._materials()
	course._shift = D19Course.END
	var s := D18Shapes.new()
	course._last(s)
	course._show(s)
	course.position = -D19Course.at(Vector3(0, 8.4, 297.0) + D19Course.END)
	roof = D20Roof.new()
	add_child(roof)
	await roof.prepare()
	var boss := D20Roof.make_rig("mafia", 0)
	add_child(boss)
	var friends: Array[D4Rig] = []
	for i in 4:
		var f := D4Rig.new()
		f.setup(HumanoidRig.Look.PLAYER, (Config.value("d18_opening", "friend_shirts") as Array)[i], false, (Config.value("d18_opening", "friend_trousers") as Array)[i])
		add_child(f)
		D18Suit.friend(f, i)
		friends.append(f)
	var layer := CanvasLayer.new()
	add_child(layer)
	info = Label.new()
	info.position = Vector2(40, 140)
	info.add_theme_font_size_override("font_size", 24)
	info.add_theme_color_override("font_outline_color", Color.BLACK)
	info.add_theme_constant_override("outline_size", 6)
	layer.add_child(info)
	roof.won.connect(func() -> void:
		roof.session.restart_requested.connect(func() -> void: get_tree().reload_current_scene())
		roof.session.hud.show_end_screen("TO BE CONTINUED", "The end of Draft 20.", "AGAIN"))
	roof.begin(Transform3D.IDENTITY, boss, friends)


func _process(_delta: float) -> void:
	if info and roof.session and roof.session.weapon:
		var w := roof.session.weapon
		info.text = "ROOFTOP FIGHT   try %d   active %d   waiting %d   in hand: %s   %d fps\nJ nearest out   K knock down   6 stick   7 machete   8 Level 2 ready   9 nearest ready for the finisher   L health   R again\nX Rage   C team attack   5 Rage full   4 a friend holds his man   3 taunt ready, again: power-up\nB the duel now   N quick time event now   M the Mafia Boss now" % [roof.tries, roof.active(), roof.waiting.size(), w.kind, Engine.get_frames_per_second()]


## Everybody of the group fight is out.
static func to_duel(r: D20Roof) -> void:
	if r.duel or r.state != "fight":
		return
	r._join_left = -1.0
	r._join(true)
	for e: D20Enemy in r.enemies:
		if not e.out:
			e.put_out()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo) or roof == null or roof.session == null:
		return
	var f := roof.session.fight
	var near := f.nearest_driver(f.player.global_position) as D4Driver
	match event.physical_keycode:
		KEY_J:
			if near:
				near.put_out()
		KEY_K:
			if near:
				near.knock_down()
		KEY_M:
			to_duel(roof)
			if roof.duel and roof.capture == null:
				roof.duel.stop()
				roof.duel_won()
		KEY_B:
			to_duel(roof)
		KEY_N:
			if roof.duel and roof.duel.stage == "fight":
				roof.duel.boss._lose(100.0, f.player)
		KEY_6:
			roof.session.weapon.take()
		KEY_7:
			roof.session.weapon.lose()
			roof.session.weapon.take_blade()
		KEY_8:
			roof.session.power_l2.executions = 9
			roof.session.taunt.cooldown_left = 0.0
		KEY_9:
			if near:
				near.knockdowns = near._needed.size()
		KEY_5:
			roof.session.rage.add(1.0)
		KEY_4:
			roof.session.team.wait = 0.0
		KEY_3:
			if roof.session.taunt.ready_now():
				roof.session.taunt.charged = true
			roof.session.taunt.cooldown_left = 0.0
		KEY_R:
			if roof.state == "won":
				get_tree().reload_current_scene()
			else:
				roof.retry()
