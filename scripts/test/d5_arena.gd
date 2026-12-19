extends "res://scripts/test/d4_arena.gd"
## Draft 5 test arena: the Draft 4 arena (every Draft 4 key still works)
## plus the Draft 5 parts as they are built.
## Open scenes/test/d5_arena.tscn and press F6.
##
## Milestone 2, the glows:
##   red    the driver Player 1 would hit next: push the stick (WASD) to
##          move it; with the stick untouched, the nearest in front of the
##          camera
## Debug:   C   glows on / off
##          M   make the nearest driver an "ally" stand-in (blue glow;
##              press again on him to clear) until the NPCs come
##          U   Player 1's yellow taunt glow on / off (stand-in until the
##              taunt, Milestone 5)
##
## Milestone 3, the waves (D5Brain): the brain sends waves of up to 3
## attackers, light (60%) or heavy (40%), 1 s apart.
## Debug:   7 / 8   the next wave is light / heavy (forced)
##
## Milestone 4, the taunt's effect (D5Reckless): heavies do triple damage
## and show their counter icon for 0.8 s.
## Debug:   9   start the 5 s effect now (stand-in until the taunt)
##
## Milestone 5, the taunt (D5Taunt): E or the TAUNT button. 20 s cooldown.
## During the animation nobody attacks: 1-2 drivers jeer back, the others
## look a bit stunned. Then the 5 s effect: every wave is all heavy.
## Debug:   0   taunt cooldown off / on
##
## Milestone 6, the NPCs and bystanders (D5Crowd): each reinforcement auto
## brings one NPC (white clothes), who stands near the fight as a
## bystander; always five bystanders, with walk-in replacements.
## scenes/test/d5_fight_start.tscn starts with Driver A and the call.
## Debug:   4   the NPCs now (the autos park now; with no call, they walk in)
##          5   one NPC leaves the bystanders (join stand-in): a
##              replacement walks in
##
## Milestone 7, pulling (D5Pulling), designer change: bystanders drag only
## DEAD bodies (put out for good), by the wrists, all the way to the other
## bystanders; knocked-down drivers are picked up by drivers (Draft 4). A
## strike that lands while a puller is right in front of Player 1 hits him
## too, and he joins against Player 1.
## Debug:   I   put the nearest driver out (dead) and send a bystander
##
## Milestone 8, joining (D5Joins): hostile NPCs fight as drivers (13 strikes,
## 6 damage, light only, share the slots); two hostile -> 80% one ally
## (blue, fights drivers), then 40% another; random joins after two
## finishers. The police wait for hostile NPCs too.
## Debug:   5   a bystander NPC joins against Player 1
##          6   a bystander NPC joins Player 1's side
##
## Milestone 9, the backup call: the first NPC to join against Player 1
## calls for 3 s with a warning ring over his head; hit him in time and the
## call fails, else another NPC joins at once. Driver A's call now lasts
## 3 s and the autos arrive over 2 s (Draft 5 timing).
## Debug:   -   force a backup call

var glow: D5Glow
var reckless: D5Reckless
var taunt: D5Taunt
var taunt_button: D5TauntButton
var crowd: D5Crowd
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
var _target_switches := 0


func _ready() -> void:
	# Draft 5 timing (GDD decision 3): the call 3 s, the autos over 2 s.
	Config.override("reinforcements", "call_time", Config.value("d5_call", "call_time"))
	Config.override("reinforcements", "autos_arrive_time", Config.value("d5_call", "autos_arrive_time"))
	super()
	# Draft 5 Milestone 3: the wave brain replaces the Draft 4 brain.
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
	crowd.begin(fight, Vector3(0, 0, -float(Config.value("d4_arena", "road_distance"))), Vector3.RIGHT)
	if reinforcements:
		reinforcements.arrived.connect(func() -> void: crowd.arrive_from_autos(reinforcements.autos))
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
	# Draft 6 Milestone 7: the arena starts just after a calm snap (40,
	# Cracked Civilian), so executions and the last finisher move the meter.
	Personality.reset()
	Personality.snap()
	Personality.watch(fight, execution, ending)
	glow.target_changed.connect(func(_t: Node3D) -> void: _target_switches += 1)


func _process(delta: float) -> void:
	super(delta)
	var blues := glow.marked.values().count("blue")
	var b := fight.brain as D5Brain
	var holders := fight.drivers.filter(func(d: D4Driver) -> bool: return d.has_slot).map(func(d: D4Driver) -> String: return d.letter)
	var wave_line := "WAVE %s   members %s   heavies %s   next in %.1f s   |  waves: light %d  heavy %d   slots: %s%s   |  7/8 light/heavy next" % [
		["none", "LIGHT", "HEAVY"][b.kind], b.members.map(func(d: D4Driver) -> String: return d.letter),
		b.heavies.map(func(d: D4Driver) -> String: return d.letter), maxf(b.gap_left, 0.0) if b.kind == D5Brain.Kind.NONE else 0.0,
		b.waves_light, b.waves_heavy, holders, (" + extra " + b.extra.letter) if b.extra else ""]
	wave_line += "   |  RECKLESS %.1f s (heavies x3, icon 0.8 s)" % reckless.time_left if reckless.active else "   |  9 reckless"
	wave_line += "\nTAUNT %s   cooldown %.1f s%s   jeering %s   stunned %s   |  E taunt  0 cooldown %s" % [["ready", "ANIMATION", "EFFECT"][taunt.phase], taunt.cooldown_left, " (off)" if taunt.no_cooldown else "", taunt.jeerers.map(func(d: D4Driver) -> String: return d.letter), taunt.stunned.map(func(d: D4Driver) -> String: return d.letter), "off" if taunt.no_cooldown else "on"]
	wave_line += "\nCROWD  bystanders %d   NPCs %d   joined %d   replacements %d   %s   |  4 NPCs now  5 one joins" % [crowd.bystanders.size(), crowd.originals.size(), joins.hostiles.size() + joins.allies.size(), crowd.replacements, "   ".join(crowd.bystanders.map(func(n: D5Npc) -> String: return "%s %s" % [n.label.replace("Bystander", "B").replace("NPC ", "N"), n.idle_clip if n.mind == D5Npc.Mind.STANDING else "walking"]))]
	wave_line += "   |  PULLS now %d, started %d, waiting %d, hit by mistake %d   I dead body\nJOINS  hostile %d (fighting %d)   allies %d (fighting %d)   ally attacks %d   finishers %d   enemies left %d   |  5 joins against  6 joins with\nBACKUP CALL %s   |  - force a backup call" % [pulling.pulls.size(), pulling.started, pulling.waiting.size(), pulling.mistakes, joins.hostiles.size(), joins.hostiles_fighting().size(), joins.allies.size(), joins.allies_fighting().size(), (fight.brain as D5Brain).ally_attacks, joins.finishers, fight.enemies_left(), ({"": "not yet", "calling": "CALLING", "failed": "failed (hit in time)", "success": "succeeded (another joined)"} as Dictionary)[joins.backup_result]]
	if execution:
		wave_line += "\nEXECUTE  done %d   windows open %d   executing %s   |  G execute      COMBO  %d (blocked %d)%s   |  , always combo\nPERSONALITY  %s (%d)   executions %d   |  Esc pause" % [execution.executions, execution.open.size(), "Driver " + execution.executing.letter if execution.executing else "-", combo.combos, combo.blocks, " (ALWAYS)" if combo.force_chance >= 0.0 else "", Personality.level(), Personality.value, Personality.executions]
		wave_line += "\nATTACKS  charges %d (hit %d, waited %d)   grabs %d (hit %d, countered %d)   lock %s   forced: %s   |  . cycle charge/grab" % [attacks.counts.charge, attacks.hits.charge, attacks.counts.charge_waits, attacks.counts.grab, attacks.hits.grab, attacks.counts.grab_countered, player.charge_lock, attacks.force if attacks.force != "" else "off"]
	hud.debug_label.text = wave_line + "\n" + hud.debug_label.text
	hud.debug_label.text = ("DRAFT 5   red glow on: %s   (switches %d)   blue: %d   yellow: %s   glows %s   |  C glows  M ally stand-in  U yellow\n" % [
		("Driver " + glow.target.letter) if glow.target else "nobody", _target_switches, blues,
		"on" if glow.marked.get(player, "") == "yellow" else "off", "on" if glow.enabled else "OFF"]) + hud.debug_label.text


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_7, KEY_8:
				(fight.brain as D5Brain).force_next = "light" if event.physical_keycode == KEY_7 else "heavy"
				return
			KEY_I:
				var d := fight.nearest_driver(player.global_position)
				if d:
					d.put_out()  # dead: the pulling starts on its own
				return
			KEY_4:
				if reinforcements and reinforcements.phase != D4Reinforcements.Phase.DONE:
					reinforcements.arrive_now()
				elif reinforcements == null:
					crowd.walk_in_five()
				return
			KEY_MINUS:
				# Force a backup call: the newest hostile NPC calls (one
				# joins first if none is fighting).
				var fighting := joins.hostiles_fighting()
				if fighting.is_empty():
					var pool := joins.candidates()
					if not pool.is_empty():
						joins.join_hostile(pool[0])  # the first one calls anyway
						if joins.backup_result != "calling":
							joins.start_backup_call(joins.hostiles[-1])
				else:
					joins.start_backup_call(fighting[-1])
				return
			KEY_5, KEY_6:
				var pool := joins.candidates()
				if not pool.is_empty():
					if event.physical_keycode == KEY_5:
						joins.join_hostile(pool[0])
					else:
						joins.join_ally(pool[0])
				return
			KEY_PERIOD:
				var order := ["", "charge", "grab"]  # Draft 6: force an attack kind
				attacks.force = order[(order.find(attacks.force) + 1) % order.size()]
				return
			KEY_COMMA:
				combo.force_chance = -1.0 if combo.force_chance >= 0.0 else 1.0  # Draft 6: always combo on/off
				return
			KEY_G:
				execution.press()  # Draft 6: execute (G: R restarts)
				return
			KEY_E:
				taunt.press()
				return
			KEY_0:
				taunt.no_cooldown = not taunt.no_cooldown
				return
			KEY_9:
				reckless.start()
				return
			KEY_C:
				glow.enabled = not glow.enabled
				return
			KEY_M:
				var d := fight.nearest_driver(player.global_position)
				if d:
					glow.set_glow(d, "" if glow.marked.get(d, "") == "blue" else "blue")
				return
			KEY_U:
				glow.set_glow(player, "" if glow.marked.get(player, "") == "yellow" else "yellow")
				return
	super(event)


## Draft 5: drivers get the D5Rig (arms that can reach, for pulling).
func add_driver(letter: String, build: int, at: Vector3) -> D4Driver:
	var names: Array = Config.value("humanoid", "driver_names")
	var i := maxi(names.find(letter), 0)
	var d := D4Driver.new()
	d.rig_script = D5Rig
	d.setup(letter, build, Config.value("humanoid", "driver_trouser_colors")[i], Config.value("humanoid", "driver_towels")[i])
	d.position = at
	fight.add_driver(d)
	return d
