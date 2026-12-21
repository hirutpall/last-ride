extends Node3D
## Main scene for Mission 1 (Draft 2 ride and snap; Draft 3 fight).
##
## When the snap ends, the Draft 5 fight (D5Session; [draft5] fight = false
## gives the Draft 4 fight, D4Session; [draft4] fight = false
## brings back Draft 3) or the Draft 3 freeflow fight (FreeflowSession) takes
## over where the auto stopped: Player 1 against Driver A, the call, five
## autos, the countdown and the police. ([draft3] freeflow_fight = false
## brings back the Draft 2 fight.) During the freeflow fight only R and T
## of the keys below work; the fight has its own keys (FreeflowSession).
##
## Connects the pieces: RideController, ShopSequence, ConfrontationSequence
## and FightController (rules), the HUD (screen), the auto, the characters
## and the cameras. Also shows a debug readout and handles debug keys.
##
## Game keys (Windows preview; on a phone these are on-screen buttons):
##   Space  STOP / FORCE STOP (in the fight: DODGE)
##   1 / 2  shop wheel: FOR YOU / for You and Auto Driver
##          conversation: left / right reply
##   W A S D  walk (left stick)      drag on the right half: turn camera
##   E      CONFIRM at the counter / GET IN at the auto
##   F      ATTACK      Q (hold)  BLOCK
## Debug keys (Windows preview only):
##   C    switch between the chase camera and the debug fly camera
##   T    fast-forward x4 on / off
##   R    restart the scene
##   Y/H  rage +10 / -10        U/J  tokens +5 / -5
##   F1   show / hide the debug meter panel (type any rage / token value)
##   K/L  in the fight: driver / player health -25      O  fight timer -10 s
##   N    start the next conversation now
##   X    make the driver snap now

const FAST_FORWARD_SCALE := 4.0
const DEBUG_RAGE_STEP := 10.0
const DEBUG_TOKEN_STEP := 5.0
const DEBUG_HEALTH_STEP := 25.0
const DEBUG_TIMER_STEP := 10.0

var ride_time := 0.0
var intro: D16Intro  # Draft 16: the opening cinematic while it plays
var arrived_at_end := false
## Designer request (Draft 4 Milestone 11): the auto's own sounds.
var _auto_moving := false
var _auto_last_speed := 0.0
var _brake_wait := 0.0
## The Draft 3 fight, once it has started (null before).
var freeflow: FreeflowSession
var d4: D4Session  # Draft 4 fight ([draft4] fight = true)
## Draft 14: the combat tutorial, while it runs (null otherwise).
var tutorial: TutorialMode

@onready var auto: AutoRickshaw = $AutoRickshaw
@onready var ride: RideController = $RideController
@onready var hud: Hud = $HUD
@onready var shop: ShopSequence = $ShopSequence
@onready var confrontation: ConfrontationSequence = $ConfrontationSequence
@onready var conversation: ConversationSystem = $ConversationSystem
@onready var fight: FightController = $FightController
@onready var player: Player = $Player
@onready var driver: Driver = $Driver
@onready var follow_camera: FollowCamera = $FollowCamera
@onready var chase_camera: ChaseCamera = $ChaseCamera
@onready var fly_camera: Camera3D = $DebugFlyCamera
@onready var debug_label: Label = $DebugOverlay/DebugLabel
@onready var debug_meter_panel: PanelContainer = $DebugOverlay/DebugMeterPanel


func _ready() -> void:
	Engine.time_scale = 1.0
	Meters.rage.locked = false  # Draft 10 Y2: a restart mid-pending must free rage
	Meters.reset()
	Personality.reset()  # Draft 6 Milestone 7: a new game starts as a Civilian
	chase_camera.make_current()

	ride.prompt_changed.connect(hud.set_prompt)
	ride.message_shown.connect(hud.show_message)
	ride.stopped_at_shop.connect(shop.start)
	ride.confrontation_triggered.connect(_on_confrontation_triggered)
	shop.finished.connect(_on_shop_finished)
	# Draft 6 Milestone 7: choices before the snap move the personality meter.
	shop.bought.connect(func(option: ShopSequence.Option, _locked: bool) -> void:
		Personality.pre_snap("offer" if option == ShopSequence.Option.WITH_DRIVER else "for_you"))
	ride.force_stopped.connect(func() -> void: Personality.pre_snap("forced_stop"))
	hud.stop_button_pressed.connect(ride.press_stop)
	hud.shop_option_chosen.connect(shop.choose)
	hud.interact_pressed.connect(shop.interact)
	hud.reply_chosen.connect(conversation.choose_side)
	auto.arrived.connect(_on_auto_arrived)

	confrontation.fight_ready.connect(_on_fight_ready)
	confrontation.driver_exited.connect(_on_driver_exited)
	confrontation.snap_pending.connect(_on_snap_pending)  # Draft 10 Y2
	confrontation.guide_back_started.connect(_on_guide_back)
	confrontation.pending_seated.connect(_on_pending_seated)
	confrontation.lane_swapped.connect(func() -> void: chase_camera.snap_to_target())  # Draft 10 Y3
	hud.interact_pressed.connect(confrontation.try_get_in)
	auto.snap_braking.connect(_on_snap_braking)
	conversation.started.connect(_on_conversation_started)
	conversation.ticked.connect(func(_seconds: int) -> void: AudioCues.play("choice_tick"))
	conversation.replied.connect(_on_conversation_replied)
	hud.attack_pressed.connect(player.fighter.attack)
	hud.block_changed.connect(player.set_touch_block)
	hud.dodge_pressed.connect(player.request_dodge)
	hud.restart_pressed.connect(_restart)

	player.controls = hud.touch_controls
	player.view = follow_camera
	driver.look_target = player
	hud.touch_controls.look_dragged.connect(follow_camera.add_look)

	if D16LocationMenu.wanted() and not D16Intro.scripted():
		# Draft 16: the city menu first ([d16_menu]); the game begins after a pick.
		var menu := D16LocationMenu.new()
		menu.name = "LocationMenu"
		add_child(menu)
		menu.chosen.connect(func(_city: String) -> void: _begin_game())
		return
	_begin_game()


## The game proper: the tutorial (if wanted), else the ride, after the Draft 16
## intro cinematic the first time ([d16_intro]).
func _begin_game() -> void:
	if TutorialMode.wanted():  # Draft 14: the combat tutorial first ([tutorial])
		tutorial = TutorialMode.new()
		tutorial.name = "Tutorial"
		add_child(tutorial)
		tutorial.begin(self)
		return

	if Config.has_value("env_rain", "enabled") and bool(Config.value("env_rain", "enabled")):
		var rain := Node3D.new()  # Draft 12: rain from the snap on ([env_rain])
		rain.name = "EnvRain"
		rain.set_script(load("res://scripts/world/env_rain.gd"))
		add_child(rain)

	if D16Intro.wanted():
		intro = D16Intro.new()
		intro.name = "Intro"
		add_child(intro)
		intro.begin(self)  # it pulls the auto out itself at the end
		return
	ride.start_ride()


func _process(delta: float) -> void:
	if not arrived_at_end:
		ride_time += delta
	_update_engine_sound(delta)
	if confrontation.step == ConfrontationSequence.Step.SNAP_PENDING:  # Draft 10 Y2
		hud.set_interact("GET IN" if confrontation.player_near_auto() else "")
	_update_debug_text()


## The auto's sounds ([auto_sounds]; designer request, Draft 4 Milestone 11):
##  - starting: auto_start when it pulls away from a stop;
##  - driving: the engine_rev loop whenever it moves, pitch rising with
##    speed (to the top of the snap's burst);
##  - braking: auto_brake when it slows hard (at most every brake_cooldown s);
##  - stopping: auto_stop when it comes to a halt.
## The snap's own brake_screech is played where the snap stops it.
func _update_engine_sound(delta: float) -> void:
	var c := func(k: String) -> float: return float(Config.value("auto_sounds", k))
	var speed: float = auto.current_speed
	var moving: bool = speed > c.call("moving_speed")
	if moving and not _auto_moving:
		AudioCues.play("auto_start")
	elif not moving and _auto_moving:
		AudioCues.play("auto_stop")
	_auto_moving = moving
	if moving:
		if not AudioCues.is_playing("engine_rev"):
			AudioCues.play("engine_rev")
		var top: float = float(Config.value("auto", "speed")) * float(Config.value("snap", "speed_multiplier"))
		var low: float = c.call("engine_min_pitch")
		AudioCues.set_pitch("engine_rev", low + (c.call("engine_max_pitch") - low) * clampf(speed / top, 0.0, 1.0))
	elif AudioCues.is_playing("engine_rev"):
		AudioCues.stop("engine_rev")
	_brake_wait = maxf(_brake_wait - delta, 0.0)
	if delta > 0.0 and _brake_wait <= 0.0 and _auto_last_speed > c.call("brake_min_speed") \
			and (_auto_last_speed - speed) / delta > c.call("brake_decel"):
		AudioCues.play("auto_brake")
		_brake_wait = c.call("brake_cooldown")
	_auto_last_speed = speed


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("stop"):
		ride.press_stop()
		return
	if event.is_action_pressed("interact"):
		shop.interact()
		confrontation.try_get_in()  # Draft 10 Y2: GET IN while the snap is pending
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if freeflow or d4:
		# Draft 3 or 4 fight: only restart and fast-forward from here.
		match event.physical_keycode:
			KEY_T:
				Engine.time_scale = 1.0 if Engine.time_scale > 1.0 else FAST_FORWARD_SCALE
			KEY_R:
				_restart()
		return
	match event.physical_keycode:
		KEY_C:
			_toggle_camera()
		KEY_T:
			Engine.time_scale = 1.0 if Engine.time_scale > 1.0 else FAST_FORWARD_SCALE
		KEY_R:
			_restart()
		KEY_K:
			if fight.running:
				driver.fighter.receive_hit(DEBUG_HEALTH_STEP, player.global_position)
		KEY_L:
			if fight.running:
				player.fighter.receive_hit(DEBUG_HEALTH_STEP, driver.global_position)
		KEY_O:
			if fight.running:
				fight.time_left -= DEBUG_TIMER_STEP
		KEY_1:
			if not fly_camera.current:
				if conversation.step == ConversationSystem.Step.CHOOSING:
					conversation.choose_side(0)
				else:
					shop.choose(ShopSequence.Option.FOR_YOU)
		KEY_2:
			if not fly_camera.current:
				if conversation.step == ConversationSystem.Step.CHOOSING:
					conversation.choose_side(1)
				else:
					shop.choose(ShopSequence.Option.WITH_DRIVER)
		KEY_N:
			conversation.force_next()
		KEY_X:
			ride.force_snap()
		KEY_Y:
			Meters.rage.add(DEBUG_RAGE_STEP)
		KEY_H:
			Meters.rage.add(-DEBUG_RAGE_STEP)
		KEY_U:
			Meters.tokens.add(DEBUG_TOKEN_STEP)
		KEY_J:
			Meters.tokens.add(-DEBUG_TOKEN_STEP)
		KEY_F1:
			debug_meter_panel.toggle()


## The snap starts: everything else stops, "Enough!" and the scream.
func _on_confrontation_triggered(reason: String) -> void:
	Personality.snap()  # Draft 6 Milestone 7
	# Shop case: if the purchase is done and the player is walking back, GET IN
	# stays available for the ~2 s before the driver gets out.
	var yard_on := bool(Config.value("yard", "enabled"))
	if yard_on or shop.step != ShopSequence.Step.RETURNING:
		shop.cancel()  # (Draft 10 Y2: no more buying; GET IN is the pending snap's)
	conversation.cancel_all()
	AudioCues.stop_conversation_cues()
	hud.show_message("")
	confrontation.start(reason)
	if confrontation.step == ConfrontationSequence.Step.SNAP_PENDING:
		return  # Draft 10 Y2: he snaps once the player is back in (_on_pending_seated)
	AudioCues.play("snap_scream")
	hud.show_subtitle(Config.value("snap", "line"), Config.value("snap", "subtitle_time"))


## Draft 10 Y2: the snap is pending (player on foot). Rage jumps to 100 and
## holds there ([yard]), and the driver calls the player back.
func _on_snap_pending() -> void:
	Meters.rage.set_value(maxf(100.0, Meters.rage.value), true)
	Meters.rage.locked = true
	hud.show_subtitle(Config.value("yard", "pending_line"), Config.value("yard", "line_time"))


## Draft 10 Y2: the wait ran out: the player walks back on their own.
func _on_guide_back() -> void:
	hud.set_interact("")
	hud.set_on_foot_controls(false)
	hud.show_subtitle(Config.value("yard", "guide_line"), Config.value("yard", "line_time"))


## Draft 10 Y2: the player is seated: rage is free again and the snap goes off.
func _on_pending_seated() -> void:
	Meters.rage.locked = false
	hud.set_interact("")
	AudioCues.play("snap_scream")
	hud.show_subtitle(Config.value("snap", "line"), Config.value("snap", "subtitle_time"))


func _on_snap_braking() -> void:
	AudioCues.stop("engine_rev")
	AudioCues.play("brake_screech")


func _on_driver_exited() -> void:
	shop.cancel()  # shop case: too late to get back in
	AudioCues.play("door_slam")


func _on_conversation_started(_number: int) -> void:
	AudioCues.play("convo_start")
	# The mumble goes with the driver's line, just after the chime.
	get_tree().create_timer(0.3).timeout.connect(func() -> void:
		if conversation.step == ConversationSystem.Step.CHOOSING:
			AudioCues.play("driver_mumble"))


func _on_conversation_replied(reply: ConversationSystem.Reply, timed_out: bool, _change: float) -> void:
	# Draft 6 Milestone 7: a timed-out reply counts as the one picked.
	Personality.pre_snap("calm" if reply == ConversationSystem.Reply.CALM else "snappy")
	var cue := "reply_calm" if reply == ConversationSystem.Reply.CALM else "reply_snappy"
	AudioCues.stop("driver_mumble")
	if not timed_out:
		AudioCues.play(cue)
		return
	# Time ran out: buzzer, then the randomly picked reply's sound.
	AudioCues.play("reply_timeout")
	get_tree().create_timer(0.4).timeout.connect(func() -> void:
		if confrontation.step == ConfrontationSequence.Step.IDLE:
			AudioCues.play(cue))


## Back in the auto after a shop: the first one lifts the "rage capped at 99"
## rule, then the ride goes on.
func _on_shop_finished(_shop_index: int) -> void:
	if not Meters.first_shop_done:
		Meters.finish_first_shop()
	ride.resume_ride()


func _on_fight_ready() -> void:
	if not confrontation.in_yard:  # Draft 11: no traffic through a main-road fight
		var traffic := get_node_or_null("Road/MainRoadTraffic")
		if traffic:
			traffic.visible = false
			traffic.process_mode = Node.PROCESS_MODE_DISABLED
	if HumanoidBody.draft4():
		_start_draft4_fight()
		return
	if Config.value("draft3", "freeflow_fight"):
		_start_freeflow_fight()
		return
	hud.show_message("FIGHT!", 2.0)
	fight.start()


## Draft 3: the freeflow fight starts where the snap left Player 1 and the
## driver. The Draft 2 characters, HUD and cameras step aside.
func _start_freeflow_fight() -> void:
	var player_at := player.global_position
	var driver_at := driver.global_position
	for who: Node3D in [player, driver]:
		who.visible = false
		who.process_mode = Node.PROCESS_MODE_DISABLED
		who.global_position += Vector3.DOWN * 100.0  # out of the way of the fight
	hud.visible = false
	debug_label.visible = false
	freeflow = FreeflowSession.new()
	freeflow.name = "FreeflowFight"
	add_child(freeflow)
	freeflow.start(player_at, driver_at, confrontation.fight_point(), confrontation.fight_forward())
	freeflow.restart_requested.connect(_restart)


## Draft 4: the fight (D4Session) starts where the snap left Player 1 and
## Driver A, already in their Draft 4 models. The Draft 2 characters, HUD
## and cameras step aside.
func _start_draft4_fight() -> void:
	var player_at := player.global_position
	var driver_at := driver.global_position
	for who: Node3D in [player, driver]:
		who.visible = false
		who.process_mode = Node.PROCESS_MODE_DISABLED
		who.global_position += Vector3.DOWN * 100.0  # out of the way of the fight
	hud.visible = false
	debug_label.visible = false
	# Draft 5 ([draft5] fight = true): the Draft 4 fight with every Draft 5
	# part on top (D5Session).
	d4 = D5Session.new() if bool(Config.value("draft5", "fight")) else D4Session.new()
	d4.name = "Draft4Fight"
	add_child(d4)
	d4.start(player_at, driver_at, confrontation.fight_point(), confrontation.fight_forward())
	if confrontation.in_yard:  # Draft 10 Y4: the police come in through the yard's far end
		d4.ending.police_route = confrontation.police_route()
		d4.ending.police_route_time = Config.value("yard", "police_drive_time")
	d4.keep_clear_of([auto])  # Draft 6: the ride auto is an obstacle too
	d4.restart_requested.connect(_restart)

func _restart() -> void:
	Engine.time_scale = 1.0
	AudioCues.stop_all()  # AudioCues lives on across restarts
	get_tree().reload_current_scene()


func _on_auto_arrived(distance: float) -> void:
	if distance >= auto.end_distance:
		arrived_at_end = true


func _toggle_camera() -> void:
	if not fly_camera.current:
		# Start the fly camera where the current camera is, so it doesn't jump.
		fly_camera.global_transform = get_viewport().get_camera_3d().global_transform
		fly_camera.make_current()
	elif player.active:
		follow_camera.camera.make_current()
	else:
		chase_camera.snap_to_target()
		chase_camera.make_current()


func _update_debug_text() -> void:
	if d4:
		if d4.running:
			var d4_lines: Array[String] = ["%s - the fight    (R restart, T fast x4)" % ("DRAFT 5" if d4 is D5Session else "DRAFT 4")]
			d4_lines.append_array(d4.debug_lines())
			d4.hud.debug_label.text = "\n".join(d4_lines)
		return
	if freeflow:
		var fight_lines: Array[String] = ["DRAFT 3 - the fight    (R restart, T fast x4)"]
		fight_lines.append_array(freeflow.debug_lines())
		freeflow.hud.debug_label.text = "\n".join(fight_lines)
		return
	var lines: Array[String] = []
	lines.append("Distance: %.1f / %.0f m    Speed: %.1f m/s    Ride time: %.1f s    Game speed: x%.0f" % [
		auto.distance, auto.end_distance, auto.current_speed, ride_time, Engine.time_scale])
	lines.append("Ride: %s    Stops: %d    Zone: %s    Rage cap: %s" % [
		RideController.State.keys()[ride.state], ride.stop_count,
		"-" if ride.current_zone < 0 else str(ride.current_zone + 1),
		"off (shop 1 done or passed)" if Meters.first_shop_done else "ON, max %d until shop 1 is done or passed" % int(Meters.rage.ceiling)])
	lines.append("Personality: %s (%d)   last: %s   (Esc pause)" % [Personality.level(), Personality.value, Personality.history.back() if not Personality.history.is_empty() else "-"])  # Draft 6 Milestone 7
	var due: Array[String] = []
	for number: int in conversation.pending:
		due.append("#%d at %.0f m" % [number, conversation.pending[number]])
	lines.append("Talk: %s    due: %s    done: %s    skipped: %s" % [
		"#%d %s %.1f s" % [conversation.current, ConversationSystem.Step.keys()[conversation.step],
			maxf(conversation.time_left, 0.0)] if conversation.current > 0 else "none",
		", ".join(due) if due.size() > 0 else "-", conversation.done, conversation.skipped])
	if shop.step != ShopSequence.Step.IDLE:
		lines.append("Shop %d: %s    waiting %.1f s (rage +%d every %d s until CONFIRM)" % [
			shop.shop_index + 1, ShopSequence.Step.keys()[shop.step], shop.waiting_time,
			int(Config.value("shop", "wait_creep_amount")), int(Config.value("shop", "wait_creep_interval"))])
	if confrontation.step != ConfrontationSequence.Step.IDLE:
		var run := ""
		if confrontation.snap_start_distance >= 0.0:
			var end_at: float = confrontation.fight_distance if confrontation.fight_distance >= 0.0 else auto.distance
			run = "    snap from %.0f m, run %.0f m" % [confrontation.snap_start_distance,
					end_at - confrontation.snap_start_distance]
		lines.append("Snap: %s%s    fight at %.0f m    (%s)%s" % [
			ConfrontationSequence.Step.keys()[confrontation.step], " (shop case)" if confrontation.at_shop else "",
			confrontation.fight_distance, confrontation.reason, run])
	if fight.running or fight.outcome != -1:
		lines.append("Fight: %.1f s left    you %d hp (%s)    driver %d hp (%s)%s" % [
			maxf(fight.time_left, 0.0),
			player.fighter.health.value, Fighter.State.keys()[player.fighter.state],
			driver.fighter.health.value, Fighter.State.keys()[driver.fighter.state],
			"" if fight.outcome == -1 else "    ENDED: " + FightController.Outcome.keys()[fight.outcome]])
	if arrived_at_end:
		lines.append("ARRIVED at the end of the road in %.1f s (game time)" % ride_time)
	if fight.running:
		lines.append("FIGHT: F attack   Q (hold) block   Space dodge   WASD move    K/L: -25 hp   O: timer -10 s")
	else:
		lines.append("Space: STOP   1/2: shop choice or reply   WASD: walk   E: confirm / get in   N: next talk now   X: snap now")
	lines.append("C: camera    T: fast x4    R: restart")
	lines.append("Y/H: rage +10/-10    U/J: tokens +5/-5    F1: debug meter panel")
	if fly_camera.current:
		lines.append("FLY CAMERA: WASD move | Q/E down/up | Shift fast | hold Right Mouse to look")
		lines.append("1 Start   2 Shop 1   3 Shop 2   4 Shop 3   5 First pull-off   6 End")
	debug_label.text = "\n".join(lines)
