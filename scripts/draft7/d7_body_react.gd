class_name D7BodyReact
extends Node
## Draft 7 Milestone 6: body reactions (GDD "Body reactions"). Characters
## are not ragdolls (light on a phone):
##  - Springy offsets: an enemy Player 1 hits gets his head, neck, spine and
##    arms knocked the way the blow goes, on top of his reaction clip
##    (D7Spring, a SkeletonModifier3D on his skeleton), springing back in
##    about [d7_body_react] settle seconds with a little overshoot. Kick
##    sizes: kick_light / kick_heavy / kick_stagger / kick_knockdown degrees.
##  - Only the last max_active enemies hit get it (the older ones let go).
##  - Stagger: every stagger_every-th hit in a row on the same enemy (a hit
##    on someone else, or Player 1 being hit, starts the count again) he
##    takes a stagger step stagger_distance metres back.
##  - Knockdown strikes (the 6th, 5th, 4th, 3rd strike) get the biggest kick.
##
##   var b := D7BodyReact.new(); add_child(b); b.watch(fight)
##
## Log: "[D7BodyReact] stagger" lines. If a body bends too far, lower the
## kick_* values or the bone weights in [d7_body_react] bones.

var fight: D4Fight
## For tests: staggers so far; the springs in use (newest last).
var staggers := 0
var active: Array = []

var _streak_on: Node3D = null
var _streak := 0


func watch(f: D4Fight) -> void:
	fight = f
	f.strike_landed.connect(_on_strike_landed)
	f.driver_knocked_down.connect(_on_knocked_down)
	f.player_hit.connect(func(_d: Node3D) -> void: _streak = 0)


func _n(key: String) -> float:
	return float(Config.value("d7_body_react", key))


func _on_strike_landed(d: Node3D, heavy: bool) -> void:
	if not bool(Config.value("d7_body_react", "enabled")) or not is_instance_valid(d):
		return
	if d == _streak_on:
		_streak += 1
	else:
		_streak_on = d
		_streak = 1
	if d.state == D4Driver.State.DOWN:
		return  # a knockdown strike: _on_knocked_down
	var stagger: bool = _streak % int(_n("stagger_every")) == 0 and d.state == D4Driver.State.REACT
	var kick := _n("kick_stagger") if stagger else (_n("kick_heavy") if heavy else _n("kick_light"))
	kick_body(d, kick)
	if stagger:
		_stagger(d)


func _on_knocked_down(d: Node3D, _number: int) -> void:
	if not bool(Config.value("d7_body_react", "enabled")) or not is_instance_valid(d):
		return
	kick_body(d, _n("kick_knockdown"))
	_streak = 0


## Knocks `d`'s upper body `degrees` the way Player 1's blow travels.
func kick_body(d: Node3D, degrees: float) -> void:
	var sk: Skeleton3D = d.rig.skeleton
	var spring: D7Spring = sk.get_node_or_null("D7Spring")
	if spring == null:
		spring = D7Spring.new()
		spring.name = "D7Spring"
		sk.add_child(spring)  # last: bends the final pose
	var dir: Vector3 = d.global_position - fight.player.global_position
	dir.y = 0.0
	if dir.length() < 0.01:
		dir = d.global_transform.basis.z
	# The blow's direction in the skeleton's own space.
	var local := sk.global_transform.basis.inverse() * dir.normalized()
	local.y = 0.0
	spring.kick(local.normalized(), degrees)
	active.erase(spring)
	active.append(spring)
	while active.size() > int(_n("max_active")):
		var old: D7Spring = active.pop_front()
		if is_instance_valid(old):
			old.release()


func _stagger(d: Node3D) -> void:
	staggers += 1
	var away: Vector3 = d.global_position - fight.player.global_position
	away.y = 0.0
	if away.length() < 0.01:
		return
	d._stop_tween()
	var to: Vector3 = d.global_position + away.normalized() * _n("stagger_distance")
	d._tween = d.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	d._tween.tween_property(d, "global_position", to, _n("stagger_time")).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	print("[D7BodyReact] stagger: %s, hit %d in a row, %.1f m back (d7_body_react.gd; [d7_body_react])" % [d.name, _streak, _n("stagger_distance")])
