class_name D5Execution
extends Node
## Draft 6 Milestone 3: the execution move (GDD "Execution move").
##  1. The window: a driver who faces the finisher (not the last driver: his
##     finisher ends the fight) can be executed. When the finisher ends, an
##     EXECUTE prompt shows over his body and the EXECUTE button appears
##     (G on the keyboard; it was R, which also restarts the game). At the same moment the nearest free bystander
##     walks in to drag him away, arriving in a random [d6_execute] window
##     seconds (D5Pulling "timed": a farther helper walks faster). The
##     window closes when the helper takes hold. Hitting the helper on his
##     way makes him stumble for stumble seconds, adding that much to the
##     window (an original NPC also joins, as any hit NPC).
##  2. The move: Player 1 glides to stand foot_forward metres beside the
##     head (the side clear of the helper: _stand_point), facing it, and
##     stomps (the "execute" clip, [d6_clips]). It can't
##     be countered or interrupted (D4Player.State.EXECUTE: nothing hits
##     him). A helper who arrives meanwhile waits until it ends.
##  3. At the stomp's hit: blood bursts and pools and the head disappears
##     (only if [d6_execute] gore is on); a small camera shake. The camera
##     pushes in on the two for the whole move (D4Camera.close_up).
##  4. The shock: from the start of the move every other enemy standing
##     stops (no driver or NPC attacks; the brain holds its waves; allies
##     stop too), walks steps x step_length metres back from Player 1 with
##     the step_back clip, then stands stunned; about scared_share of them
##     play npc_scared instead. They resume shock_after seconds after the
##     move ends.
## At most max_per_fight executions per fight. Numbers: [d6_execute].
## Signals for the audio and Milestone 4 (the taunt refund).

signal window_opened(driver: Node3D)
signal window_closed(driver: Node3D)
signal execution_started(driver: Node3D)
signal stomped(driver: Node3D)
signal executed(driver: Node3D)

var fight: D4Fight
var pulling: D5Pulling
var camera: D4Camera
## Drivers who faced the finisher, waiting for it to end.
var finished: Array = []
## Bodies with an open window (the prompt shows over each).
var open: Array = []
## The body being executed now (null: none).
var executing: D4Driver = null
var executions := 0
## For tests: those shocked by the last execution, and the scared ones.
var shocked: Array = []
var scared: Array = []
var _prompts := {}
var _t := 0.0
var _hit_done := false
var _shock_left := -1.0
var _allies_held: Array = []


func watch(f: D4Fight, p: D5Pulling, cam: D4Camera) -> void:
	fight = f
	pulling = p
	camera = cam
	f.finisher_landed.connect(_on_finisher_landed)
	f.finisher_ended.connect(func(d: Node3D, _heal: float) -> void: _on_finisher_ended(d))
	p.grabbed.connect(func(_n: Node3D, d: Node3D) -> void: _close(d))


func _f(key: String) -> float:
	return float(Config.value("d6_execute", key))


## A window is open now (the EXECUTE button shows).
func can_execute() -> bool:
	return executing == null and not open.is_empty() and fight != null and not fight.over \
			and fight.player.state == D4Player.State.FREE and not fight.player.charge_lock


func _on_finisher_landed(d: Node3D) -> void:
	if not (d is D4Driver) or d.is_npc or fight.over or fight.drivers_left() == 0:
		return  # the last driver: his finisher ends the fight
	if executions + open.size() + finished.size() >= int(_f("max_per_fight")):
		return
	finished.append(d)
	pulling.timed[d] = true


func _on_finisher_ended(d: Node3D) -> void:
	if not finished.has(d):
		return
	finished.erase(d)
	if not is_instance_valid(d) or fight.over:
		pulling.timed.erase(d)
		return
	open.append(d)
	_prompts[d] = _make_prompt()
	add_child(_prompts[d])
	window_opened.emit(d)


func _close(d: Node3D) -> void:
	if not open.has(d):
		return
	open.erase(d)
	if _prompts.has(d):
		(_prompts[d] as Node).queue_free()
		_prompts.erase(d)
	window_closed.emit(d)


## The EXECUTE button (or R): executes the nearest body with an open
## window. Returns true if the move starts.
func press() -> bool:
	if not can_execute():
		return false
	var p := fight.player
	var d: D4Driver = null
	var best := INF
	for b: D4Driver in open:
		var dist := D4Player.flat_distance(p.global_position, b.global_position)
		if is_instance_valid(b) and dist < best:
			best = dist
			d = b
	if d == null:
		return false
	var head := _head(d)
	var stand := _stand_point(d, head)
	var face := head - stand
	face.y = 0.0
	face = face.normalized() if face.length() > 0.01 else -p.global_transform.basis.z
	if p.start_execute("execute") <= 0.0:
		return false
	_close(d)
	executing = d
	pulling.hold[d] = true
	_t = 0.0
	_hit_done = false
	p._face(face)
	p._tween = p.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	p._tween.tween_property(p, "global_position", stand, _f("glide_time")) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if camera:
		camera.close_up = d
	_shock()
	execution_started.emit(d)
	return true


## Where his head is now (on the ground: the body lies).
func _head(d: D4Driver) -> Vector3:
	var j: Node3D = d.rig.joints.get("head")
	return j.global_position if j else d.global_position


func _physics_process(delta: float) -> void:
	if fight == null:
		return
	# the prompts float over the bodies
	for d: Node3D in _prompts:
		if is_instance_valid(d):
			(_prompts[d] as Node3D).global_position = _head(d) + Vector3.UP * _f("prompt_height")
	for d in open.duplicate():
		if not is_instance_valid(d) or fight.over:
			_close(d)
	if executing:
		_t += delta
		if not _hit_done and _t >= D4Animations.hit_time("execute"):
			_hit_done = true
			_stomp(executing)
		if fight.player.state != D4Player.State.EXECUTE:
			_done()
	if _shock_left >= 0.0 and executing == null:
		_shock_left -= delta
		if _shock_left < 0.0:
			_end_shock()


func _stomp(d: D4Driver) -> void:
	if not is_instance_valid(d):
		return
	if bool(Config.value("d6_execute", "gore")):
		var head := _head(d)
		_blood(head)
		var j: Node3D = d.rig.joints.get("head")
		if j:
			j.visible = false
	if camera:
		camera.shake(_f("shake"))
	stomped.emit(d)


func _done() -> void:
	var d := executing
	executing = null
	executions += 1
	if camera:
		camera.close_up = null
	pulling.hold.erase(d)
	pulling.timed.erase(d)
	_shock_left = _f("shock_after")
	executed.emit(d)


## Everyone else standing stops, steps back, and stands in shock (a few
## scared); allies stop too.
func _shock() -> void:
	shocked.clear()
	scared.clear()
	if fight.brain is D5Brain:
		(fight.brain as D5Brain).held = true
	var p := fight.player
	var pool := fight.drivers.filter(func(o) -> bool:
		return is_instance_valid(o) and o != executing and not o.out \
				and o.state != D4Driver.State.DOWN and o.state != D4Driver.State.CALLING)
	pool.shuffle()
	var scared_count := roundi(pool.size() * _f("scared_share"))
	var back := _f("steps") * _f("step_length")
	for i in pool.size():
		var o: D4Driver = pool[i]
		o.stun(true)
		if o.mind == D4Driver.Mind.ATTACKING:
			o._set_mind(D4Driver.Mind.RETREATING)  # his attack is called off
		if o.state != D4Driver.State.STUNNED:
			continue
		shocked.append(o)
		var away := o.global_position - p.global_position
		away.y = 0.0
		if away.length() < 0.01:
			away = o.global_transform.basis.z
		o._face(-away)
		o._loop("step_back", 1.0)
		var is_scared := i < scared_count
		if is_scared:
			scared.append(o)
		o._stop_tween()
		o._tween = o.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		o._tween.tween_property(o, "global_position", o.global_position + away.normalized() * back, _f("step_time"))
		o._tween.tween_callback(func() -> void:
			if is_instance_valid(o) and o.state == D4Driver.State.STUNNED:
				o._loop("npc_scared" if is_scared else "stunned", 1.0 if is_scared else float(Config.value("d5_taunt", "stunned_speed"))))
	_allies_held.clear()
	var joins := get_parent().get("joins") as D5Joins
	if joins:
		for a in joins.allies_fighting():
			if not a.stood_down:
				a.stood_down = true
				_allies_held.append(a)


func _end_shock() -> void:
	for o in shocked:
		if is_instance_valid(o) and not o.out:
			o.stun(false)
	shocked.clear()
	for a in _allies_held:
		if is_instance_valid(a) and not a.fleeing:
			a.stood_down = false
	_allies_held.clear()
	var joins := get_parent().get("joins") as D5Joins
	if fight.brain is D5Brain and not fight.over and not (joins and joins.stood_down):
		(fight.brain as D5Brain).held = false


## The stylised blood: a burst of small red cubes and a dark pool, cheap.
## (Also D6LegStrike's, smaller.)
func _blood(at: Vector3, pool_r := -1.0, drops := -1) -> void:
	if pool_r < 0.0:
		pool_r = _f("pool_radius")
	if drops < 0:
		drops = int(_f("blood_drops"))
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Config.value("d6_execute", "blood_color")
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var burst := CPUParticles3D.new()
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * 0.06
	cube.material = mat
	burst.mesh = cube
	burst.amount = drops
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.lifetime = 0.9
	burst.direction = Vector3.UP
	burst.spread = 70.0
	burst.initial_velocity_min = 1.5
	burst.initial_velocity_max = 3.5
	burst.gravity = Vector3(0, -9.8, 0)
	burst.scale_amount_min = 0.5
	burst.scale_amount_max = 1.3
	# (Draft 17 fix: placed before it enters the scene and starts; it used to
	# burst at the centre of the world.)
	burst.emitting = false
	burst.position = at
	add_child(burst)
	burst.restart()
	get_tree().create_timer(2.0).timeout.connect(burst.queue_free)
	var pool := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = pool_r
	disc.bottom_radius = pool_r
	disc.height = 0.01
	disc.material = mat
	pool.mesh = disc
	add_child(pool)
	pool.global_position = Vector3(at.x, 0.01, at.z)


## The floating EXECUTE prompt.
func _make_prompt() -> Label3D:
	var l := Label3D.new()
	l.text = "EXECUTE"
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.modulate = Config.value("d6_execute", "prompt_color")
	l.outline_size = 12
	l.font_size = 64
	l.pixel_size = 0.004
	return l


## Where Player 1 stands to stomp: foot_forward metres from the head, to
## one side of it (across the body's line, so not on the torso, and clear of
## the helper, who waits just past the head): the side farther from the
## helper, or nearer to Player 1 if the helper is far from both.
func _stand_point(d: D4Driver, head: Vector3) -> Vector3:
	var hips: Node3D = d.rig.joints.get("hips")
	var line := head - (hips.global_position if hips else d.global_position)
	line.y = 0.0
	if line.length() < 0.05:
		line = d.global_transform.basis.z
	var side := line.normalized().cross(Vector3.UP)
	var a := head + side * _f("foot_forward")
	var b := head - side * _f("foot_forward")
	a.y = 0.0
	b.y = 0.0
	var p := fight.player.global_position
	var helper: Node3D = null
	for e: Dictionary in pulling.pulls:
		if e.driver == d and is_instance_valid(e.npc):
			helper = e.npc
	if helper:
		var da := D4Player.flat_distance(a, helper.global_position)
		var db := D4Player.flat_distance(b, helper.global_position)
		if minf(da, db) < _f("helper_clearance"):
			return a if da > db else b
	return a if D4Player.flat_distance(a, p) <= D4Player.flat_distance(b, p) else b
