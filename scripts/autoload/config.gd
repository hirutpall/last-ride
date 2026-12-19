extends Node
## Global "Config" (autoload). Loads every number from data/draft4.cfg.
##
## Use it from any script like this:
##     var speed: float = Config.value("auto", "speed")

const CONFIG_PATH := "res://data/draft4.cfg"

var _file := ConfigFile.new()


func _enter_tree() -> void:
	var error := _file.load(CONFIG_PATH)
	if error != OK:
		push_error("Config: could not load %s (error %d)" % [CONFIG_PATH, error])


## Returns the value stored under [section] key = ... in the data file.
func value(section: String, key: String) -> Variant:
	if not _file.has_section_key(section, key):
		push_error("Config: missing value [%s] %s in %s" % [section, key, CONFIG_PATH])
		return null
	return _file.get_value(section, key)


## Changes a value for this run only (the data file is not touched). The
## Draft 5 scenes use it to put Draft 5's own timings in place of Draft 4's.
func override(section: String, key: String, v: Variant) -> void:
	_file.set_value(section, key, v)


## True if [section] key exists in the data file (Draft 9: optional colour keys).
func has_value(section: String, key: String) -> bool:
	return _file.has_section_key(section, key)
