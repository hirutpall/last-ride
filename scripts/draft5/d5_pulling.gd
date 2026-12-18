class_name D5Pulling
extends Node
## Bystanders dragging dead bodies away (GDD "Pulling"; designer changes:
## by the wrists, hands really meeting; then: only the dead).
##  - Only fighters put out for good (a driver after his finisher, a
##    hostile NPC out of health) are pulled. A driver who is only knocked
##    down is left to the drivers, who pick him up as in Draft 4.
##  - Every body is pulled: the nearest free bystander (an original NPC or a
##    replacement) runs over, swings the body round by the wrists (D5Drag)
##    and drags it all the way to where the other bystanders stand (the
##    nearest other bystander), at body_drag_speed. If no one is free, the
##    body waits for the next free bystander.
##  - Hit by mistake: a strike of Player 1's that lands while a pulling
##    bystander is right in front of him hits the bystander too; an original
##    NPC then joins against Player 1 (D5Joins). Replacements just let go.
## Numbers: [d5_pull].

signal pull_started(npc: Node3D, driver: Node3D)
signal pull_ended(npc: Node3D, driver: Node3D)
signal npc_hit_by_mistake(npc: Node3D)

enum Step { GOING, TURNING, DRAGGING }

var fight: D4Fight
var crowd: D5Crowd
## The running pulls: {npc, driver, step, dir, to_node, t, drag, start_yaw,
## clip}. Bodies still waiting for a bystander.
var waiting: Array = []
var _retry := 0.0
var pulls: Array = []
## For tests.
var started := 0
var mistakes := 0
var aborted := 0


func watch(f: D4Fight, c: D5Crowd) -> void:
	fight = f
	crowd = c
	f.driver_out.connect(func(d: Node3D) -> void: _on_out(d))
	f.strike_landed.connect(func(_d: Node3D, _heavy: bool) -> void: _check_mistake())
	f.counter_landed.connect(func(_d: Node3D, _place: int) -> void: _check_mistake())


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
	var to := _nearest_other(d.global_position, best)
	var dir := (to.global_position if to else _ring_point(d)) - d.global_position
	dir.y = 0.0
	if dir.length() < 0.01:
		dir = d.global_transform.basis.z
	dir = dir.normalized()
	best.mind = D5Npc.Mind.PULLING
	waiting.erase(d)
	pulls.append({"npc": best, "driver": d, "step": Step.GOING, "dir": dir, "to_node": to,
			"t": 0.0, "drag": null, "start_yaw": 0.0, "clip": ""})
	started += 1
	pull_started.emit(best, d)
	return true


## A dead body: out for good.
func _may_pull(d: D4Driver) -> bool:
	return is_instance_valid(d) and d.out


## Where he drags it now: the bystander he is taking it to, or (none) the
## bystanders' ring.
func _goal_point(e: Dictionary) -> Vector3:
	var to = e.to_node
	if is_instance_valid(to) and crowd.bystanders.has(to):
		return Vector3(to.global_position.x, 0.0, to.global_position.z)
	return _ring_point(e.driver)


func _ring_point(d: Node3D) -> Vector3:
	var out := d.global_position - fight.player.global_position
	out.y = 0.0
	if out.length() < 0.01:
		out = Vector3.FORWARD
	return fight.player.global_position + out.normalized() * float(Config.value("d5_crowd", "stand_distance"))


func _nearest_other(at: Vector3, puller: D5Npc) -> D5Npc:
	var best: D5Npc = null
	for n: D5Npc in crowd.bystanders:
		if n != puller and n.mind != D5Npc.Mind.PULLING and (best == null or D4Player.flat_distance(n.global_position, at) < D4Player.flat_distance(best.global_position, at)):
			best = n
	return best


func _physics_process(delta: float) -> void:
	_retry -= delta
	if _retry <= 0.0 and not waiting.is_empty():
		_retry = 0.5
		for d: Node3D in waiting.duplicate():
			if not is_instance_valid(d):
				waiting.erase(d)
			else:
				pull(d)
	for e: Dictionary in pulls.duplicate():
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
				if dist <= _f("grab_within"):
					_grab(e)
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
					_end(e)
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


## Lets go: the body lies as he fell (his last clip at its end), the
## bystander goes back to his spot.
func _end(e: Dictionary) -> void:
	pulls.erase(e)
	var n: D5Npc = e.npc
	var d: D4Driver = e.driver
	if e.drag:
		(e.drag as D5Drag).end()
		(e.drag as Node).queue_free()
		if is_instance_valid(d):
			d._play(e.clip, 1.0, maxf(d.rig.length_of(e.clip) - 0.02, 0.0))
	if is_instance_valid(n) and n.mind == D5Npc.Mind.PULLING:
		n.mind = D5Npc.Mind.WALKING
		crowd.respot(n)
	pull_ended.emit(n, d)


## A strike of Player 1's lands: a pulling bystander right in front of him
## (within mistake_reach, in a mistake_cone half-angle) is hit too.
func _check_mistake() -> void:
	var p := fight.player
	var fwd := -p.global_transform.basis.z
	fwd.y = 0.0
	for e: Dictionary in pulls.duplicate():
		if e.step == Step.GOING:
			continue
		var n: D5Npc = e.npc
		var to := n.global_position - p.global_position
		to.y = 0.0
		if to.length() > _f("mistake_reach") or (to.length() > 0.01 and fwd.normalized().dot(to.normalized()) < cos(deg_to_rad(_f("mistake_cone")))):
			continue
		mistakes += 1
		_end(e)
		n.rig.play("hit_head")
		npc_hit_by_mistake.emit(n)


