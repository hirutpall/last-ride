class_name D4Audio
extends Node
## Milestone 11: the Draft 4 fight's sounds (GDD "Audio cues"). It only
## listens to the fight's signals and plays cues by name through AudioCues
## (files in the audio folder; a missing file is silent and logged once,
## never a crash). All on the SFX bus (the effects channel).
##   var audio := D4Audio.new(); add_child(audio)
##   audio.watch(fight, ending, reinforcements)   # reinforcements may be null
## Attack whooshes (fat_swing / normal_swing / thin_swing, by build) play on
## a pool of [d4_audio] max_attack_sounds players, so the three attackers
## (four in a counter chain) never stack up more than that at once.
## Numbers: [d4_audio] in the data file.

## Every cue this plays (for tests and the GDD checklist).
const CUES := [
	"fight_start", "phone_call", "autos_arrive", "autos_park", "strike_light", "strike_heavy",
	"counter_warning", "counter_success", "dodge_back", "chain_dodge", "counter_chained",
	"counter_blocked", "driver_block", "driver_counter", "strike_miss_blocked", "player_hit",
	"dash_whoosh", "fat_swing", "normal_swing", "thin_swing", "knockdown", "getup",
	"driver_help_run", "driver_pull_up", "finisher_ready", "finisher_slowmo_in", "finisher",
	"finisher_slowmo_out", "driver_out", "player_low_health", "timer_warning", "police_siren",
	# Designer request: more sounds.
	"footstep", "autos_engine", "player_punch_swing", "player_kick_swing", "player_punch",
	"player_kick", "player_hurt", "player_death", "slowmo_engage", "driver_yell",
	"driver_hurt",
]
const SWINGS := ["fat_swing", "normal_swing", "thin_swing"]  # by D4Builds.Build

var fight: D4Fight
var ending: D4Ending
## For tests: how many times each cue was asked for.
var played := {}

var _pool: Array[AudioStreamPlayer] = []
var _whoosh_lead := 0.15
var _low_fraction := 0.25
var _last_tick := -1
var _voices: Array[AudioStreamPlayer] = []
var _kicks: Array = []
## Footsteps: per body, its 3D player and the distance since its last step.
var _steps := {}
var groans: D34Groans          # Draft 34: those who lie on the ground
var _feet: D34Steps.Feet


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_whoosh_lead = float(Config.value("d4_audio", "whoosh_lead"))
	_low_fraction = float(Config.value("d4_health", "low_health_fraction"))
	for i in int(Config.value("d4_audio", "max_attack_sounds")):
		var p := AudioStreamPlayer.new()
		p.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
		add_child(p)
		_pool.append(p)
	for i in int(Config.value("d4_audio", "voice_players")):
		var v := AudioStreamPlayer.new()
		v.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
		add_child(v)
		_voices.append(v)
	_kicks = Config.value("d4_audio", "kick_moves")


func watch(f: D4Fight, e: D4Ending, r: D4Reinforcements = null) -> void:
	fight = f
	ending = e
	_cue("fight_start")
	if D34Groans.on():
		groans = D34Groans.new()
		groans.name = "Groans"
		add_child(groans)
		groans.watch(f)
	f.strike_landed.connect(func(_d: Node3D, heavy: bool) -> void:
		# The finisher's blows are all heavy hits (designer change: massive).
		_cue("strike_heavy" if heavy or f.finisher_running else "strike_light")
		_impact(_d))
	f.strike_started.connect(func(t: Node3D, move: String) -> void:
		if t and move != "finisher":
			_cue("player_kick_swing" if _kicks.has(move) else "player_punch_swing"))
	f.counter_strike_started.connect(func(_d: Node3D) -> void: _cue("player_punch_swing"))
	f.strike_blocked.connect(func(_d: Node3D) -> void:
		_cue("driver_block")
		_cue("strike_miss_blocked"))
	f.strike_countered.connect(func(_d: Node3D) -> void:
		_cue("driver_counter")
		_cue("strike_miss_blocked"))
	f.player_hit.connect(func(_d: Node3D) -> void:
		_cue("player_hit")
		if f.player.health > 0.0:  # the last blow gets player_death instead
			_cue("player_hurt"))
	f.player_defeated.connect(func() -> void: _cue("player_death"))
	f.dashed.connect(func() -> void: _cue("dash_whoosh"))
	f.driver_attack_started.connect(_on_attack_started)
	f.counter_started.connect(func(_d: Node3D) -> void:
		_cue("counter_success")
		_cue("dodge_back"))
	f.chain_dodged.connect(func(_d: Node3D) -> void: _cue("chain_dodge"))
	f.counter_landed.connect(func(_d: Node3D, place: int) -> void:
		_cue("counter_chained" if place > 0 else "strike_heavy")
		_impact(_d))
	f.counter_blocked.connect(func(_d: Node3D) -> void: _cue("counter_blocked"))
	f.counter_countered.connect(func(_d: Node3D) -> void: _cue("counter_blocked"))
	f.driver_knocked_down.connect(func(_d: Node3D, _n: int) -> void: _cue("knockdown"))
	f.driver_got_up.connect(func(d: Node3D) -> void:
		_cue("finisher_ready" if d.finisher_ready() else "getup"))
	f.driver_help_started.connect(func(_d: Node3D) -> void: _cue("driver_help_run"))
	f.driver_pulled_up.connect(func(_d: Node3D) -> void: _cue("driver_pull_up"))
	f.finisher_started.connect(func(_d: Node3D) -> void:
		_cue("slowmo_engage")
		_cue("finisher_slowmo_in")
		D17SlowSound.tune(["slowmo_engage", "finisher_slowmo_in"], float(Config.value("d4_finisher", "slow_motion"))))
	f.finisher_landed.connect(func(_d: Node3D) -> void: _cue("finisher"))
	f.finisher_ended.connect(func(_d: Node3D, _h: float) -> void: 
		_cue("finisher_slowmo_out")
		D17SlowSound.tune(["finisher_slowmo_out"], float(Config.value("d4_finisher", "slow_motion"))))
	f.driver_out.connect(func(d: Node3D) -> void:      # (Draft 35: nobody cries out when he dies, his groan only stops)
		_cue("driver_out")
		if groans:
			groans.hush(d))
	f.player_health_changed.connect(_on_health)
	f.fight_over.connect(func() -> void: _stop("player_low_health"))
	if e:
		e.police_called.connect(func(_why: String) -> void: played["police_siren"] = played.get("police_siren", 0) + 1)
	if r:
		r.call_started.connect(func() -> void: _cue("phone_call"))
		r.autos_arriving.connect(_on_autos_arriving)
		r.arrived.connect(func() -> void:
			_cue("autos_park")
			_yells())


## A driver starts a punch: a heavy gets the counter warning at once; every
## punch whooshes (by his build) whoosh_lead seconds before its blow.
func _on_attack_started(d: Node3D, windup: float) -> void:
	if d.heavy:
		_cue("counter_warning")
	var cue: String = SWINGS[clampi(d.build, 0, SWINGS.size() - 1)]
	await get_tree().create_timer(maxf(windup - _whoosh_lead, 0.0)).timeout
	if not is_instance_valid(d) or d.dodged or (fight and fight.over):
		return
	_swing(cue)


## On a free player of the pool; with all busy, it is skipped (the limit).
func _swing(cue: String) -> void:
	played[cue] = played.get(cue, 0) + 1
	var stream := AudioCues.stream_of(cue)
	if stream == null:
		return
	for p in _pool:
		if not p.playing:
			p.stream = stream
			p.volume_db = AudioCues.trim_of(cue)
			p.play()
			return


## The heartbeat loops while health is low (and above 0).
func _on_health(health: float, max_health: float) -> void:
	var low := health > 0.0 and health < max_health * _low_fraction
	if low and not AudioCues.is_playing("player_low_health"):
		_cue("player_low_health")
	elif not low:
		_stop("player_low_health")


## The countdown ticks each second of its last [countdown] warning_time.
func _process(delta: float) -> void:
	_footsteps(delta)
	if ending == null or not ending.counting:
		return
	if ending.time_left > float(Config.value("countdown", "warning_time")):
		return
	var second := ceili(ending.time_left)
	if second != _last_tick and second > 0:
		_last_tick = second
		_cue("timer_warning")


func _cue(cue: String) -> void:
	played[cue] = played.get(cue, 0) + 1
	AudioCues.play(cue)


func _stop(cue: String) -> void:
	AudioCues.stop(cue)


func _exit_tree() -> void:
	_stop("player_low_health")


## A Player 1 blow lands on `d`: a punch or kick impact, and his grunt.
func _impact(d: Node3D) -> void:
	var move: String = fight.player.move if fight and fight.player else ""
	_cue("player_kick" if _kicks.has(move) else "player_punch")
	if is_instance_valid(d):
		_voice("driver_hurt", d)


## A driver's voice (on the voice players), pitched by his build.
func _voice(cue: String, d: Node3D) -> void:
	played[cue] = played.get(cue, 0) + 1
	var stream := AudioCues.stream_of(cue)
	if stream == null:
		return
	var pitches: Array = Config.value("d4_audio", "voice_pitch")
	var pitch: float = float(pitches[clampi(int(d.build), 0, pitches.size() - 1)]) * randf_range(0.94, 1.06)
	pitch = maxf(pitch, AudioCues.lowest(cue) * randf_range(1.0, 1.05))
	var pick: AudioStreamPlayer = _voices[0]
	for v in _voices:
		if not v.playing:
			pick = v
			break
	pick.stream = stream
	pick.volume_db = AudioCues.trim_of(cue)
	pick.pitch_scale = pitch
	pick.play()


## The five autos: engines racing in, the brakes as they swing into their
## spots ([d4_parking] turn_in of the way), then parked (autos_park).
func _on_autos_arriving() -> void:
	_cue("autos_engine")
	var arrive := float(Config.value("reinforcements", "autos_arrive_time"))
	var turn_in := float(Config.value("d4_parking", "turn_in"))
	await get_tree().create_timer(arrive * (1.0 - turn_in)).timeout
	_cue("autos_arrive")


## Drivers B to F yell as they get out, one after another.
func _yells() -> void:
	var spread := float(Config.value("d4_audio", "yell_spread"))
	var newcomers: Array = fight.drivers.slice(1)
	for d: Node3D in newcomers:
		await get_tree().create_timer(randf_range(0.0, spread / maxf(newcomers.size(), 1))).timeout
		if is_instance_valid(d) and not fight.over:
			_voice("driver_yell", d)


## Footsteps for Player 1 and every driver: one per stride walked.
func _footsteps(delta: float) -> void:
	if fight == null:
		return
	var bodies: Array = [fight.player] + fight.drivers
	var walk := float(Config.value("d4_audio", "footstep_walk_stride"))
	var run := float(Config.value("d4_audio", "footstep_run_stride"))
	var run_speed := float(Config.value("d4_audio", "footstep_run_speed"))
	var min_speed := float(Config.value("d4_audio", "footstep_min_speed"))
	for b in bodies:
		if not is_instance_valid(b) or not b is CharacterBody3D:
			continue
		if not _steps.has(b):
			var p3 := AudioStreamPlayer3D.new()
			p3.stream = AudioCues.stream_of("footstep")
			p3.volume_db = float(Config.value("d4_audio", "footstep_volume_db"))
			p3.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
			b.add_child(p3)
			_steps[b] = [p3, 0.0, 0]
		var v: Vector3 = b.velocity
		var speed := Vector2(v.x, v.z).length()
		if speed < min_speed:
			continue
		var entry: Array = _steps[b]
		if D34Steps.on():
			_step(b, entry, speed, delta, run if speed >= run_speed else walk, speed >= run_speed)
			continue
		entry[1] = float(entry[1]) + speed * delta
		if float(entry[1]) >= (run if speed >= run_speed else walk):
			entry[1] = 0.0
			var p3: AudioStreamPlayer3D = entry[0]
			if p3.stream:
				p3.pitch_scale = randf_range(0.9, 1.1)
				p3.play()
			played["footstep"] = played.get("footstep", 0) + 1
	for b in _steps.keys():
		if not is_instance_valid(b):
			_steps.erase(b)


## Draft 34: a step on what is under him, left and right; Player 1's when his foot comes down (D34Steps.Feet).
func _step(b: Node3D, entry: Array, speed: float, delta: float, stride: float, running: bool) -> void:
	var side := -1
	if b == fight.player and fight.player.rig:
		if _feet == null:
			_feet = D34Steps.Feet.new()
		side = _feet.seen(fight.player.rig, speed * delta, delta)
	else:
		entry[1] = float(entry[1]) + speed * delta
		if float(entry[1]) >= stride:
			entry[1] = 0.0
			entry[2] = 1 - int(entry[2])
			side = entry[2]
	if side < 0:
		return
	var surface := _ground_at(b.global_position)
	var p3: AudioStreamPlayer3D = entry[0]
	p3.stream = AudioCues.stream_of(D34Steps.cue(surface, side))
	p3.volume_db = float(Config.value("d4_audio", "footstep_volume_db")) + D34Steps.f("fight_db") + (D34Steps.f("run_db") if running else 0.0)
	p3.pitch_scale = D34Steps.pitch(running)
	p3.volume_db += D34Steps.louder(running)
	p3.play()
	played["footstep"] = played.get("footstep", 0) + 1
	D34Steps.played[surface] = D34Steps.played.get(surface, 0) + 1


## The city, the island, the palace know their ground; else: a rooftop, the main road, or the yard (loose ground).
func _ground_at(p: Vector3) -> String:
	if is_instance_valid(D34Steps.ground) and D34Steps.ground.is_inside_tree():
		var n := get_parent()
		while n and not n.has_method("high"):
			n = n.get_parent()
		return D34Steps.under(n.call("high", p) if n else p)      # (D29Brawl: the city is moved under the fight)
	if get_parent() is D20RoofSession:
		return "concrete"
	var c: Variant = get_tree().current_scene.get("confrontation") if get_tree().current_scene else null
	return "road" if c != null and not c.in_yard else "gravel"
