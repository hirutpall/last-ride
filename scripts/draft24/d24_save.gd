class_name D24Save
extends RefCounted
## Draft 24: what stays when the game is closed: user://island.cfg [island]: medkits, rebels (names), yards (numbers), scenes
## seen, jets (bought), jet (worn), jets_tried (Draft 28: trials), katana, katana_worn (Draft 28), auto (D24Auto). The tokens are in D22Tokens' file. Deleting the file begins the island anew.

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
	if bool(value("katana", false)):
		D22Tokens.add(D24Robotics.price("katana"))
	for k: String in ["super_sprint", "super_car"]:      # Draft 35
		if bool(value(k, false)):
			D22Tokens.add(D24Robotics.price(k))
	if FileAccess.file_exists(file):
		DirAccess.remove_absolute(file)
	var worth := D24Treasure.all_ids()
	for id: String in worth:
		D22Tokens.take_back(id, worth[id])


static func put(key: String, v: Variant) -> void:
	var c := _open()
	c.set_value("island", key, v)
	c.save(file)
