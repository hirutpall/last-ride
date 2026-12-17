extends Node
## Global "AudioCues" (autoload): plays the Draft 2 sound cues by name.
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
]
## Cues that repeat until stopped.
const LOOPING_CUES := ["engine_rev"]
## Cues that belong to a conversation (cut off when the snap starts).
const CONVERSATION_CUES := [
	"convo_start", "driver_mumble", "choice_tick", "reply_calm", "reply_snappy", "reply_timeout",
]

var _players := {}
var _missing: Array[String] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for cue_name: String in CUE_NAMES:
		var player := AudioStreamPlayer.new()
		player.name = cue_name
		player.bus = BUS if AudioServer.get_bus_index(BUS) >= 0 else "Master"
		player.stream = _load(cue_name)
		add_child(player)
		_players[cue_name] = player


## Plays a cue from the start. `pitch` 1.0 = normal.
func play(cue_name: String, pitch: float = 1.0) -> void:
	var player: AudioStreamPlayer = _players.get(cue_name)
	if player == null or player.stream == null:
		return
	player.pitch_scale = pitch
	player.play()


func stop(cue_name: String) -> void:
	var player: AudioStreamPlayer = _players.get(cue_name)
	if player:
		player.stop()


func is_playing(cue_name: String) -> bool:
	var player: AudioStreamPlayer = _players.get(cue_name)
	return player != null and player.playing


## Changes the pitch of a cue that is playing (the engine rev rises with speed).
func set_pitch(cue_name: String, pitch: float) -> void:
	var player: AudioStreamPlayer = _players.get(cue_name)
	if player:
		player.pitch_scale = maxf(pitch, 0.05)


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
