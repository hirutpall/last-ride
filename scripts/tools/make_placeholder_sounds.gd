extends SceneTree
## TOOL (not part of the game): writes simple placeholder sound files into
## the audio folder, one per Draft 2 cue, made from basic waveforms.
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
