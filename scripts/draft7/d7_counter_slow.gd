class_name D7CounterSlow
extends Node
## Draft 7 Milestone 5: the counter slow-mo (GDD "Counter slow-mo").
## Player 1 landed a hit on one enemy within [d7_counter_slow] hit_window
## seconds and then counters a DIFFERENT enemy: from the moment he leaves the
## dodge for his new target (the dash or the glide in) until that
## counter-strike lands, everything runs at `speed` (the engine time scale,
## so the countdown slows too and the slow-mo costs no countdown time).
## Not used: countering the enemy he was hitting, not having hit anyone,
## inside the taunt chain, during the attackers' combo close-up (D6Combo)
## or a finisher.
##
## The speed is applied as a factor (time_scale *= speed, then /= speed),
## and the hit freeze / hit stop (D4Impact), the combo close-up (D6Combo) and
## the finisher (D4Fight) have their saved speeds corrected when it ends, so
## none of them can bring the slow-mo back after it should be over.
##
##   var s := D7CounterSlow.new(); add_child(s); s.watch(fight, impact, combo)
##
## Log lines "[D7CounterSlow] on/off" say when and why; if the game stays
## slow, look for an "on" without an "off".

var fight: D4Fight
var impact: D4Impact
var combo: D6Combo
## Slowed right now; how many times so far (for tests).
var active := false
var times_used := 0

var _last_hit: Node3D = null
var _last_hit_ms := -100000
var _armed: Node3D = null  # the counter's target: slow when he leaves the dodge
var _factor := 1.0
var _since_ms := 0


func watch(f: D4Fight, i: D4Impact, c: D6Combo) -> void:
	fight = f
	impact = i
	combo = c
	f.strike_landed.connect(_on_strike_landed)
	f.counter_started.connect(_on_counter_started)
	f.counter_landed.connect(func(_d: Node3D, _p: int) -> void: _end("the counter-strike landed"))
	f.counter_blocked.connect(func(_d: Node3D) -> void: _end("the counter-strike was blocked"))
	f.counter_countered.connect(func(_d: Node3D) -> void: _end("the counter-strike was hit back"))
	f.player_hit.connect(func(_d: Node3D) -> void: _end("Player 1 was hit"))
	f.finisher_started.connect(func(_d: Node3D) -> void: _end("a finisher started"))


func _c(key: String) -> float:
	return float(Config.value("d7_counter_slow", key))


func _on_strike_landed(d: Node3D, _heavy: bool) -> void:
	_last_hit = d
	_last_hit_ms = Time.get_ticks_msec()


func _on_counter_started(d: Node3D) -> void:
	_armed = null
	if active or not bool(Config.value("d7_counter_slow", "enabled")):
		return
	if fight.taunt_chain or fight.finisher_running or (combo and combo.focused):
		return
	if _last_hit == null or not is_instance_valid(_last_hit) or d == _last_hit:
		return  # not hitting anyone, or the same enemy
	if Time.get_ticks_msec() - _last_hit_ms > int(_c("hit_window") * 1000.0):
		return
	_armed = d


func _process(_delta: float) -> void:
	if fight == null:
		return
	var p := fight.player
	if _armed:
		if not is_instance_valid(_armed) or p.state == D4Player.State.HIT or p.state == D4Player.State.DEFEATED or p.state == D4Player.State.FREE:
			_armed = null
		elif p._counter_move and (p.state == D4Player.State.DASH_IN or p.state == D4Player.State.STRIKE):
			_start()
	if active:
		var stop := ""
		if Time.get_ticks_msec() - _since_ms > int(_c("max_time") * 1000.0):
			stop = "max_time"
		elif not p._counter_move or p.state == D4Player.State.DEFEATED:
			stop = "the counter chain ended"
		elif fight.taunt_chain or (combo and combo.focused):
			stop = "another slow-mo took over"
		if stop != "":
			_end(stop)


func _start() -> void:
	var target: Node3D = _armed
	_armed = null
	_factor = clampf(_c("speed"), 0.05, 1.0)
	Engine.time_scale *= _factor
	active = true
	D17SlowSound.enter(_factor)
	times_used += 1
	_since_ms = Time.get_ticks_msec()
	print("[D7CounterSlow] on: x%.2f, %s after hitting %s (d7_counter_slow.gd; [d7_counter_slow])" % [_factor, target.name, _last_hit.name if is_instance_valid(_last_hit) else "?"])


func _end(why: String) -> void:
	if not active:
		return
	active = false
	Engine.time_scale /= _factor
	D17SlowSound.leave(_factor)
	# Whoever saved the speed while we were slow gets it back unslowed.
	if impact:
		if impact.frozen:
			impact._saved_speed /= _factor
		if impact.stopping:
			impact._stop_saved /= _factor
	if combo and combo.focused:
		combo._speed_before /= _factor
	if fight.finisher_running:
		fight._speed_before_finisher /= _factor
	print("[D7CounterSlow] off: %s (speed now %.2f)" % [why, Engine.time_scale])


func _exit_tree() -> void:
	if active:
		active = false
		Engine.time_scale /= _factor
