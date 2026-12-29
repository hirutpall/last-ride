class_name D5Session
extends D4Session
## One whole Draft 5 fight for the real game ([draft5] fight = true): the
## Draft 4 fight (D4Session) with every Draft 5 part on top.
##  - Draft 5 timing: Driver A's call 3 s, the autos over 2 s ([d5_call]).
##  - The wave brain (D5Brain) in place of Draft 4's, with the circle.
##  - Glows (D5Glow): red target, blue allies, yellow taunt.
##  - The taunt (D5Taunt, E or the TAUNT button), its reckless effect
##    (D5Reckless), golden aura and push-back.
##  - The five NPCs from the autos and the bystanders (D5Crowd), dragging
##    dead bodies away (D5Pulling), NPCs joining either side and the backup
##    call (D5Joins), and the Draft 5 sounds (D5Audio).
## Drivers use the Draft 5 rig (arms that can reach, for the dragging).
## Same start() as D4Session. Debug keys on top of Draft 4's (N, P, L):
## none, so a test play is the real thing.

var glow: D5Glow
var reckless: D5Reckless
var taunt: D5Taunt
var taunt_button: D5TauntButton
var crowd: D5Crowd
## Draft 14 U2: the yard arrivals (null outside the yard or with [arrivals] off).
var arrivals: D14Arrivals
var pulling: D5Pulling
var joins: D5Joins
var audio5: D5Audio
var spacing: D5Spacing
var execution: D5Execution
var execute_button: D6ExecuteButton
var leg_strike: D6LegStrike
var combo: D6Combo
var counter_slow: D7CounterSlow
var fist_sparks: D7FistSparks
var hit_weight: D7HitWeight
var body_react: D7BodyReact
var charge_aura: D7ChargeAura
var motion_blur: D7Blur
var attacks: D6Attacks
var blood: D6Blood
## Draft 15: the power-up taunt Level 2 (null when [power_taunt_l2] enabled = false).
var power_l2: D15PowerL2


func start(player_at: Vector3, driver_at: Vector3, road_point: Vector3, road_direction: Vector3) -> void:
	# Draft 5 timing (GDD decision 3), for this run only.
	Config.override("reinforcements", "call_time", Config.value("d5_call", "call_time"))
	Config.override("reinforcements", "autos_arrive_time", Config.value("d5_call", "autos_arrive_time"))
	super(player_at, driver_at, road_point, road_direction)
	add_parts(road_point, road_direction)


## Everything on top of the Draft 4 fight (also used by the rooftop fight, D20RoofSession,
## which has no reinforcements).
func add_parts(road_point: Vector3, road_direction: Vector3) -> void:
	D42Words.along = road_direction      # Draft 42
	D42Words.road = road_point
	# The wave brain replaces the Draft 4 brain.
	var old := fight.brain
	fight.brain = D5Brain.new()
	fight.brain.name = "D5Brain"
	fight.brain.fight = fight
	fight.brain.enabled = old.enabled
	fight.add_child(fight.brain)
	fight.remove_child(old)
	old.queue_free()
	for d: D4Driver in fight.drivers:
		d.has_slot = false
	reckless = D5Reckless.new()
	reckless.name = "Reckless"
	reckless.fight = fight
	add_child(reckless)
	glow = D5Glow.new()
	glow.name = "Glow"
	add_child(glow)
	glow.watch(fight, camera)
	taunt = D7Taunt.new() if bool(Config.value("d7_taunt", "enabled")) else D5Taunt.new()  # Draft 7: the cigarette taunt
	taunt.name = "Taunt"
	add_child(taunt)
	taunt.setup(fight, glow, reckless)
	(fight.brain as D5Brain).reckless = reckless
	taunt_button = D5TauntButton.new()
	taunt_button.watch(taunt)
	hud._root.add_child(taunt_button)
	crowd = D5Crowd.new()
	crowd.name = "Crowd"
	add_child(crowd)
	crowd.begin(fight, Vector3(road_point.x, 0.0, road_point.z), road_direction.normalized())
	if reinforcements:
		reinforcements.arrived.connect(func() -> void: crowd.arrive_from_autos(reinforcements.npc_autos()))  # (Draft 14: not the blocking autos)
	if reinforcements and D14Arrivals.wanted():  # Draft 14 U2: two autos block the road, two cars bring two NPCs
		arrivals = D14Arrivals.new()
		arrivals.name = "Arrivals"
		add_child(arrivals)
		arrivals.begin(reinforcements, crowd, fight, road_point, road_direction)
	pulling = D5Pulling.new()
	pulling.name = "Pulling"
	add_child(pulling)
	pulling.watch(fight, crowd)
	joins = D5Joins.new()
	joins.name = "Joins"
	add_child(joins)
	joins.watch(fight, crowd, pulling, glow)
	# Draft 6: the last driver's finisher ends the fight.
	ending.end_on_last_driver = true
	joins.stand_down_on_last_driver = true
	# Draft 6: attackers spread out round Player 1.
	spacing = D5Spacing.new()
	spacing.name = "Spacing"
	add_child(spacing)
	spacing.watch(fight)
	# Draft 6 Milestone 3: the execution move.
	execution = D5Execution.new()
	execution.name = "Execution"
	add_child(execution)
	execution.watch(fight, pulling, camera)
	execute_button = D6ExecuteButton.new()
	execute_button.watch(execution)
	hud._root.add_child(execute_button)
	# Draft 6 Milestone 4: the taunt refund and the power-up leg strike.
	leg_strike = D6LegStrike.new()
	leg_strike.name = "LegStrike"
	add_child(leg_strike)
	leg_strike.watch(fight, taunt, glow, pulling, execution)
	# Draft 15: Level 2 takes the power-up hand-over (Level 1 runs from it when not due).
	if D15PowerL2.wanted():
		power_l2 = D15PowerL2.new()
		power_l2.name = "PowerL2"
		add_child(power_l2)
		power_l2.watch(self)
	# Draft 6 Milestone 5: the driver combo and the blue spark.
	combo = D6Combo.new()
	combo.name = "Combo"
	add_child(combo)
	combo.watch(fight)
	combo.camera = camera
	# Draft 7 Milestone 5: the counter slow-mo and the fist sparks.
	counter_slow = D7CounterSlow.new()
	counter_slow.name = "CounterSlow"
	add_child(counter_slow)
	counter_slow.watch(fight, impact, combo)
	fist_sparks = D7FistSparks.new()
	fist_sparks.name = "FistSparks"
	add_child(fist_sparks)
	fist_sparks.watch(fight)
	# Draft 7 Milestone 6: hit weight and body reactions.
	hit_weight = D7HitWeight.new()
	hit_weight.name = "HitWeight"
	add_child(hit_weight)
	hit_weight.watch(fight, impact, camera)
	body_react = D7BodyReact.new()
	body_react.name = "BodyReact"
	add_child(body_react)
	body_react.watch(fight)
	charge_aura = D7ChargeAura.new()  # Draft 7: the brute's purple charge aura
	charge_aura.name = "ChargeAura"
	add_child(charge_aura)
	charge_aura.watch(fight)
	motion_blur = D7Blur.new()  # Draft 7: motion blur and shockwaves
	motion_blur.name = "MotionBlur"
	add_child(motion_blur)
	motion_blur.watch(fight, leg_strike)
	if taunt.has_method("on_combo_dodged"):
		combo.combo_blocked.connect(taunt.on_combo_dodged)  # Draft 7: a dodged combo heals
	# Draft 6 Milestone 6: the shoulder charge, and the grab and shove.
	attacks = D6Attacks.new()
	attacks.name = "Attacks"
	add_child(attacks)
	attacks.watch(fight, taunt, combo)
	attacks.execution = execution
	attacks.leg_strike = leg_strike
	audio5 = D5Audio.new()
	audio5.name = "Draft5Audio"
	add_child(audio5)
	audio5.watch(audio, fight, taunt, joins, crowd, pulling, glow)
	audio5.watch_execution(execution)
	audio5.watch_leg_strike(leg_strike)
	audio5.watch_combo(combo)
	audio5.watch_attacks(attacks)
	# Draft 6 (designer change): a little blood on every hit, and stains.
	blood = D6Blood.new()
	blood.name = "Blood"
	add_child(blood)
	blood.watch(fight)
	Personality.watch(fight, execution, ending)  # Draft 6 Milestone 7: the personality meter


## Draft 20 (designer): the hand-to-hand fighting of the rooftop in the yard too: D20Feel
## (pace, red flash, sparks, clear trails, loose limbs) and D20Parkour (rolls, flips, flying
## kicks, sprint). Called by main.gd; the tutorial stays as it was. [d20_feel] in_yard.
func upgrade() -> void:
	if not D20Feel.on() or not bool(Config.value("d20_feel", "in_yard")):
		return
	var feel := D20Feel.new()
	add_child(feel)
	feel.watch(fight, camera)
	if not D20Parkour.on():
		return
	if D19Moves._lib == null:
		await D19Moves.prepare(player.rig, get_tree())  # (a little a frame)
	if not is_inside_tree() or not is_instance_valid(player):
		return
	var moves := D20Parkour.new()
	moves.name = "Parkour"
	add_child(moves)
	moves.watch(player, null)


## Drivers get the Draft 5 rig.
func add_driver(letter: String, build: int, at: Vector3) -> D4Driver:
	var names: Array = Config.value("humanoid", "driver_names")
	var i := maxi(names.find(letter), 0)
	var d := D4Driver.new()
	d.rig_script = D5Rig
	d.setup(letter, build, Config.value("humanoid", "driver_trouser_colors")[i], Config.value("humanoid", "driver_towels")[i])
	fight.add_driver(d)
	d.global_position = Vector3(at.x, 0.0, at.z)
	return d


## E taunts (the TAUNT button does the same); G executes (Draft 6; it was R,
## which main.gd also reads as "restart": pressing it mid-execution restarted
## the game). Both keys are marked handled.
func _unhandled_input(event: InputEvent) -> void:
	if running and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_G:
		execution.press()  # Draft 6: G executes (the EXECUTE button does the same)
		get_viewport().set_input_as_handled()
		return
	if running and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_E:
		taunt.press()
		get_viewport().set_input_as_handled()
		return
	super(event)


func debug_lines() -> Array[String]:
	var lines := super()
	var b := fight.brain as D5Brain
	lines.insert(2, "Draft 5: wave %s   taunt %s (cooldown %.0f s)   bystanders %d   hostile NPCs %d   allies %d   backup call %s   enemies left %d   |  E taunt" % [
		["none", "LIGHT", "HEAVY"][b.kind], ["ready", "ANIMATION", "EFFECT"][taunt.phase], taunt.cooldown_left,
		crowd.bystanders.size(), joins.hostiles_fighting().size(), joins.allies_fighting().size(),
		joins.backup_result if joins.backup_result != "" else "not yet", fight.enemies_left()])
	lines.insert(3, "Draft 6: executions %d   windows open %d   executing %s   combos %d (blocked %d)   charges %d  grabs %d (countered %d)   personality %s (%d)   |  G execute  Esc pause" % [
			execution.executions, execution.open.size(), "Driver " + execution.executing.letter if execution.executing else "-", combo.combos, combo.blocks, attacks.counts.charge, attacks.counts.grab, attacks.counts.grab_countered, Personality.level(), Personality.value])
	return lines
