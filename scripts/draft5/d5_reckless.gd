class_name D5Reckless
extends Node
## The taunt's effect (GDD "Heavy attack" and designer decision 1): for its
## few seconds, drivers' heavy attacks do heavy_damage times their build's
## damage (Fat 45, Normal 30, Thin 21) and show their counter icon for
## icon_time seconds; their heavy wind-up is heavy_windup so the icon fits.
## The rest of the time heavies are as in Draft 4.
## A swing keeps the numbers it started with. Milestone 5's taunt starts it
## once its animation has finished; until then the arena's 9 key does.
## Numbers: [d5_reckless].

signal started
signal ended

var fight: D4Fight
var active := false
var time_left := 0.0
## For tests: heavies swung while active.
var heavies_swung := 0


## Starts the effect for `seconds` (default [d5_reckless] duration), or
## restarts it.
func start(seconds := -1.0) -> void:
	time_left = seconds if seconds >= 0.0 else float(Config.value("d5_reckless", "duration"))
	if not active:
		active = true
		started.emit()
	_apply()


func stop() -> void:
	if not active:
		return
	active = false
	time_left = 0.0
	_apply()
	ended.emit()


func _physics_process(delta: float) -> void:
	if not active:
		return
	if fight and fight.finisher_running:
		return  # the finisher pauses it, like the countdown
	time_left -= delta
	if time_left <= 0.0:
		stop()
	else:
		_apply()  # drivers added meanwhile


## Sets every driver's heavy numbers for now.
func _apply() -> void:
	if fight == null:
		return
	for d: D4Driver in fight.drivers:
		if not is_instance_valid(d):
			continue
		if active:
			d.heavy_scale = float(Config.value("d5_reckless", "heavy_damage"))
			d._icon_time = float(Config.value("d5_reckless", "icon_time"))
			d._windup = float(Config.value("d5_reckless", "heavy_windup")[d.build])
		else:
			d.heavy_scale = 1.0
			d._icon_time = float(Config.value("d4_counter", "icon_time"))
			d._windup = float(Config.value("d4_brain", "punch_windup")[d.build])
