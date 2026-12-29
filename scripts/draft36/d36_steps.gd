class_name D36Steps
extends RefCounted
## Draft 36: the footsteps of the friends and rebels: the sounds of D34Steps (by surface, left and right, twelve versions each), much
## softer than Player 1's own. Each of them has a pitch of his own and never the same version twice running. Nothing is heard of
## somebody who is a little away or on another level (he on a roof and Player 1 in the street, or the other way round).
## D22Story and D36Mission call `hear` for everybody each step. Numbers: [d36_steps]. They have players of their own, so they never cut
## off a step of Player 1.

static var count := 0            # tests: steps heard
static var last := {}            # tests: who -> [metres, metres up or down, dB]
static var _pool: Array[AudioStreamPlayer] = []

var _feet: D34Steps.Feet = D34Steps.Feet.new()
var _was := Vector3.INF
var _voice := 1.0
var _picked := [0, 0]


static func f(key: String) -> float:
	return float(Config.value("d36_steps", key))


static func on() -> bool:
	return Config.has_value("d36_steps", "enabled") and bool(Config.value("d36_steps", "enabled")) and D34Steps.on()


## So much softer somebody at `p` sounds for Player 1 at `at`; INF = not at all.
static func softer(p: Vector3, at: Vector3) -> float:
	if absf(p.y - at.y) > f("level"):
		return INF
	var d := Vector2(p.x - at.x, p.z - at.z).length()
	return INF if d > f("far") else f("far_db") * d / f("far")


## Another sound of a friend or rebel (a landing, a leap): by the same rule.
static func cue(named: String, pitch: float, p: Vector3, at: Vector3) -> void:
	if not on():
		AudioCues.play(named, pitch)
		return
	var db := softer(p, at)
	if db != INF:
		AudioCues.play(named, pitch, f("moves_db") + db)


func _init(named: String) -> void:
	var v: Array = Config.value("d36_steps", "voices")      # (each his own shoes)
	_voice = float(v[absi(named.hash()) % v.size()])


## Every step of the game: is one of his feet coming down now?
func hear(rig: Node3D, p: Vector3, at: Vector3, delta: float) -> void:
	var gone := 0.0 if _was == Vector3.INF else Vector2(p.x - _was.x, p.z - _was.z).length()
	_was = p
	var db := softer(p, at)
	if db == INF or gone > 1.0:
		return
	var side := _feet.seen(rig, gone, delta)
	if side < 0 or gone / maxf(delta, 0.001) < 0.4:
		return
	var file := D34Steps.cue(D34Steps.under(p), side)
	var n := int(AudioCues.GROUPS.get(file, 1))
	var i := randi_range(1, n)
	if n > 1 and i == _picked[side]:
		i = i % n + 1
	_picked[side] = i
	var from: AudioStreamPlayer = AudioCues._players.get(file if i == 1 else "%s_%d" % [file, i])
	if from == null or from.stream == null:
		return
	var player := _free()
	if player == null:      # (enough of them at this moment)
		return
	var quick := gone / maxf(delta, 0.001) > 3.0
	player.stream = from.stream
	player.volume_db = D34Steps.f("volume_db") + AudioCues.trim_of(file) + f("volume_db") + db + (f("run_db") if quick else 0.0) + randf_range(-1.5, 1.5)
	player.pitch_scale = _voice * randf_range(0.94, 1.06)
	player.play()
	count += 1
	last[rig] = [Vector2(p.x - at.x, p.z - at.z).length(), absf(p.y - at.y), player.volume_db]


static func _free() -> AudioStreamPlayer:
	if _pool.is_empty():
		for k in int(f("at_once")):
			var a := AudioStreamPlayer.new()
			a.bus = AudioCues.BUS if AudioServer.get_bus_index(AudioCues.BUS) >= 0 else "Master"
			AudioCues.add_child(a)
			_pool.append(a)
	for a in _pool:
		if not a.playing:
			return a
	return null
