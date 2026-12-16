extends Node3D
## Main scene for Draft 1, Mission 1.
##
## Connects the pieces: RideController, ShopSequence, ConfrontationSequence
## and FightController (rules), the HUD (screen), the auto, the characters
## and the cameras. Also shows a debug readout and handles debug keys.
##
## Game keys (Windows preview; on a phone these are on-screen buttons):
##   Space  STOP / FORCE STOP (in the fight: DODGE)
##   1 / 2  shop wheel: FOR YOU / for You and Auto Driver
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

const FAST_FORWARD_SCALE := 4.0
const DEBUG_RAGE_STEP := 10.0
const DEBUG_TOKEN_STEP := 5.0
const DEBUG_HEALTH_STEP := 25.0
const DEBUG_TIMER_STEP := 10.0

var ride_time := 0.0
var arrived_at_end := false

@onready var auto: AutoRickshaw = $AutoRickshaw
@onready var ride: RideController = $RideController
@onready var hud: Hud = $HUD
@onready var shop: ShopSequence = $ShopSequence
@onready var confrontation: ConfrontationSequence = $ConfrontationSequence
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
	Meters.reset()
	chase_camera.make_current()

	ride.prompt_changed.connect(hud.set_prompt)
	ride.message_shown.connect(hud.show_message)
	ride.stopped_at_shop.connect(shop.start)
	ride.confrontation_triggered.connect(_on_confrontation_triggered)
	shop.finished.connect(func(_shop_index: int) -> void: ride.resume_ride())
	hud.stop_button_pressed.connect(ride.press_stop)
	hud.shop_option_chosen.connect(shop.choose)
	hud.interact_pressed.connect(shop.interact)
	auto.arrived.connect(_on_auto_arrived)

	confrontation.fight_ready.connect(_on_fight_ready)
	hud.attack_pressed.connect(player.fighter.attack)
	hud.block_changed.connect(player.set_touch_block)
	hud.dodge_pressed.connect(player.request_dodge)
	hud.restart_pressed.connect(_restart)

	player.controls = hud.touch_controls
	player.view = follow_camera
	driver.look_target = player
	hud.touch_controls.look_dragged.connect(follow_camera.add_look)

	ride.start_ride()


func _process(delta: float) -> void:
	if not arrived_at_end:
		ride_time += delta
	_update_debug_text()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("stop"):
		ride.press_stop()
		return
	if event.is_action_pressed("interact"):
		shop.interact()
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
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
				shop.choose(ShopSequence.Option.FOR_YOU)
		KEY_2:
			if not fly_camera.current:
				shop.choose(ShopSequence.Option.WITH_DRIVER)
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


func _on_confrontation_triggered(reason: String) -> void:
	shop.cancel()
	confrontation.start(reason)
	hud.show_message("DRIVER HAS HAD ENOUGH! (%s)" % reason, INF)


func _on_fight_ready() -> void:
	hud.show_message("FIGHT!", 2.0)
	fight.start()


func _restart() -> void:
	Engine.time_scale = 1.0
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
	var lines: Array[String] = []
	lines.append("Distance: %.1f / %.0f m    Speed: %.1f m/s    Ride time: %.1f s    Game speed: x%.0f" % [
		auto.distance, auto.end_distance, auto.current_speed, ride_time, Engine.time_scale])
	lines.append("Ride: %s    Stops: %d    Zone: %s" % [
		RideController.State.keys()[ride.state], ride.stop_count,
		"-" if ride.current_zone < 0 else str(ride.current_zone + 1)])
	if shop.step != ShopSequence.Step.IDLE:
		lines.append("Shop %d: %s    waiting %.1f s (rage +1 every 15 s until CONFIRM)" % [
			shop.shop_index + 1, ShopSequence.Step.keys()[shop.step], shop.waiting_time])
	if confrontation.step != ConfrontationSequence.Step.IDLE:
		lines.append("Confrontation: %s    at %.0f m    (%s)" % [
			ConfrontationSequence.Step.keys()[confrontation.step],
			confrontation.fight_distance, confrontation.reason])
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
		lines.append("Space: STOP   1/2: shop choice   WASD: walk   E: confirm / get in")
	lines.append("C: camera    T: fast x4    R: restart")
	lines.append("Y/H: rage +10/-10    U/J: tokens +5/-5    F1: debug meter panel")
	if fly_camera.current:
		lines.append("FLY CAMERA: WASD move | Q/E down/up | Shift fast | hold Right Mouse to look")
		lines.append("1 Start   2 Shop 1   3 Shop 2   4 Shop 3   5 First pull-off   6 End")
	debug_label.text = "\n".join(lines)
