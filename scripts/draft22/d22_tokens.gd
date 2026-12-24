class_name D22Tokens
extends RefCounted
## The player's tokens, kept in user://tokens.cfg. Later (see DEVELOPMENT_LOG.md) they buy clothes and
## other cosmetics through the pause menu. `once(id, n)` pays a thing only the first time ever.

static var file := "user://tokens.cfg"  # (tests use another one)


static func _open() -> ConfigFile:
	var c := ConfigFile.new()
	c.load(file)
	return c


static func total() -> int:
	return int(_open().get_value("tokens", "total", 0))


## Draft 24: earned on the way (no id: again and again).
static func add(n: int) -> void:
	var c := _open()
	c.set_value("tokens", "total", int(c.get_value("tokens", "total", 0)) + n)
	c.save(file)


## Draft 24 (D24Shops): false = he has not got so many.
static func spend(n: int) -> bool:
	var c := _open()
	var has := int(c.get_value("tokens", "total", 0))
	if has < n:
		return false
	c.set_value("tokens", "total", has - n)
	c.save(file)
	return true


static func has_paid(id: String) -> bool:
	return bool(_open().get_value("paid", id, false))


## true: they were new and have been added.
static func once(id: String, n: int) -> bool:
	var c := _open()
	if bool(c.get_value("paid", id, false)):
		return false
	c.set_value("paid", id, true)
	c.set_value("tokens", "total", int(c.get_value("tokens", "total", 0)) + n)
	c.save(file)
	print("[D22Tokens] +%d for %s, now %d (d22_tokens.gd; %s)" % [n, id, c.get_value("tokens", "total"), file])
	return true


## Draft 24 (D24Save.forget): as if `id` had never been paid; its tokens go back too.
static func take_back(id: String, n: int) -> void:
	var c := _open()
	if not bool(c.get_value("paid", id, false)):
		return
	c.set_value("paid", id, false)
	c.set_value("tokens", "total", maxi(int(c.get_value("tokens", "total", 0)) - n, 0))
	c.save(file)
