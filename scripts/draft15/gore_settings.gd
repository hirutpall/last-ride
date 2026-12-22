class_name GoreSettings
extends RefCounted
## Draft 15 (designer change): the player's GORE options (pause menu ->
## GORE), saved in user://gore.cfg so they stay between games. Each option
## switches one part of the power-up taunt Level 2 finishers on or off; the
## defaults and the names shown come from [gore_menu] options in
## data/draft4.cfg. D15PowerL2 asks GoreSettings.on("<key>").

const PATH := "user://gore.cfg"

static var _values := {}
static var _loaded := false


## The options: [key, name shown, default on].
static func options() -> Array:
	return Config.value("gore_menu", "options")


## Draft 18: under 18 (D18Age): gore stays off.
static func locked() -> bool:
	return D18Age.minor()


## Draft 18: gore at all: the GORE master switch, and never for under 18.
static func gore() -> bool:
	return not locked() and on("gore")


## Blood on hits, knockouts and executions; heads and limbs coming off.
static func blood_on() -> bool:
	return bool(Config.value("d6_execute", "gore")) and gore()


static func on(key: String) -> bool:
	if key in ["blood", "head_pieces", "blood_drops", "xray", "cracks"] and not gore():
		return false
	_load()
	if _values.has(key):
		return bool(_values[key])
	for o: Array in options():
		if String(o[0]) == key:
			return bool(o[2])
	return true


static func set_on(key: String, value: bool) -> void:
	_load()
	_values[key] = value
	var cf := ConfigFile.new()
	for k: String in _values:
		cf.set_value("gore", k, _values[k])
	cf.save(PATH)


## Back to the defaults (and the saved file removed).
static func reset() -> void:
	_values.clear()
	_loaded = true
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	var cf := ConfigFile.new()
	if cf.load(PATH) == OK and cf.has_section("gore"):
		for k: String in cf.get_section_keys("gore"):
			_values[k] = bool(cf.get_value("gore", k))
