class_name D4Animations
extends RefCounted
## Draft 4 animations: the Mixamo moves (assets/animations/mixamo/), turned
## into one library by scripts/tools/import_mixamo.gd. Every D4Rig (Fat,
## Normal, Thin, Player 1) plays the same library on its own bone lengths.
##
## Each animation may carry metadata from the import tool:
##   "hit_time"     seconds into a strike when it lands (strikes only);
##   "root_motion"  how far the original move slid the body (metres, in the
##                  Mixamo frame: +Z forward). The game moves bodies itself.

## Every move in showcase order: [name, what it is, who uses it].
const LIST := [
	["idle", "standing, relaxed", "Drivers / Player 1"],
	["fight_idle", "fighting stance", "All"],
	["walk", "walking", "All"],
	["run", "running", "All"],
	["strafe_left", "side step left", "All"],
	["strafe_right", "side step right", "All"],
	["step_back", "walking backwards", "All"],
	["dash", "quick dash", "Player 1"],
	["strike_jab", "chain strike: jab", "Player 1"],
	["strike_cross", "chain strike: cross", "Player 1"],
	["strike_hook", "chain strike: hook", "Player 1"],
	["strike_uppercut", "chain strike: uppercut", "Player 1"],
	["strike_body", "chain strike: body punches", "Player 1"],
	["strike_elbow", "chain strike: elbow", "Player 1"],
	["strike_front_kick", "chain strike: front kick", "Player 1"],
	["strike_roundhouse", "chain strike: roundhouse kick", "Player 1"],
	["strike_knee", "chain strike: knee", "Player 1"],
	["dodge_back", "counter / chain dodge: dodge back", "Player 1"],
	["counter_strike", "counter strike", "Player 1"],
	["driver_punch", "driver's attack", "Drivers"],
	["driver_block", "driver blocks", "Drivers"],
	["driver_counter", "driver counters", "Drivers"],
	["hit_head", "hit in the head", "All"],
	["hit_body", "hit in the body", "All"],
	["hit_heavy", "big hit, staggers back", "All"],
	["stunned", "dizzy (finisher ready)", "Drivers"],
	["knockdown", "knocked down", "Drivers"],
	["get_up", "gets up alone", "Drivers"],
	["helped_up", "pulled up by a helper", "Drivers"],
	["help_up", "helps a driver up", "Drivers"],
	["finisher", "finisher", "Player 1"],
	["finisher_react", "hit by the finisher", "Drivers"],
	["phone_call", "phone call", "Drivers"],
	["defeated", "defeated", "Player 1"],
]

static var _library: AnimationLibrary


## The shared library (loaded once).
static func library() -> AnimationLibrary:
	if _library == null:
		_library = load(Config.value("d4_animations", "library"))
	return _library


## The skeleton: [bone name, parent name, rest Transform3D] per bone.
static func bones() -> Array:
	return library().get_meta("bones")


## Seconds into `anim_name` when the strike lands (0 if not a strike).
static func hit_time(anim_name: String) -> float:
	var a := library().get_animation(anim_name)
	return a.get_meta("hit_time", 0.0) if a else 0.0
