class_name D6Attacks
extends Node
## Draft 6 Milestone 6: the new driver attacks (GDD "New driver attacks").
## Picked when a driver begins an attack (D4Driver._begin_attack ->
## pick()), never for hostile NPCs or during the taunt's reckless period
## (then every attack is an ordinary, counterable punch):
##  - "charge": the shoulder charge, Fat drivers' heavy attacks (all of
##    them, heavy waves included). He stops charge_from metres off, shows
##    the charge icon for `charge_warning` seconds (0.8), then rushes along
##    a straight line through where Player 1 stood at charge_speed, up to
##    charge_run metres past him. Can't be countered or chained: Player 1
##    must dash sideways. If he touches Player 1 (charge_contact) and Player
##    1 isn't dashing: charge_damage (45), knocked back charge_knockback
##    metres, and Player 1 can't attack, dash or counter for charge_lock s.
##    A wall or auto stops his run (move_and_slide).
##    Designer change: a charge never starts while Player 1 is in a special
##    move (counter or counter chain, counter-strike, finisher, taunt,
##    execution or leg strike, a combo or its block, held after a hit): the
##    driver waits, facing him, until he is free. And while a charge is
##    under way (warning, rush, rest), Player 1 can't start a counter,
##    counter chain, finisher, taunt or execution (D4Player.charge_lock),
##    and no driver combo starts.
##  - "grab": the grab and shove, grab_share (10%) of any light attack.
##    The grab icon shows for grab_warning seconds while he reaches in
##    (grab_shove clip); at the grab, if Player 1 is within grab_reach and
##    not dashing: his normal damage, shoved back grab_shove metres, and
##    held grab_lock seconds.
##    Designer change: Counter inside the warning answers it: Player 1
##    shoves him back instead (Player 1 plays the grab_shove clip's shove;
##    the driver staggers grab_counter_push metres back). No damage either
##    way. A dash away still avoids it too.
## (The double jab was removed by the designer.)
## A successful dash earns no strike (as before). Numbers: [d6_attacks].

signal charge_started(driver: Node3D)
## The charge's rush begins (after the warning).
signal charge_rushed(driver: Node3D)
signal charge_hit(driver: Node3D)
signal grab_started(driver: Node3D)
signal grab_hit(driver: Node3D)
## Player 1 countered a grab: he shoved the driver back.
signal grab_countered(driver: Node3D)

var fight: D4Fight
var taunt: D5Taunt
var combo: D6Combo
## The session's execution and leg strike (for "Player 1 is busy").
var execution: D5Execution
var leg_strike: D6LegStrike
## Running charges and grabs: driver -> {kind, t, dir, ran, hit, from}.
var running := {}
## For tests and the readout.
var counts := {"charge": 0, "grab": 0, "grab_countered": 0, "charge_waits": 0}
var hits := {"charge": 0, "grab": 0}
## Debug / tests: forces the next pick for every driver ("" none).
var force := ""
var _icons := {}
var _lock_left := 0.0
## Designer change: the opening charge. Driver A's hit-back after Player
## 1's first strike (D4Reinforcements.triggered) is a shoulder charge,
## whatever his build, locked on to Player 1; once it lands Player 1 is
## stunned until Driver A's call ends. opening: Driver A until used.
var opening: D4Driver = null
var opening_done := false
## Player 1 is stunned by the opening charge (for tests and the readout).
var player_stunned := false
var _stun_by: D4Driver = null
var _stun_left := 0.0


func watch(f: D4Fight, t: D5Taunt, c: D6Combo) -> void:
	fight = f
	taunt = t
	combo = c
	f.specials = self
	if t:
		t.taunted.connect(_on_taunted)
	f.player.counter_pressed.connect(_on_counter)
	var r: Variant = get_parent().get("reinforcements")
	if r:
		(r as D4Reinforcements).triggered.connect(func() -> void:
			if not fight.drivers.is_empty():
				opening = fight.drivers[0])


func _f(key: String) -> float:
	return float(Config.value("d6_attacks", key))


func _reckless() -> bool:
	return taunt != null and taunt.reckless != null and taunt.reckless.active


## The special kind for the attack `d` is beginning ("" an ordinary punch).
## For tests: light attacks turned into charges ([d7_difficulty] extra_charge).
var extra_charges := 0


func pick(d: D4Driver) -> String:
	d._no_counter = false
	d._damage_override = -1.0
	if d == opening and not opening_done and d.heavy:  # (the taunt never affects it)
		d.set_meta("taunt_proof", true)  # from now until it ends
		return "charge"  # the opening charge (whatever his build)
	if d.is_npc or _reckless():
		return ""
	if force != "":
		var ok := (force == "charge" and d.heavy and d.build == D4Builds.Build.FAT and not taunt_on()) \
				or (force == "grab" and not d.heavy)
		return force if ok else ""
	if d.heavy:
		return "charge" if d.build == D4Builds.Build.FAT and not taunt_on() else ""
	# Draft 7 ([d7_difficulty] extra_charge): some light attacks of a brute become charges too
	if d.build == D4Builds.Build.FAT and not taunt_on() and randf() < float(Config.value("d7_difficulty", "extra_charge")):
		d.heavy = true
		extra_charges += 1
		return "charge"
	if randf() < _f("grab_share"):
		return "grab"
	return ""


## Walking in: the charge starts from further off.
func start_from(d: D4Driver, dist: float) -> bool:
	return d.special == "charge" and dist <= _f("charge_from")


## The driver's swing: returns true if this runs it (charge, grab).
func swing(d: D4Driver) -> bool:
	match d.special:
		"charge":
			if taunt_on() and not _is_opening(d):
				d.special = ""  # no charge while the taunt is on: his ordinary heavy punch
				return false
			if player_busy() and not (_is_opening(d) and fight.player.state == D4Player.State.TAUNT):
				# he waits, facing Player 1, until he is free (tried again each frame)
				d.velocity = Vector3.ZERO
				d._face_player(1.0)
				d._loop("fight_idle", 1.0)
				counts.charge_waits += 1
				return true
			_begin(d, "charge", _f("charge_warning"))
			counts.charge += 1
			charge_started.emit(d)
			return true
		"grab":
			_begin(d, "grab", _f("grab_warning"))
			counts.grab += 1
			fight.brain.note_light()
			grab_started.emit(d)
			return true
	return false


func _begin(d: D4Driver, kind: String, warning: float) -> void:
	d._set_state(D4Driver.State.SWING)
	d._swing_done = false
	d._swing_hit_at = INF  # (D4Driver's own blow never comes)
	d._no_counter = true
	d.dodged = false
	d.velocity = Vector3.ZERO
	d.punches += 1
	d._face_player(1.0)
	var clip := "shoulder_charge" if kind == "charge" else "grab_shove"
	var hit := D4Animations.hit_time(clip)
	if kind == "charge":
		# the wind-up crouch: the clip's start, slowed over the warning
		# Draft 7 designer change: the brute rages over the warning (D7RageAnim)
		if bool(Config.value("d7_rage", "enabled")) and d.rig.anim.has_animation(D7RageAnim.NAME):
			d._play(D7RageAnim.NAME, d.rig.length_of(D7RageAnim.NAME) / warning, 0.0)
		else:
			d._play(clip, 0.25 / warning, 0.0)
	else:
		d._play(clip, hit / warning, 0.0)
	running[d] = {"kind": kind, "t": 0.0, "dir": Vector3.ZERO, "ran": 0.0, "hit": false, "warning": warning, "homing": false}
	if kind == "charge" and d == opening and not opening_done:
		opening_done = true
		running[d].homing = true
		d.set_meta("taunt_proof", true)  # D5Taunt leaves him alone
		_back_off(d)  # he lunges back first, to charge from open_distance
	_show_icon(d, kind)
	if fight:
		fight.driver_attack_started.emit(d, warning)


func _physics_process(delta: float) -> void:
	_stun_step(delta)
	var charging := false
	for e: Dictionary in running.values():
		if e.kind == "charge":
			charging = true
	fight.player.charge_lock = charging
	if _lock_left > 0.0:
		_lock_left -= delta
		if _lock_left <= 0.0 and (combo == null or combo.driver == null):
			fight.player.held = false
	for d: D4Driver in running.keys():
		if not is_instance_valid(d) or d.out or d.state != D4Driver.State.SWING or fight.over:
			_stop(d)  # struck, knocked down or out: his attack is cut short
			continue
		var e: Dictionary = running[d]
		e.t += delta * d.slow
		if e.kind == "charge":
			_charge_step(d, e, delta * d.slow)
		else:
			_grab_step(d, e)
	# overrides end with the blow
	for d: D4Driver in fight.drivers:
		if d._damage_override >= 0.0 and d.state != D4Driver.State.SWING and not running.has(d):
			d._damage_override = -1.0
	for d: D4Driver in _icons.keys():
		var icon: Label3D = _icons[d]
		if not is_instance_valid(d) or not is_instance_valid(icon):
			continue
		if icon.visible:
			var head: Node3D = d.rig.joints.get("head")
			var top: Vector3 = head.global_position if head else d.global_position + Vector3.UP * 1.7
			icon.global_position = top + Vector3.UP * _f("icon_height")
			icon.scale = Vector3.ONE * (1.0 + 0.2 * sin(Time.get_ticks_msec() / 1000.0 * TAU * 5.0))


func _charge_step(d: D4Driver, e: Dictionary, delta: float) -> void:
	var p := fight.player
	if e.t < e.warning:
		d.velocity = Vector3.ZERO
		d._face_player(1.0)
		return
	if e.dir == Vector3.ZERO:
		# the rush: straight through where Player 1 stands now
		var to := p.global_position - d.global_position
		to.y = 0.0
		e.dir = to.normalized() if to.length() > 0.05 else -d.global_transform.basis.z
		e.length = to.length() + _f("charge_run")
		_hide_icon(d)
		charge_rushed.emit(d)
		var clip_left := d.rig.length_of("shoulder_charge") - 0.25
		d._play("shoulder_charge", clip_left / maxf(e.length / _f("charge_speed"), 0.1), 0.25)
	if e.homing and not e.hit:
		# the opening charge: locked on, it follows Player 1 (dash or not)
		var to := p.global_position - d.global_position
		to.y = 0.0
		if to.length() > 0.05:
			e.dir = to.normalized()
			d._face(e.dir)
		e.length = INF
		if e.t - e.warning > _f("open_max_rush"):
			e.hit = true  # (could not reach him: something solid in the way)
	if e.hit or e.ran >= e.length:
		# the run is over: he recovers, then backs off
		d.velocity = Vector3.ZERO
		e.rest = float(e.get("rest", 0.0)) + delta
		if e.rest >= _f("charge_recover"):
			_finish(d)
		return
	var before := d.global_position
	d.velocity = e.dir * _f("charge_speed")
	d.move_and_slide()
	var moved := Vector2(d.global_position.x - before.x, d.global_position.z - before.z).length()
	e.ran += moved
	# Player 1 first (his body also stops the run), unless he is dashing
	# (the opening charge catches him even mid-dash)
	var gap := D4Player.flat_distance(p.global_position, d.global_position)
	if gap <= _f("charge_contact") and (e.homing or not p.is_invulnerable()):
		e.hit = true
		if p.take_hit(d, _f("charge_damage"), e.homing):
			d.punches_landed += 1
			hits.charge += 1
			if e.homing:
				_knock_back(p, e.dir, _f("charge_knockback"), 0.0)
				_stun_player(d)
			else:
				_knock_back(p, e.dir, _f("charge_knockback"), _f("charge_lock"))
			charge_hit.emit(d)
		return
	if moved < _f("charge_speed") * delta * 0.3:
		e.hit = true  # stopped by a wall, an auto, another driver


func _grab_step(d: D4Driver, e: Dictionary) -> void:
	var p := fight.player
	if not e.hit:
		d._face_player(1.0)
		if e.t >= e.warning:
			e.hit = true
			_hide_icon(d)
			var gap := D4Player.flat_distance(p.global_position, d.global_position)
			if gap <= _f("grab_reach") and not p.is_invulnerable() and not (d.no_hit_back() and d.player_on_me()):
				var damage := D4Builds.damage(d.build)
				if p.take_hit(d, damage):
					d.punches_landed += 1
					hits.grab += 1
					var away := p.global_position - d.global_position
					away.y = 0.0
					_knock_back(p, away.normalized(), _f("grab_shove"), _f("grab_lock"))
					grab_hit.emit(d)
		return
	if e.t >= e.warning + _f("grab_recover"):
		_finish(d)


## Player 1 knocked `dist` metres along `dir`, unable to act for `lock` s.
func _knock_back(p: D4Player, dir: Vector3, dist: float, lock: float) -> void:
	var to := p.global_position + dir * dist
	to.y = 0.0
	p._stop_tween()
	var tw := p.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_property(p, "global_position", to, _f("knockback_time")).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	p._tween = tw
	p.held = true
	_lock_left = maxf(_lock_left, lock)


func _finish(d: D4Driver) -> void:
	running.erase(d)
	_hide_icon(d)
	_clear(d)
	d._swing_done = true
	d._set_state(D4Driver.State.IDLE)
	d._set_mind(D4Driver.Mind.RETREATING)


func _stop(d: D4Driver) -> void:
	running.erase(d)
	if is_instance_valid(d):
		_hide_icon(d)
		_clear(d)


func _clear(d: D4Driver) -> void:
	d.remove_meta("taunt_proof")
	d.special = ""
	d._no_counter = false
	d._damage_override = -1.0


# --- icons --------------------------------------------------------------------

func _show_icon(d: D4Driver, kind: String) -> void:
	var icon: Label3D = _icons.get(d)
	if icon == null or not is_instance_valid(icon):
		icon = Label3D.new()
		icon.font_size = 160
		icon.outline_size = 36
		icon.pixel_size = _f("icon_size") / 160.0
		icon.outline_modulate = Color(0.08, 0.04, 0.0)
		icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		icon.no_depth_test = true
		icon.render_priority = 10
		icon.outline_render_priority = 9
		d.add_child(icon)
		_icons[d] = icon
	icon.text = str(Config.value("d6_attacks", kind + "_icon"))
	icon.modulate = Config.value("d6_attacks", kind + "_color")
	icon.visible = true
	icon.set_meta("kind", kind)


func _hide_icon(d: D4Driver) -> void:
	var icon: Label3D = _icons.get(d)
	if icon and is_instance_valid(icon):
		icon.visible = false


## The kind of icon showing over `d` ("" none), for tests and the readout.
func icon_kind(d: D4Driver) -> String:
	var icon: Label3D = _icons.get(d)
	if icon and is_instance_valid(icon) and icon.visible:
		return str(icon.get_meta("kind"))
	return ""


# --- Designer changes ----------------------------------------------------------

## Player 1 is in a special move: no shoulder charge starts now.
func player_busy() -> bool:
	var p := fight.player
	if p.held or fight.finisher_running:
		return true
	if p.state == D4Player.State.COUNTER or p.state == D4Player.State.FINISHER \
			or p.state == D4Player.State.TAUNT or p.state == D4Player.State.EXECUTE:
		return true
	if p.state == D4Player.State.STRIKE and p._counter_move:
		return true  # a counter-strike (one of a chain)
	if combo and combo.driver != null:
		return true
	if execution and execution.executing != null:
		return true
	if leg_strike and leg_strike.victim != null:
		return true
	return false


## Counter during a grab's warning: Player 1 shoves him back.
func _on_counter() -> void:
	var p := fight.player
	if p.held or p.charge_lock:
		return
	if p.state != D4Player.State.FREE and p.state != D4Player.State.STRIKE:
		return
	var best: D4Driver = null
	for d: D4Driver in running.keys():
		var e: Dictionary = running[d]
		if e.kind != "grab" or e.hit or not is_instance_valid(d):
			continue
		if D4Player.flat_distance(p.global_position, d.global_position) > _f("grab_reach") + 0.5:
			continue
		if best == null or e.t > running[best].t:
			best = d
	if best == null:
		return
	_counter_grab(best)


func _counter_grab(d: D4Driver) -> void:
	var p := fight.player
	running.erase(d)
	_hide_icon(d)
	_clear(d)
	counts.grab_countered += 1
	# Player 1: the clip's shove, facing him
	var away := d.global_position - p.global_position
	away.y = 0.0
	away = away.normalized() if away.length() > 0.01 else -p.global_transform.basis.z
	p._face(away)
	if p.state == D4Player.State.STRIKE:
		p._finish()
	if p.start_execute("grab_shove") > 0.0:
		var from := maxf(D4Animations.hit_time("grab_shove") - _f("push_lead"), 0.0)
		var speed := _f("push_speed")
		p.rig.play("grab_shove", speed, from)
		var length := (D4Animations.hit_time("grab_shove") - from) / speed + _f("push_after")
		get_tree().create_timer(length, true, true).timeout.connect(func() -> void:
			if is_instance_valid(p) and p.state == D4Player.State.EXECUTE and (execution == null or execution.executing == null):
				p._finish())
	# the driver: staggers back as the shove lands
	var push_at := _f("push_lead") / _f("push_speed")
	d._stop_tween()
	d._set_state(D4Driver.State.REACT)
	d._set_mind(D4Driver.Mind.RETREATING)
	d.velocity = Vector3.ZERO
	d._face(-away)
	d._play("hit_heavy", 1.0, 0.0)
	d._state_length = push_at + d.rig.length_of("hit_heavy")
	var to := d.global_position + away * _f("grab_counter_push")
	to.y = 0.0
	d._tween = d.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	d._tween.tween_interval(push_at)
	d._tween.tween_property(d, "global_position", to, _f("knockback_time")).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	p.stats.counters += 1
	grab_countered.emit(d)


# --- Designer change: the opening charge ---------------------------------------
# Player 1's first strike on Driver A (D4Reinforcements.triggered) makes
# Driver A's hit-back (lunge_back_and_call's heavy) a shoulder charge,
# whatever his build. During the warning he lunges back to open_distance
# metres; the rush is locked on: it turns after Player 1 every frame and
# catches him even mid-dash (up to open_max_rush seconds). When it lands:
# charge_damage, knocked back, then Player 1 is stunned (the "stunned" clip,
# no attack, dash, counter or taunt) until Driver A's phone call ends
# (call_ended; at most open_stun_max seconds). Driver A makes the call as
# soon as his charge has recovered. Numbers: [d6_attacks] open_*.

func _back_off(d: D4Driver) -> void:
	var p := fight.player
	var away := d.global_position - p.global_position
	away.y = 0.0
	away = away.normalized() if away.length() > 0.05 else -p.global_transform.basis.z
	var to := p.global_position + away * _f("open_distance")
	to.y = 0.0
	d._stop_tween()
	d._tween = d.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	d._tween.tween_property(d, "global_position", to, _f("charge_warning") * 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _stun_player(d: D4Driver) -> void:
	player_stunned = true
	_stun_by = d
	_stun_left = _f("open_stun_max")
	fight.player.held = true
	_lock_left = 0.0
	if not d.call_ended.is_connected(_on_stun_call_ended):
		d.call_ended.connect(_on_stun_call_ended, CONNECT_ONE_SHOT)


func _on_stun_call_ended(_d: Node3D) -> void:
	_end_stun()


func _stun_step(delta: float) -> void:
	if not player_stunned:
		return
	var p := fight.player
	_stun_left -= delta
	if _stun_left <= 0.0 or fight.over or not is_instance_valid(_stun_by) or _stun_by.out:
		_end_stun()
		return
	# once his hit reaction is over, he stands dazed
	if p.state == D4Player.State.FREE:
		p.start_execute("stunned")
	if p.state == D4Player.State.EXECUTE and p.rig.current() != "stunned":
		p.rig.play("stunned", 1.0, 0.0)


func _end_stun() -> void:
	if not player_stunned:
		return
	player_stunned = false
	var p := fight.player
	if p.state == D4Player.State.EXECUTE and (execution == null or execution.executing == null):
		p._finish()
	if combo == null or combo.driver == null:
		p.held = false
	if is_instance_valid(_stun_by) and _stun_by.call_ended.is_connected(_on_stun_call_ended):
		_stun_by.call_ended.disconnect(_on_stun_call_ended)
	_stun_by = null


# --- Designer change: no shoulder charge while the taunt is on -----------------
# From the taunt press until its effect ends (D5Taunt.phase not READY: the
# animation, then the reckless period), no charge is picked or started; a Fat
# driver due to charge throws his ordinary heavy punch instead. Pressing the
# taunt during a charge is allowed and calls every running charge off (the
# driver stops and is scared or jeers back: _cancel_by_taunt).

## The taunt is on (its animation or its effect).
func taunt_on() -> bool:
	return taunt != null and taunt.phase != D5Taunt.Phase.READY


## Designer change: a charge the taunt cancels (warning or rush) stops at
## once, and that driver reacts to the taunt either scared (npc_scared,
## about [d6_attacks] taunt_scared_share of them) or jeering back
## (npc_taunt). He is one of the taunt's reacting drivers, so he is let go
## with them when its animation ends. A cancelled opening charge still
## leads to Driver A's call (it stays pending), but Player 1 isn't stunned.
var taunt_cancelled := {"scared": 0, "jeered": 0}


func _on_taunted() -> void:
	for d: D4Driver in running.keys():
		if running[d].kind == "charge" and is_instance_valid(d) and not running[d].homing:
			_cancel_by_taunt(d)
	fight.player.charge_lock = running.values().any(func(e: Dictionary) -> bool: return e.kind == "charge")  # (the opening charge goes on)


func _cancel_by_taunt(d: D4Driver) -> void:
	_stop(d)
	d._swing_done = true
	if d._tween and d._tween.is_valid():
		d._tween.kill()  # the opening's back-off
	d.velocity = Vector3.ZERO
	taunt.jeerers.erase(d)
	taunt.stunned.erase(d)
	d.stun(true)
	if d.mind == D4Driver.Mind.ATTACKING:
		d._set_mind(D4Driver.Mind.RETREATING)
	d._face(fight.player.global_position - d.global_position)
	if randf() < float(Config.value("d6_attacks", "taunt_scared_share")):
		taunt.stunned.append(d)  # (released with the taunt's stunned ones)
		d._loop("npc_scared", 1.0)
		taunt_cancelled.scared += 1
	else:
		taunt.jeerers.append(d)
		d._loop("npc_taunt", float(Config.value("d5_taunt", "jeer_speed")))
		taunt_cancelled.jeered += 1


## Designer change: Driver A's opening charge is an exception: the taunt
## never affects it (it is picked, starts and runs during the taunt; the
## taunt doesn't stop, stun, jeer or push him: "taunt_proof" meta).
func _is_opening(d: D4Driver) -> bool:
	return d == opening and (not opening_done or (running.has(d) and running[d].homing))
