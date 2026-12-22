class_name D18Story
extends RefCounted
## Draft 18: what the player has bought on this ride. Set by D18Stops, read by
## the conversations, the outfit (D18Suit) and the fight opening. A new ride
## starts empty (main.gd _ready); a retry of the fight keeps it.

static var suit := false
static var flowers := false
static var drinks := false


static func reset() -> void:
	suit = false
	flowers = false
	drinks = false
