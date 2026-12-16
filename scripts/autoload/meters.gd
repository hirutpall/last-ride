extends Node
## Global "Meters" (autoload): the driver's rage and the player's tokens.
##
## Any script can read or change them:
##     Meters.rage.add(20)
##     Meters.tokens.value
##     Meters.rage.changed.connect(my_function)
## Start values and limits come from data/draft1.cfg ([rage] and [tokens]).

var rage: Meter
var tokens: Meter


func _enter_tree() -> void:
	# Rage may go above its max (see Meter.clamp_to_max); tokens may not.
	rage = Meter.new("Rage", Config.value("rage", "min"), Config.value("rage", "max"), false)
	tokens = Meter.new("Tokens", Config.value("tokens", "min"), Config.value("tokens", "max"), true)
	reset()


## Puts both meters back to their start values (called when a ride starts).
func reset() -> void:
	rage.set_value(Config.value("rage", "start"))
	tokens.set_value(Config.value("tokens", "start"))
