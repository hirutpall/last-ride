class_name D22Foe
extends D20Enemy
## Draft 22: a palace guard in the fight (D22Arena): the rooftop's man (D20Enemy) with his own numbers
## and the palace's walls round him.

var sentry: D22Sentry


func _ready() -> void:
	super()
	_needed = Config.value("d22_fight", "strikes_needed")
