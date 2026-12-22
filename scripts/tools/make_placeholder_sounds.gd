extends SceneTree
## TOOL (not part of the game): writes simple placeholder sound files into
## the audio folder, one per Draft 2 cue and (Draft 4 Milestone 11) one per
## Draft 3 and Draft 4 fight cue, made from basic waveforms.
## Godot has no built-in sound library, so these stand in until real
## free-licence recordings are added under the same file names.
##
## It NEVER overwrites a file that already exists, so real recordings are safe.
## Run it from a terminal in the project folder:
##     <Godot console exe> --headless --path . --script res://scripts/tools/make_placeholder_sounds.gd
## then open the project (or run with --import) so Godot imports the files.

const RATE := 22050
const FOLDER := "res://audio/"


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FOLDER))
	var sounds := {
		"convo_start": _convo_start(),
		"driver_mumble": _mumble(),
		"choice_tick": _tick(),
		"reply_calm": _calm(),
		"reply_snappy": _snappy(),
		"reply_timeout": _buzzer(),
		"snap_scream": _scream(),
		"engine_rev": _engine(),
		"brake_screech": _screech(),
		"door_slam": _door(),
		# Draft 3 fight cues (Draft 4 Milestone 11).
		"fight_start": _gong(),
		"phone_call": _ring(),
		"autos_arrive": _multi_screech(),
		"strike_light": _thud(150.0, 26.0, 0.25, 0.12),
		"strike_heavy": _thud(75.0, 12.0, 0.45, 0.3),
		"counter_warning": _wav(_bell(1500.0, 0.18, 0.45, 14.0)),
		"counter_success": _counter_success(),
		"player_hit": _player_hit(),
		"knockdown": _knockdown(),
		"getup": _sweep(180.0, 320.0, 0.35, 0.3, 0.25),
		"finisher_ready": _triad(),
		"finisher": _boom(),
		"driver_out": _falling_bell(),
		"player_low_health": _heartbeat(),
		"timer_warning": _tick(),
		"police_siren": _siren(),
		# Draft 4 cues (Milestone 11).
		"dash_whoosh": _whoosh(500.0, 2200.0, 0.22, 0.5),
		"dodge_back": _whoosh(1800.0, 600.0, 0.2, 0.45),
		"chain_dodge": _double_whoosh(),
		"counter_chained": _counter_chained(),
		"counter_blocked": _counter_blocked(),
		"driver_block": _clack(900.0, 0.12),
		"driver_counter": _driver_counter(),
		"strike_miss_blocked": _thud(110.0, 30.0, 0.05, 0.15),
		"fat_swing": _whoosh(250.0, 700.0, 0.32, 0.45),
		"normal_swing": _whoosh(400.0, 1100.0, 0.25, 0.4),
		"thin_swing": _whoosh(700.0, 1800.0, 0.18, 0.35),
		"driver_help_run": _footsteps(),
		"driver_pull_up": _sweep(140.0, 260.0, 0.4, 0.35, 0.15),
		"finisher_slowmo_in": _sweep(900.0, 120.0, 0.6, 0.4, 0.35),
		"finisher_slowmo_out": _sweep(120.0, 900.0, 0.45, 0.35, 0.35),
		"autos_park": _autos_park(),
		# Designer request (Milestone 11): more sounds.
		"footstep": _footstep(),
		"auto_start": _auto_start(),
		"auto_stop": _auto_stop(),
		"auto_brake": _brake_squeal(),
		"autos_engine": _autos_engine(),
		"player_punch_swing": _whoosh(600.0, 2000.0, 0.14, 0.4),
		"player_kick_swing": _whoosh(300.0, 1300.0, 0.24, 0.5),
		"player_punch": _punch(),
		"player_kick": _kick(),
		"player_hurt": _voice(210.0, 150.0, 0.28, 700.0, 1150.0, 0.25, 0.55),
		"player_death": _voice(230.0, 90.0, 1.1, 650.0, 1050.0, 0.3, 0.6),
		"slowmo_engage": _slowmo_engage(),
		"driver_yell": _voice(170.0, 260.0, 0.55, 750.0, 1200.0, 0.2, 0.6),
		"driver_hurt": _voice(140.0, 100.0, 0.25, 600.0, 1000.0, 0.3, 0.55),
		"driver_death": _voice(150.0, 60.0, 1.2, 550.0, 900.0, 0.35, 0.6),
		# Draft 5 cues (Milestone 10). taunt_laugh is the designer's recording.
		"taunt_stun": _taunt_stun(),
		"wave_advance": _wave_advance(),
		"heavy_warning": _wav(_bell(980.0, 0.3, 0.5, 8.0)),
		"heavy_swing": _whoosh(160.0, 600.0, 0.4, 0.55),
		"heavy_hit": _thud(55.0, 8.0, 0.6, 0.45),
		"npc_join": _npc_join(),
		"npc_call": _npc_call(),
		"npc_call_fail": _npc_call_fail(),
		"npc_call_success": _npc_call_success(),
		"ally_join": _ally_join(),
		"npc_hit": _thud(170.0, 30.0, 0.3, 0.12),
		"npc_out": _sweep(420.0, 140.0, 0.5, 0.3, 0.1),
		"bystander_arrive": _bystander_arrive(),
		"pull_away": _pull_away(),
		"target_switch": _target_switch(),
		# Draft 6 cues (Milestone 3: the execution).
		"execute_crush": _thud(45.0, 9.0, 0.8, 0.45),
		"blood_splat": _sweep(320.0, 90.0, 0.35, 0.25, 1.4),
		"crowd_gasp": _sweep(900.0, 500.0, 0.6, 0.12, 2.5),
		"npc_scared": _voice(260.0, 380.0, 0.5, 800.0, 1400.0, 0.25, 0.5),
		# Draft 6 Milestone 4: the leg strike: a sharp crack over a thud.
		"leg_strike_crack": _thud(110.0, 18.0, 1.0, 0.3),
		# Draft 6 Milestone 5: the blue spark (an electric zap) and a combo punch.
		"spark_zap": _sweep(2400.0, 900.0, 0.22, 0.3, 1.2),
		"combo_hit": _thud(130.0, 22.0, 0.35, 0.14),
		# Draft 6 Milestone 6: the charge (a heavy rushing whoosh) and the grab (a grunt).
		"charge_rush": _sweep(160.0, 520.0, 0.5, 0.45, 0.6),
		"grab_grunt": _thud(95.0, 9.0, 0.6, 0.3),
		# Draft 6 Milestone 7: the personality banner (a low rising sting).
		"level_sting": _level_sting(),
		# Draft 7 Milestone 1: the cigarette taunt (D7TauntProps).
		"taunt_lighter": _lighter(),
		"taunt_inhale": _whoosh(250.0, 1400.0, 0.45, 0.3),
		"taunt_exhale": _whoosh(1600.0, 250.0, 0.75, 0.4),
		"taunt_stomp": _stomp_grind(),
		# Draft 7 designer change: wind past Player 1's head as he slips a blow (D6Combo._slip_head).
		"dodge_wind": _whoosh(450.0, 2600.0, 0.32, 0.45),
		# Draft 7 Milestone 6: a cloth rustle layered on each landed strike (D7HitWeight).
		"hit_cloth": _whoosh(2600.0, 900.0, 0.12, 0.35),
		# Draft 14: the STOP timer, and honks (the jam and the yard cars).
		"stop_tick": _wav(_bell(1300.0, 0.05, 0.3, 90.0)),
		"stop_tick_fast": _wav(_bell(1900.0, 0.06, 0.4, 80.0)),
		"stop_expire": _stop_expire(),
		"honk_car": _honk(420.0, [0.32], 0.45),
		"honk_bus": _honk(220.0, [0.7], 0.5),
		"honk_auto": _honk(640.0, [0.12, 0.12], 0.4),
		# Draft 15: the power-up taunt Level 2 and its finishers (G1-G3).
		"l2_ready": _wav(_bell(880.0, 0.25, 0.5, 9.0)),
		"fin_grab": _whoosh(1800.0, 500.0, 0.18, 0.4),
		"fin_punch_crunch": _thud(70.0, 14.0, 0.9, 0.45),
		"fin_arm_snap": _thud(260.0, 40.0, 1.0, 0.18),
		"fin_arm_tear": _whoosh(900.0, 200.0, 0.35, 0.55),
		"fin_slowmo_in": _sweep(900.0, 120.0, 0.6, 0.5, 0.4),
		"fin_slowmo_out": _sweep(150.0, 800.0, 0.45, 0.4, 0.4),
		"fin_throw_whoosh": _whoosh(2200.0, 400.0, 0.3, 0.55),
		"fin_car_horn": _honk(380.0, [0.25, 0.4], 0.55),
		"fin_car_pass": _engine(),
		"fin_crush": _thud(55.0, 9.0, 1.0, 0.6),
		"fin_bone_crack": _thud(420.0, 50.0, 1.0, 0.15),
		"fin_joint_crack": _joint_crack(),  # Draft 15: the X-ray joint crack (arm rip)
		"fin_powerup": _sweep(110.0, 520.0, 1.6, 0.5, 0.45),  # Draft 15: the Level 2 power-up charge
		"fin_pulse": _thud(70.0, 6.0, 0.4, 0.7),  # Draft 15: the power-up pulse ring
		"fin_spell_burst": _whoosh(3000.0, 300.0, 0.4, 0.6),  # Draft 15: the spell punch burst
		# Draft 16: the opening cinematic (D16Intro).
		"intro_ring": _ring(),
		"intro_slowmo_in": _slowmo_engage(),
		"intro_slowmo_out": _sweep(150.0, 800.0, 0.5, 0.45, 0.4),
		# Draft 17: the fight slow-mo (D17SlowSound; pitched by how slow).
		"fight_slowmo_in": _slowmo_engage(),
		"fight_slowmo_out": _sweep(140.0, 760.0, 0.4, 0.35, 0.35),
		# Draft 17: lower, tighter hits on enemies ([d17_low_hits]).
		"fin_spit": _whoosh(1500.0, 350.0, 0.28, 0.6),  # Draft 17: Ball Buster, blood out of the mouth
		"low_strike_light": _low_hit(125.0, 62.0, 30.0, 0.16, 0.16, 0.55),
		"low_strike_heavy": _low_hit(100.0, 42.0, 17.0, 0.2, 0.28, 0.8),
		"low_player_punch": _low_hit(115.0, 55.0, 24.0, 0.3, 0.2, 0.8),
		"low_player_kick": _low_hit(95.0, 42.0, 17.0, 0.26, 0.28, 0.9),
		"low_npc_hit": _low_hit(125.0, 60.0, 28.0, 0.2, 0.17, 0.6),
		"low_fin_punch_crunch": _low_hit(90.0, 36.0, 10.0, 0.6, 0.45, 0.95),
		"low_finisher": _low_hit(80.0, 32.0, 6.0, 0.4, 0.7, 0.95),
		# Draft 18: the supercars (D18Supercar).
		"sc_start": _supercar([[0.0, 45.0], [0.18, 150.0], [0.45, 70.0], [0.75, 190.0], [1.3, 62.0], [2.2, 58.0]], 0.5),
		"sc_launch": _supercar([[0.0, 70.0], [0.15, 230.0], [0.95, 255.0], [1.1, 190.0], [1.9, 330.0], [1.97, 215.0], [2.8, 350.0], [2.87, 235.0], [4.2, 370.0]], 0.7),
		"sc_tyres": _tyre_squeal(),
		"sc_arrive": _supercar([[0.0, 300.0], [0.7, 260.0], [0.8, 330.0], [1.4, 190.0], [1.5, 240.0], [2.1, 110.0], [2.8, 60.0], [3.4, 55.0]], 0.6),
		"sc_loop": _supercar_loop(),
		"flowers_fall": _whoosh(1500.0, 500.0, 0.45, 0.35),
		"intro_drone": _drone(),
		"intro_heartbeat": _heartbeat(),
		"intro_scream_slow": _voice(150.0, 95.0, 7.0, 420.0, 760.0, 0.35, 0.7),
		"intro_line": _thud(48.0, 3.0, 0.2, 1.4),
	}
	for cue_name: String in sounds:
		var path := ProjectSettings.globalize_path(FOLDER + cue_name + ".wav")
		if FileAccess.file_exists(path) or FileAccess.file_exists(path.get_basename() + ".ogg"):
			print("keep   %s (already there)" % cue_name)
			continue
		var wav: AudioStreamWAV = sounds[cue_name]
		var err := wav.save_to_wav(path)
		print("%s %s" % ["write " if err == OK else "FAILED", path])
	quit()


# --- the sounds (samples are -1..1 floats) -----------------------------------

func _convo_start() -> AudioStreamWAV:
	# Friendly two-note chime.
	var s := PackedFloat32Array()
	_append(s, _bell(880.0, 0.16, 0.5))
	_append(s, _bell(1320.0, 0.3, 0.5))
	return _wav(s)


func _mumble() -> AudioStreamWAV:
	# "Nanninini Nananini": nasal syllables with wobbling pitch.
	var s := PackedFloat32Array()
	var syllables := [190.0, 230.0, 205.0, 250.0, 0.0, 200.0, 240.0, 215.0, 180.0]
	for pitch: float in syllables:
		var n := int(RATE * 0.13)
		for i in n:
			var t := float(i) / RATE
			if pitch == 0.0:
				s.append(0.0)
				continue
			var p := pitch * (1.0 + 0.08 * sin(TAU * 7.0 * t))
			var tone := 0.6 * sin(TAU * p * t) + 0.3 * sin(TAU * p * 2.0 * t) + 0.15 * sin(TAU * p * 3.0 * t)
			var env := sin(PI * float(i) / n)  # each syllable swells and fades
			s.append(tone * env * 0.6)
	return _wav(s)


func _tick() -> AudioStreamWAV:
	return _wav(_bell(1800.0, 0.04, 0.35, 120.0))


func _calm() -> AudioStreamWAV:
	# Soft rising chime.
	var s := PackedFloat32Array()
	_append(s, _bell(660.0, 0.12, 0.4))
	_append(s, _bell(990.0, 0.35, 0.4))
	return _wav(s)


func _snappy() -> AudioStreamWAV:
	# "Thu": a spitty noise burst over a sharp low thud.
	var n := int(RATE * 0.35)
	var s := PackedFloat32Array()
	for i in n:
		var t := float(i) / RATE
		var spit := randf_range(-1.0, 1.0) * exp(-t * 30.0) * 0.6
		var thud := sin(TAU * 70.0 * t) * exp(-t * 14.0) * 0.8
		s.append(spit + thud)
	return _wav(s)


func _buzzer() -> AudioStreamWAV:
	var n := int(RATE * 0.35)
	var s := PackedFloat32Array()
	for i in n:
		var t := float(i) / RATE
		var env := minf(1.0, (0.35 - t) * 20.0)
		s.append(signf(sin(TAU * 150.0 * t)) * 0.35 * env)
	return _wav(s)


func _scream() -> AudioStreamWAV:
	# Cartoon scream: a wobbly voice that shoots up, holds, and cracks.
	var length := 1.5
	var n := int(RATE * length)
	var s := PackedFloat32Array()
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var rise := clampf(t / 0.25, 0.0, 1.0)
		var pitch := lerpf(380.0, 1150.0, rise) * (1.0 + 0.06 * sin(TAU * 9.0 * t))
		if t > 1.05:
			pitch *= lerpf(1.0, 0.55, (t - 1.05) / 0.45)  # voice cracks down at the end
		phase += TAU * pitch / RATE
		var voice := 0.55 * sin(phase) + 0.25 * sin(phase * 2.0) + 0.12 * sin(phase * 3.0)
		var breath := randf_range(-1.0, 1.0) * 0.08
		var env := minf(1.0, t / 0.05) * minf(1.0, (length - t) / 0.2)
		s.append((voice + breath) * env * 0.8)  # peak below 1.0: no clipping
	return _wav(s)


func _engine() -> AudioStreamWAV:
	# One second of engine growl; loops. Pitch is raised in the game.
	var n := RATE
	var s := PackedFloat32Array()
	for i in n:
		var t := float(i) / RATE
		var saw := 2.0 * fmod(t * 60.0, 1.0) - 1.0
		var tone := saw * 0.45 + sin(TAU * 120.0 * t) * 0.25 + randf_range(-1.0, 1.0) * 0.08
		var chug := 0.75 + 0.25 * sin(TAU * 15.0 * t)
		s.append(tone * chug * 0.6)
	var wav := _wav(s)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n
	return wav


func _screech() -> AudioStreamWAV:
	var length := 1.3
	var n := int(RATE * length)
	var s := PackedFloat32Array()
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var pitch := 2300.0 + 250.0 * sin(TAU * 13.0 * t) - 400.0 * t
		phase += TAU * pitch / RATE
		var env := minf(1.0, t / 0.03) * clampf((length - t) / 0.5, 0.0, 1.0)
		s.append((sin(phase) * 0.35 + randf_range(-1.0, 1.0) * 0.12) * env)
	return _wav(s)


func _door() -> AudioStreamWAV:
	var n := int(RATE * 0.3)
	var s := PackedFloat32Array()
	for i in n:
		var t := float(i) / RATE
		var thump := sin(TAU * 55.0 * t) * exp(-t * 18.0) * 0.8
		var clack := randf_range(-1.0, 1.0) * exp(-t * 60.0) * 0.5
		s.append(thump + clack)
	return _wav(s)


# --- fight cues (Draft 4 Milestone 11) ---------------------------------------

## A punch: a low sine thump (`freq` Hz, falling `decay`) with a noise
## crack of `crack` loudness, `seconds` long.
func _thud(freq: float, decay: float, crack: float, seconds: float) -> AudioStreamWAV:
	var n := int(RATE * seconds)
	var s := PackedFloat32Array()
	for i in n:
		var t := float(i) / RATE
		var body := sin(TAU * freq * t * (1.0 - 0.4 * t)) * exp(-t * decay) * 0.85
		var hit := randf_range(-1.0, 1.0) * exp(-t * 70.0) * crack
		s.append(body + hit)
	return _wav(s)


## Air: filtered noise whose brightness sweeps from `from` to `to` Hz.
func _whoosh_samples(from: float, to: float, seconds: float, volume: float) -> PackedFloat32Array:
	var n := int(RATE * seconds)
	var s := PackedFloat32Array()
	var low := 0.0
	for i in n:
		var t := float(i) / n
		var cutoff := lerpf(from, to, t)
		var k := clampf(TAU * cutoff / RATE, 0.0, 1.0)
		low += (randf_range(-1.0, 1.0) - low) * k
		s.append(low * sin(PI * t) * volume * 2.0)
	return s


func _whoosh(from: float, to: float, seconds: float, volume: float) -> AudioStreamWAV:
	return _wav(_whoosh_samples(from, to, seconds, volume))


func _double_whoosh() -> AudioStreamWAV:
	var s := _whoosh_samples(800.0, 2400.0, 0.12, 0.45)
	_append(s, _whoosh_samples(900.0, 2800.0, 0.12, 0.45))
	return _wav(s)


## A tone gliding from `from` to `to` Hz (with a little noise).
func _sweep(from: float, to: float, seconds: float, volume: float, noise: float) -> AudioStreamWAV:
	var n := int(RATE * seconds)
	var s := PackedFloat32Array()
	var phase := 0.0
	for i in n:
		var t := float(i) / n
		phase += TAU * lerpf(from, to, t) / RATE
		var env := minf(1.0, t * 20.0) * minf(1.0, (1.0 - t) * 6.0)
		s.append((sin(phase) * volume + randf_range(-1.0, 1.0) * noise * volume) * env)
	return _wav(s)


func _clack_samples(freq: float, seconds: float) -> PackedFloat32Array:
	var n := int(RATE * seconds)
	var s := PackedFloat32Array()
	for i in n:
		var t := float(i) / RATE
		s.append((sin(TAU * freq * t) * 0.5 + randf_range(-1.0, 1.0) * 0.4) * exp(-t * 45.0))
	return s


func _clack(freq: float, seconds: float) -> AudioStreamWAV:
	return _wav(_clack_samples(freq, seconds))


func _gong() -> AudioStreamWAV:
	var n := int(RATE * 1.2)
	var s := PackedFloat32Array()
	for i in n:
		var t := float(i) / RATE
		var tone := sin(TAU * 110.0 * t) + 0.5 * sin(TAU * 167.0 * t) + 0.3 * sin(TAU * 233.0 * t)
		s.append(tone * exp(-t * 3.0) * minf(1.0, t / 0.01) * 0.4)
	return _wav(s)


func _ring() -> AudioStreamWAV:
	# A phone ringing: two bursts of 440 + 480 Hz.
	var s := PackedFloat32Array()
	for burst in 2:
		var n := int(RATE * 0.4)
		for i in n:
			var t := float(i) / RATE
			s.append((sin(TAU * 440.0 * t) + sin(TAU * 480.0 * t)) * 0.22 * minf(1.0, (0.4 - t) * 30.0))
		for i in int(RATE * 0.2):
			s.append(0.0)
	return _wav(s)


func _multi_screech() -> AudioStreamWAV:
	# Several brakes at once, slightly out of step.
	var length := 1.0
	var n := int(RATE * length)
	var s := PackedFloat32Array()
	var phases := [0.0, 0.0, 0.0]
	var pitches := [2100.0, 2450.0, 2800.0]
	for i in n:
		var t := float(i) / RATE
		var v := 0.0
		for k in 3:
			phases[k] += TAU * (pitches[k] + 200.0 * sin(TAU * (11.0 + k * 3.0) * t)) / RATE
			v += sin(phases[k]) * 0.18
		var env := minf(1.0, t / 0.05) * clampf((length - t) / 0.4, 0.0, 1.0)
		s.append((v + randf_range(-1.0, 1.0) * 0.1) * env)
	return _wav(s)


func _counter_success() -> AudioStreamWAV:
	var s := _whoosh_samples(1200.0, 3000.0, 0.1, 0.4)
	_append(s, _bell(1760.0, 0.25, 0.4, 12.0))
	return _wav(s)


func _counter_chained() -> AudioStreamWAV:
	var s := _bell(1980.0, 0.08, 0.35, 20.0)
	_append(s, _bell(2640.0, 0.2, 0.35, 14.0))
	return _wav(s)


func _counter_blocked() -> AudioStreamWAV:
	var s := _clack_samples(700.0, 0.1)
	var n := int(RATE * 0.25)
	for i in n:
		var t := float(i) / RATE
		s.append(signf(sin(TAU * 120.0 * t)) * 0.25 * minf(1.0, (0.25 - t) * 20.0))
	return _wav(s)


func _driver_counter() -> AudioStreamWAV:
	var s := _clack_samples(800.0, 0.06)
	var n := int(RATE * 0.22)
	for i in n:
		var t := float(i) / RATE
		s.append(sin(TAU * 85.0 * t) * exp(-t * 16.0) * 0.8 + randf_range(-1.0, 1.0) * exp(-t * 60.0) * 0.4)
	return _wav(s)


func _player_hit() -> AudioStreamWAV:
	# A thud and a short low grunt.
	var n := int(RATE * 0.35)
	var s := PackedFloat32Array()
	for i in n:
		var t := float(i) / RATE
		var thud := sin(TAU * 90.0 * t) * exp(-t * 15.0) * 0.7
		var grunt := (sin(TAU * 130.0 * t) + 0.5 * sin(TAU * 260.0 * t)) * exp(-pow((t - 0.12) / 0.07, 2.0)) * 0.3
		s.append(thud + grunt + randf_range(-1.0, 1.0) * exp(-t * 60.0) * 0.3)
	return _wav(s)


func _knockdown() -> AudioStreamWAV:
	var n := int(RATE * 0.7)
	var s := PackedFloat32Array()
	for i in n:
		var t := float(i) / RATE
		var body := sin(TAU * 55.0 * t) * exp(-t * 6.0) * 0.8
		var rumble := randf_range(-1.0, 1.0) * exp(-t * 8.0) * 0.25
		s.append(body + rumble)
	return _wav(s)


func _triad() -> AudioStreamWAV:
	var s := _bell(660.0, 0.1, 0.35, 12.0)
	_append(s, _bell(830.0, 0.1, 0.35, 12.0))
	_append(s, _bell(990.0, 0.35, 0.4, 8.0))
	return _wav(s)


func _boom() -> AudioStreamWAV:
	var n := int(RATE * 1.0)
	var s := PackedFloat32Array()
	for i in n:
		var t := float(i) / RATE
		var body := sin(TAU * 45.0 * t * (1.0 - 0.3 * t)) * exp(-t * 4.0) * 0.85
		var crack := randf_range(-1.0, 1.0) * exp(-t * 25.0) * 0.6
		s.append(body + crack)
	return _wav(s)


func _falling_bell() -> AudioStreamWAV:
	var s := _bell(880.0, 0.12, 0.35, 10.0)
	_append(s, _bell(660.0, 0.12, 0.35, 10.0))
	_append(s, _bell(440.0, 0.4, 0.4, 6.0))
	return _wav(s)


func _heartbeat() -> AudioStreamWAV:
	# Lub-dub, once a second; loops.
	var n := RATE
	var s := PackedFloat32Array()
	for i in n:
		var t := float(i) / RATE
		var lub := sin(TAU * 60.0 * t) * exp(-pow((t - 0.05) / 0.03, 2.0))
		var dub := sin(TAU * 50.0 * t) * exp(-pow((t - 0.3) / 0.035, 2.0)) * 0.8
		s.append((lub + dub) * 0.8)
	var wav := _wav(s)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n
	return wav


func _siren() -> AudioStreamWAV:
	var half := int(RATE * 0.4)
	var s := PackedFloat32Array()
	for i in half * 2:
		var t := float(i) / RATE
		s.append(0.3 * signf(sin(TAU * (700.0 if i < half else 950.0) * t)))
	var wav := _wav(s)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = half * 2
	return wav


func _footsteps() -> AudioStreamWAV:
	var s := PackedFloat32Array()
	for step in 4:
		_append(s, _clack_samples(180.0, 0.06))
		for i in int(RATE * 0.07):
			s.append(0.0)
	return _wav(s)


func _autos_park() -> AudioStreamWAV:
	# A handbrake ratchet, then an engine dying away.
	var s := PackedFloat32Array()
	for k in 5:
		_append(s, _clack_samples(1400.0, 0.03))
	var n := int(RATE * 0.6)
	for i in n:
		var t := float(i) / RATE
		var saw := 2.0 * fmod(t * lerpf(60.0, 25.0, t / 0.6), 1.0) - 1.0
		s.append(saw * 0.3 * (1.0 - t / 0.6))
	return _wav(s)


# --- more sounds (designer request, Milestone 11) ----------------------------

## One footstep: a soft low tap with a gritty scuff.
func _footstep() -> AudioStreamWAV:
	var n := int(RATE * 0.09)
	var s := PackedFloat32Array()
	var low := 0.0
	for i in n:
		var t := float(i) / RATE
		low += (randf_range(-1.0, 1.0) - low) * 0.25
		s.append((sin(TAU * 95.0 * t) * 0.5 + low * 0.9) * exp(-t * 55.0))
	return _wav(s)


## An auto rickshaw engine: a chugging saw at `rate` Hz.
func _engine_samples(from_hz: float, to_hz: float, seconds: float, fade_in: float, fade_out: float, volume: float) -> PackedFloat32Array:
	var n := int(RATE * seconds)
	var s := PackedFloat32Array()
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var hz := lerpf(from_hz, to_hz, t / seconds)
		phase += hz / RATE
		var saw := 2.0 * fmod(phase, 1.0) - 1.0
		var chug := 0.7 + 0.3 * sin(TAU * hz * 0.25 * t)
		var env := minf(1.0, t / maxf(fade_in, 0.001)) * minf(1.0, (seconds - t) / maxf(fade_out, 0.001))
		s.append((saw * 0.5 + randf_range(-1.0, 1.0) * 0.08) * chug * env * volume)
	return s


func _auto_start() -> AudioStreamWAV:
	# A starter cough, then the engine catching and revving up.
	var s := PackedFloat32Array()
	for k in 3:
		_append(s, _clack_samples(160.0, 0.07))
	_append(s, _engine_samples(30.0, 75.0, 0.9, 0.05, 0.2, 0.7))
	return _wav(s)


func _auto_stop() -> AudioStreamWAV:
	# The engine winding down and a last shudder.
	var s := _engine_samples(70.0, 18.0, 0.8, 0.02, 0.3, 0.7)
	_append(s, _clack_samples(120.0, 0.08))
	return _wav(s)


func _brake_squeal() -> AudioStreamWAV:
	var length := 0.6
	var n := int(RATE * length)
	var s := PackedFloat32Array()
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		phase += TAU * (1900.0 + 120.0 * sin(TAU * 17.0 * t) - 300.0 * t) / RATE
		var env := minf(1.0, t / 0.04) * clampf((length - t) / 0.25, 0.0, 1.0)
		s.append((sin(phase) * 0.28 + randf_range(-1.0, 1.0) * 0.06) * env)
	return _wav(s)


func _autos_engine() -> AudioStreamWAV:
	# Several engines racing in together.
	var a := _engine_samples(70.0, 95.0, 0.75, 0.1, 0.15, 0.4)
	var b := _engine_samples(82.0, 110.0, 0.75, 0.1, 0.15, 0.35)
	for i in a.size():
		a[i] += b[i]
	return _wav(a)


func _punch() -> AudioStreamWAV:
	# A meaty smack: a short crack over a solid thump.
	var n := int(RATE * 0.18)
	var s := PackedFloat32Array()
	for i in n:
		var t := float(i) / RATE
		var smack := randf_range(-1.0, 1.0) * exp(-t * 90.0) * 0.7
		var body := sin(TAU * 120.0 * t * (1.0 - 1.5 * t)) * exp(-t * 22.0) * 0.8
		s.append(smack + body)
	return _wav(s)


func _kick() -> AudioStreamWAV:
	# Heavier and lower than a punch.
	var n := int(RATE * 0.26)
	var s := PackedFloat32Array()
	for i in n:
		var t := float(i) / RATE
		var smack := randf_range(-1.0, 1.0) * exp(-t * 60.0) * 0.6
		var body := sin(TAU * 80.0 * t * (1.0 - t)) * exp(-t * 14.0) * 0.9
		s.append(smack + body)
	return _wav(s)


func _slowmo_engage() -> AudioStreamWAV:
	# A deep boom that drags down in pitch, with air rushing out.
	var length := 0.9
	var n := int(RATE * length)
	var s := PackedFloat32Array()
	var phase := 0.0
	var low := 0.0
	for i in n:
		var t := float(i) / RATE
		phase += TAU * lerpf(160.0, 40.0, t / length) / RATE
		low += (randf_range(-1.0, 1.0) - low) * lerpf(0.3, 0.02, t / length)
		var env := minf(1.0, t / 0.01) * exp(-t * 2.5)
		s.append((sin(phase) * 0.75 + low * 0.6) * env)
	return _wav(s)


## A voice (grunt, yell, groan): a buzzy pulse gliding from `from` to `to`
## Hz, shaped by two vowel resonances (`f1`, `f2` Hz), with `breath` noise.
func _voice(from: float, to: float, seconds: float, f1: float, f2: float, breath: float, volume: float) -> AudioStreamWAV:
	var n := int(RATE * seconds)
	var s := PackedFloat32Array()
	var phase := 0.0
	var r1 := _resonator(f1, 90.0)
	var r2 := _resonator(f2, 120.0)
	var st1 := [0.0, 0.0]
	var st2 := [0.0, 0.0]
	for i in n:
		var t := float(i) / n
		phase += lerpf(from, to, t) * (1.0 + 0.03 * sin(TAU * 6.0 * t * seconds)) / RATE
		var pulse := 1.0 if fmod(phase, 1.0) < 0.12 else -0.14
		var src := pulse + randf_range(-1.0, 1.0) * breath
		var y1 := _resonate(r1, st1, src)
		var y2 := _resonate(r2, st2, src)
		var env := minf(1.0, t * seconds / 0.03) * minf(1.0, (1.0 - t) * seconds / 0.15)
		s.append((y1 + y2 * 0.6) * env)
	# Scaled so its loudest point is `volume` (resonators ring loudly).
	var peak := 0.0
	for v in s:
		peak = maxf(peak, absf(v))
	if peak > 0.0:
		for i in s.size():
			s[i] = s[i] / peak * volume
	return _wav(s)


func _resonator(freq: float, width: float) -> Array:
	var r := exp(-PI * width / RATE)
	return [2.0 * r * cos(TAU * freq / RATE), -r * r]


func _resonate(coef: Array, state: Array, x: float) -> float:
	var y: float = x + float(coef[0]) * float(state[0]) + float(coef[1]) * float(state[1])
	state[1] = state[0]
	state[0] = y
	return y


# --- helpers ---------------------------------------------------------------

func _bell(freq: float, seconds: float, volume: float, decay: float = 9.0) -> PackedFloat32Array:
	var n := int(RATE * seconds)
	var s := PackedFloat32Array()
	for i in n:
		var t := float(i) / RATE
		var tone := sin(TAU * freq * t) + 0.3 * sin(TAU * freq * 2.0 * t)
		s.append(tone * exp(-t * decay) * minf(1.0, t / 0.005) * volume)
	return s


func _append(into: PackedFloat32Array, more: PackedFloat32Array) -> void:
	into.append_array(more)


func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	return wav


# --- Draft 5 (Milestone 10) ---------------------------------------------------

## Drivers stunned by the taunt: a wobbly, dizzy whistle going down.
func _taunt_stun() -> AudioStreamWAV:
	var n := int(RATE * 0.7)
	var s := PackedFloat32Array()
	var phase := 0.0
	for i in n:
		var t := float(i) / n
		phase += TAU * (900.0 - 500.0 * t + 60.0 * sin(TAU * 7.0 * t * 0.7)) / RATE
		s.append(sin(phase) * 0.3 * minf(1.0, t * 15.0) * (1.0 - t))
	return _wav(s)


## A wave stepping in: three quick shuffles of feet.
func _wave_advance() -> AudioStreamWAV:
	var s := PackedFloat32Array()
	for k in 3:
		_append(s, _clack_samples(240.0 + 40.0 * k, 0.07))
		for i in int(RATE * 0.04):
			s.append(0.0)
	return _wav(s)


## An NPC joins against Player 1: a low two-note sting, down.
func _npc_join() -> AudioStreamWAV:
	var s := _bell(330.0, 0.18, 0.4)
	_append(s, _bell(247.0, 0.35, 0.4))
	return _wav(s)


## The backup call: a phone's short double beep, insistent.
func _npc_call() -> AudioStreamWAV:
	var s := PackedFloat32Array()
	for k in 3:
		for i in int(RATE * 0.12):
			var t := float(i) / RATE
			s.append(sin(TAU * 1200.0 * t) * 0.25)
		for i in int(RATE * 0.08):
			s.append(0.0)
	return _wav(s)


## The call cut off: a drop and a click.
func _npc_call_fail() -> AudioStreamWAV:
	var s := _whoosh_samples(1500.0, 300.0, 0.12, 0.3)
	_append(s, _clack_samples(1400.0, 0.06))
	return _wav(s)


## The call got through: a rising alarm.
func _npc_call_success() -> AudioStreamWAV:
	var s := _bell(392.0, 0.15, 0.4)
	_append(s, _bell(523.0, 0.15, 0.4))
	_append(s, _bell(659.0, 0.4, 0.45))
	return _wav(s)


## An NPC joins Player 1's side: a bright two-note sting, up.
func _ally_join() -> AudioStreamWAV:
	var s := _bell(523.0, 0.15, 0.4)
	_append(s, _bell(784.0, 0.4, 0.4))
	return _wav(s)


## A replacement bystander walks in: two soft steps.
func _bystander_arrive() -> AudioStreamWAV:
	var s := _clack_samples(180.0, 0.08)
	for i in int(RATE * 0.25):
		s.append(0.0)
	_append(s, _clack_samples(170.0, 0.08))
	return _wav(s)


## A body dragged on the ground: a long scrape.
func _pull_away() -> AudioStreamWAV:
	var n := int(RATE * 0.9)
	var s := PackedFloat32Array()
	var low := 0.0
	for i in n:
		var t := float(i) / n
		low += (randf_range(-1.0, 1.0) - low) * 0.08
		s.append(low * 1.6 * minf(1.0, t * 8.0) * minf(1.0, (1.0 - t) * 4.0) * (0.7 + 0.3 * sin(TAU * 6.0 * t)))
	return _wav(s)


## The red target glow moves: a light tick.
func _target_switch() -> AudioStreamWAV:
	return _wav(_bell(2400.0, 0.05, 0.18, 40.0))


## Draft 6 Milestone 7: two low bell hits, then a held higher one.
func _level_sting() -> AudioStreamWAV:
	var s := _bell(196.0, 0.12, 0.45, 10.0)
	_append(s, _bell(233.0, 0.12, 0.45, 10.0))
	_append(s, _bell(294.0, 0.7, 0.5, 4.0))
	return _wav(s)


## Draft 7: a lighter: a sharp click, then the soft rush of the flame.
func _lighter() -> AudioStreamWAV:
	var s := _clack_samples(2600.0, 0.05)
	_append(s, _whoosh_samples(350.0, 1100.0, 0.3, 0.25))
	return _wav(s)


## Draft 7: the stomp on the cigarette: a heavy shoe thud, then a gritty
## scrape back and forth as the foot grinds it out.
func _stomp_grind() -> AudioStreamWAV:
	var n := int(RATE * 0.55)
	var s := PackedFloat32Array()
	var low := 0.0
	for i in n:
		var t := float(i) / RATE
		var thud := sin(TAU * 70.0 * t) * exp(-t * 14.0) * 0.9 + randf_range(-1.0, 1.0) * exp(-t * 60.0) * 0.6
		var scrape := 0.0
		if t > 0.1:
			low += (randf_range(-1.0, 1.0) - low) * 0.35
			# Three grinds (out, in, out): the scrape swells and fades each time.
			scrape = low * absf(sin(PI * (t - 0.1) / 0.15)) * 0.5 * exp(-(t - 0.1) * 2.0)
		s.append(thud + scrape)
	return _wav(s)


# --- Draft 14 -------------------------------------------------------------------

## The stop zone was left unused: a low falling two-note buzz.
func _stop_expire() -> AudioStreamWAV:
	var s := PackedFloat32Array()
	_append(s, _bell(520.0, 0.16, 0.45, 12.0))
	_append(s, _bell(350.0, 0.3, 0.45, 9.0))
	return _wav(s)


## A horn: two detuned buzzy tones (a major third apart, like a two-tone
## horn), one burst per entry in `bursts` (seconds each), short gaps between.
func _honk(freq: float, bursts: Array, volume: float) -> AudioStreamWAV:
	var s := PackedFloat32Array()
	for b in bursts.size():
		var n := int(RATE * float(bursts[b]))
		for i in n:
			var t := float(i) / RATE
			var env := minf(1.0, t / 0.015) * minf(1.0, (float(n - i) / RATE) / 0.04)
			var x := 0.0
			for f: float in [freq, freq * 1.26]:
				for h in 4:  # a few odd harmonics: buzzy, square-ish
					var k := 2 * h + 1
					x += sin(TAU * f * k * t) / k
			s.append(volume * env * x * 0.35)
		if b < bursts.size() - 1:
			for i in int(RATE * 0.08):
				s.append(0.0)
	return _wav(s)


## Draft 15: a bone breaking at a joint: one sharp snap, then a splintering
## crackle of small clicks dying out, over a short low crunch.
func _joint_crack() -> AudioStreamWAV:
	var seconds := 0.45
	var n := int(RATE * seconds)
	var s := PackedFloat32Array()
	s.resize(n)
	# The snap.
	for i in int(RATE * 0.03):
		var t := float(i) / RATE
		s[i] += randf_range(-1.0, 1.0) * exp(-t * 180.0) * 1.0
	# The crackle: clicks, denser and louder at the start.
	var clicks := 26
	for c in clicks:
		var at := int(RATE * (0.01 + pow(randf(), 1.8) * 0.32))
		var amp := randf_range(0.25, 0.7) * (1.0 - float(at) / n)
		var prev := 0.0
		for i in int(RATE * 0.004):
			if at + i >= n:
				break
			var w := randf_range(-1.0, 1.0)
			s[at + i] += (w - prev) * 0.5 * amp * exp(-float(i) / (RATE * 0.0012))
			prev = w
	# The crunch underneath.
	for i in n:
		var t := float(i) / RATE
		s[i] += sin(TAU * 140.0 * t * (1.0 - 0.6 * t)) * exp(-t * 22.0) * 0.45
	return _wav(s)


## Draft 16: a low, slow drone for the intro's slow motion; loops (2 s).
func _drone() -> AudioStreamWAV:
	var n := RATE * 2
	var s := PackedFloat32Array()
	for i in n:
		var t := float(i) / RATE
		var wob := 0.75 + 0.25 * sin(TAU * 0.5 * t)
		s.append((sin(TAU * 55.0 * t) * 0.5 + sin(TAU * 82.5 * t) * 0.25 + sin(TAU * 110.0 * t) * 0.1) * wob * 0.6)
	var wav := _wav(s)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n
	return wav


## Draft 17: a tight low hit: a sine dropping fast from `from` to `to` Hz,
## dying at `decay`, with a short dull knock (`knock`) at the front. Pushed
## (tanh) so that its overtones still carry on a phone's small speaker.
func _low_hit(from: float, to: float, decay: float, knock: float, seconds: float, volume: float) -> AudioStreamWAV:
	var n := int(RATE * seconds)
	var s := PackedFloat32Array()
	var phase := 0.0
	var dull := 0.0
	for i in n:
		var t := float(i) / RATE
		phase += TAU * (to + (from - to) * exp(-t * 45.0)) / RATE
		dull = lerpf(dull, randf_range(-1.0, 1.0), 0.22)  # noise without the hiss
		var body := tanh(sin(phase) * exp(-t * decay) * 2.4)
		var end := clampf((seconds - t) / 0.02, 0.0, 1.0)
		s.append((body * 0.8 + dull * exp(-t * 75.0) * knock * 2.0) * volume * end * minf(t * 1000.0, 1.0))
	return _wav(s)


## Draft 18: a supercar's engine: `keys` = [second, engine note in Hz], the
## note glides between them (a sudden drop = a gear change).
func _supercar(keys: Array, volume: float) -> AudioStreamWAV:
	var seconds: float = keys[keys.size() - 1][0]
	var n := int(RATE * seconds)
	var s := PackedFloat32Array()
	var phase := 0.0
	var k := 0
	var smooth := 0.0
	for i in n:
		var t := float(i) / RATE
		while k < keys.size() - 2 and t > float(keys[k + 1][0]):
			k += 1
		var a: Array = keys[k]
		var b: Array = keys[k + 1]
		var hz := lerpf(a[1], b[1], clampf((t - float(a[0])) / (float(b[0]) - float(a[0])), 0.0, 1.0))
		phase += hz / RATE
		var x := 0.0
		for h: Array in [[0.5, 0.45], [1.0, 0.6], [1.5, 0.3], [2.0, 0.38], [3.0, 0.24], [4.0, 0.14], [6.0, 0.08]]:
			x += sin(TAU * phase * float(h[0])) * float(h[1])
		x += randf_range(-1.0, 1.0) * 0.1
		x = tanh(x * 2.1)  # a hard, raspy edge
		smooth = lerpf(smooth, x, 0.55)
		s.append(smooth * volume * minf(1.0, t / 0.02) * minf(1.0, (seconds - t) / 0.35))
	return _wav(s)


func _tyre_squeal() -> AudioStreamWAV:
	var seconds := 1.9
	var s := PackedFloat32Array()
	var p1 := 0.0
	var p2 := 0.0
	for i in int(RATE * seconds):
		var t := float(i) / RATE
		var wob := randf_range(-60.0, 60.0)
		p1 += (980.0 + 90.0 * sin(TAU * 7.0 * t) + wob) / RATE
		p2 += (1460.0 + 120.0 * sin(TAU * 9.3 * t) + wob) / RATE
		var env := minf(1.0, t / 0.05) * clampf((seconds - t) / 0.7, 0.0, 1.0)
		s.append((sin(TAU * p1) * 0.24 + sin(TAU * p2) * 0.16 + randf_range(-1.0, 1.0) * 0.2) * env * 0.7)
	return _wav(s)


## Draft 18: one second of steady engine that repeats without a click (whole
## numbers of waves); the game changes its pitch with the speed.
func _supercar_loop() -> AudioStreamWAV:
	var s := PackedFloat32Array()
	for i in int(RATE):
		var t := float(i) / RATE
		var x := 0.0
		for h: Array in [[60, 0.45], [120, 0.6], [180, 0.3], [240, 0.38], [360, 0.24], [480, 0.14], [720, 0.08]]:
			x += sin(TAU * t * float(h[0])) * float(h[1])
		s.append(tanh(x * 2.1) * 0.55)
	return _wav(s)
