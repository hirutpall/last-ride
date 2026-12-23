extends SceneTree
## TOOL (not part of the game): the supercar's driving sounds, made from
## waveforms and written to the audio folder (Draft 18, D18Engine).
## It NEVER overwrites a file, so own recordings under the same name are safe;
## delete a file and run this again to get a new one:
##     <Godot console exe> --headless --path . --script res://scripts/tools/make_supercar_sounds.gd
## then open the project (or run with --import).

const RATE := 44100
const FOLDER := "res://audio/"

var _rng := RandomNumberGenerator.new()


func _initialize() -> void:
	_rng.seed = 1818
	var jobs := {
		# A V8 recorded "in layers" at three speeds under power, one off the gas.
		"sc_eng_low": _engine.bind(2400, true),
		"sc_eng_mid": _engine.bind(4800, true),
		"sc_eng_high": _engine.bind(7200, true),
		"sc_eng_off": _engine.bind(4800, false),
		"sc_turbo": _turbo,
		"sc_wind": _noise_loop.bind([[260, 220, 1.0], [700, 500, 0.55], [1900, 1300, 0.22]], 0.35, [1, 3]),
		"sc_road": _noise_loop.bind([[85, 60, 1.0], [170, 90, 0.7], [420, 260, 0.3]], 0.2, [5, 11]),
		"sc_skid": _skid,
		"sc_pass_1": _pass.bind(900.0, 0.42),
		"sc_pass_2": _pass.bind(700.0, 0.5),
		"sc_pass_3": _pass.bind(1150.0, 0.36),
		"sc_pass_big": _pass.bind(260.0, 0.85),
		"sc_gust": _noise_loop.bind([[420, 160, 1.0], [980, 300, 0.7], [2600, 700, 0.35]], 0.5, [2, 7]),
		"shop_door": _shop_door,  # the clothes store
		"cloth_change": _cloth,
		"car_crash_1": _car_crash.bind(0.9, 62.0, 0.5),  # Draft 19: the race
		"car_crash_2": _car_crash.bind(1.2, 52.0, 0.8),
		"car_total": _car_crash.bind(2.4, 40.0, 1.3),
		"near_miss": _near_miss,
		"glass_break": _glass_break,
		"pk_land_heavy": _pk_hits.bind(0.95, [[0.0, 1.0, 36.0]], 1.0, 0.7),
		"pk_land": _pk_hits.bind(0.6, [[0.0, 0.75, 50.0]], 0.8, 0.4),
		"pk_step": _pk_hits.bind(0.35, [[0.0, 0.42, 66.0]], 0.7, 0.2),
		"pk_roll": _pk_hits.bind(0.8, [[0.0, 0.75, 52.0], [0.17, 0.6, 44.0], [0.36, 0.45, 58.0]], 0.45, 0.6),
		"pk_catch": _pk_hits.bind(0.45, [[0.0, 0.5, 105.0], [0.09, 0.35, 70.0]], 1.2, 0.3),
		"wood_break": _pk_hits.bind(1.1, [[0.0, 1.0, 58.0], [0.03, 0.6, 190.0], [0.07, 0.75, 120.0], [0.12, 0.5, 240.0], [0.19, 0.6, 90.0], [0.27, 0.4, 210.0], [0.36, 0.35, 150.0], [0.5, 0.25, 260.0]], 1.7, 0.9),
		"pool_splash": _pool_splash.bind(2.2, 1.0),
		"pool_splash_2": _pool_splash.bind(1.2, 0.55),
		"pool_fall": _pool_fall,
		"pool_boom": _pool_boom,
		"pool_stroke": _pool_stroke,
		"pool_up": _pool_up,
		"pool_woah": _woah.bind(7, 1.35),
		"pool_woah_2": _woah.bind(2, 0.95),
		"pk_slow_in": _pk_slow_in,
		"pk_slow_air": _pk_slow_air,
		"pk_slow_out": _pk_slow_out,
		"sc_scrape": _noise_loop.bind([[340, 120, 0.7], [1250, 160, 0.9], [2750, 300, 0.8], [4300, 500, 0.5]], 0.6, [37, 53]),
		"sc_nitro_loop": _nitro_loop,
		"sc_nitro_start": _nitro_start,
		"sc_nitro_end": _nitro_end,
		"sc_shift_1": _shift.bind(105.0, 1500.0),
		"sc_shift_2": _shift.bind(88.0, 1150.0),
		"sc_shift_3": _shift.bind(122.0, 1900.0),
		"sc_blowoff_1": _blowoff.bind(0.0),
		"sc_blowoff_2": _blowoff.bind(24.0),
		"sc_pop_1": _pop.bind(95.0, 0.13, 1),
		"sc_pop_2": _pop.bind(75.0, 0.18, 2),
		"sc_pop_3": _pop.bind(110.0, 0.1, 3),
		# Draft 20: the stick (D20Weapon) and the hand-to-hand feel (D20Feel).
		"stick_swing": _swish.bind(0.34, 420.0, 1500.0),
		"feel_dash": _swish.bind(0.5, 190.0, 900.0),
		"stick_hit": _wood.bind(0.45, [[410.0, 1.0, 46.0], [905.0, 0.7, 60.0], [1630.0, 0.45, 80.0]], 0.75, []),
		"stick_hit_heavy": _wood.bind(0.7, [[260.0, 1.0, 30.0], [590.0, 0.8, 42.0], [1210.0, 0.5, 60.0]], 1.3, []),
		"stick_block": _wood.bind(0.5, [[640.0, 1.0, 30.0], [1390.0, 0.85, 36.0], [2480.0, 0.5, 52.0], [3560.0, 0.25, 70.0]], 0.35, []),
		"stick_break": _wood.bind(0.95, [[300.0, 1.0, 26.0], [760.0, 0.9, 34.0], [1500.0, 0.7, 44.0], [2900.0, 0.4, 60.0]], 0.8, [0.02, 0.045, 0.08, 0.13, 0.2, 0.31]),
		"blade_swing": _swish.bind(0.26, 900.0, 3400.0),  # step 4: the machete (D20Weapon, D20Throw, D20Finish)
		"blade_throw": _swish.bind(0.5, 520.0, 2300.0),
		"blade_hit": _slice.bind(0.42),
		"blade_clash": _steel.bind(0.9, 1.0, 5.5, 1.0),
		"blade_take": _steel.bind(0.55, 0.4, 9.0, 0.35),
		"blade_catch": _steel.bind(0.4, 0.45, 13.0, 0.9),
		"stick_take": _wood.bind(0.35, [[520.0, 0.5, 55.0], [1180.0, 0.35, 70.0]], 0.15, [0.1]),
	}
	for cue: String in jobs:
		var path := FOLDER + cue + ".wav"
		if FileAccess.file_exists(path):
			print("kept %s" % cue)
			continue
		var s: PackedFloat32Array = (jobs[cue] as Callable).call()
		_save(path, s)
		print("made %s (%.2f s)" % [cue, s.size() / float(RATE)])
	quit()


# --- building blocks ---------------------------------------------------------------

## A band-pass filter: [gain, a1, a2, x1, x2, y1, y2] (top of the band = 1).
func _band(hz: float, width: float) -> PackedFloat64Array:
	var r := exp(-PI * width / RATE)
	return PackedFloat64Array([(1.0 - r * r) / 2.0, 2.0 * r * cos(TAU * hz / RATE), -r * r, 0, 0, 0, 0])


## Runs `x` through all the bands ([hz, width, volume]) and adds them up.
## loop = true: run twice and keep the second time, so the end meets the start.
func _bands(x: PackedFloat32Array, list: Array, loop: bool) -> PackedFloat32Array:
	var n := x.size()
	var out := PackedFloat32Array()
	out.resize(n)
	for b: Array in list:
		var f := _band(b[0], b[1])
		var g: float = f[0]
		var a1: float = f[1]
		var a2: float = f[2]
		var v: float = b[2]
		var x1 := 0.0
		var x2 := 0.0
		var y1 := 0.0
		var y2 := 0.0
		for turn in 2 if loop else 1:
			var keep := turn == 1 or not loop
			for i in n:
				var y := g * (x[i] - x2) + a1 * y1 + a2 * y2
				x2 = x1
				x1 = x[i]
				y2 = y1
				y1 = y
				if keep:
					out[i] += y * v
	return out


func _noise(n: int) -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		s[i] = _rng.randf_range(-1.0, 1.0)
	return s


## Same loudness for every layer (rms), with soft peaks.
func _level(s: PackedFloat32Array, rms: float) -> PackedFloat32Array:
	var sum := 0.0
	for v in s:
		sum += v * v
	var g := rms / maxf(sqrt(sum / s.size()), 0.00001)
	for i in s.size():
		s[i] = tanh(s[i] * g)
	return s


func _save(path: String, s: PackedFloat32Array) -> void:
	var bytes := PackedByteArray()
	bytes.resize(s.size() * 2)
	for i in s.size():
		bytes.encode_s16(i * 2, int(clampf(s[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = bytes
	w.save_to_wav(ProjectSettings.globalize_path(path))


## Draft 20: something long and thin through the air: it rises, then sinks (Hz).
func _swish(seconds: float, low: float, high: float) -> PackedFloat32Array:
	var n := int(RATE * seconds)
	var deep := _level(_bands(_noise(n), [[low, low * 0.7, 1.0]], false), 0.3)
	var bright := _level(_bands(_noise(n), [[high, high * 0.5, 1.0], [high * 2.1, high, 0.35]], false), 0.3)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var u := float(i) / n
		var v := sin(PI * pow(u, 0.6)) ** 2
		s[i] = tanh((deep[i] * v + bright[i] * v * v * v * 1.5) * 1.5) * 0.8
	return s


## Draft 20: steel rings: how loud, how fast it dies, how hard the first knock is.
func _steel(seconds: float, loud: float, dies: float, knock: float) -> PackedFloat32Array:
	var n := int(RATE * seconds)
	var snap := _level(_bands(_noise(n), [[3100, 2400, 1.0], [6200, 2600, 0.7]], false), 0.3)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / RATE
		var x := 0.0
		for r: Array in [[1130.0, 0.5, 1.0], [2417.0, 0.8, 1.2], [2431.0, 0.5, 1.2], [3866.0, 0.7, 1.7], [5320.0, 0.45, 2.4], [7090.0, 0.25, 3.2]]:
			x += sin(TAU * float(r[0]) * t) * float(r[1]) * exp(-t * dies * float(r[2])) * 0.3
		x += snap[i] * exp(-t * 90.0) * 2.2 * knock
		x += sin(TAU * 170.0 * t) * exp(-t * 60.0) * knock * 0.6
		s[i] = tanh(x * 1.2 * loud) * 0.85 * minf(1.0, (seconds - t) / 0.05)
	return s


## A cut that lands: the edge, then wet and dull.
func _slice(seconds: float) -> PackedFloat32Array:
	var n := int(RATE * seconds)
	var edge := _level(_bands(_noise(n), [[4200, 2600, 1.0], [2300, 1200, 0.7]], false), 0.3)
	var wet := _level(_bands(_noise(n), [[520, 380, 1.0], [1150, 500, 0.5]], false), 0.3)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / RATE
		var x := edge[i] * exp(-t * 34.0) * minf(t / 0.008, 1.0) * 1.7
		var u := maxf(t - 0.03, 0.0)
		x += wet[i] * exp(-u * 19.0) * minf(u / 0.01, 1.0) * (1.0 + 0.5 * sin(TAU * 31.0 * t)) * 1.4
		x += sin(TAU * (82.0 * t + 1.2 * (1.0 - exp(-t * 28.0)))) * exp(-t * 20.0) * 0.8
		s[i] = tanh(x * 1.3) * 0.88 * minf(1.0, (seconds - t) / 0.05)
	return s


## Draft 20: a hard stick meets something. rings = [Hz, volume, how fast it dies]; body = the
## dull thud under it; cracks = more splitting blows, seconds after the first.
func _wood(seconds: float, rings: Array, body: float, cracks: Array) -> PackedFloat32Array:
	var n := int(RATE * seconds)
	var snap := _level(_bands(_noise(n), [[2100, 1900, 1.0], [4800, 2600, 0.6]], false), 0.35)
	var room := _level(_bands(_noise(n), [[230, 160, 1.0], [620, 300, 0.4]], false), 0.25)
	var s := PackedFloat32Array()
	s.resize(n)
	var blows := [[0.0, 1.0, 1.0]]
	for c: float in cracks:
		blows.append([c, _rng.randf_range(0.3, 0.75), _rng.randf_range(0.8, 1.6)])
	for i in n:
		var t := float(i) / RATE
		var x := 0.0
		for b: Array in blows:
			var u: float = t - float(b[0])
			if u < 0.0:
				continue
			for r: Array in rings:
				x += sin(TAU * float(r[0]) * float(b[2]) * u) * float(r[1]) * 0.42 * exp(-u * float(r[2])) * float(b[1])
			x += snap[i] * exp(-u * 170.0) * 2.4 * float(b[1])
		x += sin(TAU * (74.0 * t + 1.6 * (1.0 - exp(-t * 30.0)))) * exp(-t * 17.0) * body * 1.1
		x += room[i] * exp(-t * 14.0) * 0.7 * body
		s[i] = tanh(x * 1.25) * 0.88 * minf(1.0, (seconds - t) / 0.05)
	return s


## A sliding glass door with a two-note chime.
func _shop_door() -> PackedFloat32Array:
	var n := int(RATE * 1.1)
	var s := _bands(_noise(n), [[500, 300, 1.0], [1800, 600, 0.4]], false)
	for i in n:
		var t := i / float(RATE)
		s[i] *= 1.6 * smoothstep(0.0, 0.08, t) * smoothstep(0.55, 0.3, t)
		for note: Array in [[0.05, 1318.5], [0.27, 1046.5]]:
			var u: float = t - note[0]
			if u > 0.0:
				s[i] += exp(-u * 5.5) * (sin(TAU * note[1] * u) + 0.3 * sin(TAU * note[1] * 2.76 * u) * exp(-u * 9.0)) * minf(u * 400.0, 1.0)
	return _level(s, 0.13)


## Cloth: a few soft rustles.
func _cloth() -> PackedFloat32Array:
	var n := int(RATE * 1.4)
	var s := _bands(_noise(n), [[2400, 1500, 1.0], [5200, 2500, 0.6], [700, 400, 0.4]], false)
	for i in n:
		var t := i / float(RATE)
		var v := 0.0
		for at: float in [0.05, 0.34, 0.58, 0.95]:
			var u := t - at
			if u > 0.0:
				v += minf(u * 18.0, 1.0) * exp(-u * 11.0)
		s[i] *= v
	return _level(s, 0.09)


# --- engine ------------------------------------------------------------------------

## Eight cylinders firing one after another, a little unevenly (that is the
## growl), through the "pipes" of an exhaust. Off the gas: duller and lumpier.
func _engine(rpm: int, power: bool) -> PackedFloat32Array:
	var seconds := 1.2
	var n := int(RATE * seconds)
	var cycles := int(rpm / 120.0 * seconds)
	var amps := [1.0, 0.74, 0.93, 0.8, 0.98, 0.7, 0.9, 0.82] if power else [1.0, 0.45, 0.8, 0.35, 0.95, 0.5, 0.7, 0.3]
	var shake := 0.1 if power else 0.4
	var fire := PackedFloat32Array()
	for i in cycles * 8:
		fire.append(float(amps[i % 8]) * (1.0 + _rng.randf_range(-shake, shake)))
	var hiss := _noise(n)
	var x := PackedFloat32Array()
	x.resize(n)
	for i in n:
		var p := float(i) * cycles / n * 8.0
		var k := int(p)
		var u := p - k
		var a := fire[k % fire.size()]
		var e := exp(-u * 4.5)
		x[i] = a * (e - 0.22) + hiss[i] * a * e * (0.35 if power else 0.2) + 0.25 * sin(TAU * p) + 0.18 * sin(PI * p)
	var pipes: Array = [[92, 60, 0.8], [205, 110, 1.0], [440, 170, 0.95], [930, 330, 0.8], [1850, 700, 0.6], [3500, 1500, 0.38]]
	if not power:
		pipes = [[80, 50, 1.0], [175, 90, 1.0], [360, 130, 0.6], [760, 260, 0.25], [1500, 600, 0.1]]
	var s := _bands(x, pipes, true)
	s = _level(s, 0.75 if power else 0.4)  # (driven hard: the raspy edge)
	return _level(s, 0.24)


func _turbo() -> PackedFloat32Array:
	var n := int(RATE * 1.0)
	var air := _bands(_noise(n), [[2400, 500, 1.0], [5200, 900, 0.5]], true)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / RATE
		var wob := 0.6 * sin(TAU * 7.0 * t)
		s[i] = 0.5 * sin(TAU * 2400.0 * t + wob) + 0.2 * sin(TAU * 4800.0 * t + 2.0 * wob) + 0.12 * sin(TAU * 1200.0 * t) + air[i] * 0.9
	return _level(s, 0.18)


## Wind, tyre roar, metal on a kerb: shaped noise that slowly swells
## (`beats`: whole numbers of swells per loop).
func _noise_loop(bands: Array, swell: float, beats: Array) -> PackedFloat32Array:
	var n := int(RATE * 2.0)
	var s := _bands(_noise(n), bands, true)
	for i in n:
		var t := float(i) / n
		s[i] *= 1.0 + swell * 0.5 * (sin(TAU * t * int(beats[0])) + sin(TAU * t * int(beats[1]) + 1.0))
	return _level(s, 0.2)


func _skid() -> PackedFloat32Array:
	var n := int(RATE * 1.5)
	var grit := _bands(_noise(n), [[950, 120, 1.0], [1420, 160, 0.8], [2900, 700, 0.5]], true)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / n
		var wob := 5.0 * sin(TAU * 4.0 * t) + 2.0 * sin(TAU * 13.0 * t)
		s[i] = 0.16 * sin(TAU * 1290.0 * t + wob) + 0.12 * sin(TAU * 1935.0 * t + 1.4 * wob) + grit[i] * 2.2
	return _level(s, 0.2)


# --- nitrous -----------------------------------------------------------------------

func _nitro_loop() -> PackedFloat32Array:
	var n := int(RATE * 1.5)
	var s := _bands(_noise(n), [[70, 50, 1.6], [320, 200, 0.9], [1100, 600, 0.7], [3800, 2200, 0.6]], true)
	for i in n:
		var t := float(i) / n
		s[i] *= 1.0 + 0.18 * sin(TAU * 42.0 * t) + 0.12 * sin(TAU * 67.0 * t)
	return _level(s, 0.24)


func _nitro_start() -> PackedFloat32Array:
	var n := int(RATE * 1.1)
	var low := _bands(_noise(n), [[240, 160, 1.0], [800, 400, 0.8]], false)
	var high := _bands(_noise(n), [[2600, 1200, 1.0], [6000, 2500, 0.7]], false)
	var s := PackedFloat32Array()
	s.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) / RATE
		ph += lerpf(125.0, 38.0, minf(t / 0.3, 1.0)) / RATE
		var kick := sin(TAU * ph) * exp(-t * 7.0) * 1.3
		var suck := high[i] * 3.0 * minf(t / 0.05, 1.0) * exp(-t * 3.2)
		var roar := low[i] * 5.0 * smoothstep(0.03, 0.2, t) * exp(-t * 2.4)
		s[i] = tanh((kick + suck + roar) * 0.9) * 0.85 * minf(1.0, (1.1 - t) / 0.25)
	return s


func _nitro_end() -> PackedFloat32Array:
	var n := int(RATE * 0.75)
	var air := _bands(_noise(n), [[1500, 700, 1.0], [3600, 1500, 0.8]], false)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / RATE
		var flutter := 0.65 + 0.35 * sin(TAU * (30.0 - 14.0 * t) * t)
		s[i] = tanh(air[i] * 3.0 * flutter) * 0.6 * minf(t / 0.02, 1.0) * exp(-t * 4.5) * minf(1.0, (0.75 - t) / 0.1)
	return s


# --- one-shots ---------------------------------------------------------------------

func _shift(thump: float, click: float) -> PackedFloat32Array:
	var n := int(RATE * 0.28)
	var air := _bands(_noise(n), [[click, 500, 1.0], [click * 2.2, 900, 0.6]], false)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / RATE
		var x := sin(TAU * thump * t * (1.0 - t)) * exp(-t * 22.0) * 0.9
		x += air[i] * 4.0 * exp(-t * 60.0)
		if t > 0.055:  # the second clunk: the next gear is in
			x += air[i] * 3.2 * exp(-(t - 0.055) * 70.0) + sin(TAU * thump * 1.6 * t) * exp(-(t - 0.055) * 35.0) * 0.4
		s[i] = tanh(x) * 0.8 * minf(1.0, (0.28 - t) / 0.05)
	return s


func _blowoff(flutter: float) -> PackedFloat32Array:
	var n := int(RATE * 0.6)
	var a := _bands(_noise(n), [[2900, 900, 1.0], [5200, 1600, 0.6]], false)
	var b := _bands(_noise(n), [[1300, 500, 1.0]], false)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / RATE
		var x := lerpf(a[i], b[i] * 1.3, minf(t / 0.4, 1.0)) * 3.2 * minf(t / 0.012, 1.0) * exp(-t * 6.0)
		if flutter > 0.0:
			x *= 0.35 + 0.65 * absf(sin(PI * flutter * t))
		s[i] = tanh(x) * 0.6 * minf(1.0, (0.6 - t) / 0.1)
	return s


## Unburnt petrol going off in the exhaust: `count` cracks close together.
func _pop(thump: float, decay: float, count: int) -> PackedFloat32Array:
	var seconds := decay * 2.0 + 0.07 * count
	var n := int(RATE * seconds)
	var air := _bands(_noise(n), [[420, 260, 1.0], [1300, 700, 0.8], [3200, 1600, 0.4]], false)
	var s := PackedFloat32Array()
	s.resize(n)
	var at := 0.0
	for k in count:
		var loud := 1.0 - 0.22 * k
		for i in range(int(at * RATE), n):
			var t := float(i) / RATE - at
			s[i] += (air[i] * 5.0 * exp(-t * 8.0 / decay) + sin(TAU * thump * t) * exp(-t * 5.0 / decay)) * loud
		at += _rng.randf_range(0.045, 0.08)
	for i in n:
		s[i] = tanh(s[i]) * 0.8 * minf(1.0, float(n - i) / RATE / 0.04)
	return s


## Something at the roadside rushing by: a swell of air that drops in pitch.
func _pass(hz: float, seconds: float) -> PackedFloat32Array:
	var n := int(RATE * seconds)
	var near := _bands(_noise(n), [[hz * 1.5, hz * 0.7, 1.0], [hz * 3.4, hz * 1.6, 0.5]], false)
	var gone := _bands(_noise(n), [[hz * 0.85, hz * 0.5, 1.0], [hz * 0.3, hz * 0.25, 0.8]], false)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var u := float(i) / n
		var swell := exp(-pow((u - 0.35) / 0.17, 2.0))
		s[i] = tanh(lerpf(near[i], gone[i], smoothstep(0.25, 0.5, u)) * 4.0 * swell) * 0.7 * minf(u / 0.05, 1.0) * minf((1.0 - u) / 0.1, 1.0)
	return s


## A crash: a deep thump, bending metal (a few ringing tones) and falling glass.
func _car_crash(seconds: float, thump: float, glass: float) -> PackedFloat32Array:
	var n := int(RATE * seconds)
	var body := _bands(_noise(n), [[180, 140, 1.0], [620, 420, 0.8], [1700, 900, 0.5]], false)
	var high := _bands(_noise(n), [[4200, 900, 1.0], [6800, 1500, 0.8]], false)
	var tones := []
	for k in 6:
		tones.append([_rng.randf_range(210.0, 1500.0), _rng.randf_range(0.0, 0.18) * seconds, _rng.randf_range(7.0, 14.0)])
	var chips := []
	for k in int(26 * seconds):
		chips.append([_rng.randf_range(0.05, 0.8) * seconds, _rng.randf_range(0.3, 1.0)])
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / RATE
		var x := body[i] * 6.0 * exp(-t * 5.5 / seconds) * (0.7 + 0.3 * sin(TAU * 23.0 * t))
		x += sin(TAU * thump * t * (1.0 - 0.25 * t)) * exp(-t * 9.0) * 1.4
		for q: Array in tones:
			var u: float = t - q[1]
			if u > 0.0:
				x += sin(TAU * float(q[0]) * u) * exp(-u * float(q[2])) * 0.22
		s[i] = x
	for c: Array in chips:
		var from := int(float(c[0]) * RATE)
		for i in range(from, mini(from + int(0.05 * RATE), n)):
			s[i] += high[i] * 5.0 * glass * float(c[1]) * exp(-float(i - from) / RATE * 90.0)
	for i in n:
		s[i] = tanh(s[i]) * 0.85 * minf(1.0, float(n - i) / RATE / 0.12)
	return s


## A window pane bursts: a sharp crack, ringing splinters, pieces on the floor.
func _glass_break() -> PackedFloat32Array:
	return _car_crash(1.1, 95.0, 2.6)


## Draft 19 parkour: his weight comes down on concrete. `hits` = [when, how hard, how
## deep in Hz]; slap = shoes or hands on it; grit = what grinds under them afterwards.
func _pk_hits(seconds: float, hits: Array, slap: float, grit: float) -> PackedFloat32Array:
	var n := int(RATE * seconds)
	var hand := _level(_bands(_noise(n), [[750, 600, 1.0], [2300, 1500, 0.6]], false), 0.3)
	var sand := _level(_bands(_noise(n), [[3600, 1800, 1.0], [5600, 2000, 0.5]], false), 0.2)
	var room := _level(_bands(_noise(n), [[150, 110, 1.0], [330, 160, 0.4]], false), 0.25)
	var s := PackedFloat32Array()
	s.resize(n)
	var grain := 0.0
	for i in n:
		var t := float(i) / RATE
		if i % 90 == 0:
			grain = randf() * randf()
		var x := 0.0
		for h: Array in hits:
			var u: float = t - float(h[0])
			if u <= 0.0:
				continue
			var w: float = h[1]
			var turns := float(h[2]) * u + 3.2 * (1.0 - exp(-u * 26.0))  # it sinks from a knock to a boom
			x += sin(TAU * turns) * exp(-u * lerpf(20.0, 8.0, w)) * 1.5 * w * minf(u / 0.002, 1.0)
			x += hand[i] * exp(-u * 48.0) * slap * 2.0 * w
			x += room[i] * exp(-u * 11.0) * 0.9 * w
			x += sand[i] * grain * grit * 3.0 * w * exp(-maxf(u - 0.03, 0.0) * 9.0) * minf(u / 0.03, 1.0)
		s[i] = tanh(x * 1.3) * 0.88 * minf(1.0, (seconds - t) / 0.08)
	return s


## Draft 19 parkour, time slows down: a deep tone that sinks, air sucked away.
func _pk_slow_in() -> PackedFloat32Array:
	var n := int(RATE * 0.8)
	var air := _bands(_noise(n), [[260, 160, 1.0], [900, 400, 0.35]], false)
	var s := PackedFloat32Array()
	s.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		phase += TAU * (38.0 + 150.0 * exp(-t * 6.5)) / RATE
		var body := (sin(phase) + 0.35 * sin(phase * 2.0) + 0.15 * sin(phase * 3.0)) * exp(-t * 3.4) * minf(t / 0.012, 1.0)
		s[i] = tanh(body * 1.3 + air[i] * 5.0 * exp(-t * 7.0)) * 0.85 * minf(1.0, (0.8 - t) / 0.1)
	return s


## ... while he hangs in the air: muffled wind and two heart beats.
func _pk_slow_air() -> PackedFloat32Array:
	var n := int(RATE * 0.95)
	var air := _level(_bands(_noise(n), [[180, 90, 1.0], [420, 160, 0.5]], false), 0.16)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / RATE
		var x := air[i] * sin(PI * t / 0.95)
		for beat: Array in [[0.16, 1.0], [0.3, 0.65], [0.62, 0.9]]:
			var u: float = t - beat[0]
			if u > 0.0:
				x += sin(TAU * (48.0 * u + 1.6 * (1.0 - exp(-u * 30.0)))) * exp(-u * 17.0) * 0.8 * float(beat[1]) * minf(u / 0.006, 1.0)
		s[i] = tanh(x * 1.2) * 0.85 * minf(1.0, (0.95 - t) / 0.08)
	return s


## ... and back: it swells, rises and snaps.
func _pk_slow_out() -> PackedFloat32Array:
	var n := int(RATE * 0.5)
	var low := _level(_bands(_noise(n), [[500, 260, 1.0]], false), 0.3)
	var high := _level(_bands(_noise(n), [[2300, 1100, 1.0]], false), 0.3)
	var s := PackedFloat32Array()
	s.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var k := clampf(t / 0.24, 0.0, 1.0)
		var swell := k * k * k if t < 0.24 else exp(-(t - 0.24) * 13.0)
		phase += TAU * (55.0 + 240.0 * k * k) / RATE
		s[i] = tanh((lerpf(low[i], high[i], k) * 1.5 + sin(phase) * 0.4) * swell) * 0.8 * minf(1.0, (0.5 - t) / 0.06)
	return s


## A whoosh with two rising notes: the perfect near miss.
func _near_miss() -> PackedFloat32Array:
	var s := _pass(620.0, 0.7)
	for i in s.size():
		var t := float(i) / RATE
		for k: Array in [[880.0, 0.12], [1318.5, 0.22]]:
			var u: float = t - k[1]
			if u > 0.0:
				s[i] += sin(TAU * float(k[0]) * u) * exp(-u * 9.0) * 0.3 * minf(u / 0.004, 1.0)
		s[i] = tanh(s[i]) * 0.85 * minf(1.0, (0.7 - t) / 0.08)
	return s


## Bubbles: short notes that rise, `rate` of them a second.
func _add_bubbles(s: PackedFloat32Array, from: float, to: float, rate: float, loud: float, low := 260.0, high := 900.0) -> void:
	for k in int((to - from) * rate):
		var start := _rng.randf_range(from, to)
		var hz := _rng.randf_range(low, high)
		var long := _rng.randf_range(0.03, 0.09)
		var v := loud * _rng.randf_range(0.3, 1.0)
		var phase := 0.0
		for i in int(long * RATE):
			var at := int(start * RATE) + i
			if at >= s.size():
				break
			var u := float(i) / (long * RATE)
			phase += TAU * hz * (1.0 + 0.7 * u) / RATE
			s[at] += sin(phase) * v * sin(PI * u) * (1.0 - u)


## Draft 19 parkour: a body falls into a pool: the slap, the hole that closes with a deep
## thump, the water that comes down again, bubbles.
func _pool_splash(seconds: float, size: float) -> PackedFloat32Array:
	var n := int(RATE * seconds)
	var slap := _level(_bands(_noise(n), [[1500, 1300, 1.0], [3800, 2500, 0.6]], false), 0.3)
	var body := _level(_bands(_noise(n), [[260, 200, 1.0], [620, 380, 0.7]], false), 0.3)
	var rain := _level(_bands(_noise(n), [[2600, 1600, 1.0], [5200, 2600, 0.7]], false), 0.25)
	var s := PackedFloat32Array()
	s.resize(n)
	var grain := 0.0
	for i in n:
		var t := float(i) / RATE
		if i % 130 == 0:
			grain = 0.35 + _rng.randf() * 0.9
		var x := slap[i] * exp(-t * 15.0) * 2.4 * size
		x += body[i] * exp(-t * 4.6) * 2.0 * minf(t / 0.015, 1.0)
		x += sin(TAU * (44.0 * t + 2.4 * (1.0 - exp(-t * 18.0)))) * exp(-t * 7.0) * 1.3 * size
		var u := t - 0.14
		if u > 0.0:  # the second, deeper thump
			x += sin(TAU * (58.0 * u + 1.5 * (1.0 - exp(-u * 20.0)))) * exp(-u * 9.0) * 0.8 * size * minf(u / 0.02, 1.0)
		x += rain[i] * grain * smoothstep(0.1, 0.45, t) * exp(-maxf(t - 0.45, 0.0) * 2.6) * 1.1
		s[i] = x
	_add_bubbles(s, 0.25, seconds - 0.2, 26.0, 0.16)
	for i in n:
		s[i] = tanh(s[i] * 1.1) * 0.88 * minf(1.0, (seconds - float(i) / RATE) / 0.25)
	return s


## One stroke: the water is pushed back.
func _pool_stroke() -> PackedFloat32Array:
	var n := int(RATE * 0.75)
	var low := _level(_bands(_noise(n), [[300, 200, 1.0], [700, 350, 0.45]], false), 0.3)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / RATE
		s[i] = low[i] * pow(sin(PI * minf(t / 0.7, 1.0)), 2.0) * 1.5
	_add_bubbles(s, 0.2, 0.65, 26.0, 0.16, 220.0, 700.0)
	for i in n:
		s[i] = tanh(s[i]) * 0.8
	return s


## His head comes up: water runs off, a deep breath in.
func _pool_up() -> PackedFloat32Array:
	var n := int(RATE * 1.3)
	var water := _level(_bands(_noise(n), [[1100, 900, 1.0], [3400, 2200, 0.7]], false), 0.28)
	var air := _level(_bands(_noise(n), [[950, 260, 1.0], [1900, 420, 0.8], [3100, 700, 0.35]], false), 0.28)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / RATE
		var breath := smoothstep(0.22, 0.42, t) * smoothstep(0.72, 0.58, t)
		s[i] = water[i] * minf(t / 0.02, 1.0) * exp(-t * 4.0) * 1.7 + air[i] * breath * 1.0
	_add_bubbles(s, 0.3, 1.1, 18.0, 0.12, 700.0, 1900.0)
	for i in n:
		s[i] = tanh(s[i]) * 0.85 * minf(1.0, (1.3 - float(i) / RATE) / 0.15)
	return s


## People shout "woah!": `voices` throats, the mouth goes from "oo" over "oh" to "ah".
func _woah(voices: int, seconds: float) -> PackedFloat32Array:
	var n := int(RATE * seconds)
	var out := PackedFloat32Array()
	out.resize(n)
	for k in voices:
		var tone := _rng.randf_range(125.0, 175.0) if k % 2 == 0 else _rng.randf_range(210.0, 290.0)
		var size := 1.0 if k % 2 == 0 else 1.16
		var late := 0.0 if k == 0 else _rng.randf_range(0.0, 0.16)
		var long := (seconds - late - 0.05) * _rng.randf_range(0.8, 1.0)
		var phase := 0.0
		var st := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
		for i in range(int(late * RATE), n):
			var u := (float(i) / RATE - late) / long
			if u >= 1.0:
				break
			var hz := tone * (1.0 + 0.42 * sin(PI * minf(u * 1.25, 1.0)) - 0.2 * u) * (1.0 + 0.012 * sin(u * 34.0 + k))
			phase = fposmod(phase + hz / RATE, 1.0)
			var x := (1.0 - phase * 2.0) * 0.5 + (0.5 if phase < 0.08 else 0.0) + _rng.randf_range(-0.05, 0.05)
			var open := smoothstep(0.06, 0.5, u)
			var sum := 0.0
			for b in 3:
				var f: float = [lerpf(310.0, 640.0, open), lerpf(640.0, 1050.0, open), 2500.0][b] * size
				var r := exp(-PI * [80.0, 110.0, 180.0][b] / RATE)
				var y: float = (1.0 - r) * x * 2.0 + 2.0 * r * cos(TAU * f / RATE) * st[b * 2] - r * r * st[b * 2 + 1]
				st[b * 2 + 1] = st[b * 2]
				st[b * 2] = y
				sum += y * [1.0, 0.7, 0.18][b]
			out[i] += sum * smoothstep(0.0, 0.1, u) * smoothstep(1.0, 0.65, u)
	out = _level(out, 0.24)
	return out


## Falling: the wind gets louder and higher.
func _pool_fall() -> PackedFloat32Array:
	var seconds := 2.6
	var n := int(RATE * seconds)
	var low := _level(_bands(_noise(n), [[280, 180, 1.0], [620, 260, 0.5]], false), 0.3)
	var high := _level(_bands(_noise(n), [[1150, 500, 1.0], [2400, 900, 0.5]], false), 0.3)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / RATE
		var k := clampf(t / 1.7, 0.0, 1.0)
		s[i] = tanh((low[i] * (0.4 + k) + high[i] * k * k * 1.2) * (0.25 + 0.95 * k) * (1.0 + 0.2 * sin(TAU * 7.0 * t))) * 0.8 * minf(t / 0.08, 1.0) * minf(1.0, (seconds - t) / 0.3)
	return s


## The blow of the water: a boom so deep that one feels it.
func _pool_boom() -> PackedFloat32Array:
	var n := int(RATE * 1.4)
	var room := _level(_bands(_noise(n), [[80, 60, 1.0], [170, 90, 0.5]], false), 0.3)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / RATE
		var turns := 34.0 * t + 4.5 * (1.0 - exp(-t * 14.0))
		s[i] = tanh((sin(TAU * turns) + 0.35 * sin(TAU * turns * 2.0)) * exp(-t * 3.6) * 1.9 * minf(t / 0.003, 1.0) + room[i] * exp(-t * 5.0) * 1.6) * 0.92 * minf(1.0, (1.4 - t) / 0.2)
	return s
