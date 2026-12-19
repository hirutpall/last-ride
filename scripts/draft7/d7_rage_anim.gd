class_name D7RageAnim
extends RefCounted
## Draft 7 designer change: the brute's rage before his shoulder charge,
## built in code from the poses in [d7_rage] with the taunt's pose solver
## (through D7StepBackAnim.build), not looping. D6Attacks._begin plays it
## over the charge warning (the window in which Player 1 must dash),
## stretched to fill it: he throws his chest out with his arms wide, roars
## with his head back and his fists up, then drops into a low lean, from
## which the rush ("shoulder_charge") blends on.
##
##   D7RageAnim.install(rig)   # once (D7Taunt.setup does it)
##
## If a pose looks wrong, change it in [d7_rage]; check it in the taunt
## preview scene (C cycles to "brute_rage").

const NAME := "brute_rage"


static func install(rig: D4Rig, rebuild := false) -> Animation:
	var lib := D4Animations.library()
	if lib.has_animation(NAME) and not rebuild:
		return lib.get_animation(NAME)
	var a := D7StepBackAnim.build(rig.skeleton, "d7_rage")
	a.loop_mode = Animation.LOOP_NONE
	if lib.has_animation(NAME):
		lib.remove_animation(NAME)
	lib.add_animation(NAME, a)
	print("[D7RageAnim] built %s: %.2f s (d7_rage_anim.gd install; poses in [d7_rage])" % [NAME, a.length])
	return a
