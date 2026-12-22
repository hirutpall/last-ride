class_name D17FinisherBag
## Draft 17 fix ([d17_random]): the order of the Level 2 finishers. Each fight
## shuffles all of them into a bag and plays the bag out before shuffling
## again, never the same one twice in a row. The first finisher of the last
## playthrough is remembered in user://finishers.cfg, so this playthrough
## always starts with a different one, even after closing the game.

const FILE := "user://finishers.cfg"

## Tests point this at another file.
static var file := FILE

var _rng := RandomNumberGenerator.new()
var _bag: Array = []
var _last := ""
var _first_done := false


static func on() -> bool:
	return Config.has_value("d17_random", "enabled") and bool(Config.value("d17_random", "enabled"))


func _init() -> void:
	_rng.randomize()


func next(list: Array) -> String:
	if list.is_empty():
		return ""
	_bag = _bag.filter(func(n: String) -> bool: return list.has(n))
	if _bag.is_empty():
		_bag = list.duplicate()
		for i in range(_bag.size() - 1, 0, -1):
			var j := _rng.randi_range(0, i)
			var keep: Variant = _bag[i]
			_bag[i] = _bag[j]
			_bag[j] = keep
		# Not the one just played, nor the one that opened the last playthrough.
		var avoid := _last if _first_done else _load_first()
		if _bag.size() > 1 and _bag[0] == avoid:
			var k := _rng.randi_range(1, _bag.size() - 1)
			_bag[0] = _bag[k]
			_bag[k] = avoid
	_last = _bag.pop_front()
	if not _first_done:
		_first_done = true
		_save_first(_last)
	return _last


func _load_first() -> String:
	var c := ConfigFile.new()
	return str(c.get_value("last", "first", "")) if c.load(file) == OK else ""


func _save_first(n: String) -> void:
	var c := ConfigFile.new()
	c.set_value("last", "first", n)
	c.save(file)
