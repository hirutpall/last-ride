class_name D23Sounds
extends Node
## Draft 23: sounds that no file has: keys, chain, drip, water, alarm bell; made of numbers when the event loads.
## play("keys"), loop("water", db), quiet("water"). Loudness: [d23_sounds].

const RATE := 22050
static var _made := {}
var _players := {}


static func _f(key: String) -> float:
	return float(Config.value("d23_sounds", key))


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for k: String in ["keys", "chain", "drip", "water", "bell"]:
		if not _made.has(k):
			_made[k] = _make(k)
		var p := AudioStreamPlayer.new()
		p.stream = _made[k]
		p.volume_db = _f(k)
		add_child(p)
		_players[k] = p


func play(k: String, pitch := 1.0) -> void:
	var p: AudioStreamPlayer = _players[k]
	p.pitch_scale = pitch
	if not (p.playing and k in ["water", "bell"]):
		p.play()


func quiet(k := "") -> void:
	for j: String in _players:
		if k == "" or j == k:
			(_players[j] as AudioStreamPlayer).stop()


static func _make(k: String) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var secs: float = {"keys": 1.3, "chain": 0.9, "drip": 0.5, "water": 2.0, "bell": 1.0}[k]
	var n := int(secs * RATE)
	var v := PackedFloat32Array()
	v.resize(n)
	if k in ["keys", "chain"]:
		var hits := 13 if k == "keys" else 22
		for h in hits:
			var from := int(rng.randf() * n * 0.72)
			var f := rng.randf_range(3200, 7800) if k == "keys" else rng.randf_range(900, 3100)
			var loud := rng.randf_range(0.08, 0.24)
			for i in mini(int(0.16 * RATE), n - from):
				var t := float(i) / RATE
				v[from + i] += loud * exp(-t * 34.0) * (sin(TAU * f * t) + 0.6 * sin(TAU * f * 1.51 * t) + 0.4 * sin(TAU * f * 2.3 * t))
	elif k == "drip":
		for i in n:
			var t := float(i) / RATE
			v[i] = 0.5 * exp(-t * 26.0) * sin(TAU * (900.0 + 900.0 * t * 5.0) * t) + 0.12 * exp(-t * 9.0) * sin(TAU * 1500.0 * t)
	elif k == "bell":
		for i in n:
			var t := fmod(float(i) / RATE, 0.125)
			v[i] = 0.3 * exp(-t * 14.0) * (sin(TAU * 1180.0 * t) + 0.7 * sin(TAU * 2790.0 * t) + 0.4 * sin(TAU * 4510.0 * t))
	else:
		var low := 0.0
		var lower := 0.0
		for i in n:
			var x := rng.randf_range(-1.0, 1.0)
			low += (x - low) * 0.22
			lower += (x - lower) * 0.03
			v[i] = low * 0.55 + lower * 1.6
		var m := int(0.25 * RATE)  # the end runs into the beginning
		for i in m:
			var w := float(i) / m
			v[n - m + i] = v[n - m + i] * (1.0 - w) + v[i] * w * 0.999
	var out := PackedByteArray()
	out.resize(n * 2)
	for i in n:
		out.encode_s16(i * 2, int(clampf(v[i], -1.0, 1.0) * 32000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.data = out
	if k in ["water", "bell"]:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = int(0.25 * RATE) if k == "water" else 0
		s.loop_end = n
	return s
