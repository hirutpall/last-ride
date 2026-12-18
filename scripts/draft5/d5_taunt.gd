class_name D5Taunt
extends Node
## Player 1's taunt (GDD "Taunt, step by step", designer decisions 6, 8, 9).
##  1. press(): only when ready (cooldown 20 s, which starts at the press)
##     and he is free. His taunt clip plays once (sped up: [d5_retime]) and
##     he glows soft yellow.
##  2. For the whole animation no driver starts an attack: the brain holds
##     its waves and a punch already on its way hits nothing. A few drivers,
##     chosen at random ([d5_taunt] jeerers), jeer back with npc_taunt;
##     the others look a bit stunned (the stunned clip, slowed).
##  3. When the animation is over the 5 s effect (D5Reckless) starts: heavies
##     hit triple and show a 0.8 s icon, and every wave is a full heavy wave
##     (every attack shows an icon and can be chained). The yellow glow
##     stays until the effect ends; then normal waves resume.
## Numbers: [d5_taunt]. Signals for the HUD and the audio (Milestone 10).

signal taunted
signal animation_ended
signal effect_ended

enum Phase { READY, ANIMATION, EFFECT }

var fight: D4Fight
var glow: D5Glow
var reckless: D5Reckless
var phase := Phase.READY
var cooldown_left := 0.0
## Debug: no cooldown.
var no_cooldown := false
## The drivers jeering in the running taunt, and the stunned ones.
var jeerers: Array = []
var stunned: Array = []
## For tests.
var taunts := 0
## Designer change: the golden aura round Player 1 (press to effect end).
var aura: D5Aura
## For tests: drivers pushed back at the last press.
var pushed: Array = []


func setup(f: D4Fight, g: D5Glow, r: D5Reckless) -> void:
	fight = f
	glow = g
	reckless = r
	D5Rig.retime_clips()  # the sped-up taunt clip
	aura = D5Aura.new()
	aura.name = "TauntAura"
	f.player.add_child(aura)
	reckless.ended.connect(_on_effect_ended)


func cooldown() -> float:
	return float(Config.value("d5_taunt", "cooldown"))


## Ready to taunt now (the button lights up).
func ready_now() -> bool:
	return phase == Phase.READY and (cooldown_left <= 0.0 or no_cooldown)


## The Taunt button (or E). Returns true if he taunts.
func press() -> bool:
	if not ready_now() or fight == null or fight.over or fight.finisher_running:
		return false
	var p := fight.player
	if p.start_taunt() <= 0.0:
		return false
	phase = Phase.ANIMATION
	cooldown_left = cooldown()
	taunts += 1
	if glow:
		glow.set_glow(p, "yellow")
	(fight.brain as D5Brain).held = true
	jeerers.clear()
	stunned.clear()
	var pool := fight.drivers.filter(func(d: D4Driver) -> bool: return _can_react(d))
	pool.shuffle()
	var range_: Array = Config.value("d5_taunt", "jeerers")
	var count := mini(randi_range(int(range_[0]), int(range_[1])), pool.size())
	for i in pool.size():
		_react(pool[i], i < count)
	_push_back(pool)
	if aura:
		aura.set_on(true)
	taunted.emit()
	return true


func _physics_process(delta: float) -> void:
	if fight == null:
		return
	cooldown_left = maxf(cooldown_left - delta, 0.0)
	match phase:
		Phase.ANIMATION:
			# A driver who gets up meanwhile looks stunned too.
			for d: D4Driver in fight.drivers:
				if not jeerers.has(d) and not stunned.has(d) and _can_react(d):
					_react(d, false)
			for d: D4Driver in jeerers:
				if is_instance_valid(d) and d.state == D4Driver.State.STUNNED:
					d._face(fight.player.global_position - d.global_position)
			if fight.player.state != D4Player.State.TAUNT or fight.over:
				_animation_over()


## Standing and in the fight: he reacts to the taunt.
func _can_react(d: D4Driver) -> bool:
	return is_instance_valid(d) and not d.out and d.state != D4Driver.State.DOWN \
			and d.state != D4Driver.State.CALLING and d.state != D4Driver.State.STUNNED


## Stops him (a punch on its way hits nothing) and plays his reaction:
## jeering back, or a bit stunned.
func _react(d: D4Driver, jeer: bool) -> void:
	d.stun(true)
	if d.mind == D4Driver.Mind.ATTACKING:
		d._set_mind(D4Driver.Mind.RETREATING)  # his attack is called off
	if d.state != D4Driver.State.STUNNED:
		return
	if jeer:
		jeerers.append(d)
		d._face(fight.player.global_position - d.global_position)
		d._loop("npc_taunt", float(Config.value("d5_taunt", "jeer_speed")))
	else:
		stunned.append(d)
		d._loop("stunned", float(Config.value("d5_taunt", "stunned_speed")))


func _animation_over() -> void:
	for d: D4Driver in jeerers + stunned:
		if is_instance_valid(d):
			d.stun(false)
	jeerers.clear()
	stunned.clear()
	(fight.brain as D5Brain).held = false
	animation_ended.emit()
	if fight.over:
		_on_effect_ended()
		return
	phase = Phase.EFFECT
	reckless.start()
	# The first reckless wave comes quickly.
	(fight.brain as D5Brain).gap_left = float(Config.value("d5_taunt", "first_wave_after"))


func _on_effect_ended() -> void:
	if phase == Phase.READY:
		return
	phase = Phase.READY
	if glow and fight.player:
		glow.set_glow(fight.player, "")
	if aura:
		aura.set_on(false)
	effect_ended.emit()


## Designer change: the taunt pushes the attackers near him back a bit:
## each within [d5_taunt] push_radius metres slides push_distance metres
## straight away from Player 1 over push_time seconds.
func _push_back(who: Array) -> void:
	pushed.clear()
	var p := fight.player
	var radius := float(Config.value("d5_taunt", "push_radius"))
	for d: D4Driver in who:
		if not is_instance_valid(d) or d.state != D4Driver.State.STUNNED:
			continue
		var away := d.global_position - p.global_position
		away.y = 0.0
		if away.length() > radius:
			continue
		if away.length() < 0.01:
			away = -p.global_transform.basis.z
		var to := d.global_position + away.normalized() * float(Config.value("d5_taunt", "push_distance"))
		d._stop_tween()
		d._tween = d.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		d._tween.tween_property(d, "global_position", to, float(Config.value("d5_taunt", "push_time"))) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		pushed.append(d)
