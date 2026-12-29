extends RefCounted
## data/draft4.cfg can be read, and no [section] name stands in it twice (Godot would silently merge the two).
## Needs nothing of the game, so quick_test.gd asks it directly.


static func look(path: String) -> Array:
	var c := ConfigFile.new()
	var error := c.load(path)
	if error != OK:
		return [false, "data/draft4.cfg cannot be read: " + error_string(error)]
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
	return [twice.is_empty(), "%d sections, no name twice" % seen.size() if twice.is_empty() else "twice: " + ", ".join(twice)]
