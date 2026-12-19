class_name D5Pulling
extends Node
## Bystanders dragging dead bodies away (GDD "Pulling"; designer changes:
## by the wrists, hands really meeting; then: only the dead).
##  - Only fighters put out for good (a driver after his finisher, a
##    hostile NPC out of health) are pulled. A driver who is only knocked
##    down is left to the drivers, who pick him up as in Draft 4.
##  - Every body is pulled: the nearest free bystander (an original NPC or a
##    replacement) runs over, swings the body round by the wrists (D5Drag)
##    and drags it all the way to the roadside (Draft 6): a free place on
##    the body line, [d5_pull] body_line_side metres from the road's centre
##    line on the fight's side, level with where the body was, at least
##    body_gap from other bodies left there. If no one is free, the body
##    waits for the next free bystander. The last driver is never pulled:
##    his finisher ends the fight (Draft 6).
##  - Hit by mistake: a strike of Player 1's that lands while a pulling
##    bystander is right in front of him hits the bystander too; an original
##    NPC then joins against Player 1 (D5Joins). Replacements just let go.
## Numbers: [d5_pull].

signal pull_started(npc: Node3D, driver: Node3D)
signal pull_ended(npc: Node3D, driver: Node3D)
signal npc_hit_by_mistake(npc: Node3D)
## Draft 6: the helper has reached the body and takes hold (the execution
## window closes).
signal grabbed(npc: Node3D, driver: Node3D)

enum Step { GOING, TURNING, DRAGGING }

var fight: D4Fight
var crowd: D5Crowd
## The running pulls: {npc, driver, step, dir, to, t, drag, start_yaw,
## clip}. Bodies still waiting for a bystander.
var waiting: Array = []
var _retry := 0.0
## Draft 6: where bodies have been (or are being) left at the roadside.
var drops: Array[Vector3] = []
var pulls: Array = []
## For tests.
var started := 0
var mistakes := 0
var aborted := 0
## Draft 6 (D5Execution): bodies whose helper walks in to arrive in a
## random [d6_execute] window seconds (the execution window), waiting while
## the finisher plays; and bodies being executed (the helper waits at them).
var timed := {}
var hold := {}
## For tests: helpers hit on their way in.
var stumbles := 0
## Draft 6 Milestone 4 (D6LegStrike): leg-struck enemies, down but not out.
## A helper drags each to the roadside, where he gets up and rejoins; one
## who gets up on his own first (no helper in time) is not pulled.
var leg_struck := {}


func watch(f: D4Fight, c: D5Crowd) -> void:
	fight = f
	crowd = c
	f.driver_out.connect(func(d: Node3D) -> void: _on_out(d))
	f.strike_landed.connect(func(_d: Node3D, _heavy: bool) -> void: _check_mistake())
	f.counter_landed.connect(func(_d: Node3D, _place: int) -> void: _check_mistake())
	f.strike_missed.connect(func() -> void: _check_mistake())  # Draft 6: a swing at a helper


func _f(key: String) -> float:
	return float(Config.value("d5_pull", key))


## Is `d` being pulled now?
func pulled(d: Node3D) -> bool:
	return pulls.any(func(e: Dictionary) -> bool: return e.driver == d)


func _on_out(d: Node3D) -> void:
	if not pull(d) and not waiting.has(d):
		waiting.append(d)


## Sends the nearest free bystander to drag the dead body `d` to the other
## bystanders. Returns false if he may not be pulled or nobody is free.
func pull(d: D4Driver) -> bool:
	if not _may_pull(d) or pulled(d) or not (d.rig is D5Rig):
		return false
	var best: D5Npc = null
	var best_d := INF
	for n: D5Npc in crowd.bystanders:
		if n.mind != D5Npc.Mind.STANDING and n.mind != D5Npc.Mind.WALKING:
			continue
		var dist := D4Player.flat_distance(n.global_position, d.global_position)
		if dist < best_d:
			best_d = dist
			best = n
	if best == null:
		return false
	var to := _drop_point(d)
	var dir := to - d.global_position
	dir.y = 0.0
	if dir.length() < 0.01:
		dir = d.global_transform.basis.z
	dir = dir.normalized()
	best.mind = D5Npc.Mind.PULLING
	waiting.erase(d)
	pulls.append({"npc": best, "driver": d, "step": Step.GOING, "dir": dir, "to": to,
			"t": 0.0, "drag": null, "start_yaw": 0.0, "clip": ""})
	started += 1
	if leg_struck.has(d):
		d._state_length = 1.0e9  # down until the drag ends (_end gets him up)
	pull_started.emit(best, d)
	return true


## A dead body: out for good. Not the last driver (his finisher ends the
## fight), and nothing once the fight is over.
func _may_pull(d: D4Driver) -> bool:
	if is_instance_valid(d) and leg_struck.has(d):
		# still lying (not getting up yet): pull him
		return not fight.over and not d.out and d.state == D4Driver.State.DOWN \
				and d.state_time < d._state_length - d._getup_len
	return is_instance_valid(d) and d.out and not fight.over \
			and (d.is_npc or fight.drivers_left() > 0)


## Where he drags it: the roadside place picked when the pull began.
func _goal_point(e: Dictionary) -> Vector3:
	return e.to


## Draft 6: a free place at the roadside for `d`'s body: on the body line
## (body_line_side metres from the road's centre line, on the fight's side),
## level with the body, then slid along the road until it is body_gap from
## every other body left there. Reserved at once.
func _drop_point(d: Node3D) -> Vector3:
	if bool(Config.value("d7_layout", "enabled")):
		return _d7_drop_point(d)
	var road := crowd.road_point
	var along := crowd.road_direction
	var away := along.cross(Vector3.UP)
	if away.dot(fight.player.global_position - road) < 0.0:
		away = -away
	var level := (d.global_position - road).dot(along)
	var gap := _f("body_gap")
	var best := Vector3.ZERO
	for i in 40:
		var shift := (float((i + 1) / 2) * gap) * (1.0 if i % 2 == 1 else -1.0)
		var at := road + along * (level + shift) + away * _f("body_line_side")
		at.y = 0.0
		if drops.all(func(o: Vector3) -> bool: return o.distance_to(at) >= gap):
			best = at
			break
	drops.append(best)
	return best


func _physics_process(delta: float) -> void:
	_retry -= delta
	if _retry <= 0.0 and not waiting.is_empty():
		_retry = 0.5
		for d: Node3D in waiting.duplicate():
			if not is_instance_valid(d) or (leg_struck.has(d) and not _may_pull(d)):
				if is_instance_valid(d):
					leg_struck.erase(d)  # got up on his own
				waiting.erase(d)
			else:
				pull(d)
	for e: Dictionary in pulls.duplicate():
		# (a helper who joined the fight is gone: check before typing him)
		if not is_instance_valid(e.npc) or not is_instance_valid(e.driver):
			_end(e)
			if is_instance_valid(e.driver) and e.driver.out and not waiting.has(e.driver):
				waiting.append(e.driver)  # someone else will take him
			continue
		var n: D5Npc = e.npc
		var d: D4Driver = e.driver
		if not is_instance_valid(n) or not is_instance_valid(d) or n.mind != D5Npc.Mind.PULLING:
			_end(e)
			if is_instance_valid(d) and d.out and not waiting.has(d):
				waiting.append(d)  # someone else will take him
			continue
		e.t += delta
		match e.step:
			Step.GOING:
				var grab: Vector3 = d.global_position + e.dir * _f("grab_distance")
				var dist := D4Player.flat_distance(n.global_position, grab)
				if e.get("stumble", 0.0) > 0.0:
					# Draft 6: hit on his way: he stumbles; his time stands still.
					e.stumble -= delta
					n.velocity = Vector3.ZERO
				elif timed.has(d) and (fight.finisher_running or float(e.get("left", 1.0)) > 0.0):
					# Draft 6 (the execution window): nothing until the finisher
					# is over; then he walks in to take hold only when a random
					# [d6_execute] window seconds are up (a farther helper walks
					# faster; one already close waits).
					if fight.finisher_running:
						_wait(n, d, delta)
					else:
						if not e.has("left"):
							var w: Array = Config.value("d6_execute", "window")
							e.left = randf_range(float(w[0]), float(w[1]))
							e.window = e.left
						e.left = maxf(float(e.left) - delta, 0.0)
						var speed := minf(maxf(dist - _f("grab_within") * 0.5, 0.0) / maxf(float(e.left), 0.1), float(Config.value("d6_execute", "helper_max_speed")))
						if speed < 0.15:
							_wait(n, d, delta)
						else:
							n._walk_to(grab, dist, delta, speed)
				elif dist <= _f("grab_within"):
					if hold.has(d):
						_wait(n, d, delta)  # Draft 6: waits out the execution
					else:
						_grab(e)
				elif timed.has(d):
					# Draft 6: his time is up but he isn't there yet: he walks on.
					n._walk_to(grab, dist, delta, float(Config.value("d6_execute", "helper_min_speed")))
				else:
					n._walk_to(grab, maxf(dist, float(Config.value("d5_crowd", "run_beyond")) + 1.0), delta)
			Step.TURNING:
				# He swings the body round so its head points the way they go.
				var k := clampf(e.t / _f("turn_time"), 0.0, 1.0)
				d.rotation.y = lerp_angle(e.start_yaw, atan2(e.dir.x, e.dir.z), k)
				if k >= 1.0:
					e.step = Step.DRAGGING
					e.t = 0.0
					(e.drag as D5Drag).moving = true
			Step.DRAGGING:
				# Steer gently towards the bystander (he may have moved).
				var want := _goal_point(e) - d.global_position
				want.y = 0.0
				if want.length() <= _f("goal_stop") or e.t > _f("give_up_after"):
					_end(e, true)
					continue
				var aim := atan2(want.x, want.z)
				d.rotation.y = rotate_toward(d.rotation.y, aim, _f("steer_rate") * delta)


func _grab(e: Dictionary) -> void:
	var n: D5Npc = e.npc
	var d: D4Driver = e.driver
	n.velocity = Vector3.ZERO
	n.rig.anim.speed_scale = 1.0
	d._stop_tween()
	e.step = Step.TURNING
	e.t = 0.0
	e.start_yaw = d.rotation.y
	e.clip = d.rig.anim.assigned_animation
	if e.clip == "":
		e.clip = "knockdown"
	var drag := D5Drag.new()
	add_child(drag)
	drag.speed = _f("body_drag_speed")
	drag.begin(n.rig, d.rig as D5Rig, n, d)
	e.drag = drag
	timed.erase(d)
	grabbed.emit(n, d)


## Lets go: the body lies as he fell (his last clip at its end), the
## bystander goes back to his spot.
func _end(e: Dictionary, arrived := false) -> void:
	pulls.erase(e)
	var n = e.npc if is_instance_valid(e.npc) else null  # (he may have joined: gone)
	var d = e.driver if is_instance_valid(e.driver) else null
	if e.drag:
		(e.drag as D5Drag).end()
		(e.drag as Node).queue_free()
		if is_instance_valid(d):
			d._play(e.clip, 1.0, maxf(d.rig.length_of(e.clip) - 0.02, 0.0))
	if is_instance_valid(n) and n.mind == D5Npc.Mind.PULLING:
		n.mind = D5Npc.Mind.WALKING
		crowd.respot(n)
	if d and leg_struck.has(d) and not d.out and d.state == D4Driver.State.DOWN:
		drops.erase(e.to)  # his place at the roadside is free again
		if arrived:
			# Draft 6: a leg-struck enemy left at the roadside gets up there
			# and rejoins.
			leg_struck.erase(d)
			d._state_length = d.state_time + d._getup_len
		else:
			# The drag was cut short: he stays down for the next helper (or
			# gets up on his own after [d6_taunt] retry_down_time).
			d._state_length = d.state_time + float(Config.value("d6_taunt", "retry_down_time")) + d._getup_len
			if not waiting.has(d):
				waiting.append(d)
	pull_ended.emit(n, d)


## A strike of Player 1's lands: a pulling (or, Draft 6, waiting) bystander
## right in front of him
## (within mistake_reach, in a mistake_cone half-angle) is hit too.
func _check_mistake() -> void:
	for e: Dictionary in pulls.duplicate():
		if e.step == Step.GOING:
			# Draft 6: the helper on his way stumbles [d6_execute] stumble
			# seconds (his walk-in clock stops, so the execution window grows
			# by that much). An original NPC also joins (D5Joins), which ends
			# this pull; a replacement only stumbles.
			if not is_instance_valid(e.npc):
				continue
			var w: D5Npc = e.npc
			if e.get("stumble", 0.0) > 0.0 or not _in_front(w):
				continue
			mistakes += 1
			stumbles += 1
			e.stumble = float(Config.value("d6_execute", "stumble"))
			w.velocity = Vector3.ZERO
			w.rig.anim.speed_scale = 1.0
			w.rig.play("hit_body")
			if w.original:
				npc_hit_by_mistake.emit(w)
			continue
		if not is_instance_valid(e.npc):
			continue
		var n: D5Npc = e.npc
		if not _in_front(n):
			continue
		mistakes += 1
		_end(e)
		n.rig.play("hit_head")
		npc_hit_by_mistake.emit(n)
	# Draft 6: a waiting bystander hit by a stray blow. An original NPC joins
	# against Player 1 (D5Joins); a replacement only flinches.
	for n: D5Npc in crowd.bystanders.duplicate():
		if (n.mind != D5Npc.Mind.STANDING and n.mind != D5Npc.Mind.WALKING) or not _in_front(n):
			continue
		mistakes += 1
		n.flinch()
		if n.original:
			npc_hit_by_mistake.emit(n)


## Is `n` right in front of Player 1: within mistake_reach, inside
## mistake_cone degrees either side of where he faces?
func _in_front(n: Node3D) -> bool:
	var p := fight.player
	var fwd := -p.global_transform.basis.z
	fwd.y = 0.0
	var to := n.global_position - p.global_position
	to.y = 0.0
	if to.length() > _f("mistake_reach"):
		return false
	return to.length() < 0.01 or fwd.normalized().dot(to.normalized()) >= cos(deg_to_rad(_f("mistake_cone")))




## Draft 6: he stands by, facing the body.
func _wait(n: D5Npc, d: Node3D, delta: float) -> void:
	n.velocity = Vector3.ZERO
	n._face(d.global_position - n.global_position, delta * 4.0)
	if n.rig.current() != "idle":
		n.rig.anim.speed_scale = 1.0
		n.rig.play("idle")


## Draft 7 designer change ([d7_layout]): a place for `d`'s body on the ring
## body_radius metres round the fight's centre: the point nearest the body,
## then stepping round the ring (body_gap at a time, either way) until it is
## body_gap from every other body and off the road (road_clear). Reserved.
func _d7_drop_point(d: Node3D) -> Vector3:
	var centre: Vector3 = crowd.fight_centre
	var radius := float(Config.value("d7_layout", "body_radius"))
	var gap := _f("body_gap")
	var away := crowd.road_direction.cross(Vector3.UP)
	if away.dot(centre - crowd.road_point) < 0.0:
		away = -away
	var from := d.global_position - centre
	var start := atan2(from.z, from.x)
	var step := gap / radius
	var best := centre + Vector3(cos(start), 0.0, sin(start)) * radius
	for i in 120:
		var turn := float((i + 1) / 2) * step * (1.0 if i % 2 == 1 else -1.0)
		var at := centre + Vector3(cos(start + turn), 0.0, sin(start + turn)) * radius
		if (at - crowd.road_point).dot(away) < float(Config.value("d7_layout", "road_clear")):
			continue
		if drops.all(func(o: Vector3) -> bool: return o.distance_to(at) >= gap):
			best = at
			break
	best.y = 0.0
	drops.append(best)
	return best
