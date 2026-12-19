class_name Meter
extends RefCounted
## One number with limits that tells everyone when it changes.
## Used for the driver's rage and the player's tokens, and reusable for any
## future meter (health, police heat, other characters).

## Emitted after the value changes.
signal changed(new_value: float, old_value: float)

var meter_name: String
var value := 0.0
var min_value := 0.0
var max_value := 100.0
## If false the value may go above max_value. Rage needs this: the GDD's
## worked examples reach 110-120 on the third STOP.
var clamp_to_max := true
## A temporary upper limit (INF = none). Rage uses it: capped at 99 until
## shop 1 is finished.
var ceiling := INF

## Draft 10 Y2: while true the value ignores every change (the pending snap
## holds rage at 100 this way). Set and cleared by main.gd.
var locked := false


func _init(p_name: String, p_min: float, p_max: float, p_clamp_to_max: bool = true) -> void:
	meter_name = p_name
	min_value = p_min
	max_value = p_max
	clamp_to_max = p_clamp_to_max
	value = p_min


## Sets the value within the limits. `ignore_ceiling` is for debug tools only.
func set_value(new_value: float, ignore_ceiling := false) -> void:
	if locked:
		return
	new_value = maxf(new_value, min_value)
	if clamp_to_max:
		new_value = minf(new_value, max_value)
	if not ignore_ceiling:
		# Never raise it past the ceiling (if a debug tool already put it
		# higher, it just can't climb further).
		new_value = minf(new_value, maxf(ceiling, value))
	if is_equal_approx(new_value, value):
		return
	var old := value
	value = new_value
	changed.emit(value, old)


func add(amount: float) -> void:
	set_value(value + amount)


## How full the meter is, from 0.0 to 1.0 (for drawing bars).
func ratio() -> float:
	return ratio_of(value)


## Where any number would sit on this meter, from 0.0 to 1.0.
func ratio_of(amount: float) -> float:
	return clampf((amount - min_value) / (max_value - min_value), 0.0, 1.0)
