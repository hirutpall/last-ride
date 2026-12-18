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
var pulling: D5Pulling
var joins: D5Joins
var audio5: D5Audio


func start(player_at: Vector3, driver_at: Vector3, road_point: Vector3, road_direction: Vector3) -> void:
	# Draft 5 timing (GDD decision 3), for this run only.
	Config.override("reinforcements", "call_time", Config.value("d5_call", "call_time"))
	Config.override("reinforcements", "autos_arrive_time", Config.value("d5_call", "autos_arrive_time"))
	super(player_at, driver_at, road_point, road_direction)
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
	taunt = D5Taunt.new()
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
	reinforcements.arrived.connect(func() -> void: crowd.arrive_from_autos(reinforcements.autos))
	pulling = D5Pulling.new()
	pulling.name = "Pulling"
	add_child(pulling)
	pulling.watch(fight, crowd)
	joins = D5Joins.new()
	joins.name = "Joins"
	add_child(joins)
	joins.watch(fight, crowd, pulling, glow)
	audio5 = D5Audio.new()
	audio5.name = "Draft5Audio"
	add_child(audio5)
	audio5.watch(audio, fight, taunt, joins, crowd, pulling, glow)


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


## E taunts (the TAUNT button does the same).
func _unhandled_input(event: InputEvent) -> void:
	if running and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_E:
		taunt.press()
		return
	super(event)


func debug_lines() -> Array[String]:
	var lines := super()
	var b := fight.brain as D5Brain
	lines.insert(2, "Draft 5: wave %s   taunt %s (cooldown %.0f s)   bystanders %d   hostile NPCs %d   allies %d   backup call %s   enemies left %d   |  E taunt" % [
		["none", "LIGHT", "HEAVY"][b.kind], ["ready", "ANIMATION", "EFFECT"][taunt.phase], taunt.cooldown_left,
		crowd.bystanders.size(), joins.hostiles_fighting().size(), joins.allies_fighting().size(),
		joins.backup_result if joins.backup_result != "" else "not yet", fight.enemies_left()])
	return lines
