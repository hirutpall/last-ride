class_name D20Hurl
## Draft 20 (designer): how hard Player 1 throws a man off the roof ([d20_hurl]): from the
## strength he puts into it and the man's weight comes the speed, and from the speed the way
## he flies (D15PowerL2._step_throw swings him, D20Finish.hurl flies him).

const G := 9.8


static func on() -> bool:
	return Config.has_value("d20_hurl", "enabled") and bool(Config.value("d20_hurl", "enabled"))


static func f(key: String) -> float:
	return float(Config.value("d20_hurl", key))


## (along the ground, up) in m/s, so that he is `clear_wall` metres high over the wall `far`
## metres away, thrown from `high`: first steeper, then harder.
static func launch(far: float, high: float) -> Vector2:
	var speed := sqrt(2.0 * f("strength") / f("weight"))
	var angle := deg_to_rad(f("angle"))
	for i in 40:
		var v := Vector2(cos(angle), sin(angle)) * speed
		var t := far / v.x
		if high + v.y * t - G * 0.5 * t * t >= f("clear_wall"):
			return v
		if angle < deg_to_rad(40.0):
			angle += deg_to_rad(2.0)
		else:
			speed *= 1.05
	return Vector2(cos(angle), sin(angle)) * speed
