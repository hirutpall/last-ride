class_name D5Enemy
extends D4Driver
## A hostile NPC (GDD "NPC system"): an NPC who joined against Player 1. He
## is a driver in every way the fight needs (circling, the shared attacker
## slots, waves, the red glow, Player 1's target choice, counters and
## chains, hit reactions), with the NPC rules on top:
##  - the NPC model (white clothes, his own look) and the Normal build;
##  - health: out after [d5_npc] hostile_strikes strikes (about 13, 70% of
##    a driver's 19); no knockdowns, no finisher, nobody helps him;
##  - damage: hostile_damage (60%) of a Normal driver's, so 6;
##  - light punches only (the brain never makes him heavy);
##  - he never blocks or counters;
##  - he doesn't count in "Drivers left" (D4Fight.drivers_left), but the
##    police wait until he is out too (D4Fight.enemies_left).
## Milestone 9: the first one to join makes the backup call (D5Joins):
## he stands still, phone to his ear, with the warning ring over his head
## (D5CallWarning). Unlike Driver A he CAN be hit while calling: a hit
## stops the call (failed) and he fights on; if no hit comes in time the
## call succeeds.

## Milestone 9: the backup call ended (success: nobody hit him in time).
signal backup_call_ended(enemy: Node3D, success: bool)

## Which NPC look he wears (D5Rig.setup_npc).
var look := 0
## Milestone 9: he is making the backup call now.
var calling_backup := false
var warning: D5CallWarning


## Call before adding him to the fight (instead of D4Driver.setup).
func setup_npc(npc_letter: String, npc_look: int) -> void:
	is_npc = true
	letter = npc_letter
	look = npc_look
	build = D4Builds.Build.NORMAL
	var r := D5Rig.new()
	r.build = build
	r.setup_npc(look)
	rig = r
	add_child(rig)


func _ready() -> void:
	super()
	# No knockdowns: the count never reaches its target; health is counted
	# in take_strike instead.
	_needed = [1000000]
	_light_damage = float(Config.value("d5_npc", "hostile_damage"))
	markers.visible = false  # no knockdown circles


## A Player 1 strike (or counter-strike) lands: a hit reaction, and out once
## his health is gone. Never knocked down.
func take_strike(from: Node3D, move: String, heavy: bool, _knock_out_count := false) -> void:
	if calling_backup:
		_end_backup_call(false)  # hit in time: the call fails, he fights on
	super(from, move, heavy, false)
	if strikes_taken >= int(Config.value("d5_npc", "hostile_strikes")) and not out:
		put_out()


func strikes_left() -> int:
	return maxi(int(Config.value("d5_npc", "hostile_strikes")) - strikes_taken, 0)


func defend_roll() -> String:
	return "land"  # he never blocks or counters


func needs_finisher() -> bool:
	return false


func finisher_ready() -> bool:
	return false


func finisher_open() -> bool:
	return false


func strikes_to_knockdown() -> int:
	return strikes_left()


## Milestone 9: the backup call for `seconds`. He stops where he is (any
## attack of his is called off, his slot stays his), takes out his phone and
## calls, the warning ring running down over his head.
func start_backup_call(seconds: float) -> void:
	if out:
		return
	calling_backup = true
	_call_time = seconds
	_stop_tween()
	velocity = Vector3.ZERO
	if state == State.SWING:
		dodged = true  # a punch on its way hits nothing
	_set_mind(Mind.IDLE)
	_set_state(State.CALLING)
	_play("phone_call", rig.length_of("phone_call") / seconds, 0.0)
	if warning == null:
		warning = D5CallWarning.new()
		add_child(warning)
	warning.start(seconds)


## Unlike Driver A he can be hit while calling.
func can_be_hit() -> bool:
	if calling_backup and state == State.CALLING:
		return not out
	return super()


func _physics_process(delta: float) -> void:
	# Draft 4 ends a call after _call_time (back to IDLE): that is a success.
	var was_calling := calling_backup and state == State.CALLING
	super(delta)
	if was_calling and state != State.CALLING:
		_end_backup_call(true)


func _end_backup_call(success: bool) -> void:
	if not calling_backup:
		return
	calling_backup = false
	if warning:
		warning.stop()
	if state == State.CALLING:
		_set_state(State.IDLE)
		_set_mind(Mind.IDLE)
	backup_call_ended.emit(self, success)


## Out (e.g. the debug key) while calling: the call is over, failed.
func put_out(clip := "knockdown") -> void:
	if calling_backup:
		_end_backup_call(false)
	super(clip)
