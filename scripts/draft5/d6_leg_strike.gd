class_name D6LegStrike
extends Node
## Draft 6 Milestone 4: the power-up taunt's leg strike (GDD "Rewards").
## A taunt charged by an execution (D5Taunt.charged) plays as usual (the
## stun, then the reckless effect); when its animation ends (power_strike)
## Player 1 kicks the enemy with the red glow (D5Glow.target: the one his
## next attack would go at; failing that, the nearest enemy standing).
##  - He glides to kicking distance and plays strike_front_kick (the
##    EXECUTE state: nothing hits him, no buttons) while the enemy is held
##    still (stunned).
##  - At the kick: blood from the enemy's leg ([d6_execute] gore), a crack,
##    and he falls (knock_down). It counts one strike: towards a driver's
##    next knockdown, or one of a hostile NPC's health (out if that was his
##    last: then he is a dead body as usual).
##  - Down, no driver picks him up. D5Pulling (leg_struck) sends the nearest
##    free bystander to drag him to the roadside, where he gets up and
##    rejoins. If nobody comes he gets up on his own after [d6_taunt]
##    leg_down_time seconds.
## Designer change: he kicks TWO enemies, alternating legs: the first (red
## glow) with the right leg (strike_front_kick), then, second_after s after
## that blow, the next enemy (within second_range m) with the left
## (strike_roundhouse, cut in second_windup s before its blow). Both get
## the same kick (blood, crack, flight, one strike, dragged away), but the
## second gets up earlier: down second_down_time s instead of leg_down_time
## when no bystander has come for him.
## Numbers: [d6_taunt]. Signal `struck` for the audio and tests.

signal struck(enemy: Node3D)
## Draft 7: a power-up kick finished the last driver (D7Blur: the biggest ring).
signal finisher_kick(enemy: Node3D)
## Designer change: he has landed after the flight (see _launch).
signal landed(enemy: Node3D)

var fight: D4Fight
var taunt: D5Taunt
var glow: D5Glow
var pulling: D5Pulling
var execution: D5Execution
## The enemy being kicked now (null: none).
var victim: D4Driver = null
## For tests.
var strikes := 0
var _t := 0.0
var _hit_done := false
## Designer change: two kicks, alternating legs ([d6_taunt] kicks: right,
## then left). The kick in progress (1 or 2), its clip and hit moment, the
## first victim, and when the second kick starts (-1: not due).
var _kick_no := 0
var _clip := ""
var _hit_at := 0.0
var _first: D4Driver = null
var _second_at := -1.0
## For tests: who took each kick of the last power-up (in order).
var kicked: Array = []


func watch(f: D4Fight, t: D5Taunt, g: D5Glow, p: D5Pulling, e: D5Execution) -> void:
	fight = f
	taunt = t
	glow = g
	pulling = p
	execution = e
	t.power_strike.connect(start)
	# Each execution: the taunt refund, or its charge (D5Taunt.on_execution).
	e.executed.connect(func(_d: Node3D) -> void: t.on_execution())


func _f(key: String) -> float:
	return float(Config.value("d6_taunt", key))


## The enemy to kick: the red-glow one if he is standing, else the nearest.
func pick(exclude: Node3D = null) -> D4Driver:
	var ok := func(d) -> bool:
		return d is D4Driver and is_instance_valid(d) and not d.out \
				and (d.state != D4Driver.State.DOWN or _last_to_finish(d)) and not d.get("fleeing") and d != exclude and not kicked.has(d)
	if glow and ok.call(glow.target):
		return glow.target
	var best: D4Driver = null
	var best_d := INF
	for d in fight.drivers:
		if ok.call(d):
			var dist := D4Player.flat_distance(d.global_position, fight.player.global_position)
			if dist < best_d:
				best_d = dist
				best = d
	return best


## The charged taunt's animation is over: the kick (at `forced` if given:
## tests and debugging; else the red-glow target).
func start(forced: D4Driver = null) -> void:
	var roof := D20Taunt.of(fight)
	if forced == null and roof and roof.circle():
		return  # Draft 20: the machete goes round instead
	var d := forced if forced and is_instance_valid(forced) and not forced.out else pick()
	# Draft 7 fix: the target he had when he pressed the power-up taunt, even
	# if he went off screen since (the red glow follows the camera)
	var locked: Variant = taunt.get("power_target") if taunt else null
	if forced == null and locked is D4Driver and is_instance_valid(locked) and not locked.out \
			and (locked.state != D4Driver.State.DOWN or _last_to_finish(locked)) and not locked.get("fleeing"):
		d = locked
		print("[D6LegStrike] first kick: the target at the power-up press, %s (d6_leg_strike.gd start; D7Taunt.power_target)" % d.name)
	if taunt and taunt.get("power_target") != null:
		taunt.set("power_target", null)
	if d == null or fight.over or fight.player.state != D4Player.State.FREE:
		return
	kicked.clear()
	_first = d
	_begin(d, 1)


## Kick number `no` at `d`: the first with the right leg (front kick),
## the second with the left (roundhouse), cut in second_windup seconds
## before its blow so it follows quickly.
func _begin(d: D4Driver, no: int) -> void:
	var p := fight.player
	var clips := _kicks()
	var clip := String(clips[mini(no, clips.size()) - 1])
	if no > 1 and p.state == D4Player.State.EXECUTE:
		p._finish()  # the first kick's follow-through is cut
	if p.start_execute(clip) <= 0.0:
		return
	var hit := D4Animations.hit_time(clip)
	var from := 0.0
	if no > 1:
		from = maxf(hit - _f("second_windup"), 0.0)
		p.rig.play(clip, 1.0, from)
		p._execute_length -= from
	if p.contact:
		p.contact.start(clip, d, hit - from)
	_kick_no = no
	_clip = clip
	_hit_at = hit - from
	_second_at = -1.0
	victim = d
	_t = 0.0
	_hit_done = false
	d.stun(true)  # held still for the kick
	if d.mind == D4Driver.Mind.ATTACKING:
		d._set_mind(D4Driver.Mind.RETREATING)
	var to := d.global_position - p.global_position
	to.y = 0.0
	if to.length() < 0.05:
		to = -p.global_transform.basis.z
	p._face(to)
	var stand: Vector3 = d.global_position - to.normalized() * p._stop_distance(clip)
	stand.y = 0.0
	p._tween = p.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	p._tween.tween_property(p, "global_position", stand, _f("glide_time")) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Draft 20: with a stick in his hands it is the stick, against the chest.
func _kicks() -> Array:
	var roof := D20Taunt.of(fight)
	var own: Array = roof.kicks() if roof else []
	return Config.value("d6_taunt", "kicks") if own.is_empty() else own


## The second victim: the enemy the first kick didn't hit (red glow first,
## else the nearest), within second_range metres of Player 1.
func _second_target() -> D4Driver:
	var d := pick(_first)
	if d and D4Player.flat_distance(d.global_position, fight.player.global_position) <= _f("second_range"):
		return d
	# Draft 7 fix: the red-glow one is out of range: the nearest other
	# standing enemy within second_range (pick() alone stopped the kicks).
	var best: D4Driver = null
	var best_d := _f("second_range")
	for x in fight.drivers:
		if x is D4Driver and is_instance_valid(x) and not x.out and x.state != D4Driver.State.DOWN \
				and not x.get("fleeing") and x != _first and not kicked.has(x):
			var dist := D4Player.flat_distance(x.global_position, fight.player.global_position)
			if dist <= best_d:
				best_d = dist
				best = x
	return best


func _physics_process(delta: float) -> void:
	for e: Dictionary in flights.duplicate():
		if _fly_step(e, delta):
			flights.erase(e)
			_landed(e.who)
	if victim == null:
		return
	_t += delta
	if not _hit_done and _t >= _hit_at:
		_hit_done = true
		_kick(victim)
		if _kick_no < _kicks().size():  # Draft 7: one kick per entry in [d6_taunt] kicks
			_second_at = _t + _f("second_after")
	if _kick_no >= 1 and _second_at >= 0.0 and _t >= _second_at:
		_second_at = -1.0
		var d2 := _second_target()
		print("[D6LegStrike] kick %d done; next: %s (d6_leg_strike.gd _physics_process; [d6_taunt] kicks, second_range)" % [_kick_no, d2.name if d2 else "nobody in range"])
		if d2:
			_begin(d2, _kick_no + 1)
			return
	if fight.player.state != D4Player.State.EXECUTE:
		victim = null


func _kick(d: D4Driver) -> void:
	if not is_instance_valid(d) or d.out:
		return
	if _last_to_finish(d) and bool(Config.value("d7_power", "finisher_kick")):
		_finisher_kick(d)  # Draft 7: the last driver, finisher due: this kick finishes him
		return
	strikes += 1
	kicked.append(d)
	d.stun(false)
	var roof := D20Taunt.of(fight)
	var with_stick := roof != null and not roof.kicks().is_empty()
	if roof:
		roof.power_blow(d)
	if with_stick:
		roof.chest_blow(d)
	if GoreSettings.blood_on() and execution:
		var knee: Node3D = d.rig.joints.get("chest" if with_stick else "l_knee")
		execution._blood(knee.global_position if knee else d.global_position + Vector3.UP * 0.5,
				_f("blood_pool"), int(_f("blood_drops")))
	if fight.player.view is D4Camera:
		(fight.player.view as D4Camera).shake(_f("shake"))
	struck.emit(d)
	if d is D20Boss:  # Draft 20 step 6: a part of his health, and he flies
		d.power_kick(fight.player)
		_launch(d)
		return
	# One strike: towards his knockdown, or one of an NPC's health.
	d.strikes_taken += 1
	if d.is_npc:
		if d.strikes_taken >= int(Config.value("d5_npc", "hostile_strikes")):
			d.put_out()
			_launch(d)  # (dead: he flies, then is dragged off as a body)
			return
	elif d.knockdowns < d._needed.size():
		d.count += 1
		if d.count >= d.needed_now():
			d.count = 0
			d.d7_extra = 0
			d.knockdowns += 1
			d.rig.injury = d.knockdowns
	if d.calling_backup if "calling_backup" in d else false:
		d._end_backup_call(false)
	# the second kick's enemy gets up earlier (second_down_time)
	d.knock_down(_f("leg_down_time" if _kick_no < 2 else "second_down_time") + float(Config.value("d4_knockdown", "getup_time")))
	d._help_refused = true  # no driver picks him up: a bystander drags him
	pulling.leg_struck[d] = true
	_launch(d)  # the bystander is sent once he lands


# --- Designer change: the kick sends him flying ------------------------------
# He flies fly_distance metres straight away from Player 1 over fly_time
# seconds, his body lifted up to fly_height metres at mid-flight (a sine
# arc), falling (the knockdown clip) as he goes. Each physics frame:
#  - solid things (autos, walls, shops, drivers and hostile NPCs, which are
#    physics bodies on layer 1): a sphere of contact_radius at chest height
#    is cast along the step (PhysicsDirectSpaceState3D.cast_motion). If it
#    meets one he stops at the contact point, bounces back bounce metres off
#    a surface, and drops to the ground (drop_time).
#  - bystanders and allies (no physics bodies): any within body_contact
#    metres of his new position, ahead of him, is met the same way.
#  - whoever he meets (a driver, NPC, bystander or ally standing) staggers:
#    a hit reaction, shoved push metres along the flight.
# Then he lies where he landed; a bystander is sent to drag him (a dead NPC
# is already being dragged as a body). Numbers: [d6_taunt] fly_*.

## The flights in progress: {who, dir, t, lift, hit, drop_t, from_lift}.
var flights: Array = []
## For tests: what each flight met ("" none, "surface", or the name).
var last_contact := ""


func _launch(d: D4Driver) -> void:
	var dir := d.global_position - fight.player.global_position
	dir.y = 0.0
	if dir.length() < 0.05:
		dir = -fight.player.global_transform.basis.z
	d._stop_tween()
	d._face(-dir)  # faces Player 1 as he flies back
	last_contact = ""
	# Draft 19 M9: the same flight, but his body is loose (D19Ragdoll); it meets walls itself.
	var fly := _f("fly_time")
	var loose := D19Ragdoll.fall(d.rig, d, dir.normalized() * _f("fly_distance") / fly * 0.85 + Vector3.UP * 4.9 * fly, 0.02, NAN, _f("fly_spin"))
	if loose:
		d.rig.ragdoll.gets_up = not d.out
	flights.append({"who": d, "dir": dir.normalized(), "t": 0.0, "hit": false, "drop_t": 0.0, "from_lift": 0.0, "loose": loose})


func _fly_step(e: Dictionary, delta: float) -> bool:
	var d: D4Driver = e.who
	if not is_instance_valid(d):
		return true
	if e.get("loose", false):
		e.t += delta
		if not e.hit:
			for o in _soft_bodies() + get_tree().get_nodes_in_group("d19_people"):
				if o == d or not is_instance_valid(o):
					continue
				var gap: Vector3 = o.global_position - d.global_position
				gap.y = 0.0
				if gap.length() < _f("body_contact") and gap.dot(e.dir) > 0.0:
					e.hit = true
					last_contact = (o as Node).name
					_stagger(o as Node3D, e.dir)
					break
		return d.rig.ragdoll.state in ["", "rest", "back"] or float(e.t) > 1.6
	var fly_time := _f("fly_time")
	if e.hit:
		# met something: drop to the ground from where he was
		e.drop_t += delta
		var k := clampf(e.drop_t / maxf(_f("drop_time"), 0.01), 0.0, 1.0)
		d.rig.position.y = lerpf(float(e.from_lift), 0.0, k * k)
		return k >= 1.0
	e.t += delta
	var k := clampf(float(e.t) / fly_time, 0.0, 1.0)
	d.rig.position.y = sin(PI * k) * _f("fly_height")
	var step: Vector3 = e.dir * (_f("fly_distance") / fly_time) * delta
	# solid things on the way (autos, walls, shops, drivers)
	var space := d.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = _f("contact_radius")
	q.shape = ball
	q.transform = Transform3D(Basis(), d.global_position + Vector3.UP * (0.9 + d.rig.position.y))
	q.motion = step
	q.collision_mask = 1
	q.exclude = [d.get_rid(), fight.player.get_rid()]
	var safe := space.cast_motion(q)
	if safe.size() == 2 and safe[0] < 1.0:
		d.global_position += step * float(safe[0])
		q.transform.origin += step * float(safe[1])
		var info := space.get_rest_info(q)
		var other: Object = instance_from_id(int(info.get("collider_id", 0))) if info.has("collider_id") else null
		_meet(e, other)
		return false
	d.global_position += step
	# bystanders and allies (no physics bodies) on the way
	for o in _soft_bodies():
		if o == d or not is_instance_valid(o):
			continue
		var to: Vector3 = o.global_position - d.global_position
		to.y = 0.0
		if to.length() < _f("body_contact") and to.dot(e.dir) > 0.0:
			_meet(e, o)
			return false
	return k >= 1.0


## Bystanders and allies: they have no physics bodies.
func _soft_bodies() -> Array:
	var out: Array = []
	if pulling and pulling.crowd:
		out.append_array(pulling.crowd.bystanders)
	var joins := get_parent().get("joins") as D5Joins
	if joins:
		out.append_array(joins.allies_fighting())
	return out


## He meets `other` (a body, or a surface if not a character): he stops,
## bounces back off a surface, and drops; a character staggers.
func _meet(e: Dictionary, other: Object) -> void:
	var d: D4Driver = e.who
	e.hit = true
	e.from_lift = d.rig.position.y
	var person := other is D4Driver or other is D5Npc or other is D5Ally
	last_contact = (other as Node).name if person else "surface"
	if not person:
		var back: Vector3 = d.global_position - e.dir * _f("bounce")
		d._tween = d.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		d._tween.tween_property(d, "global_position", back, _f("drop_time")).set_ease(Tween.EASE_OUT)
		return
	_stagger(other as Node3D, e.dir)


## Knocked by the flying body: a hit reaction and a shove along the flight.
func _stagger(o: Node3D, dir: Vector3) -> void:
	var to: Vector3 = o.global_position + dir * _f("push")
	to.y = 0.0
	if o is D4Driver:
		var dr := o as D4Driver
		if dr.out or dr.state == D4Driver.State.DOWN or dr == victim:
			return  # Draft 7 fix: not the one being kicked now (the kick would miss)
		dr._stop_tween()
		if dr.state == D4Driver.State.IDLE or dr.state == D4Driver.State.REACT or dr.state == D4Driver.State.SWING:
			dr._play("hit_heavy", 1.0, 0.0)
			dr._set_state(D4Driver.State.REACT)
			dr._state_length = dr.rig.length_of("hit_heavy")
		dr._tween = dr.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		dr._tween.tween_property(dr, "global_position", to, _f("push_time")).set_ease(Tween.EASE_OUT)
	else:
		if o is D5Npc:
			(o as D5Npc).flinch()
		elif o.get("rig"):
			o.rig.play("hit_body")
		var tw := o.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		tw.tween_property(o, "global_position", to, _f("push_time")).set_ease(Tween.EASE_OUT)


## Landed: lying where he fell; a bystander is sent for him.
func _landed(d: D4Driver) -> void:
	if not is_instance_valid(d):
		return
	d.rig.position.y = 0.0
	landed.emit(d)
	if d.out or not pulling.leg_struck.has(d):
		return
	if not pulling.pull(d) and not pulling.waiting.has(d):
		pulling.waiting.append(d)


# --- Draft 7 designer change: the power-up kick as the finisher -------------

## The last driver, due his finisher (D4Driver.finisher_open: up after his
## last knockdown, or lying down after it).
func _last_to_finish(d: Node3D) -> bool:
	return d is D4Driver and not d.is_npc and is_instance_valid(d) and not d.out \
			and fight.is_last(d) and d.finisher_open()


## [d7_power] finisher_kick: the kick counts as the finisher: he is out for
## good (take_finisher), flies, the finisher's slow motion holds for
## finisher_hold real seconds, then it ends as a finisher does (others
## recover, Player 1 gets [d4_finisher] heal, the fight's end follows).
func _finisher_kick(d: D4Driver) -> void:
	var p := fight.player
	strikes += 1
	kicked.append(d)
	d.stun(false)
	if GoreSettings.blood_on() and execution:
		var knee: Node3D = d.rig.joints.get("l_knee")
		execution._blood(knee.global_position if knee else d.global_position + Vector3.UP * 0.5,
				_f("blood_pool"), int(_f("blood_drops")))
	if p.view is D4Camera:
		(p.view as D4Camera).shake(float(Config.value("d7_power", "finisher_shake")))
	fight.start_finisher(d)
	d.take_finisher(p)
	fight.finisher_landed.emit(d)
	finisher_kick.emit(d)
	_launch(d)
	print("[D6LegStrike] power-up kick finished %s, the last driver (d6_leg_strike.gd _finisher_kick; [d7_power] finisher_kick)" % d.name)
	get_tree().create_timer(float(Config.value("d7_power", "finisher_hold")), true, false, true).timeout.connect(func() -> void:
		if fight.finisher_running and fight.finisher_target == d:
			fight.end_finisher()
			p.stats.finishers += 1
			var heal := float(Config.value("d4_finisher", "heal"))
			p.stats.healed += minf(heal, p.max_health - p.health)
			p.set_health(minf(p.health + heal, p.max_health)))
