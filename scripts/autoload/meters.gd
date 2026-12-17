extends Node
## Global "Meters" (autoload): the driver's rage and the player's tokens.
##
## Any script can read or change them:
##     Meters.rage.add(20)
##     Meters.tokens.value
##     Meters.rage.changed.connect(my_function)
## Start values and limits come from data/draft4.cfg ([rage] and [tokens]).
##
## Draft 2 rule: rage is capped at 99 until shop 1 is finished (player back
## in the auto) or the auto has driven past shop 1 without stopping, so no
## fight can start in the first stretch. finish_first_shop() lifts the cap.

## Emitted when the "capped at 99" rule switches on (ride start) or off.
signal rage_cap_changed(capped: bool)

var rage: Meter
var tokens: Meter
## True once shop 1 is finished or passed.
var first_shop_done := false


func _enter_tree() -> void:
	# Rage may go above its max (see Meter.clamp_to_max); tokens may not.
	rage = Meter.new("Rage", Config.value("rage", "min"), Config.value("rage", "max"), false)
	tokens = Meter.new("Tokens", Config.value("tokens", "min"), Config.value("tokens", "max"), true)
	reset()


## Puts both meters back to their start values and turns the cap back on
## (called when a ride starts).
func reset() -> void:
	set_first_shop_done(false)
	rage.set_value(Config.value("rage", "start"))
	tokens.set_value(Config.value("tokens", "start"))


## Called when shop 1 is finished or the auto drives past it.
func finish_first_shop() -> void:
	set_first_shop_done(true)


## Turns the "rage capped until shop 1" rule off (done = true) or on.
## The debug panel uses this too.
func set_first_shop_done(done: bool) -> void:
	first_shop_done = done
	rage.ceiling = INF if done else float(Config.value("rage", "cap_before_first_shop"))
	if not done and rage.value > rage.ceiling:
		rage.set_value(rage.ceiling)
	rage_cap_changed.emit(not done)
