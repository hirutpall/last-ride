class_name D7Taunt
extends D5Taunt
## Draft 7 Milestone 2: the cigarette taunt in the fight (GDD "The cigarette
## taunt"). Replaces the Draft 5/6 taunt's press and timeline; the rest of
## D5Taunt (cooldown, glow, aura, flames, the execution refund and charge,
## signals) is kept. Switch: [d7_taunt] enabled. Numbers: [d7_taunt].
##
## Timeline (seconds from the press):
##  0.0  Player 1 plays taunt_cigarette (D7TauntAnim, 3.0 s) and can't act.
##       +heal health. The countdown holds (D4Fight.countdown_hold). Every
##       enemy slows to `slow` (D4Fight.taunt_slow). The attackers (up to
##       max_attackers drivers, slot holders first) are stunned and move to
##       start_distance m from Player 1; everyone else near steps back
##       push_distance m and jeers (npc_taunt, slowed). The ability starts:
##       hits hurt but interrupt nothing (D4Player.unbreakable) and heavies
##       hit 3x (D5Reckless, designer decision), until ability_time.
##  1.1  (stun_end) The attackers start their heavy punches attack_stagger
##       apart (slowed: long wind-ups) and creep in to end_distance m by 3.0
##       (_creep); an amber "!" shows over each. Each press of the counter
##       button registers a counter for the next attacker who has none
##       (soonest blow first): his "!" turns green. Presses before stun_end
##       don't count.
##  3.0  The animation ends: normal speed for everyone but the attackers,
##       who stay at `slow` (D4Fight.taunt_held, _held): a countered one
##       until Player 1's hit lands, the others until their punch is over.
##       The countdown runs again. The registered attackers become the taunt
##       chain (D4Player.start_chain): no dodges; Player 1 glides (dash-in)
##       to each in turn and lands the counter-strike. A press after 3.0
##       still registers until that attacker's blow (he joins the chain,
##       even while the strikes are under way). A charged (power-up) taunt
##       kicks first (D6LegStrike) and the chain follows.
##       An attacker with no registered counter closes in near his blow
##       (_follow) and hits Player 1 normally, without interrupting him.
##  6.1  (ability_time) The ability ends.
## If something is off: the log lines "[D7Taunt]" give each step and its
## time; the hooks are D4Fight.taunt_slow / countdown_hold, D4Driver
## _update_slow, D4Ending._process, D4Player take_hit / start_chain /

## The counter registered for an attacker (for the HUD, audio and tests).
signal registered(d: Node3D)
## Health given at the press.
signal healed(amount: float)

## The attackers of the running taunt, in start order; who has a counter.
var attackers: Array = []
var countered: Array = []
## Seconds since the press (-1: no taunt running).
var since := -1.0
## For tests: when each attacker's attack started, presses ignored, and the
## press times that registered.
var attack_started := {}
var early_presses := 0
var press_times: Array = []

var _starts: Array = []  # [driver, walk start, punch start, from, blow due]
var _released := false
var _stun_over := false
var _chain_due := false
var _marks := {}
## Countered attackers the chain has taken in (their hit is due).
var _in_chain: Array = []


func setup(f: D4Fight, g: D5Glow, r: D5Reckless) -> void:
	super(f, g, r)
	D7TauntProps.attach(f.player.rig)  # first: the clip's method track calls it
	D7TauntAnim.install(f.player.rig)
	D7StepBackAnim.install(f.player.rig)  # the attackers' guarded step back (shared library)
	D7RageAnim.install(f.player.rig)  # the brute's rage before his shoulder charge
	f.player.counter_pressed.connect(_on_counter_pressed)
	f.counter_started.connect(_on_counter_started)  # Draft 7 M4: counters refill the taunt a little


## Draft 20: with a stick he has another taunt (D20Weapon.taunt_clip); it is longer by _longer
## seconds, and everything that waits for its end comes so much later.
var clip := D7TauntAnim.NAME
var _longer := 0.0


## Draft 20 (D20Taunt): numbers of the rooftop fight instead of the same keys.
var own := {}
var _thrown := false  # the stick has been round in this taunt


func cooldown() -> float:
	return float(own.get("cooldown", super()))


## Draft 20: whom the power-up goes to if nobody was countered.
func leg_target() -> D4Driver:
	if is_instance_valid(power_target) and power_target is D4Driver:
		return power_target
	return fight.nearest_driver(fight.player.global_position) as D4Driver


func _t(key: String) -> float:
	return float(own[key] if own.has(key) else Config.value("d7_taunt", key)) + (_longer if key in ["stun_end", "ability_time", "release_after"] else 0.0)


## Draft 7 fix: the red-glow target when a power-up taunt was pressed (the
## first kick goes to him if he can still be kicked: D6LegStrike.start).
var power_target: Node3D = null


func press() -> bool:
	if not ready_now() or fight == null or fight.over or fight.finisher_running:
		return false
	var p := fight.player
	clip = p.weapon.taunt_clip(D7TauntAnim.NAME) if p.weapon else D7TauntAnim.NAME
	var lasts := p.start_taunt(clip)
	if lasts <= 0.0:
		return false
	_longer = 0.0 if clip == D7TauntAnim.NAME else maxf(lasts - 3.0, 0.0)
	power = charged
	charged = false
	_thrown = false
	phase = Phase.ANIMATION
	# Draft 7 fix: the power-up kick goes to the red-glow target of this moment,
	# even if the camera turns him off screen during the animation
	power_target = glow.target if power and glow else null
	cooldown_left = cooldown()
	taunts += 1
	since = 0.0
	_released = false
	_chain_due = false
	_stun_over = false
	(fight.brain as D5Brain).held = true
	# +heal health.
	var before := p.health
	p.set_health(minf(p.health + _t("heal"), p.max_health))
	healed.emit(p.health - before)
	fight.countdown_hold = true
	fight.taunt_chain = true
	fight.taunt_slow = _t("slow")
	p.unbreakable = true
	reckless.start(_t("ability_time"))  # 3x heavies (designer decision), every attack chainable
	# Who attacks and who jeers.
	_clear_attackers()
	jeerers.clear()
	stunned.clear()
	var pool := fight.drivers.filter(func(d: D4Driver) -> bool: return _can_react(d))
	# Slot holders first, then the nearest other standing drivers (not NPCs).
	var slotted := pool.filter(func(d: D4Driver) -> bool: return not d.is_npc and d.can_fight())
	slotted.sort_custom(func(a: D4Driver, b: D4Driver) -> bool:
		if a.has_slot != b.has_slot:
			return a.has_slot
		return D4Player.flat_distance(a.global_position, p.global_position) < D4Player.flat_distance(b.global_position, p.global_position))
	for i in slotted.size():
		if i < int(_t("max_attackers")):
			attackers.append(slotted[i])
	for d: D4Driver in pool:
		_react(d, not attackers.has(d))
	# Designer change: every driver down (or out) at the press: the active
	# hostile NPCs are scared (npc_scared) for the animation instead of jeering.
	scared.clear()
	_scared_mode = fight.drivers.any(func(x: D4Driver) -> bool: return not x.is_npc) \
			and fight.drivers.all(func(x: D4Driver) -> bool: return x.is_npc or x.out or x.is_down())
	if _scared_mode:
		for d: D4Driver in jeerers:
			_scare(d)
	_step_back(pool)
	# A power-up taunt glows orange with its flames at once (as in Draft 6);
	# a normal one's yellow glow waits for the end of the animation.
	flaming = power
	if power:
		if glow:
			glow.set_glow(p, "orange")
		if flames:
			flames.set_on(true)
	print("[D7Taunt] press: heal +%.0f (now %.0f), %d attackers, %d jeering (d7_taunt.gd press; [d7_taunt])" % [p.health - before, p.health, attackers.size(), jeerers.size()])
	taunted.emit()
	return true


## At the press: the attackers move to start_distance metres from Player 1;
## everyone else near steps back push_distance metres. Our own tweens (not
## the drivers'), so it isn't slowed and is over well before stun_end.
func _step_back(who: Array) -> void:
	pushed.clear()
	var p := fight.player
	for d: D4Driver in who:
		if not is_instance_valid(d) or d.state != D4Driver.State.STUNNED:
			continue
		var away := d.global_position - p.global_position
		away.y = 0.0
		if not attackers.has(d) and away.length() > _t("push_radius"):
			continue
		if away.length() < 0.01:
			away = -p.global_transform.basis.z
		var to: Vector3
		if attackers.has(d):
			to = p.global_position + away.normalized() * _t("start_distance")
		else:
			to = d.global_position + away.normalized() * _t("push_distance")
		to.y = d.global_position.y
		d._stop_tween()
		D28Solid.glide(create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS), d, to, _t("push_time")).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		pushed.append(d)


func _physics_process(delta: float) -> void:
	if fight == null:
		return
	cooldown_left = maxf(cooldown_left - delta * recharge_rate(), 0.0)  # Draft 7 M4: the combo speeds it up
	if since < 0.0:
		return
	since += delta
	if phase == Phase.ANIMATION:
		# A driver who gets up meanwhile jeers too.
		for d: D4Driver in fight.drivers:
			if not jeerers.has(d) and not stunned.has(d) and not attackers.has(d) and _can_react(d):
				_react(d, true)
				if _scared_mode:
					_scare(d)
		for d: D4Driver in jeerers:
			if is_instance_valid(d) and d.state == D4Driver.State.STUNNED:
				d._face(fight.player.global_position - d.global_position)
		if since >= _t("stun_end") and not _stun_over:
			_release_attackers()
		_creep()
	_start_due()
	_follow()
	_update_marks()
	if phase != Phase.ANIMATION:
		fight.taunt_held = attackers.filter(func(d: D4Driver) -> bool: return _held(d))
	if phase == Phase.ANIMATION and (fight.player.state != D4Player.State.TAUNT or fight.over):
		_animation_over()
	# A power-up taunt: the chain follows the kicks.
	if _chain_due and fight.player.state == D4Player.State.FREE:
		_start_chain()
	if not _released and since >= 3.0 + _longer and (_attackers_done() or since >= _t("release_after")):
		_released = true
		(fight.brain as D5Brain).held = false
		(fight.brain as D5Brain).gap_left = float(Config.value("d5_taunt", "first_wave_after"))
		print("[D7Taunt] waves resume at %.2f s" % since)
	if since >= _t("ability_time"):
		_end_ability()


## stun_end: the attackers' stun ends. Each starts his heavy punch
## attack_stagger seconds after the one before (slowed, so the wind-up is
## long), and creeps in from where he stands to end_distance metres by the
## end of the animation (_creep).
func _release_attackers() -> void:
	_stun_over = true
	_creep_from.clear()
	for i in attackers.size():
		var d: D4Driver = attackers[i]
		if not is_instance_valid(d) or d.state != D4Driver.State.STUNNED:
			continue
		stunned.erase(d)
		d.set_meta("d7_hits_through", true)
		_starts.append([d, since + i * _t("attack_stagger")])
		_creep_from[d] = D4Player.flat_distance(d.global_position, fight.player.global_position)
		d._loop("walk", 1.0)
		_mark(d)
		print("[D7Taunt]   %s at %.1f m: punch starts at %.2f s" % [d.name, _creep_from[d], since + i * _t("attack_stagger")])
	print("[D7Taunt] stun ends at %.2f s: %d attacks coming" % [since, _starts.size()])


## During the animation: each attacker closes from where he stood at
## stun_end to end_distance metres from Player 1 by 3.0 s.
var _creep_from := {}
func _creep() -> void:
	var p := fight.player
	var k := clampf((since - _t("stun_end")) / maxf(3.0 + _longer - _t("stun_end"), 0.01), 0.0, 1.0)
	for d in _creep_from.keys():
		if not is_instance_valid(d) or not d.can_fight():
			continue
		var away: Vector3 = d.global_position - p.global_position
		away.y = 0.0
		if away.length() < 0.01:
			continue
		var r := lerpf(float(_creep_from[d]), _t("end_distance"), k)
		var at: Vector3 = p.global_position + away.normalized() * r
		at.y = d.global_position.y
		d.global_position = at
		d._face(p.global_position - d.global_position)


## Starts each attacker's heavy punch at its time.
func _start_due() -> void:
	var still: Array = []
	for e: Array in _starts:
		var d: D4Driver = e[0]
		if not is_instance_valid(d) or not d.can_fight():
			continue
		if since < float(e[1]):
			still.append(e)
			continue
		if d.state == D4Driver.State.STUNNED:
			d.stun(false)
		if d.state != D4Driver.State.IDLE:
			if since - float(e[1]) < 1.0:
				still.append(e)
			continue
		d._hit_lock = 0.0  # Draft 7 M3: the taunt's attacks start on schedule (no hit lock)
		d._begin_attack(true)
		d.special = ""  # a plain heavy punch (the "!")
		d.swing()
		attack_started[d] = since
		print("[D7Taunt]   %s punches at %.2f s" % [d.name, since])
		if countered.has(d) and phase != Phase.ANIMATION and not _chain_due:
			_in_chain.append(d)
			var p := fight.player
			if not p.join_chain(d):
				p.start_chain([d])
	_starts = still


## Seconds until `d`'s blow in his own (slowed) time (INF: none coming).
func _blow_in(d: D4Driver) -> float:
	if d.is_winding_up():
		return d.time_to_blow()
	for e: Array in _starts:
		if e[0] == d:
			return float(e[1]) - since + float(d._windup)
	return INF


## Designer change: after the animation every attacker stays in slow motion
## ([d7_taunt] slow) until Player 1 lands the last strike of the taunt chain
## (no countered attacker still owed his strike, and no power-up kicks still
## to come); then they all go back to normal speed. With no counter
## registered there is no chain: normal speed at 3.0 s.
func _held(d: D4Driver) -> bool:
	if not is_instance_valid(d) or not d.can_fight():
		return false
	return _chain_due or countered.any(func(x: D4Driver) -> bool: return _awaiting_hit(x))


## The counter button (heard in any state: D4Player.counter_pressed).
func _on_counter_pressed() -> void:
	if since < 0.0:
		return
	if since < _t("stun_end"):
		early_presses += 1
		return
	var next := _next_uncountered()
	if next == null:
		_chain_other()
		return
	countered.append(next)
	press_times.append(since)
	next.remove_meta("d7_hits_through")
	registered.emit(next)
	print("[D7Taunt] counter %d registered at %.2f s on %s" % [countered.size(), since, next.name])
	if phase != Phase.ANIMATION and not _chain_due:
		# After the animation: join the running chain, or start one.
		_in_chain.append(next)
		if not fight.player.join_chain(next):
			fight.player.start_chain([next])


## The attacker still on his way whose blow comes soonest, with no counter.
func _next_uncountered() -> D4Driver:
	var best: D4Driver = null
	var best_key := INF
	for d: D4Driver in attackers:
		if not is_instance_valid(d) or countered.has(d) or not d.can_fight():
			continue
		var key := _blow_in(d)
		if key == INF:
			continue  # his blow is over
		if key < best_key:
			best_key = key
			best = d
	return best


func _animation_over() -> void:
	fight.taunt_held_speed = _t("slow")  # countered attackers stay slowed until hit (designer change)
	fight.taunt_held = attackers.filter(func(d: D4Driver) -> bool: return _held(d))
	fight.taunt_slow = 1.0
	fight.countdown_hold = false
	for d: D4Driver in jeerers + stunned:
		if is_instance_valid(d):
			d.stun(false)
	jeerers.clear()
	stunned.clear()
	animation_ended.emit()
	print("[D7Taunt] animation over at %.2f s: %d of %d counters registered" % [since, countered.size(), attackers.size()])
	if fight.over:
		_end_ability()
		_on_effect_ended()
		return
	phase = Phase.EFFECT
	# Designer change: a normal taunt's yellow glow and aura start now, when
	# the animation is over (a power-up one glows orange from the press).
	if not power:
		if glow:
			glow.set_glow(fight.player, "yellow")
		if aura:
			aura.set_on(true)
	if power:
		power_strike.emit()  # Draft 6: the leg strike (D6LegStrike); the chain follows
		power = false
		_chain_due = true
	else:
		_start_chain()


func _start_chain() -> void:
	# Draft 20 (designer): the stick flies through all who are countered; who is left gets the chain.
	var roof := D20Taunt.of(fight)
	if not _thrown and roof and roof.stick_flies():
		_thrown = true
		_chain_due = roof.circle()
		if _chain_due:
			return
	_chain_due = false
	var list := countered.filter(func(d: D4Driver) -> bool: return is_instance_valid(d) and d.heavy_attacking())
	if list.is_empty():
		return
	var ok := fight.player.start_chain(list)
	if ok:
		_in_chain.append_array(list)
	print("[D7Taunt] chain of %d %s at %.2f s" % [list.size(), "started" if ok else "NOT started (player busy)", since])


func _attackers_done() -> bool:
	for d: D4Driver in attackers:
		if is_instance_valid(d) and d.can_fight() and (d.is_attacking() or fight.player.is_queued(d)):
			return false
	return _starts.is_empty()


func _end_ability() -> void:
	if since < 0.0:
		return
	print("[D7Taunt] ability over at %.2f s (unbroken hits %d)" % [since, fight.player.unbroken_hits])
	since = -1.0
	fight.player.unbreakable = false
	fight.taunt_slow = 1.0
	fight.countdown_hold = false
	fight.taunt_chain = false
	fight.taunt_held = []
	if not _released:
		_released = true
		(fight.brain as D5Brain).held = false
	_clear_attackers()


func _clear_attackers() -> void:
	for d in attackers:
		if is_instance_valid(d):
			d.remove_meta("d7_hits_through")
			d.remove_meta("d7_marked")
	for m in _marks.values():
		if is_instance_valid(m):
			m.queue_free()
	_marks.clear()
	attackers.clear()
	countered.clear()
	_starts.clear()
	_in_chain.clear()
	_creep_from.clear()
	attack_started.clear()
	press_times.clear()
	early_presses = 0


# --- the counter markers over the attackers --------------------------------------

func _mark(d: D4Driver) -> void:
	var l := Label3D.new()
	l.text = "!"
	l.font_size = 160
	l.outline_size = 36
	l.pixel_size = _t("marker_size") / 160.0
	l.modulate = Config.value("d7_taunt", "marker_color")
	l.outline_modulate = Color(0.1, 0.05, 0.0)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.render_priority = 10
	l.outline_render_priority = 9
	d.add_child(l)
	D42Sign.dress(l)      # Draft 42
	d.set_meta("d7_marked", true)  # his own "!" stays off (D4Driver._update_icon)
	_marks[d] = l


func _update_marks() -> void:
	for d in _marks.keys():
		var l: Label3D = _marks[d]
		if not is_instance_valid(d) or not is_instance_valid(l):
			_marks.erase(d)
			continue
		var done: bool = not _awaiting_hit(d) if countered.has(d) else (not d.can_fight() or (attack_started.has(d) and not d.heavy_attacking()))
		l.visible = not done
		var head: Node3D = d.rig.joints.get("head")
		var top: Vector3 = head.global_position if head else d.global_position + Vector3.UP * 1.7
		l.global_position = top + Vector3.UP * _t("marker_height")
		l.modulate = Config.value("d7_taunt", "marker_ok_color" if countered.has(d) else "marker_color")


## After the animation, an attacker with no registered counter closes in
## (slowed) in the last follow_before seconds (his time) of his wind-up so his
## blow reaches Player 1. (Old note: he keeps Player 1 in reach while he
## winds up (Player 1's dodges would carry him out of it): his blow lands.
func _follow() -> void:
	var p := fight.player
	for d: D4Driver in attackers:
		if not is_instance_valid(d) or countered.has(d) or not d.is_winding_up() or since < 3.0 or d.time_to_blow() > _t("follow_before"):
			continue
		var away := d.global_position - p.global_position
		away.y = 0.0
		if away.length() > float(d._n.punch_distance):
			var to := p.global_position + away.normalized() * float(d._n.punch_distance)
			to.y = d.global_position.y
			d.global_position = d.global_position.move_toward(to, float(d._n.approach_speed) * d.slow * 2.0 * get_physics_process_delta_time())
			d._face(p.global_position - d.global_position)


## Until the ability ends, a counter press with every taunt attacker
## registered counters any other enemy's attack (his "!" or spark showing,
## or a heavy on its way): he joins the chain (or starts one).
func _chain_other() -> void:
	if phase == Phase.ANIMATION or _chain_due:
		return  # the taunt attackers' chain starts at 3.0 s
	var p := fight.player
	var best: D4Driver = null
	for d: D4Driver in fight.drivers:
		if p.chain.has(d) or attackers.has(d) or not d.can_fight():
			continue
		if not (d.counter_open() or d.light_open() or d.heavy_attacking()):
			continue
		if best == null or d.time_to_blow() < best.time_to_blow():
			best = d
	if best == null:
		return
	var ok := p.join_chain(best) or p.start_chain([best])
	print("[D7Taunt] counter press at %.2f s chains %s: %s" % [since, best.name, ok])


## A countered attacker whose counter-strike hasn't landed yet: until the
## chain takes him in, then while Player 1 still owes him the strike.
func _awaiting_hit(d: D4Driver) -> bool:
	if not is_instance_valid(d) or not d.can_fight() or not countered.has(d):
		return false
	return not _in_chain.has(d) or fight.player.is_queued(d)


# --- Draft 7 Milestone 4: combo recharge and the execution heal ----------------

## How fast the cooldown counts down: 1 + [d7_combo] per_hit x Player 1's
## combo, at most max_rate.
func recharge_rate() -> float:
	if fight == null or fight.player == null or not bool(Config.value("d7_combo", "enabled")):
		return 1.0
	return minf(1.0 + float(Config.value("d7_combo", "per_hit")) * fight.player.combo, float(Config.value("d7_combo", "max_rate")))


## An execution succeeded: the refund or charge as before, and [d7_heal]
## execution health (the combo is not affected).
## (Designer change: when the taunt is ready, the execution charges a power-up
## taunt only [d7_power] charge_chance of the time.)
var power_rolls_failed := 0
func on_execution() -> void:
	if ready_now() and not charged and randf() >= float(Config.value("d7_power", "charge_chance")):
		power_rolls_failed += 1
		print("[D7Taunt] execution: no power-up this time ([d7_power] charge_chance)")
	else:
		super()
	var p := fight.player
	var before := p.health
	p.set_health(minf(p.health + float(Config.value("d7_heal", "execution")), p.max_health))
	healed.emit(p.health - before)
	print("[D7Taunt] execution heal +%.0f (now %.0f) (d7_taunt.gd on_execution; [d7_heal] execution)" % [p.health - before, p.health])


## Designer change: a successful counter outside the taunt (D4Fight
## counter_started: Player 1 dodged into a counter) takes [d7_combo]
## counter_refund seconds off the taunt's cooldown.
var counter_refunds := 0
func _on_counter_started(_d: Node3D) -> void:
	_counter_heal()  # Draft 7: every successful counter heals ([d7_heal] counter)
	if since >= 0.0 or ready_now():
		return  # in the taunt (its own chain), or nothing to refill
	cooldown_left = maxf(cooldown_left - float(Config.value("d7_combo", "counter_refund")), 0.0)
	counter_refunds += 1


## Designer change: the taunt started with every driver down: hostile NPCs
## (still jeerers, held and slowed the same way) play npc_scared until the
## animation ends. For tests: who was scared.
var scared: Array = []
var _scared_mode := false
func _scare(d: D4Driver) -> void:
	if not is_instance_valid(d) or not d.is_npc or d.state != D4Driver.State.STUNNED:
		return
	d._loop("npc_scared", 1.0)
	scared.append(d)
	print("[D7Taunt] every driver down: %s is scared (d7_taunt.gd _scare)" % d.name)


## Draft 7 designer change: a driver combo fully dodged (D6Combo
## combo_blocked: Counter inside its window) heals [d7_heal] combo_dodge.
func on_combo_dodged(_d: Node3D) -> void:
	var p := fight.player
	var before := p.health
	p.set_health(minf(p.health + float(Config.value("d7_heal", "combo_dodge")), p.max_health))
	healed.emit(p.health - before)
	print("[D7Taunt] combo dodged: heal +%.0f (now %.0f) (d7_taunt.gd on_combo_dodged; [d7_heal] combo_dodge)" % [p.health - before, p.health])


## Draft 7 designer change: a successful counter (counter_started) heals
## [d7_heal] counter (taunt or not).
func _counter_heal() -> void:
	var p := fight.player
	var add := float(Config.value("d7_heal", "counter"))
	if add <= 0.0 or p.state == D4Player.State.DEFEATED:
		return
	var before := p.health
	p.set_health(minf(p.health + add, p.max_health))
	if p.health > before:
		healed.emit(p.health - before)
