class_name D24Save
extends RefCounted
## Draft 24: what stays when the game is closed: user://island.cfg [island]: medkits, rebels (names), yards (numbers), scenes
## seen, jets (bought), jet (worn), auto (D24Auto). The tokens are in D22Tokens' file. Deleting the file begins the island anew.

static var file := "user://island.cfg"   # (tests: another one)


static func _open() -> ConfigFile:
	var c := ConfigFile.new()
	c.load(file)
	return c


static func value(key: String, other: Variant) -> Variant:
	return _open().get_value("island", key, other)


## The island from the beginning (pause menu, for testing). The boxes are full again, and their tokens go back.
static func forget() -> void:
	for k: String in value("jets", []):    # (what he has paid for them)
		D22Tokens.add(D24Robotics.price(k))
	if FileAccess.file_exists(file):
		DirAccess.remove_absolute(file)
	var worth: Array = Config.value("d24_treasure", "boxes")
	for i in worth.size():
		D22Tokens.take_back("island_box_%d" % i, int(worth[i]))


static func put(key: String, v: Variant) -> void:
	var c := _open()
	c.set_value("island", key, v)
	c.save(file)
