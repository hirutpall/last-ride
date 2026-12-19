class_name D7HitWeight
extends Node
## Draft 7 Milestone 6: hit weight (GDD "Hit weight"). None of it changes
## damage or health.
##  - Hit freeze on every strike Player 1 lands: [d7_hit_weight]
##    freeze_light / freeze_heavy seconds (2 to 4 frames), freeze_knockdown on
##    the strike that knocks a driver down. Uses D4Impact.freeze (the longest
##    asked wins, so the Draft 4 heavy/knockdown freeze [d4_impact]
##    freeze_time still applies on top). Never in a finisher.
##  - Camera shake: light and heavy hits keep D4Impact's shake; knockdown
##    strikes get shake_knockdown.
##  - Player 1 is pushed push_distance metres forward on contact
##    (push_time seconds), so the blow reads as a heavy punch.
##  - The impact is layered with a short cloth rustle (cue "hit_cloth").
##
##   var w := D7HitWeight.new(); add_child(w); w.watch(fight, impact, camera)
##
## Log: "[D7HitWeight] knockdown strike" lines. If hits feel sticky, lower
## the freeze_* values (or [d4_impact] freeze_time, which also applies).

var fight: D4Fight
var impact: D4Impact
var camera: D4Camera
## For tests: freezes asked for, pushes made, knockdown strikes.
var freezes: Array[float] = []
var pushes := 0
var knockdowns := 0


func watch(f: D4Fight, i: D4Impact, cam: D4Camera) -> void:
	fight = f
	impact = i
	camera = cam
	f.strike_landed.connect(_on_strike_landed)
	f.driver_knocked_down.connect(_on_knocked_down)


func _n(key: String) -> float:
	return float(Config.value("d7_hit_weight", key))


func _on_strike_landed(d: Node3D, heavy: bool) -> void:
	if not bool(Config.value("d7_hit_weight", "enabled")) or fight.finisher_running:
		return
	if d.state != D4Driver.State.DOWN:  # (a knockdown strike: _on_knocked_down)
		_freeze(_n("freeze_heavy") if heavy else _n("freeze_light"))
	_push()
	AudioCues.play("hit_cloth")


func _on_knocked_down(d: Node3D, number: int) -> void:
	if not bool(Config.value("d7_hit_weight", "enabled")) or fight.finisher_running:
		return
	knockdowns += 1
	_freeze(_n("freeze_knockdown"))
	if camera:
		camera.shake(_n("shake_knockdown"))
	print("[D7HitWeight] knockdown strike on %s (knockdown %d): freeze %.2f s, shake %.2f (d7_hit_weight.gd; [d7_hit_weight])" % [d.name, number, _n("freeze_knockdown"), _n("shake_knockdown")])


func _freeze(t: float) -> void:
	if t <= 0.0 or impact == null:
		return
	freezes.append(t)
	impact.freeze(t)


## A small step forward through the blow (not in a counter chain's dodge,
## not while dashing: only a landed strike).
func _push() -> void:
	var p := fight.player
	if p.state != D4Player.State.STRIKE:
		return
	var dist := _n("push_distance")
	if dist <= 0.0:
		return
	var fwd := -p.global_transform.basis.z
	fwd.y = 0.0
	var tw := p.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_property(p, "global_position", p.global_position + fwd.normalized() * dist, _n("push_time")).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	pushes += 1
