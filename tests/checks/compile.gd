extends "check.gd"
## Every .gd in scripts/ and every scene in scenes/ loads. The messages of Godot itself are read by quick_test.gd.


func _go() -> void:
	var all := 0
	var bad: PackedStringArray = []
	for f: String in _files("res://scripts", ".gd") + _files("res://scenes", ".tscn"):
		all += 1
		var r := load(f)
		if r == null or r is GDScript and not (r as GDScript).can_instantiate() and not (r as GDScript).is_abstract():
			bad.append(f)
	done(bad.is_empty(), "%d scripts and scenes load" % all if bad.is_empty() else "does not load: " + ", ".join(bad.slice(0, 20)))


func _files(dir: String, kind: String) -> Array:
	var list := []
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(kind):
			list.append(dir + "/" + f)
	for d: String in DirAccess.get_directories_at(dir):
		list.append_array(_files(dir + "/" + d, kind))
	return list
