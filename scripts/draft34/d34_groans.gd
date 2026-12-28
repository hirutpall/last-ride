class_name D34Groans
extends Node
## Draft 34: men who lie knocked down groan until they get up or are finished ([d34_groans] in data/draft4.cfg;
## audio/enemy_down_groan*.wav). From where they lie, quiet, at most `most` at once. Made by D4Audio.watch for every fight.
## Not for women and children (meta "woman" / "child" on the body or its rig) and not while a finisher runs.

var fight: D4Fight
var played := 0          # tests
var most_at_once := 0    # tests
var _next := {}          # who lies -> seconds until his next groan
var _voices: Array[AudioStreamPlayer3D] = []
var _whose: Array = []


static func on() -> bool:
	return Config.has_value("d34_groans", "enabled") and bool(Config.value("d34_groans", "enabled"))


static func f(key: String) -> float:
	return float(Config.value("d34_groans", key))


func watch(f_: D4Fight) -> void:
	fight = f_
	process_mode = Node.PROCESS_MODE_PAUSABLE
	for i in int(f("most")):
		var p := AudioStreamPlayer3D.new()
		p.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
		p.unit_size = f("near")
		p.max_distance = f("far")
		p.volume_db = f("volume_db")
		add_child(p)
		_voices.append(p)
		_whose.append(null)
	fight.finisher_started.connect(func(_d: Node3D) -> void: hush())


static func _pair(key: String) -> float:
	var a: Array = Config.value("d34_groans", key)
	return randf_range(float(a[0]), float(a[1]))


## Does he lie there, alive, and nobody is finishing somebody?
func lies(d: Variant) -> bool:
	if not is_instance_valid(d) or not d is D4Driver:
		return false
	var m := d as D4Driver
	if m.out or m.state != D4Driver.State.DOWN or m.state_time > m._state_length - m._getup_len:
		return false
	for n: Node in [m, m.rig]:
		if n and (n.has_meta("woman") or n.has_meta("child")):
			return false
	return true


func hush(who: Variant = null) -> void:
	for i in _voices.size():
		if who == null or _whose[i] == who:
			_voices[i].stop()
			_whose[i] = null


func _process(delta: float) -> void:
	if not is_instance_valid(fight):
		return
	if fight.over or fight.finisher_running or fight.player and fight.player.state == D4Player.State.EXECUTE:
		hush()
		return
	var busy := 0
	for i in _voices.size():
		if not _voices[i].playing:
			_whose[i] = null
		elif not lies(_whose[i]):
			_voices[i].stop()
			_whose[i] = null
		else:
			busy += 1
			_voices[i].global_position = _mouth(_whose[i])
	most_at_once = maxi(most_at_once, busy)
	for d: Variant in _next.keys():
		if not lies(d):
			_next.erase(d)
	for d: Variant in fight.drivers:
		if not lies(d):
			continue
		if not _next.has(d):
			_next[d] = _pair("first")
			continue
		_next[d] -= delta
		if _next[d] > 0.0 or _whose.has(d):
			continue
		var free := _whose.find(null)
		if free < 0:
			_next[d] = 0.4
			continue
		var stream := AudioCues.stream_of("enemy_down_groan")
		if stream == null:
			return
		_next[d] = _pair("every") + stream.get_length()
		_whose[free] = d
		_voices[free].stream = stream
		_voices[free].pitch_scale = randf_range(1.0, 1.08)      # (Draft 35: never lower than recorded)
		_voices[free].global_position = _mouth(d)
		_voices[free].play()
		played += 1


func _mouth(d: D4Driver) -> Vector3:
	var j: Variant = d.rig.joints.get("head") if d.rig else null
	return (j as Node3D).global_position if is_instance_valid(j) else d.global_position + Vector3.UP * 0.3
