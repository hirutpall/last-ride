extends "res://scripts/test/d5_arena.gd"
## Draft 15: the FINISHER-button test arena (power-up taunt Level 2 only).
## Open scenes/test/finisher_arena.tscn and press F6.
##
## The Draft 5 arena with Level 2 always charged: the count on the Taunt
## button fills to 2/2 a moment after each finisher or kick, the Taunt
## button glows (charged) and the fiery green FINISHER button appears.
##   V or FINISHER   the Level 2 finisher on the red-glow man, at once
##   E or TAUNT      the power-up kick instead (it spends the charge too)
##   1 .. 5          next finisher: Punch / Hands / Throw / Ball Buster / Spine Remover
##   6               next finisher: random again
##   R               restart (also on its own 3 s after the fight is over)
## Everything else as in the Draft 5 arena. Nothing here changes the game:
## the settings are only overridden in this test scene.

var l2: D15PowerL2
var _recharge := 0.0
var _over_for := 0.0
const NAMES := {KEY_1: "power_punch", KEY_2: "break_hands", KEY_3: "throw", KEY_4: "ball_buster", KEY_5: "spine_remover", KEY_6: ""}


func _ready() -> void:
	Config.override("power_taunt_l2", "enabled", true)
	Config.override("power_taunt_l2", "unlocked", true)
	Config.override("power_taunt_l2", "finisher_button", true)
	Config.override("power_taunt_l2", "force_finisher", "")
	super()
	l2 = D15PowerL2.new()
	l2.name = "PowerL2"
	add_child(l2)
	l2.watch(self)
	_recharge = 1.0


func _process(delta: float) -> void:
	super(delta)
	if l2 == null:
		return
	# Recharge a moment after each finisher or kick (the taunt free again).
	if l2.running == "" and taunt.phase == D5Taunt.Phase.READY and not l2.finisher_shown() and not fight.over:
		_recharge -= delta
		if _recharge <= 0.0:
			taunt.cooldown_left = 0.0
			l2.executions = int(Config.value("power_taunt_l2", "level2_executions_needed"))
			_recharge = 1.0
	if fight.over:
		_over_for += delta
		if _over_for > 3.0:
			_restart()
	var forced := str(Config.value("power_taunt_l2", "force_finisher"))
	hud.debug_label.text = ("FINISHER ARENA   count %d/%d   FINISHER %s   running %s   played %s   button finishers %d   kicks %d   next: %s   |  V finisher  E taunt kick  1-5 punch/hands/throw/balls/spine  6 random  R restart\n" % [
		l2.executions, int(Config.value("power_taunt_l2", "level2_executions_needed")),
		"READY" if l2.finisher_ready() else ("shown" if l2.finisher_shown() else "-"),
		l2.running if l2.running != "" else "-", l2.played, l2.button_finishers, l2.level1_kicks,
		forced if forced != "" else "random"]) + hud.debug_label.text


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_V:
			l2.press_finisher()  # (the Draft 4 arena's V, drivers defend, is not used here)
			return
		if NAMES.has(event.physical_keycode):
			Config.override("power_taunt_l2", "force_finisher", NAMES[event.physical_keycode])
			return
	super(event)
