extends "res://scripts/test/humanoid_showcase.gd"
## Draft 4 Milestone 1 test scene: Player 1 and Drivers A to F in the Draft 4
## bodies playing the Mixamo animations (every move on every build), in the
## Draft 4 look (dark skin, heavy moustache, khaki shirt, own trousers) and their
## body builds. Driver A is always Fat; B to F get a random build.
## Open scenes/test/d4_showcase.tscn and press F6.
##
## Keys: as in the Draft 3 showcase (Left / Right animation, Up / Down speed,
## Space pause, H head look, Q / E or right-drag to turn, wheel to zoom), plus
##        R   roll new random builds for Drivers B to F
##        B   show all three builds side by side (Fat, Normal, Thin) instead

var _rng := RandomNumberGenerator.new()
## The build each driver got (A to F), for tests.
var builds: Array[int] = []
var side_by_side := false


func _build_characters() -> void:
	for child in get_children():
		if child is D4Rig or child is Label3D:
			child.queue_free()
	rigs.clear()
	var p1 := D4Rig.new()
	p1.setup(HumanoidRig.Look.PLAYER, Config.value("humanoid", "player_shirt_color"))
	_place(p1, Vector3(0, 0, 0), "PLAYER 1")
	var names: Array = Config.value("humanoid", "driver_names")
	var shirt: Color = Config.value("humanoid", "driver_shirt_color")
	var trousers: Array = Config.value("humanoid", "driver_trouser_colors")
	var towels: Array = Config.value("humanoid", "driver_towels")
	if side_by_side:
		builds = [D4Builds.Build.FAT, D4Builds.Build.NORMAL, D4Builds.Build.THIN]
	else:
		_rng.randomize()
		builds = D4Builds.pick_for_fight(_rng)
	var count := builds.size()
	for i in count:
		var d := D4Rig.new()
		d.build = builds[i]
		d.setup(HumanoidRig.Look.DRIVER, shirt, towels[i], trousers[i])
		var label := "%s  %s" % [D4Builds.name_of(builds[i]).to_upper(),
				"" if side_by_side else "DRIVER " + str(names[i])]
		_place(d, Vector3((i - (count - 1) / 2.0) * 2.0, 0, -3.0), label)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R:
			side_by_side = false
			_build_characters()
			_play_current()
			return
		if event.keycode == KEY_B:
			side_by_side = not side_by_side
			_build_characters()
			_play_current()
			return
	super(event)


func _process(delta: float) -> void:
	super(delta)
	_title.text = "DRAFT 4   " + _title.text
	_info.text += "\nR: new random builds for B-F   B: Fat / Normal / Thin side by side"


func _list() -> Array:
	return D4Animations.LIST
