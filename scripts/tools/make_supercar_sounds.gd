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
