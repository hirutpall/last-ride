class_name D7CounterBack
extends RefCounted
## Draft 7 designer change: a driver's counter on Player 1 ([d7_counter_back]).
## When he counters one of Player 1's strikes (the 9th strike in a row on
## him, D4Player._d7_too_long_on, or any other "counter" roll), he no longer
## hits back at once: he winds up a heavy counter (driver_counter, windup
## seconds, the counter icon showing all the while). Player 1's strikes can't
## interrupt it (D4Player._process_strike: they hit nothing); only the
## Counter button in time stops it (the usual counter: dodge and
## counter-strike). Fail, and he plays the end of Player 1's finisher on him
## (D4 "finisher" clip, its last blow): damage_mult x his build's damage
## (then x [d7_difficulty] damage_scale), Player 1 is thrown throw_distance
## metres (knockdown clip, fly_time s), lies down_time s and gets up in
## getup_time s (under a second all told). It never finishes him off by
## itself (only if the damage empties his health).
##
## Hooks: D4Player._process_strike ("counter" → start), D4Driver blow
## (_physics_process SWING: the meta "d7_counter_back" → punish).
## Log lines: "[D7CounterBack]".


static func on() -> bool:
	return bool(Config.value("d7_counter_back", "enabled"))


static func _f(key: String) -> float:
	return float(Config.value("d7_counter_back", key))


## `d` counters Player 1's strike: the long, counterable wind-up.
static func start(d: D4Driver, p: D4Player) -> void:
	var combo := D6Combo.instance
	if bool(Config.value("d7_counter_back", "use_combo")) and combo != null and is_instance_valid(combo) and combo.driver == null:
		combo.start(d)
		combo.d7_punish = true
		d._damage_override = -1.0
		print("[D7CounterBack] %s counters with the driver combo: Counter in its window, or be thrown (d7_counter_back.gd start; [d6_combo] window)" % d.name)
		return
	var w := _f("windup")
	d._stop_tween()
	d.heavy = true
	d.special = ""
	d._no_counter = false
	d.dodged = false
	d._set_state(D4Driver.State.SWING)
	d._swing_done = false
	d._swing_hit_at = w
	d._swing_icon = w  # the icon shows the whole wind-up
	d._swing_scale = 1.0
	d._damage_override = D4Builds.damage(d.build) * _f("damage_mult")
	d.velocity = Vector3.ZERO
	d._face_player(1.0)
	d._play("driver_counter", D4Animations.hit_time("driver_counter") / w, 0.0)
	d.set_meta("d7_counter_back", true)
	print("[D7CounterBack] %s counters: %.2f s to press Counter (d7_counter_back.gd start; [d7_counter_back] windup)" % [d.name, w])


## His counter's blow time came and Player 1 didn't counter it.
static func punish(d: D4Driver, p: D4Player) -> void:
	var reach: float = d._n.driver_punch_reach + _f("extra_reach")
	if D4Player.flat_distance(p.global_position, d.global_position) > reach or p.state == D4Player.State.DEFEATED:
		d._damage_override = -1.0
		print("[D7CounterBack] %s's counter missed: Player 1 out of reach" % d.name)
		return
	var lead := _f("finisher_lead")
	var blows: Array = Config.value("d4_finisher", "blows")
	var last_blow := float((blows[blows.size() - 1] as Array)[0])
	p.held = true  # caught: he can't get away now
	var specials: Variant = d.fight.get("specials") if d.fight else null
	if specials != null:
		specials._show_icon(d, "charge")  # the "can't be countered" sign over his head
		d.get_tree().create_timer(_f("icon_time"), false).timeout.connect(func() -> void:
			if is_instance_valid(d) and is_instance_valid(specials):
				specials._hide_icon(d))
	p._stop_tween()
	p.velocity = Vector3.ZERO
	d._face(p.global_position - d.global_position)
	d._play("finisher", 1.0, maxf(last_blow - lead, 0.0))
	d._set_state(D4Driver.State.REACT)
	d._state_length = (d.rig.length_of("finisher") - last_blow + lead) / 0.8
	var damage := d._damage_override if d._damage_override >= 0.0 else D4Builds.damage(d.build) * _f("damage_mult")  # (the combo path: his build x damage_mult)
	d._damage_override = -1.0  # (D6Attacks clears it once he stops swinging)
	var tree := d.get_tree()
	tree.create_timer(lead, false).timeout.connect(func() -> void: _land(d, p, damage))
	print("[D7CounterBack] %s: countered too late, his finisher blow (d7_counter_back.gd punish)" % d.name)


static func _land(d: D4Driver, p: D4Player, damage: float) -> void:
	if not is_instance_valid(p) or not is_instance_valid(d):
		return
	p.held = false
	if p.state == D4Player.State.DEFEATED or (d.fight and d.fight.over):
		return
	p.take_hit(d, damage, true)
	if p.view is D4Camera:
		(p.view as D4Camera).shake(_f("shake"))
	if p.state != D4Player.State.HIT:
		return  # defeated (his health ran out) or the taunt's no-interrupt
	# thrown back throw_distance metres, falling
	var dir := p.global_position - d.global_position
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.01 else -p.global_transform.basis.z
	var to := p.global_position + dir * _f("throw_distance")
	to.y = 0.0
	var fly := _f("fly_time")
	var down := _f("down_time")
	var getup := _f("getup_time")
	p._face(-dir)
	var clip := String(Config.value("d7_counter_back", "thrown_clip"))
	if not p.rig.anim.has_animation(clip):
		clip = "finisher_react"  # (until the Mixamo clip is imported)
	p.rig.play(clip, _f("react_speed"), 0.0)
	p.held = true
	var tw := p.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_property(p, "global_position", to, fly).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	p._tween = tw
	# lifted in an arc as he flies (his body, not his feet' spot)
	var lift := _f("fly_height")
	var arc := p.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	arc.tween_method(func(t: float) -> void:
		if is_instance_valid(p):
			p.rig.position.y = sin(PI * t) * lift, 0.0, 1.0, fly)
	# stays in HIT until he is up again (the HIT state ends after hit_stun)
	p.state_time = float(p._n.hit_stun) - (fly + down + getup)
	var tree := p.get_tree()
	tree.create_timer(fly + down, false).timeout.connect(func() -> void:
		if is_instance_valid(p) and p.state == D4Player.State.HIT:
			var up := String(Config.value("d7_counter_back", "getup_clip"))
			var up_from := _f("getup_from")
			var up_to := _f("getup_to")
			if not p.rig.anim.has_animation(up):
				up = "get_up"  # (until Player 1's own get-up clip is imported)
				up_from = 0.0
				up_to = p.rig.length_of(up)
			# only the part where he rises (the clip lies still first, stands after)
			p.rig.play(up, (up_to - up_from) / maxf(getup, 0.05), up_from))
	tree.create_timer(fly + down + getup, false).timeout.connect(func() -> void:
		if is_instance_valid(p):
			p.held = false)
	print("[D7CounterBack] Player 1 thrown %.1f m, -%.0f health, up in %.2f s (d7_counter_back.gd _land; [d7_counter_back])" % [_f("throw_distance"), damage * float(Config.value("d7_difficulty", "damage_scale")), fly + down + getup])


# --- Draft 7 designer change: the switch slip ([d7_switch_slip]) -------------

## Player 1 switched to `d` (his first strike on him after striking someone
## else): chance of `d` slipping it with his head, like Player 1's combo
## head slip (no close-up), then countering (start). Player 1's combo meter
## is kept. Returns true if he slips it.
static func try_slip(d: Node3D, p: D4Player, previous: Node3D) -> bool:
	if not bool(Config.value("d7_switch_slip", "enabled")) or not on():
		return false
	if previous == null or previous == d or not (d is D4Driver) or d.is_npc or not d.can_defend():
		return false
	if d.state == D4Driver.State.DOWN or d.state == D4Driver.State.STUNNED or p.heavy_chain_running():
		return false
	if randf() >= float(Config.value("d7_switch_slip", "chance")):
		return false
	slip_then_counter(d as D4Driver, p)
	return true


## His head slips the strike (spine to head tipped sideways, a little duck,
## over slip_time s), then his counter starts.
static func slip_then_counter(d: D4Driver, p: D4Player) -> void:
	var c := func(k: String) -> float: return float(Config.value("d6_combo", k))
	var deg := float(Config.value("d7_switch_slip", "slip_degrees")) * (1.0 if randf() < 0.5 else -1.0)
	var time := float(Config.value("d7_switch_slip", "slip_time"))
	d._stop_tween()
	d.velocity = Vector3.ZERO
	d._set_state(D4Driver.State.REACT)
	d._state_length = INF
	d._face_player(1.0)
	d.set_meta("d7_slipping", true)
	AudioCues.play("dodge_wind")
	var r: Variant = d.rig.get("reach")
	var tw := d.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	d._tween = tw
	tw.tween_method(func(t: float) -> void:
		if r == null or not is_instance_valid(r):
			return
		var w := sin(PI * t)
		var a := deg * w
		r.side_lean = {"Spine": a * c.call("waist_share"), "Spine2": a * c.call("spine_share"), "Neck": a * c.call("neck_share"), "Head": a * c.call("head_share")}
		r.lean = {"Spine1": c.call("slip_duck") * w}, 0.0, 1.0, time)
	tw.tween_callback(func() -> void:
		if r != null and is_instance_valid(r):
			r.side_lean = {}
			r.lean = {}
		d.remove_meta("d7_slipping")
		if not d.out and d.can_defend() and is_instance_valid(p) and p.state != D4Player.State.DEFEATED:
			start(d, p)
		else:
			d._set_state(D4Driver.State.IDLE))
	print("[D7CounterBack] %s slipped Player 1's first strike after a switch; his counter follows (d7_counter_back.gd try_slip; [d7_switch_slip] chance)" % d.name)
