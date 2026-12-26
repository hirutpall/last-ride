class_name D5Ally
extends CharacterBody3D
## An allied NPC (GDD "How NPCs join Player 1's side"): fights the drivers
## with a soft blue glow, for as long as his health lasts.
##  - He picks the nearest standing driver, walks up to him and punches
##    (the light punch) every [d5_npc] ally_punch_every seconds. A blow that
##    lands is a strike on the driver (it counts towards his knockdowns).
##  - Drivers attack him now and then (D5Brain: ally_target_share of their
##    attacks); each blow that lands takes one of his ally_hits.
##  - Out of health: he falls and stays down.
## Numbers: [d5_npc].

signal knocked_out(ally: D5Ally)
## Milestone 10: a driver's blow lands on him (not the last one).
signal hit(ally: D5Ally)

enum Mind { CHASING, PUNCHING, HIT, OUT }

var fight: D4Fight
var rig: D4Rig  # (a D5Rig; Draft 20: a friend in his own body)
var look := 0
var letter := ""
var mind := Mind.CHASING
var target: D4Driver
var hits_taken := 0
## For tests.
var punches := 0
var punches_landed := 0
var out := false

var _t := 0.0
var _since_punch := 99.0
var _blow_done := false


func setup(f: D4Fight, npc_letter: String, npc_look: int) -> void:
	fight = f
	letter = npc_letter
	look = npc_look
	var body := D5Rig.new()
	body.setup_npc(look)
	rig = body
	add_child(rig)
	collision_layer = 0
	collision_mask = 0
	D28Solid.person(self, D28Solid.FRIENDS)
	rig.play("fight_idle")


func _f(key: String) -> float:
	return float(Config.value("d5_npc", key))


func is_out() -> bool:
	return out


## A driver's blow lands on him (D4Driver, when the brain sent him at this
## ally). Returns true if it hit.
func take_hit(from: Node3D, _damage := 0.0) -> bool:
	if out:
		return false
	hits_taken += 1
	if fight:
		fight.body_hit.emit(self, from, "jab", false, 0.0)  # Draft 6: the blood (D6Blood)
	_face(from.global_position - global_position, 1.0)
	if hits_taken >= int(_f("ally_hits")):
		out = true
		mind = Mind.OUT
		collision_layer = 0  # (he lies there)
		velocity = Vector3.ZERO
		rig.anim.speed_scale = 1.0
		rig.play("knockdown")
		D19Ragdoll.fall(rig, self, (global_position - from.global_position).normalized() * D19Ragdoll._f("push_hit") if D19Ragdoll.on() else Vector3.ZERO, 0.12)
		knocked_out.emit(self)
		return true
	hit.emit(self)
	mind = Mind.HIT
	_t = 0.0
	rig.anim.speed_scale = 1.0
	rig.play("hit_head")
	return true


func _physics_process(delta: float) -> void:
	if fight == null or out:
		return
	_t += delta
	_since_punch += delta
	if fleeing:
		var away := global_position - fight.player.global_position
		away.y = 0.0
		if away.length() < 0.01:
			away = Vector3.FORWARD
		var speed := float(Config.value("d5_npc", "flee_speed"))
		var dir := away.normalized()
		if fight.nav:  # round the parked autos
			var s: Vector3 = fight.nav.steer(global_position, global_position + dir * 8.0)
			if s != Vector3.ZERO:
				dir = s
		velocity = dir * speed
		move_and_slide()
		global_position.y = 0.0
		_face(dir, 1.0)
		if rig.current() != "run":
			rig.play("run")
		rig.anim.speed_scale = speed / float(Config.value("d4_brain", "clip_speed"))
		if global_position.distance_to(_flee_from) >= float(Config.value("d5_npc", "flee_distance")):
			visible = false
			process_mode = Node.PROCESS_MODE_DISABLED
		return
	if fight.over or fight.finisher_running or stood_down:
		velocity = Vector3.ZERO
		if rig.current() != "fight_idle" and mind != Mind.HIT:
			rig.play("fight_idle")
		return
	match mind:
		Mind.HIT:
			if _t >= _f("ally_hit_stun"):
				mind = Mind.CHASING
		Mind.CHASING:
			if not _target_ok():
				target = _pick()
			if target == null:
				_idle()
				return
			var to := target.global_position - global_position
			to.y = 0.0
			var reach := _f("ally_reach")
			if to.length() <= reach and _since_punch >= _f("ally_punch_every"):
				_punch()
			elif to.length() > reach - 0.15:
				_walk(to, delta)
			else:
				_idle()
				_face(to, delta * 6.0)
		Mind.PUNCHING:
			velocity = Vector3.ZERO
			if _target_ok():
				_face(target.global_position - global_position, delta * 8.0)
			var windup := _f("ally_windup")
			if not _blow_done and _t >= windup:
				_blow_done = true
				if _target_ok() and D4Player.flat_distance(target.global_position, global_position) <= _f("ally_reach") + 0.2:
					target.take_strike(self, "jab", false)
					punches_landed += 1
			if _t >= windup + _f("ally_recover"):
				mind = Mind.CHASING
	global_position.y = 0.0


func _target_ok() -> bool:
	return target != null and is_instance_valid(target) and target.can_be_hit() and not target.is_npc


## The nearest driver he can hit (not a hostile NPC: allies fight drivers).
func _pick() -> D4Driver:
	var best: D4Driver = null
	var best_d := INF
	for d: D4Driver in fight.drivers:
		if d.is_npc or not d.can_be_hit() or d.state == D4Driver.State.DOWN:
			continue
		var dist := D4Player.flat_distance(d.global_position, global_position)
		if dist < best_d:
			best_d = dist
			best = d
	return best


func _punch() -> void:
	mind = Mind.PUNCHING
	_t = 0.0
	_blow_done = false
	_since_punch = 0.0
	punches += 1
	velocity = Vector3.ZERO
	rig.anim.speed_scale = 1.0
	rig.play("driver_punch", D4Animations.hit_time("driver_punch") / _f("ally_windup"), 0.0)


func _walk(to: Vector3, delta: float) -> void:
	var dir := to.normalized()
	if fight.nav:
		var s := fight.nav.steer(global_position, target.global_position)
		if s != Vector3.ZERO:
			dir = s
	velocity = dir * _f("ally_speed")
	move_and_slide()
	_face(dir, delta * 8.0)
	if rig.current() != "run":
		rig.play("run")
	rig.anim.speed_scale = _f("ally_speed") / float(Config.value("d4_brain", "clip_speed"))


func _idle() -> void:
	velocity = Vector3.ZERO
	if rig.current() != "fight_idle":
		rig.anim.speed_scale = 1.0
		rig.play("fight_idle")


func _face(dir: Vector3, weight: float) -> void:
	dir.y = 0.0
	if dir.length() < 0.01:
		return
	rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), clampf(weight, 0.0, 1.0))


## Draft 6: the fight is ending (the last driver is out): he stops.
var stood_down := false


func stand_down() -> void:
	stood_down = true


## Draft 6 (designer change): the last driver is finished: he runs away
## from Player 1 and is gone once he is [d5_npc] flee_distance out.
var fleeing := false
var _flee_from := Vector3.ZERO


func flee() -> void:
	if out or fleeing:
		return
	fleeing = true
	stood_down = true
	_flee_from = global_position
