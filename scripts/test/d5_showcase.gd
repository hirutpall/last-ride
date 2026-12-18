extends "res://scripts/test/humanoid_showcase.gd"
## Draft 5 Milestone 1 test scene: every Mixamo clip (Draft 4's and the five
## new Draft 5 ones) on every body that shares the skeleton: Player 1, the
## three driver builds (Fat, Normal, Thin and tall) and three NPCs in the new
## NPC look. Open scenes/test/d5_showcase.tscn and press F6.
##
## Keys: as in the Draft 3 showcase (Left / Right animation, Up / Down speed,
## Space pause, H head look, Q / E or right-drag to turn, wheel to zoom), plus
##        N   new NPC looks
##        D   show / hide two NPCs pulling a downed driver away (Fat, Thin)
##        1-5 jump to the Draft 5 clips (taunt, npc_taunt, npc_scared, drag,
##            dragged)

var _npc_first := 0
var _drags: Array = []  # [D5Drag, puller, driver, start position]


func _build_characters() -> void:
	for child in get_children():
		if child is D4Rig or child is Label3D:
			child.queue_free()
	rigs.clear()
	var p1 := D5Rig.new()
	p1.setup(HumanoidRig.Look.PLAYER, Config.value("humanoid", "player_shirt_color"))
	_place(p1, Vector3(-3.0, 0, 0), "PLAYER 1")
	var shirt: Color = Config.value("humanoid", "driver_shirt_color")
	var trousers: Array = Config.value("humanoid", "driver_trouser_colors")
	var towels: Array = Config.value("humanoid", "driver_towels")
	var builds := [D4Builds.Build.FAT, D4Builds.Build.NORMAL, D4Builds.Build.THIN]
	for i in 3:
		var d := D5Rig.new()
		d.build = builds[i]
		d.setup(HumanoidRig.Look.DRIVER, shirt, towels[i], trousers[i])
		_place(d, Vector3(-1.0 + i * 2.0, 0, 0), D4Builds.name_of(builds[i]).to_upper() + " DRIVER")
	for i in 3:
		var n := D5Rig.new()
		n.setup_npc(_npc_first + i)
		_place(n, Vector3(-2.0 + i * 2.0, 0, -3.0), "NPC %d" % (_npc_first + i + 1))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_D:
			_toggle_drags()
			return
		if event.keycode == KEY_N:
			_npc_first += 3
			_build_characters()
			_play_current()
			return
		if event.keycode >= KEY_1 and event.keycode <= KEY_5:
			_jump_to(D5Rig.CLIPS[event.keycode - KEY_1][0])
			return
	super(event)


func _process(delta: float) -> void:
	super(delta)
	_title.text = "DRAFT 5   " + _title.text
	_info.text += "\nN: new NPC looks   1-5: taunt, npc_taunt, npc_scared, drag, dragged   D: pulling pairs"
	for d: Array in _drags:
		if (d[2] as Node3D).global_position.distance_to(d[3]) > 3.0:
			(d[2] as Node3D).global_position = d[3]


func _list() -> Array:
	return D5Rig.all_clips()


func _jump_to(clip: String) -> void:
	var list := _list()
	for i in list.size():
		if list[i][0] == clip:
			index = i
			_play_current()
			return


func _toggle_drags() -> void:
	if not _drags.is_empty():
		for d: Array in _drags:
			for n: Node in [d[0], d[1], d[2]]:
				n.queue_free()
		_drags.clear()
		return
	var builds := [D4Builds.Build.FAT, D4Builds.Build.THIN]
	for i in 2:
		var driver := D5Rig.new()
		driver.build = builds[i]
		driver.setup(HumanoidRig.Look.DRIVER, Config.value("humanoid", "driver_shirt_color"),
				false, Config.value("humanoid", "driver_trouser_colors")[i + 1])
		add_child(driver)
		# Lying with his feet towards the camera side (+X), pulled to -X.
		driver.rotation.y = -PI / 2.0
		driver.global_position = Vector3(1.5 - i * 0.0, 0, 3.0 + i * 2.0)
		var npc := D5Rig.new()
		npc.setup_npc(i)
		add_child(npc)
		var drag := D5Drag.new()
		add_child(drag)
		drag.begin(npc, driver)
		drag.moving = true
		_drags.append([drag, npc, driver, driver.global_position])
