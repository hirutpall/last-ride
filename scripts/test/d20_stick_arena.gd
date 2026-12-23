extends "res://scripts/test/d5_arena.gd"
## Draft 20 step 1: the stick fight test arena. Open scenes/test/stick_arena.tscn
## and press F6. Two sticks lie beside Player 1, six more round about: walk over
## one to pick it up.
##   F / ATTACK    strike        Q / BLOCK   block (with "!" or spark: counter)
##   Space / DASH  dash          E / TAUNT   taunt (it breaks the stick)
## Keys only for testing:
##   6   a stick into his hands now      1   Groom's Rage off / on (nothing breaks)
##   2   the wood nearly gone: one more hit or block breaks it
##   3   the feel of the fight video off / on (needs R)
##   G   every man strikes now, heavy     H   the same, light
## The other keys of the Draft 4 and 5 arenas work as before (B, K, L, R ...).

const SPOTS := [Vector3(1.6, 0, 0.6), Vector3(-1.8, 0, 0.9), Vector3(5, 0, -4), Vector3(-5.5, 0, -3), Vector3(0.5, 0, 6), Vector3(7, 0, 3), Vector3(-7, 0, 4), Vector3(2, 0, -8.5)]

static var feel_on := true

var weapon: D20Weapon
var feel: D20Feel


func _ready() -> void:
	super()
	weapon = D20Weapon.new()
	add_child(weapon)
	weapon.watch(fight, camera, hud, SPOTS)
	if feel_on:
		feel = D20Feel.new()
		add_child(feel)
		feel.watch(fight, camera)


func _process(delta: float) -> void:
	super(delta)
	if weapon == null:
		return
	var back := weapon.spots.filter(func(s: Array) -> bool: return s[1] == null and s[2] != INF).map(func(s: Array) -> String: return "%.0f s" % s[2])
	hud.debug_label.text = "STICK ARENA   in his hands: %s   blocks %d / %d   hits %d / %d%s   |  picked up %d  broken %d  lying %d  coming back %s\n6 stick now  1 rage  2 nearly broken  3 feel %s (then R)  F strike  Q block/counter  G/H they strike  R restart\n" % [
		weapon.kind, weapon.blocks, int(Config.value("d20_stick", "blocks_to_break")), weapon.hits, int(Config.value("d20_stick", "hits_to_break")),
		"   RAGE: nothing breaks" if weapon.unbreakable else "", weapon.counts.picked, weapon.counts.broken,
		weapon.spots.filter(func(s: Array) -> bool: return s[1] != null).size(), back, "ON" if feel_on else "OFF"] \
		+ "\n".join(hud.debug_label.text.split("\n").slice(-12, -1))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_6:
				weapon.take()
				return
			KEY_1:
				weapon.unbreakable = not weapon.unbreakable
				weapon._label()
				return
			KEY_2:
				weapon.hits = int(Config.value("d20_stick", "hits_to_break")) - 1
				weapon.blocks = int(Config.value("d20_stick", "blocks_to_break")) - 1
				weapon._label()
				return
			KEY_3:
				feel_on = not feel_on
				return
	super(event)
