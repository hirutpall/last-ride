extends Node
## Global "Config" (autoload). Loads every Draft 1 number from data/draft1.cfg.
##
## Use it from any script like this:
##     var speed: float = Config.value("auto", "speed")

const CONFIG_PATH := "res://data/draft1.cfg"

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
