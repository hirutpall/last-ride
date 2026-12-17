class_name FightController
extends Node
## The fight (Draft 2 GDD "The fight"; unchanged from Draft 1 except that it
## happens wherever the snap stopped the auto, or at the shop in the shop case).
##
##  - start(): both fighters switch on, the HUD shows health bars, fight
##    buttons and a visible 60-second countdown (the timer only starts here).
##  - The fight ends when the driver's health reaches 0, the player's health
##    reaches 0, or the timer reaches 0:00 with both standing.
##  - Then the police car drives in with siren and lights, stops next to the
##    fight, and the same end screen appears for all three endings (with one
##    line saying how it ended).
##  - Hit feel: on a clean hit the game nearly freezes for a moment (hit
##    pause), the camera shakes and a thump plays. Blocked hits just play a
##    lighter click.

enum Outcome { DRIVER_DOWN, PLAYER_DOWN, TIME_UP }

@export var player_path: NodePath
@export var driver_path: NodePath
@export var hud_path: NodePath
@export var follow_camera_path: NodePath
@export var police_path: NodePath
@export var confrontation_path: NodePath

## True from start() until the fight ends.
var running := false
var time_left := 0.0
var outcome := -1

var _player: Player
var _driver: Driver
var _hud: Hud
var _follow_camera: FollowCamera
var _police: PoliceCar
var _confrontation: ConfrontationSequence

var _duration: float
var _hit_pause: float
var _shake_strength: float
var _shake_time: float
var _police_behind: float
var _police_time: float
var _end_delay: float
var _lane_side: float

var _hit_sound: AudioStreamPlayer
var _block_sound: AudioStreamPlayer
var _pause_timer: Timer
var _scale_before_pause := 1.0
var _end_timer: Timer


func _ready() -> void:
	_player = get_node(player_path)
	_driver = get_node(driver_path)
	_hud = get_node(hud_path)
	_follow_camera = get_node(follow_camera_path)
	_police = get_node(police_path)
	_confrontation = get_node(confrontation_path)

	_duration = Config.value("fight", "duration")
	_hit_pause = Config.value("fight", "hit_pause")
	_shake_strength = Config.value("fight", "shake_strength")
	_shake_time = Config.value("fight", "shake_time")
	_police_behind = Config.value("fight", "police_start_behind")
	_police_time = Config.value("fight", "police_drive_time")
	_end_delay = Config.value("fight", "end_screen_delay")
	_lane_side = Config.value("auto", "lane_side")

	_hit_sound = AudioStreamPlayer.new()
	_hit_sound.stream = PlaceholderSounds.thump(85.0, 0.16)
	_hit_sound.bus = AudioCues.BUS
	add_child(_hit_sound)
	_block_sound = AudioStreamPlayer.new()
	_block_sound.stream = PlaceholderSounds.thump(320.0, 0.06)
	_block_sound.volume_db = -6.0
	_block_sound.bus = AudioCues.BUS
	add_child(_block_sound)

	# Timers that run in real time, so a hit pause can't freeze its own end.
	_pause_timer = Timer.new()
	_pause_timer.one_shot = true
	_pause_timer.ignore_time_scale = true
	_pause_timer.timeout.connect(_end_hit_pause)
	add_child(_pause_timer)
	_end_timer = Timer.new()
	_end_timer.one_shot = true
	_end_timer.timeout.connect(_show_end_screen)
	add_child(_end_timer)

	_police.arrived.connect(func() -> void: _end_timer.start(_end_delay))


func start() -> void:
	if running or outcome != -1:
		return
	var pf := _player.fighter
	var df := _driver.fighter
	pf.opponent = df
	df.opponent = pf
	pf.start_fight()
	df.start_fight()
	_driver.begin_fight()

	for f: Fighter in [pf, df]:
		f.hit_received.connect(_on_hit_received.bind(f))
	pf.knocked_out.connect(_end.bind(Outcome.PLAYER_DOWN))
	df.knocked_out.connect(_end.bind(Outcome.DRIVER_DOWN))

	time_left = _duration
	running = true
	_hud.show_fight_hud(true, pf.health, df.health)
	_hud.set_fight_timer(time_left)


func _process(delta: float) -> void:
	if not running:
		return
	time_left -= delta
	_hud.set_fight_timer(time_left)
	if time_left <= 0.0:
		_end(Outcome.TIME_UP)


func _end(how: Outcome) -> void:
	if not running:
		return
	running = false
	outcome = how
	_end_hit_pause()
	_player.fighter.stop_fight()
	_driver.fighter.stop_fight()
	_player.input_enabled = false
	_hud.set_fight_buttons(false)
	_hud.set_on_foot_controls(false)
	_hud.show_message("POLICE!", INF)

	# Police drive in along the lane from behind and stop beside the fight.
	var at := _confrontation.fight_distance
	_police.arrive(Track.point(at - _police_behind, _lane_side, 0.0),
			Track.point(at - 6.0, _lane_side, 0.0), _police_time)


func _show_end_screen() -> void:
	var how := ""
	match outcome:
		Outcome.DRIVER_DOWN:
			how = "You knocked the auto driver out."
		Outcome.PLAYER_DOWN:
			how = "The auto driver knocked you out."
		Outcome.TIME_UP:
			how = "Time's up. You're both still standing."
	_hud.show_end_screen("THE POLICE ARRIVED",
			"%s\nThe police broke up the fight. Mission over." % how)


func _on_hit_received(damage: float, blocked: bool, who: Fighter) -> void:
	if blocked:
		_block_sound.play()
		return
	_hit_sound.pitch_scale = randf_range(0.9, 1.1)
	_hit_sound.play()
	# Shake harder when the player is the one getting hit.
	var strength := _shake_strength * (1.5 if who == _player.fighter else 1.0)
	_follow_camera.shake(strength * clampf(damage / 5.0, 0.6, 2.0), _shake_time)
	_start_hit_pause()


func _start_hit_pause() -> void:
	if _hit_pause <= 0.0 or not _pause_timer.is_stopped():
		return
	_scale_before_pause = Engine.time_scale
	Engine.time_scale = _scale_before_pause * 0.05
	_pause_timer.start(_hit_pause)


func _end_hit_pause() -> void:
	if not _pause_timer.is_stopped() or Engine.time_scale < _scale_before_pause:
		_pause_timer.stop()
		Engine.time_scale = _scale_before_pause
