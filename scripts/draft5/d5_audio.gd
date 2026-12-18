class_name D5Audio
extends Node
## Milestone 10: the Draft 5 sounds (GDD "Audio cues"), on top of every
## Draft 4 cue (D4Audio keeps playing those). It only listens to the Draft 5
## parts' signals and plays cues by name through AudioCues: a missing file
## is silent and logged once, never a crash; all on the SFX bus.
##   var a := D5Audio.new(); add_child(a)
##   a.watch(d4_audio, fight, taunt, joins, crowd, pulling, glow)
## Heavy whooshes go through D4Audio's attack pool, so the limit on attack
## sounds at once ([d4_audio] max_attack_sounds) holds for them too.
## taunt_laugh is the designer's recording; the rest are placeholders made
## by scripts/tools/make_placeholder_sounds.gd. Numbers: [d5_audio].

## Every Draft 5 cue (for tests and the GDD checklist).
const CUES := [
	"taunt_laugh", "taunt_stun", "wave_advance", "heavy_warning", "heavy_swing", "heavy_hit",
	"npc_join", "npc_call", "npc_call_fail", "npc_call_success", "ally_join", "npc_hit",
	"npc_out", "bystander_arrive", "pull_away", "target_switch",
	"execute_crush", "blood_splat", "crowd_gasp", "npc_scared", "leg_strike_crack",
	"spark_zap", "combo_hit",
	"charge_rush", "grab_grunt",
]

var d4: D4Audio
var fight: D4Fight
var taunt: D5Taunt
## For tests: how many times each cue was asked for.
var played := {}
## Heavy icons already announced (driver -> true while his icon shows).
var _warned := {}
var _tick_gap := 0.0
var _pulling: D5Pulling


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func watch(a: D4Audio, f: D4Fight, t: D5Taunt, joins: D5Joins, crowd: D5Crowd, pulling: D5Pulling, glow: D5Glow) -> void:
	d4 = a
	fight = f
	taunt = t
	if t:
		t.taunted.connect(func() -> void:
			_cue("taunt_laugh")
			if not t.stunned.is_empty() or not t.jeerers.is_empty():
				_cue("taunt_stun"))
	if f.brain is D5Brain:
		(f.brain as D5Brain).wave_started.connect(func(_k: String, members: Array, _h: Array) -> void:
			if not members.is_empty():
				_cue("wave_advance"))
	f.driver_attack_started.connect(func(d: Node3D, windup: float) -> void:
		if d.heavy:
			_heavy_swing(d, windup))
	f.player_hit.connect(func(d: Node3D) -> void:
		if is_instance_valid(d) and d.heavy:
			_cue("heavy_hit"))
	f.strike_landed.connect(func(d: Node3D, _heavy: bool) -> void:
		if is_instance_valid(d) and d.is_npc:
			_cue("npc_hit"))
	f.counter_landed.connect(func(d: Node3D, _place: int) -> void:
		if is_instance_valid(d) and d.is_npc:
			_cue("npc_hit"))
	f.driver_out.connect(func(d: Node3D) -> void:
		if is_instance_valid(d) and d.is_npc:
			_cue("npc_out"))
	if joins:
		joins.npc_joined.connect(func(who: Node3D, side: String) -> void:
			if side == "ally":
				_cue("ally_join")
				who.hit.connect(func(_x: Node3D) -> void: _cue("npc_hit"))
				who.knocked_out.connect(func(_x: Node3D) -> void: _cue("npc_out"))
			else:
				_cue("npc_join"))
		joins.backup_call_started.connect(func(_e: Node3D) -> void: _cue("npc_call"))
		joins.backup_call_ended.connect(func(_e: Node3D, success: bool) -> void:
			_cue("npc_call_success" if success else "npc_call_fail"))
	if crowd:
		crowd.replacement_called.connect(func(_n: Node3D) -> void: _cue("bystander_arrive"))
	_pulling = pulling
	if pulling:
		pulling.pull_started.connect(func(n: Node3D, d: Node3D) -> void: _pull_sound(n, d))
	if glow:
		glow.target_changed.connect(func(target: Node3D) -> void:
			# A light tick, not a rattle: at most one per min_tick_gap seconds.
			if target != null and _tick_gap <= 0.0:
				_tick_gap = float(Config.value("d5_audio", "min_tick_gap"))
				_cue("target_switch"))


## The taunt effect's heavy icon (the 0.8 s one) appears: heavy_warning, once
## per attack. Outside the taunt effect Draft 4's counter_warning does it.
func _process(delta: float) -> void:
	_tick_gap = maxf(_tick_gap - delta, 0.0)
	if fight == null:
		return
	var reckless := taunt != null and taunt.reckless != null and taunt.reckless.active
	for d: D4Driver in fight.drivers:
		var showing := d.counter_open()
		if showing and reckless and not _warned.has(d):
			_cue("heavy_warning")
		if showing:
			_warned[d] = true
		else:
			_warned.erase(d)


## A heavy punch: its whoosh just before the blow, on D4Audio's attack pool.
func _heavy_swing(d: Node3D, windup: float) -> void:
	await get_tree().create_timer(maxf(windup - float(Config.value("d4_audio", "whoosh_lead")), 0.0)).timeout
	if not is_instance_valid(d) or d.dodged or (fight and fight.over):
		return
	played["heavy_swing"] = played.get("heavy_swing", 0) + 1
	if d4:
		d4._swing("heavy_swing")


## The scrape starts when the bystander starts dragging (after he has run
## over, grabbed the wrists and swung the body round).
func _pull_sound(n: Node3D, d: Node3D) -> void:
	while is_instance_valid(n) and is_instance_valid(d) and _pulling and is_inside_tree():  # (bug fix: not after a restart)
		var e: Array = _pulling.pulls.filter(func(x: Dictionary) -> bool: return x.npc == n and x.driver == d)
		if e.is_empty():
			return  # the pull ended before the drag (e.g. hit by mistake)
		if e[0].step == D5Pulling.Step.DRAGGING:
			_cue("pull_away")
			return
		await get_tree().process_frame


func _cue(cue: String) -> void:
	played[cue] = played.get(cue, 0) + 1
	AudioCues.play(cue)


## Draft 6 Milestone 3: the execution's sounds: a gasp (and a scared cry if
## anyone is scared) as the shock starts, the crush and the splat at the
## stomp (the splat only with gore on).
func watch_execution(e: D5Execution) -> void:
	e.execution_started.connect(func(_d: Node3D) -> void:
		_cue("crowd_gasp")
		if not e.scared.is_empty():
			_cue("npc_scared"))
	e.stomped.connect(func(_d: Node3D) -> void:
		_cue("execute_crush")
		if bool(Config.value("d6_execute", "gore")):
			_cue("blood_splat"))


## Draft 6 Milestone 4: the power-up leg strike's crack (and the splat, with
## gore on).
func watch_leg_strike(l: D6LegStrike) -> void:
	l.struck.connect(func(_d: Node3D) -> void:
		_cue("leg_strike_crack")
		if bool(Config.value("d6_execute", "gore")):
			_cue("blood_splat"))


## Draft 6 Milestone 5: the blue spark's zap as a combo starts; each combo
## punch that lands; each one blocked (the Draft 4 block sound).
func watch_combo(c: D6Combo) -> void:
	c.combo_started.connect(func(_d: Node3D) -> void: _cue("spark_zap"))
	c.punch_landed.connect(func(_d: Node3D, _dmg: float) -> void: _cue("combo_hit"))
	c.punch_blocked.connect(func(_d: Node3D) -> void: _cue("counter_blocked"))


## Draft 6 Milestone 6: the shoulder charge's rush and the grab's grunt;
## the jab and landed hits use the Draft 4 punch sounds already.
func watch_attacks(a: D6Attacks) -> void:
	a.charge_rushed.connect(func(_d: Node3D) -> void: _cue("charge_rush"))
	a.grab_started.connect(func(_d: Node3D) -> void: _cue("grab_grunt"))
