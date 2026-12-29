extends SceneTree
## The quick test. Start it with tests/run.sh, never by itself: that gives it a save folder of its own.
## It runs in the tiny project tests/runner. Each check (tests/checks/<name>.gd) runs the game in its own headless Godot, one after the other, with a time limit in real seconds.
## Inside a check everything is counted in game time (60 frames = 1 second), so a slow computer changes nothing.
## Result: a line "RESULT|name|PASS or FAIL|seconds|reason" for each, and "NEW ERROR|..." / "KNOWN ERROR|...".
## tests/known_errors.txt: old errors that do not count. Exit code: 0 = all passed, 1 = something failed, 3 = could not start.

const LIMITS := {"compile": 85, "settings": 30, "ride": 90, "yard": 120, "rooftop": 90, "palace": 120, "island": 120, "gauhati": 120, "port": 90, "save": 40}
const TITLES := {"compile": "Compile", "settings": "Settings file", "ride": "Ride", "yard": "Yard fight", "rooftop": "Rooftop fight",
	"palace": "Palace", "island": "Island", "gauhati": "Gauhati", "port": "Port", "save": "Save"}

var _known: PackedStringArray = []
var _tests := ""
var _place := ""
var _game := ""


func _initialize() -> void:
	if not "/.godot/quick_test/" in OS.get_user_data_dir().replace("\\", "/"):
		print("The quick test must be started with tests/run.sh (it would use the real saves). Nothing was run.")
		quit(3)
		return
	_tests = (get_script() as Script).resource_path.get_base_dir()
	_game = _tests.get_base_dir()
	_place = _game + "/.godot/quick_test"
	for line: String in FileAccess.get_file_as_string(_tests + "/known_errors.txt").split("\n"):
		if line.strip_edges() != "" and not line.begins_with("#"):
			_known.append(line.strip_edges())
	var names := Array(OS.get_cmdline_user_args())
	if names.is_empty():
		names = LIMITS.keys()
	for n: String in names:
		if not LIMITS.has(n):
			print("There is no check called '%s'. The checks: %s" % [n, ", ".join(LIMITS.keys())])
			quit(3)
			return
	var began := Time.get_ticks_msec()
	var bad := 0
	for n: String in names:
		if not await _run(n):
			bad += 1
	print("TOTAL|%d of %d passed|%.0f s" % [names.size() - bad, names.size(), (Time.get_ticks_msec() - began) / 1000.0])
	quit(1 if bad > 0 else 0)


func _run(n: String) -> bool:
	if n == "settings":
		var got: Array = load(_tests + "/checks/settings.gd").look(_game + "/data/draft4.cfg")
		print("RESULT|%s|%s|0 s|%s" % [TITLES[n], "PASS" if got[0] else "FAIL", got[1]])
		return got[0]
	var saves := "%s/save_%d_%s" % [_place, OS.get_process_id(), n]
	var log_file := "%s/%s.log" % [_place, n]
	DirAccess.make_dir_recursive_absolute(saves)
	if FileAccess.file_exists(log_file):
		DirAccess.remove_absolute(log_file)
	OS.set_environment("APPDATA", saves)   # the check inherits it: an empty save folder, only for this one
	var began := Time.get_ticks_msec()
	var late := false
	if n == "compile" and _new_class():   # Godot must learn a new class_name first, or it calls it unknown
		late = await _godot(["--log-file", _place + "/import.log", "--import"], began + int(LIMITS[n]) * 1000)
	if not late:
		late = await _godot(["--fixed-fps", "60", "--log-file", log_file, "--script", "%s/checks/%s.gd" % [_tests, n]], began + int(LIMITS[n]) * 1000)
	var said := FileAccess.get_file_as_string(log_file)
	var passed := false
	var why := "it stopped without an answer; see .godot/quick_test/%s.log" % n
	for line: String in said.split("\n"):
		if line.begins_with("CHECK|"):
			passed = line.begins_with("CHECK|PASS|")
			why = line.get_slice("|", 2).strip_edges()
	if late:
		passed = false
		why = "stuck: not finished after %d s" % LIMITS[n]
	var fresh := 0
	for e: String in _errors(said):
		var old := false
		for k: String in _known:
			old = old or k in e
		print(("KNOWN ERROR|" if old else "NEW ERROR|") + n + "|" + e)
		fresh += 0 if old else 1
	if fresh > 0:
		passed = false
		why += "; %d new error%s" % [fresh, "" if fresh == 1 else "s"]
	print("RESULT|%s|%s|%.0f s|%s" % [TITLES[n], "PASS" if passed else "FAIL", (Time.get_ticks_msec() - began) / 1000.0, why])
	_clear(saves)
	return passed


## Runs the game with these words; true = it was still running at `end` (ms) and has been stopped.
func _godot(words: Array, end: int) -> bool:
	var pid := OS.create_process(OS.get_executable_path(), ["--headless", "--path", _game] + words)
	while pid > 0 and OS.is_process_running(pid):
		await create_timer(0.1).timeout
		if Time.get_ticks_msec() > end:
			OS.kill(pid)
			await create_timer(0.5).timeout
			return true
	return false


## Is there a class_name in scripts/ that Godot's own list does not know yet?
func _new_class() -> bool:
	var list := FileAccess.get_file_as_string(_game + "/.godot/global_script_class_cache.cfg")
	var name_ := RegEx.create_from_string("(?m)^class_name (\\w+)")
	var dirs := [_game + "/scripts"]
	while not dirs.is_empty():
		var dir: String = dirs.pop_back()
		for d: String in DirAccess.get_directories_at(dir):
			dirs.append(dir + "/" + d)
		for f: String in DirAccess.get_files_at(dir):
			if f.ends_with(".gd"):
				var m := name_.search(FileAccess.get_file_as_string(dir + "/" + f))
				if m and not '&"%s"' % m.get_string(1) in list:
					return true
	return false


## The errors in Godot's output, each once: "file:line message".
func _errors(said: String) -> Array:
	var found := []
	var lines := said.split("\n")
	for i in lines.size():
		var l := lines[i].strip_edges()
		if not (l.begins_with("SCRIPT ERROR:") or l.begins_with("ERROR:") or l.begins_with("USER ERROR:") or l.begins_with("SHADER ERROR:")):
			continue
		var at := ""
		for k in range(i + 1, mini(i + 4, lines.size())):
			var a := lines[k].strip_edges()
			if a.begins_with("at:"):
				at = a.get_slice("(", a.get_slice_count("(") - 1).trim_suffix(")")
				break
		var one := (at + " " + l).strip_edges()
		if not one in found:
			found.append(one)
	return found


func _clear(dir: String) -> void:
	for f: String in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir + "/" + f)
	for d: String in DirAccess.get_directories_at(dir):
		_clear(dir + "/" + d)
	DirAccess.remove_absolute(dir)
