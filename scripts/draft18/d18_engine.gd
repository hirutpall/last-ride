class_name D18Engine
extends Node
## Draft 18: the supercar's gearbox and its sound while driving ([d18_engine]
## in data/draft4.cfg). Three engine recordings at different speeds are mixed
## and pitched by the engine's turns (rpm), a fourth takes over off the gas;
## on top: turbo, wind, tyres, skids, kerb, gear changes, blow-off, exhaust
## pops, nitrous. Own recordings: replace audio/sc_*.wav.
##   engine.update(delta, speed, gas, nitro, skid 0..1, scraping)

signal popped  # flames from the exhaust

const LAYERS := ["sc_eng_low", "sc_eng_mid", "sc_eng_high"]
const LOOPS := ["sc_eng_low", "sc_eng_mid", "sc_eng_high", "sc_eng_off", "sc_turbo", "sc_wind", "sc_road", "sc_skid", "sc_scrape", "sc_nitro_loop", "sc_gust"]

var gear := 1
var rpm := 1000.0
## > 0 while the clutch is open (no push for a moment).
var cut := 0.0
var shifts := 0
var fade := 1.0  # the end card turns the car down
var _loops := {}
var _shots: Array[AudioStreamPlayer] = []
var _next_shot := 0
var _load := 0.0
var _since_shift := 1.0
var _boost := 0.0
var _pop_in := 0.0
var _pops_left := 0
var _was_gas := false
var _was_nitro := false
var _last := {}
## What keeps it alive at a steady speed ([d18_engine] life):
var _noise := FastNoiseLite.new()
var _t := 0.0
var _steady := 0.0  # seconds at an unchanged speed
var _steady_for := 1.6
var _old_speed := 0.0
var _limit := 1.0  # the rev limiter's stutter (volume)
var _limit_pop := 0.4
var _filter: AudioEffectLowPassFilter
var _buses: Array[String] = []  # engine, left, right


static func on() -> bool:
	return Config.has_value("d18_engine", "enabled") and bool(Config.value("d18_engine", "enabled"))


static func _c(key: String) -> Variant:
	return Config.value("d18_engine", key)


static func _f(key: String) -> float:
	return float(_c(key))


func _ready() -> void:
	_noise.frequency = 1.0
	var to := AudioCues.BUS if AudioServer.get_bus_index(AudioCues.BUS) >= 0 else "Master"
	_filter = AudioEffectLowPassFilter.new()
	var left := AudioEffectPanner.new()
	left.pan = -0.75
	var right := AudioEffectPanner.new()
	right.pan = 0.75
	for item: Array in [["CarEngine", _filter], ["CarLeft", left], ["CarRight", right]]:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, item[0])
		_buses.append(AudioServer.get_bus_name(i))
		AudioServer.set_bus_send(i, to)
		AudioServer.add_bus_effect(i, item[1])
	for cue: String in LOOPS:
		var p := _player()
		p.stream = AudioCues.stream_of(cue)
		p.volume_db = -80.0
		if cue.begins_with("sc_eng"):
			p.bus = _buses[0]
		_loops[cue] = p
		if p.stream:
			p.play()
	for i in 8:
		_shots.append(_player())


func _exit_tree() -> void:
	for b in _buses:
		var i := AudioServer.get_bus_index(b)
		if i > 0:
			AudioServer.remove_bus(i)
	_buses.clear()


func _player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = AudioCues.BUS if AudioServer.get_bus_index(AudioCues.BUS) >= 0 else "Master"
	add_child(p)
	return p


## One of several versions of a sound (never the same twice in a row), each
## time a little higher or lower.
func shot(cue: String, versions: int, db: float, pitch := 1.0, side := 0) -> void:
	var name_ := cue
	if versions > 1:
		var k := randi_range(1, versions)
		if k == int(_last.get(cue, 0)):
			k = k % versions + 1
		_last[cue] = k
		name_ = "%s_%d" % [cue, k]
	var p := _shots[_next_shot]
	_next_shot = (_next_shot + 1) % _shots.size()
	p.bus = _loops.sc_wind.bus if side == 0 else StringName(_buses[1 if side < 0 else 2])
	p.stream = AudioCues.stream_of(name_)
	p.volume_db = db + _f("volume_db") + linear_to_db(maxf(fade, 0.001))
	p.pitch_scale = pitch * randf_range(0.93, 1.07)
	if p.stream:
		p.play()


## Something at the roadside goes by: side -1 left, 1 right, 0 overhead;
## near 0..1.
func passed(side: int, near: float, speed: float) -> void:
	var life := _f("life")
	if life <= 0.0 or speed < 22.0:
		return
	var share := clampf(speed / _f("wind_full_at"), 0.0, 1.2)
	var db := _f("pass_db") + linear_to_db(maxf(share * share * near * life, 0.001)) + randf_range(-3.0, 1.5)
	if side == 0:
		shot("sc_pass_big", 1, db + 3.0, 0.7 + 0.5 * share)
	else:
		shot("sc_pass", 3, db, 0.65 + 0.6 * share, side)


func update(delta: float, speed: float, gas: bool, nitro: bool, skid: float, scraping: bool, steer := 0.0) -> void:
	var tops: Array = _c("gear_tops")
	var redline := _f("redline")
	_since_shift += delta
	cut = maxf(cut - delta, 0.0)
	var turns := maxf(speed / float(tops[gear - 1]) * redline, _f("idle"))
	# Changing up near the red line, down when the engine gets lazy.
	if gear < tops.size() and turns > redline * 0.96 and _since_shift > 0.25:
		_shift(1, gas or nitro)
	elif gear > 1 and speed < float(tops[gear - 2]) * _f("down_at") and _since_shift > 0.2:
		_shift(-1, gas or nitro)
	_hunt(delta, speed, gas, nitro, float(tops[gear - 1]))
	turns = clampf(speed / float(tops[gear - 1]) * redline, _f("idle"), redline * 1.02)
	if speed < 6.0 and gas:
		turns = maxf(turns, 3600.0)  # wheels spinning at the start
	# Bumps, wind and bends pull at the engine: it never sings one note.
	var life := _f("life")
	_t += delta
	var busy := life * clampf(speed / 30.0, 0.0, 1.0)
	turns *= 1.0 + busy * (0.022 * _noise.get_noise_1d(_t * 1.1) + 0.012 * _noise.get_noise_1d(_t * 6.0 + 50.0) - 0.03 * absf(steer))
	rpm = lerpf(rpm, turns, 1.0 - exp(-(16.0 if _since_shift < 0.3 else 30.0) * delta))
	var push := 1.0 if (gas or nitro) and cut <= 0.0 else 0.0
	_limiter(delta, speed / float(tops[gear - 1]), push > 0.0 and life > 0.0)
	_load = move_toward(_load, push, delta * (14.0 if push > _load else 9.0))
	var r := clampf(rpm / redline, 0.0, 1.0)
	_boost = lerpf(_boost, push * r, 1.0 - exp(-(2.6 if push > 0.0 else 9.0) * delta))
	_events(delta, gas, nitro, r)
	_mix(r, speed, nitro, skid, scraping, steer)


## Games never let the top gear drone: at a steady speed the box goes up to
## rest the engine, then kicks down again for more pull.
func _hunt(delta: float, speed: float, gas: bool, nitro: bool, top: float) -> void:
	var tops: Array = _c("gear_tops")
	var even := absf(speed - _old_speed) < 14.0 * delta
	_old_speed = speed
	_steady = _steady + delta if even and gas and not nitro and speed > 25.0 else maxf(_steady - delta, 0.0)
	if _f("life") <= 0.0 or _steady < _steady_for:
		return
	_steady = 0.0
	_steady_for = randf_range(_f("hunt_from"), _f("hunt_to"))
	if gear < tops.size() and speed / top > 0.78:
		_shift(1, true)
	elif gear > 1 and speed < float(tops[gear - 2]) * 0.93:
		_shift(-1, true)


## Flat out in the last gear: the rev limiter stutters, with flames.
func _limiter(delta: float, share: float, push: bool) -> void:
	var tops: Array = _c("gear_tops")
	_limit = 1.0
	if not push or gear < tops.size() or share < 0.945:
		return
	if fmod(_t * 11.0 + _noise.get_noise_1d(_t * 2.0), 1.0) < 0.38:
		_limit = 0.35
		rpm *= 1.0 - 1.2 * delta
	_limit_pop -= delta
	if _limit_pop <= 0.0:
		_limit_pop = randf_range(0.25, 0.8)
		_pop(-5.0)


func _shift(way: int, power: bool) -> void:
	gear += way
	shifts += 1
	_since_shift = 0.0
	if way > 0:
		cut = _f("shift_cut")
		shot("sc_shift", 3, _f("shift_db"))
		if _boost > 0.5 and randf() < 0.6:
			shot("sc_blowoff", 2, _f("blowoff_db") - 5.0, 1.15)
		if power and randf() < _f("shift_pop_chance"):
			_pop(0.0)
	else:
		shot("sc_shift", 3, _f("shift_db") - 5.0, 1.15)
		rpm *= 1.12  # the blip on the way down
		if randf() < _f("shift_pop_chance"):
			_pop(-3.0)


func _pop(db: float) -> void:
	shot("sc_pop", 3, _f("pop_db") + db)
	popped.emit()


func _events(delta: float, gas: bool, nitro: bool, r: float) -> void:
	if nitro and not _was_nitro:
		shot("sc_nitro_start", 1, _f("nitro_db") + 4.0)
	elif _was_nitro and not nitro:
		shot("sc_nitro_end", 1, _f("nitro_db"))
	var on_gas := gas or nitro
	if _was_gas and not on_gas and _boost > 0.45:
		shot("sc_blowoff", 2, _f("blowoff_db"))
		if r > 0.55:  # crackles while the revs drop
			_pops_left = randi_range(2, 5)
			_pop_in = randf_range(0.12, 0.3)
	if on_gas:
		_pops_left = 0
	elif _pops_left > 0:
		_pop_in -= delta
		if _pop_in <= 0.0:
			_pops_left -= 1
			_pop_in = randf_range(0.07, 0.38)
			_pop(randf_range(-9.0, -2.0))
	_was_gas = on_gas
	_was_nitro = nitro


func _mix(r: float, speed: float, nitro: bool, skid: float, scraping: bool, steer: float) -> void:
	var bases: Array = _c("layer_rpm")
	# Between two recordings both are heard, each partly (equal power).
	var w := [0.0, 0.0, 0.0]
	if rpm <= float(bases[0]):
		w[0] = 1.0
	elif rpm >= float(bases[2]):
		w[2] = 1.0
	else:
		var k := 0 if rpm < float(bases[1]) else 1
		var u := (rpm - float(bases[k])) / (float(bases[k + 1]) - float(bases[k]))
		w[k] = cos(u * PI / 2.0)
		w[k + 1] = sin(u * PI / 2.0)
	var loud := lerpf(0.6, 1.0, r)
	var life := _f("life")
	# Slow swells of the sound, and a tone that opens and closes with the load.
	var swell := _noise.get_noise_1d(_t * 0.8 + 200.0)
	loud *= (1.0 + 0.5 * life * swell) * (1.0 - 0.25 * life * absf(steer)) * _limit
	if life > 0.0:
		var open := clampf(0.25 + 0.55 * _load * r + 0.35 * swell + (0.3 if nitro else 0.0) - 0.25 * absf(steer), 0.0, 1.0)
		_filter.cutoff_hz = lerpf(_filter.cutoff_hz, lerpf(lerpf(16000.0, 2600.0, minf(life, 1.0)), 16000.0, open), 0.12)
		# A second recording just off key beside the loudest: it beats and growls.
		for i in 3:
			w[i] = maxf(float(w[i]), 0.3 * life * clampf(1.0 - absf(rpm - float(bases[i])) / 3200.0, 0.0, 1.0))
	else:
		_filter.cutoff_hz = 16000.0
	var lift := 1.03 if nitro else 1.0
	for i in 3:
		_loop(LAYERS[i], float(w[i]) * loud * sqrt(_load), rpm / float(bases[i]) * lift * (1.0 + life * 0.006 * (i - 1)), _f("engine_db"))
	_loop("sc_eng_off", loud * sqrt(1.0 - _load) * 0.8, rpm / _f("off_rpm"), _f("engine_db"))
	_loop("sc_turbo", _boost * _boost, 0.55 + 0.75 * r, _f("turbo_db"))
	var share := clampf(speed / _f("wind_full_at"), 0.0, 1.2)
	_loop("sc_wind", share * share * (1.0 + 0.3 * life * _noise.get_noise_1d(_t * 1.7 + 90.0)), 0.75 + 0.5 * share, _f("wind_db"))
	var gust := maxf(_noise.get_noise_1d(_t * 1.3 + 400.0) * 1.8, 0.0) + absf(steer) * 0.5
	_loop("sc_gust", share * share * gust * life, 0.75 + 0.5 * gust, _f("wind_db") + 2.0, 6.0)
	_loop("sc_road", minf(share * 1.6, 1.0), 0.7 + 0.6 * share, _f("road_db"))
	_loop("sc_skid", skid, 0.9 + 0.2 * share, _f("skid_db"), 14.0)
	_loop("sc_scrape", 1.0 if scraping else 0.0, 0.8 + 0.5 * share, _f("scrape_db"), 18.0)
	_loop("sc_nitro_loop", 1.0 if nitro else 0.0, 0.9 + 0.25 * share, _f("nitro_db"), 9.0)


## Volume 0..1 of a loop; `ease` > 0 = it swells and fades instead of jumping.
func _loop(cue: String, volume: float, pitch: float, db: float, ease := 0.0) -> void:
	var p: AudioStreamPlayer = _loops[cue]
	if ease > 0.0:
		var now := float(_last.get(cue, 0.0))
		volume = lerpf(now, volume, 1.0 - exp(-ease * get_process_delta_time()))
		_last[cue] = volume
	p.volume_db = maxf(linear_to_db(maxf(volume * fade, 0.0001)) + db + _f("volume_db"), -80.0)
	p.pitch_scale = clampf(pitch, 0.1, 4.0)
