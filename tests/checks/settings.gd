extends "check.gd"
## data/draft4.cfg can be read, and no [section] name stands in it twice (Godot would silently merge the two).


func _go() -> void:
	var path := "res://data/draft4.cfg"
	var c := ConfigFile.new()
	if c.load(path) != OK:
		done(false, "data/draft4.cfg cannot be read: " + error_string(c.load(path)))
		return
	var name_ := RegEx.create_from_string("^\\[([A-Za-z_][\\w.-]*)\\]\\s*$")
	var seen := {}
	var twice: PackedStringArray = []
	var n := 0
	for line: String in FileAccess.get_file_as_string(path).split("\n"):
		n += 1
		var m := name_.search(line)
		if m == null:
			continue
		var s := m.get_string(1)
		if seen.has(s):
			twice.append("[%s] in lines %d and %d" % [s, seen[s], n])
		seen[s] = n
	done(twice.is_empty(), "%d sections, no name twice" % seen.size() if twice.is_empty() else "twice: " + ", ".join(twice))
