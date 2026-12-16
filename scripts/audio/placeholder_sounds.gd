class_name PlaceholderSounds
extends RefCounted
## Placeholder sound effects made in code (no audio files needed yet).
## Replace with real sounds in a later draft.

const MIX_RATE := 22050


## A short punchy "thump". Lower `pitch_hz` = heavier.
static func thump(pitch_hz: float = 90.0, seconds: float = 0.14) -> AudioStreamWAV:
	var count := int(MIX_RATE * seconds)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / MIX_RATE
		var envelope := exp(-t * 28.0)
		var sample := (sin(TAU * pitch_hz * t) * 0.75 + randf_range(-1.0, 1.0) * 0.35) * envelope
		data.encode_s16(i * 2, int(clampf(sample, -1.0, 1.0) * 30000.0))
	return _wav(data)


## A looping two-tone siren.
static func siren() -> AudioStreamWAV:
	var half := int(MIX_RATE * 0.4)
	var data := PackedByteArray()
	data.resize(half * 2 * 2)
	for i in half * 2:
		var t := float(i) / MIX_RATE
		var pitch := 700.0 if i < half else 950.0
		var sample := 0.35 * signf(sin(TAU * pitch * t))  # square wave
		data.encode_s16(i * 2, int(sample * 30000.0))
	var wav := _wav(data)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = half * 2
	return wav


static func _wav(data: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = data
	return wav
