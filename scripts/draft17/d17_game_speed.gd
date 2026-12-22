class_name D17GameSpeed
## Draft 17 fix: the one place where the fight slows the game down.
## Every slow-down (hit freeze, hit stop, combo focus, counter slow, finisher,
## Level 2 bone slow-mo) sets its own named factor and clears it when over;
## the game speed is always base * all the factors still on. Before, each one
## remembered "the speed before me" and put that back: when a hit freeze began
## inside a slow-mo and ended after it, it put the SLOW speed back for good.
## If the game stays slow: print D17GameSpeed.factors, it names who is on.

static var factors := {}  # name -> factor
static var _base := 1.0   # the speed without any (debug fast-forward: 4)
static var _applied := 1.0


static func slow(who: String, factor: float) -> void:
	_take_outside_change()
	factors[who] = maxf(factor, 0.001)
	_apply()


static func clear(who: String) -> void:
	if not factors.has(who):
		return
	_take_outside_change()
	factors.erase(who)
	_apply()


## A new scene or a restart: normal speed, nobody slowing.
static func reset() -> void:
	factors.clear()
	_base = 1.0
	_apply()


## Someone else set Engine.time_scale (a debug speed key): that is the new base.
static func _take_outside_change() -> void:
	if factors.is_empty():
		_base = Engine.time_scale
	elif not is_equal_approx(Engine.time_scale, _applied) and _applied > 0.0:
		_base = _base * Engine.time_scale / _applied


static func _apply() -> void:
	var speed := _base
	for who: String in factors:
		speed *= float(factors[who])
	_applied = speed
	Engine.time_scale = speed
