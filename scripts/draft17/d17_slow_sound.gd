class_name D17SlowSound
## Draft 17 ([d17_slowmo_sound]): a slow-mo sound every time the fight slows
## down, and a rising one when it speeds up again. The slower the game goes,
## the slightly deeper the sound (pitch_slowest at speed_slowest, pitch_mildest
## at speed_mildest, in between in proportion):
##   power-up taunt bone slow-mo 0.25, counter slow 0.35, finisher 0.5,
##   combo focus 0.52.
## The combo focus and counter slow play fight_slowmo_in / fight_slowmo_out;
## the finisher and power-up taunt keep their own sounds, pitched the same way.
## Two slow-downs closer than min_gap real seconds play one sound.

static var _last_in_ms := -100000
static var _last_out_ms := -100000
## For tests: [cue, pitch] of every sound this played or pitched.
static var heard: Array = []


static func on() -> bool:
	return Config.has_value("d17_slowmo_sound", "enabled") and bool(Config.value("d17_slowmo_sound", "enabled"))


static func _f(key: String) -> float:
	return float(Config.value("d17_slowmo_sound", key))


## The pitch for game speed `speed` (1 = normal).
static func pitch(speed: float) -> float:
	var t := clampf(inverse_lerp(_f("speed_slowest"), _f("speed_mildest"), speed), 0.0, 1.0)
	return lerpf(_f("pitch_slowest"), _f("pitch_mildest"), t)


## The fight slows to `speed`.
static func enter(speed: float) -> void:
	if not on():
		return
	var now := Time.get_ticks_msec()
	if now - _last_in_ms < int(_f("min_gap") * 1000.0):
		return
	_last_in_ms = now
	_play("fight_slowmo_in", speed)


## The fight speeds up again from `speed`.
static func leave(speed: float) -> void:
	if not on():
		return
	var now := Time.get_ticks_msec()
	if now - _last_out_ms < int(_f("min_gap") * 1000.0):
		return
	_last_out_ms = now
	_play("fight_slowmo_out", speed)


## A cue that is already playing (the finisher's, the power-up taunt's) gets
## the pitch for `speed`.
static func tune(cues: Array, speed: float) -> void:
	if not on():
		return
	for c: String in cues:
		AudioCues.set_pitch(c, pitch(speed))
		heard.append([c, pitch(speed)])


static func _play(cue: String, speed: float) -> void:
	AudioCues.play(cue, pitch(speed))
	heard.append([cue, pitch(speed)])
