class_name D29Save
extends RefCounted
## Draft 29: what stays of the Gauhati stage when the game is closed: user://gauhati.cfg [gauhati]: at4 (Draft 30; at, at2, at3: earlier plans of the city), yaw, seen (places he has
## been to). Apart from the island's file and the checkpoints. Deleting the file: he begins at Latasil again.

static var file := "user://gauhati.cfg"   # (tests: another one)


static func value(key: String, other: Variant) -> Variant:
	var c := ConfigFile.new()
	c.load(file)
	return c.get_value("gauhati", key, other)


static func put(all: Dictionary) -> void:
	var c := ConfigFile.new()
	c.load(file)
	for k: String in all:
		c.set_value("gauhati", k, all[k])
	c.save(file)
