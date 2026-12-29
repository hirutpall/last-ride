extends Node
## Global "AudioCues" (autoload): plays the sound cues by name (Draft 2, and
## the Draft 3 / Draft 4 fight cues that D4Audio plays).
##
## Each cue is a file in the audio folder with the GDD's file name:
##     res://audio/snap_scream.wav   (or .ogg)
## To use a real recording, save it there under the same name (replace the
## placeholder) and press F5. If a file is missing the game still runs: that
## cue is silent and a warning is printed once.
## All cues play on the "SFX" bus (Project > Audio tab), so their overall
## volume can be tuned in one place.
##
##     AudioCues.play("convo_start")
##     AudioCues.stop("engine_rev")

const AUDIO_FOLDER := "res://audio/"
const BUS := "SFX"
const CUE_NAMES := [
	"convo_start", "driver_mumble", "choice_tick", "reply_calm", "reply_snappy",
	"reply_timeout", "snap_scream", "engine_rev", "brake_screech", "door_slam",
	# The Draft 3 and Draft 4 fight cues (Draft 4 Milestone 11; D4Audio).
	"fight_start", "phone_call", "autos_arrive", "strike_light", "strike_heavy",
	"counter_warning", "counter_success", "player_hit", "knockdown", "getup",
	"finisher_ready", "finisher", "driver_out", "player_low_health", "timer_warning",
	"police_siren", "dash_whoosh", "dodge_back", "chain_dodge", "counter_chained",
	"counter_blocked", "driver_block", "driver_counter", "strike_miss_blocked",
	"fat_swing", "normal_swing", "thin_swing", "driver_help_run", "driver_pull_up",
	"finisher_slowmo_in", "finisher_slowmo_out", "autos_park",
	# Designer request (Milestone 11): more sounds.
	"footstep", "auto_start", "auto_stop", "auto_brake", "autos_engine",
	"player_punch_swing", "player_kick_swing", "player_punch", "player_kick",
	"player_hurt", "player_death", "slowmo_engage", "driver_yell", "driver_hurt",
	"driver_death",
	# Draft 5 (Milestone 10; D5Audio). taunt_laugh is the designer's recording.
	"taunt_laugh", "taunt_stun", "wave_advance", "heavy_warning", "heavy_swing", "heavy_hit",
	"npc_join", "npc_call", "npc_call_fail", "npc_call_success", "ally_join", "npc_hit",
	"npc_out", "bystander_arrive", "pull_away", "target_switch",
	# Draft 6 (D5Audio.watch_execution).
	"execute_crush", "blood_splat", "crowd_gasp", "npc_scared", "leg_strike_crack",
	"spark_zap", "combo_hit",
	"charge_rush", "grab_grunt",
	# Draft 6 Milestone 7 (Personality): the level banner.
	"level_sting",
	# Draft 7 Milestone 1 (D7TauntProps): the cigarette taunt (silent until
	# a file is added; taunt_laugh above plays at the drop).
	"taunt_lighter", "taunt_inhale", "taunt_exhale", "taunt_stomp",
	# Draft 7 designer change: the head-slip wind (D6Combo._slip_head).
	"dodge_wind",
	# Draft 7 Milestone 6: the cloth rustle on landed strikes (D7HitWeight).
	"hit_cloth",
	# Draft 12: the rain loop (env_rain.gd), faded in with the rain.
	"rain_loop",
	# Draft 14: the STOP timer, and honks (the jam, the yard cars).
	"stop_tick", "stop_tick_fast", "stop_expire", "honk_car", "honk_bus", "honk_auto",
	# Draft 15: the power-up taunt Level 2 and its finishers.
	"l2_ready", "fin_grab", "fin_punch_crunch", "fin_arm_snap", "fin_arm_tear", "fin_slowmo_in", "fin_slowmo_out", "fin_throw_whoosh", "fin_car_horn", "fin_car_pass", "fin_crush", "fin_bone_crack", "fin_joint_crack", "fin_powerup", "fin_pulse", "fin_spell_burst",
	# Draft 16: the opening cinematic (D16Intro).
	"intro_ring", "intro_slowmo_in", "intro_slowmo_out", "intro_drone", "intro_heartbeat", "intro_scream_slow", "intro_line",
	"fight_slowmo_in", "fight_slowmo_out",  # Draft 17: D17SlowSound
	"fin_spit",
	"sc_start", "sc_launch", "sc_tyres", "sc_arrive", "sc_loop", "flowers_fall",  # Draft 18: the supercars
	# Draft 18: driving the supercar (D18Engine).
	"sc_eng_low", "sc_eng_mid", "sc_eng_high", "sc_eng_off", "sc_turbo", "sc_wind", "sc_road", "sc_skid", "sc_scrape",
	"sc_nitro_start", "sc_nitro_loop", "sc_nitro_end", "sc_shift_1", "sc_shift_2", "sc_shift_3",
	"sc_blowoff_1", "sc_blowoff_2", "sc_pop_1", "sc_pop_2", "sc_pop_3", "sc_pass_1", "sc_pass_2", "sc_pass_3", "sc_pass_big", "sc_gust",
	"shop_door", "cloth_change",  # Draft 18: the clothes store (D18SuitShop)
	"car_crash_1", "car_crash_2", "car_total", "near_miss",  # Draft 19: the race (D19Race)
	"glass_break",  # Draft 19: the windows of the parkour (D19Parkour)
	"pk_slow_in", "pk_slow_air", "pk_slow_out",  # Draft 19: slow motion of the parkour (D19Parkour._slow_sound)
	"pk_land_heavy", "pk_land", "pk_step", "pk_roll", "pk_catch",  # Draft 19: landings of the parkour (D19Parkour._player_landed)
	"wood_break",  # Draft 19: the shed gives way (D19Parkour._break_down)
	"stick_swing", "stick_hit", "stick_hit_heavy", "stick_block", "stick_break", "stick_take", "feel_dash", "blade_swing", "blade_hit", "blade_clash", "blade_take", "blade_throw", "blade_catch",  # Draft 20: the rooftop fight (D20Weapon, D20Feel)
	"gore_pop",  # Draft 33: something is crushed, torn or cut off (gore(), the designer's sound)
	"tutorial_hint",  # Draft 33: a hint comes up on the screen (hints(), the designer's sound)
	"pool_splash", "pool_splash_2", "pool_stroke", "pool_up", "pool_woah", "pool_woah_2", "pool_fall", "pool_boom",  # Draft 19: the hotel's pool (D19Parkour._in_pool, D19Pool.react)
	"low_strike_light", "low_strike_heavy", "low_player_punch", "low_player_kick", "low_npc_hit", "low_fin_punch_crunch", "low_finisher",  # Draft 17: [d17_low_hits]
	# Draft 34: the sounds of ZapSplat (THE_LAST_RIDE_Sound_Install_Brief.md): new cues and the versions of GROUPS.
	"blade_spin", "blade_spin_2", "blade_spin_3", "blade_swing_2", "blade_swing_3", "blade_swing_4", "door_break", "driver_death_2",
	"driver_death_3", "driver_death_4", "driver_death_5", "driver_death_6", "driver_death_7", "driver_death_8", "driver_hurt_10", "driver_hurt_11",
	"driver_hurt_12", "driver_hurt_2", "driver_hurt_3", "driver_hurt_4", "driver_hurt_5", "driver_hurt_6", "driver_hurt_7", "driver_hurt_8",
	"driver_hurt_9", "driver_yell_2", "driver_yell_3", "driver_yell_4", "enemy_down_groan", "enemy_down_groan_2", "enemy_down_groan_3", "enemy_down_groan_4",
	"enemy_down_groan_5", "enemy_down_groan_6", "enemy_down_groan_7", "enemy_down_groan_8", "grab_grunt_2", "grab_grunt_3", "grab_grunt_4", "grab_grunt_5",
	"grab_grunt_6", "heavy_hit_2", "heavy_hit_3", "heavy_hit_4", "heavy_hit_5", "heavy_hit_6", "heavy_swing_2", "heavy_swing_3",
	"heavy_swing_4", "heavy_swing_5", "heavy_swing_6", "jet_end", "jet_loop", "jet_start", "katana_swing", "katana_swing_2",
	"katana_swing_3", "katana_swing_4", "knockdown_2", "knockdown_3", "knockdown_4", "knockdown_5", "knockdown_6", "npc_hit_2",
	"npc_hit_3", "npc_hit_4", "npc_hit_5", "npc_hit_6", "player_death_2", "player_death_3", "player_hit_2", "player_hit_3",
	"player_hit_4", "player_hit_5", "player_hit_6", "player_hurt_10", "player_hurt_11", "player_hurt_12", "player_hurt_2", "player_hurt_3",
	"player_hurt_4", "player_hurt_5", "player_hurt_6", "player_hurt_7", "player_hurt_8", "player_hurt_9", "player_kick_2", "player_kick_3",
	"player_kick_4", "player_kick_5", "player_kick_6", "player_kick_7", "player_kick_8", "player_kick_9", "player_kick_swing_2", "player_kick_swing_3",
	"player_kick_swing_4", "player_kick_swing_5", "player_kick_swing_6", "player_kick_swing_7", "player_kick_swing_8", "player_punch_2", "player_punch_3", "player_punch_4",
	"player_punch_5", "player_punch_6", "player_punch_7", "player_punch_8", "player_punch_9", "player_punch_swing_10", "player_punch_swing_11", "player_punch_swing_12",
	"player_punch_swing_13", "player_punch_swing_2", "player_punch_swing_3", "player_punch_swing_4", "player_punch_swing_5", "player_punch_swing_6", "player_punch_swing_7", "player_punch_swing_8",
	"player_punch_swing_9", "step_concrete_left", "step_concrete_left_2", "step_concrete_left_3", "step_concrete_left_4", "step_concrete_left_5", "step_concrete_left_6", "step_concrete_right",
	"step_concrete_right_2", "step_concrete_right_3", "step_concrete_right_4", "step_concrete_right_5", "step_concrete_right_6", "step_grass_left", "step_grass_right", "step_gravel_left",
	"step_gravel_left_2", "step_gravel_left_3", "step_gravel_left_4", "step_gravel_left_5", "step_gravel_left_6", "step_gravel_right", "step_gravel_right_2", "step_gravel_right_3",
	"step_gravel_right_4", "step_gravel_right_5", "step_gravel_right_6", "step_land_gravel", "step_land_gravel_2", "step_land_gravel_3", "step_land_gravel_4", "step_road_left",
	"step_road_left_2", "step_road_left_3", "step_road_left_4", "step_road_left_5", "step_road_left_6", "step_road_right", "step_road_right_2", "step_road_right_3",
	"step_road_right_4", "step_road_right_5", "step_road_right_6", "step_scuff_concrete", "step_scuff_concrete_2", "step_scuff_concrete_3", "step_scuff_concrete_4", "step_scuff_gravel",
	"step_scuff_gravel_2", "step_scuff_gravel_3", "step_scuff_gravel_4", "step_scuff_wood", "step_scuff_wood_2", "step_scuff_wood_3", "step_scuff_wood_4", "step_wood_left",
	"step_wood_left_2", "step_wood_left_3", "step_wood_left_4", "step_wood_left_5", "step_wood_left_6", "step_wood_right", "step_wood_right_2", "step_wood_right_3",
	"step_wood_right_4", "step_wood_right_5", "step_wood_right_6", "stick_swing_10", "stick_swing_11", "stick_swing_12", "stick_swing_13", "stick_swing_2",
	"stick_swing_3", "stick_swing_4", "stick_swing_5", "stick_swing_6", "stick_swing_7", "stick_swing_8", "stick_swing_9", "strike_heavy_2",
	"strike_heavy_3", "strike_heavy_4", "strike_heavy_5", "strike_heavy_6", "strike_light_2", "strike_light_3", "strike_light_4", "strike_light_5",
	"strike_light_6", "wood_break_2", "wood_break_light",
	# Draft 35: six more of each footstep.
	"step_road_left_7", "step_road_left_8", "step_road_left_9", "step_road_left_10", "step_road_left_11", "step_road_left_12", "step_road_right_7", "step_road_right_8",
	"step_road_right_9", "step_road_right_10", "step_road_right_11", "step_road_right_12", "step_concrete_left_7", "step_concrete_left_8", "step_concrete_left_9", "step_concrete_left_10",
	"step_concrete_left_11", "step_concrete_left_12", "step_concrete_right_7", "step_concrete_right_8", "step_concrete_right_9", "step_concrete_right_10", "step_concrete_right_11", "step_concrete_right_12",
	"step_wood_left_7", "step_wood_left_8", "step_wood_left_9", "step_wood_left_10", "step_wood_left_11", "step_wood_left_12", "step_wood_right_7", "step_wood_right_8",
	"step_wood_right_9", "step_wood_right_10", "step_wood_right_11", "step_wood_right_12", "step_gravel_left_7", "step_gravel_left_8", "step_gravel_left_9", "step_gravel_left_10",
	"step_gravel_left_11", "step_gravel_left_12", "step_gravel_right_7", "step_gravel_right_8", "step_gravel_right_9", "step_gravel_right_10", "step_gravel_right_11", "step_gravel_right_12",
]
## Draft 34: cues with several versions (name, name_2, name_3 ...): play and stream_of take one at random, never the same twice in
## a row. Only what stands here: other names that end in a number are cues of their own.
const GROUPS := {
	"player_punch": 9, "player_kick": 9, "player_punch_swing": 13, "stick_swing": 13, "player_kick_swing": 8,
	"heavy_swing": 6, "strike_light": 6, "strike_heavy": 6, "npc_hit": 6, "player_hit": 6,
	"heavy_hit": 6, "knockdown": 6, "blade_swing": 4, "katana_swing": 4, "wood_break": 2,
	"blade_spin": 3, "player_hurt": 12, "player_death": 3, "driver_hurt": 12, "enemy_down_groan": 8,
	"driver_death": 8, "grab_grunt": 6, "driver_yell": 4, "step_road_left": 12, "step_road_right": 12,
	"step_concrete_left": 12, "step_concrete_right": 12, "step_wood_left": 12, "step_wood_right": 12, "step_gravel_left": 12,
	"step_gravel_right": 12, "step_scuff_concrete": 4, "step_scuff_wood": 4, "step_scuff_gravel": 4, "step_land_gravel": 4,
}
## Cues that repeat until stopped.
const LOOPING_CUES := ["engine_rev", "sc_loop", "sc_eng_low", "sc_eng_mid", "sc_eng_high", "sc_eng_off", "sc_turbo", "sc_wind", "sc_road", "sc_skid", "sc_scrape", "sc_nitro_loop", "sc_gust", "player_low_health", "police_siren", "rain_loop", "intro_drone", "intro_heartbeat",
	"jet_loop", "blade_spin", "blade_spin_2", "blade_spin_3"]
## Draft 34: nothing may be louder: at full volume, past the SFX bus, which goes down meanwhile ([d34_sounds] duck_*).
const LOUDEST := "snap_scream"
## Cues that belong to a conversation (cut off when the snap starts).
const CONVERSATION_CUES := [
	"convo_start", "driver_mumble", "choice_tick", "reply_calm", "reply_snappy", "reply_timeout",
]

var _players := {}
var _missing: Array[String] = []
## Draft 33 ([d33_hint]): the labels hints are written on -> what stood there last. A new hint: the cue "tutorial_hint".
var _hints := {}
var _hint_rest := 0.0
var quiet_text := ""      # this one makes no sound (the name of a room)
var pinged := 0           # tests
var _gore_at := -1000000
var popped := 0           # tests
var _picked := {}          # group -> the numbers of the versions played last
var _db := {}              # cue -> its volume from set_volume_db
var _ducked := 0.0         # dB the SFX bus is down now
var heard := {}            # tests: file -> how often


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for cue_name: String in CUE_NAMES:
		var player := AudioStreamPlayer.new()
		player.name = cue_name
		player.bus = BUS if AudioServer.get_bus_index(BUS) >= 0 else "Master"
		if cue_name == LOUDEST:
			player.bus = "Master"
		player.stream = _load(cue_name)
		add_child(player)
		_players[cue_name] = player


## Something of a body is crushed, torn off or cut off (head, arm, leg, under a car): the sound for it ([d33_gore_sound]). Only
## with blood on; several at the same moment sound once.
func gore() -> void:
	if not Config.has_value("d33_gore_sound", "enabled") or not bool(Config.value("d33_gore_sound", "enabled")) or not GoreSettings.blood_on():
		return
	if Time.get_ticks_msec() - _gore_at < int(float(Config.value("d33_gore_sound", "gap")) * 1000.0):
		return
	_gore_at = Time.get_ticks_msec()
	popped += 1
	set_volume_db("gore_pop", float(Config.value("d33_gore_sound", "volume_db")))
	play("gore_pop", randf_range(0.94, 1.06))


## This label shows hints: whenever a new text comes up on it, the hint sound plays. Lines somebody says ("Name:  words"), a text
## that only counts on, and the same text again within `gap` seconds make no sound.
func hints(label: Label) -> void:
	_hints[label] = ""
	D42Hint.attach(label)      # Draft 42: its box


func _process(delta: float) -> void:
	_duck(delta / maxf(Engine.time_scale, 0.05))
	_hint_rest -= delta / maxf(Engine.time_scale, 0.05)
	for l: Variant in _hints.keys():
		if not is_instance_valid(l):
			_hints.erase(l)
			continue
		var label := l as Label
		var text := label.text if label.is_visible_in_tree() and label.modulate.a > 0.05 else ""
		if text == _hints[l]:
			continue
		var was: String = _hints[l]
		_hints[l] = text
		if text == "" or text == quiet_text or text.contains(":  ") or _no_numbers(text) == _no_numbers(was):
			continue
		if _hint_rest > 0.0 or not Config.has_value("d33_hint", "enabled") or not bool(Config.value("d33_hint", "enabled")):
			continue
		_hint_rest = float(Config.value("d33_hint", "gap"))
		pinged += 1
		set_volume_db("tutorial_hint", float(Config.value("d33_hint", "volume_db")))
		play("tutorial_hint")


func _no_numbers(s: String) -> String:
	var out := ""
	for c in s:
		if not c.is_valid_int():
			out += c
	return out


## The SFX bus goes down while the scream sounds, so that it is the loudest thing there is.
func _duck(delta: float) -> void:
	var want := float(Config.value("d34_sounds", "duck_db")) if is_playing(LOUDEST) and Config.has_value("d34_sounds", "duck_db") else 0.0
	if is_equal_approx(want, _ducked):
		return
	var bus := AudioServer.get_bus_index(BUS)
	if bus < 0:
		return
	var now := move_toward(_ducked, want, delta * 60.0 / maxf(float(Config.value("d34_sounds", "duck_in" if want < _ducked else "duck_out")), 0.01))
	AudioServer.set_bus_volume_db(bus, AudioServer.get_bus_volume_db(bus) + now - _ducked)
	_ducked = now


## Draft 35: the voices of hurt men never sound lower than they were recorded, whoever asks for it.
const NOT_LOWER := ["driver_hurt", "enemy_down_groan"]


func lowest(cue_name: String) -> float:
	return 1.0 if NOT_LOWER.has(cue_name) else 0.0


## One version of the cue: at random, none of the last three (small groups: not the one of last time).
func _version(cue_name: String) -> String:
	if not GROUPS.has(cue_name):
		return cue_name
	var n: int = GROUPS[cue_name]
	var i := randi_range(1, n)
	var last: Array = _picked.get(cue_name, [])
	while n > 1 and last.has(i):
		i = wrapi(i + 1, 1, n + 1) if randf() < 0.5 else randi_range(1, n)
	last.append(i)
	if last.size() > (3 if n > 5 else 1):
		last.pop_front()
	_picked[cue_name] = last
	return cue_name if i == 1 else "%s_%d" % [cue_name, i]


## All players of a cue (a group has one for each version).
func _all(cue_name: String) -> Array:
	var out: Array = []
	for i in range(1, int(GROUPS.get(cue_name, 1)) + 1):
		var p: AudioStreamPlayer = _players.get(cue_name if i == 1 else "%s_%d" % [cue_name, i])
		if p:
			out.append(p)
	return out


## [d34_sounds] trim: dB more or less for a cue, so that the new files are about as loud as the old ones were. (Players of
## their own, as in D4Audio, add it themselves.)
func trim_of(cue_name: String) -> float:
	if cue_name == LOUDEST or not Config.has_value("d34_sounds", "trim"):
		return 0.0
	return float((Config.value("d34_sounds", "trim") as Dictionary).get(cue_name, 0.0))


## Plays a cue from the start. `pitch` 1.0 = normal; `db`: so much louder this time.
func play(cue_name: String, pitch: float = 1.0, db: float = 0.0) -> void:
	if cue_name == "footstep" and D34Steps.on():
		D34Steps.any(Vector3.INF, pitch, false, db)      # Draft 34: a step on what is under the feet
		return
	if cue_name == "climb_grunt":      # Draft 42: he pulls himself up
		if D42Voice.on() and not bool(Config.value("d42_voice", "climb_grunts")):
			return
		cue_name = "grab_grunt"
	if cue_name == LOUDEST and AudioServer.get_bus_index(BUS) >= 0 and AudioServer.is_bus_mute(AudioServer.get_bus_index(BUS)):
		return      # (a scene that runs through behind a black screen)
	if Config.has_value("d17_low_hits", "enabled") and bool(Config.value("d17_low_hits", "enabled")) \
			and (Config.value("d17_low_hits", "cues") as Array).has(cue_name) and has_cue("low_" + cue_name):
		cue_name = "low_" + cue_name  # Draft 17: the lower, tighter hit
		pitch *= float(Config.value("d17_low_hits", "pitch"))
	if LOOPING_CUES.has(cue_name):
		stop(cue_name)      # (another version may still go round)
	var file := _version(cue_name)
	var player: AudioStreamPlayer = _players.get(file)
	if player == null or player.stream == null:
		return
	heard[file] = int(heard.get(file, 0)) + 1
	player.volume_db = float(_db.get(cue_name, 0.0)) + trim_of(cue_name) + db
	player.pitch_scale = D42Voice.pitch(cue_name, maxf(pitch, lowest(cue_name)))
	player.play()


func stop(cue_name: String) -> void:
	for player: AudioStreamPlayer in _all(cue_name):
		player.stop()


func is_playing(cue_name: String) -> bool:
	return _all(cue_name).any(func(p: AudioStreamPlayer) -> bool: return p.playing)


## Changes the pitch of a cue that is playing (the engine rev rises with speed).
func set_pitch(cue_name: String, pitch: float) -> void:
	for player: AudioStreamPlayer in _all(cue_name):
		player.pitch_scale = maxf(pitch, 0.05)



## Draft 12: sets a cue's volume (the rain loop fades in with the rain).
func set_volume_db(cue_name: String, db: float) -> void:
	_db[cue_name] = db
	for player: AudioStreamPlayer in _all(cue_name):
		player.volume_db = db + trim_of(cue_name)

## True if the cue's file was found.
func has_cue(cue_name: String) -> bool:
	return not _missing.has(cue_name) and _players.has(cue_name)


func stop_conversation_cues() -> void:
	for cue_name: String in CONVERSATION_CUES:
		stop(cue_name)


func stop_all() -> void:
	for player: AudioStreamPlayer in _players.values():
		player.stop()


func _load(cue_name: String) -> AudioStream:
	for extension in [".wav", ".ogg"]:
		var path: String = AUDIO_FOLDER + cue_name + extension
		if ResourceLoader.exists(path):
			var stream := load(path) as AudioStream
			if stream:
				if LOOPING_CUES.has(cue_name):
					_make_looping(stream)
				return stream
	_missing.append(cue_name)
	_warn_missing(cue_name)
	return null


func _make_looping(stream: AudioStream) -> void:
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * wav.mix_rate)
	elif stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true


func _warn_missing(cue_name: String) -> void:
	push_warning("AudioCues: no sound file for '%s' (looked for %s%s.wav / .ogg). It will be silent."
			% [cue_name, AUDIO_FOLDER, cue_name])


## The cue's sound (null if its file is missing): for players of its own,
## such as D4Audio's attack-sound pool or the police car's siren. Of a group: one version at random.
func stream_of(cue_name: String) -> AudioStream:
	var file := _version(cue_name)
	var player: AudioStreamPlayer = _players.get(file)
	if player:
		heard[file] = int(heard.get(file, 0)) + 1
	return player.stream if player else null
