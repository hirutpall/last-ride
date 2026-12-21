extends Node3D
## Draft 15: the finisher preview (scenes/test/finisher_preview.tscn, F6).
## Player 1 and a driver face each other; the finisher plays on both.
##   1 / 2      Power Punch / Break Hands
##   Space      play again
##   P          pause / go on
##   Tab        side camera / behind camera
##   G          gore on / off (here only; the game reads [power_taunt_l2] gore)
## The poses are numbers in [fin_*_anim] in data/draft4.cfg; the hit and the
## pull times in [power_taunt_l2] (punch_hit, hands_pull, hands_fall).

var p: D4Rig
var v: D4Rig
var finisher := "power_punch"
var gore := true
var _t := 0.0
var _key := false
var _fell := false
var _paused := false
var _cams: Array[Camera3D] = []
var _cam := 0
var _label: Label


func _ready() -> void:
	_build_world()
	p = D4Rig.new()
	p.setup(HumanoidRig.Look.PLAYER, Config.value("humanoid", "player_shirt_color"))
	add_child(p)
	v = D4Rig.new()
	v.setup(HumanoidRig.Look.DRIVER, Color(0.75, 0.7, 0.55))
	add_child(v)
	D15FinisherAnim.install(p, true)
	gore = bool(Config.value("power_taunt_l2", "gore"))
	_build_cameras()
	_label = Label.new()
	_label.position = Vector2(16, 12)
	_label.add_theme_font_size_override("font_size", 20)
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(_label)
	await get_tree().create_timer(0.4).timeout
	_restart()


func _restart() -> void:
	_t = 0.0
	_key = false
	_fell = false
	p.position = Vector3(0, 0, -0.9)
	p.rotation = Vector3(0, PI, 0)  # a rig faces -Z: turned to face +Z
	var stand := float(Config.value("power_taunt_l2", "punch_stand" if finisher == "power_punch" else "hands_stand"))
	v.position = Vector3(0, 0, -0.9 + stand)
	v.rotation = Vector3.ZERO
	for j: String in ["head", "l_elbow", "l_wrist", "r_elbow", "r_wrist"]:
		v.joints[j].visible = true
	for c in get_children():
		if c.name.begins_with("Piece"):
			c.queue_free()
	if finisher == "power_punch":
		p.play(String(Config.value("power_taunt_l2", "punch_clip")), 1.0, 0.0)
		v.play("stunned", 1.0, 0.0)
	else:
		p.play(String(Config.value("power_taunt_l2", "hands_clip")), 1.0, 0.0)
		v.play(String(Config.value("power_taunt_l2", "hands_victim_clip")), 1.0, 0.0)


func _process(delta: float) -> void:
	if _paused:
		return
	_t += delta
	var c := "power_taunt_l2"
	if finisher == "power_punch":
		if not _key and _t >= float(Config.value(c, "punch_hit")):
			_key = true
			AudioCues.play("fin_punch_crunch")
			if gore:
				v.joints["head"].visible = false
			v.play("knockdown", 1.0, 0.0)
	else:
		if not _key and _t >= float(Config.value(c, "hands_pull")):
			_key = true
			AudioCues.play("fin_arm_snap")
			if gore:
				for lr in ["l_", "r_"]:
					var piece := Node3D.new()
					piece.name = "Piece" + lr
					add_child(piece)
					for j in [lr + "elbow", lr + "wrist"]:
						for m in v.joints[j].get_children():
							if m is MeshInstance3D:
								var copy: MeshInstance3D = m.duplicate()
								piece.add_child(copy)
								copy.global_transform = m.global_transform
						v.joints[j].visible = false
					piece.reparent(p.joints[("r_" if lr == "l_" else "l_") + "wrist"], true)
		if _key and not _fell and _t >= float(Config.value(c, "hands_fall")):
			_fell = true
			v.play("knockdown", 1.0, 0.0)
	_label.text = "%s   t = %.2f s   gore %s\n1 Power Punch   2 Break Hands   Space again   P pause   Tab camera   G gore" % [finisher, _t, "on" if gore else "off"]


func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo):
		return
	match (e as InputEventKey).keycode:
		KEY_1:
			finisher = "power_punch"
			_restart()
		KEY_2:
			finisher = "break_hands"
			_restart()
		KEY_SPACE:
			_restart()
		KEY_P:
			_paused = not _paused
			p.anim.speed_scale = 0.0 if _paused else 1.0
			v.anim.speed_scale = 0.0 if _paused else 1.0
		KEY_TAB:
			_cam = (_cam + 1) % _cams.size()
			_cams[_cam].current = true
		KEY_G:
			gore = not gore
			_restart()


func _build_world() -> void:
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(12, 12)
	floor_mesh.mesh = plane
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.42, 0.42, 0.45)
	floor_mesh.material_override = m
	add_child(floor_mesh)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.2, 0.22, 0.27)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.6, 0.65)
	env.environment.ambient_light_energy = 0.7
	add_child(env)


func _build_cameras() -> void:
	for spec: Array in [[Vector3(3.2, 1.5, -0.4), Vector3(0, 1.1, -0.4)], [Vector3(-0.6, 1.9, -3.4), Vector3(0, 1.1, 0)]]:
		var cam := Camera3D.new()
		add_child(cam)
		cam.look_at_from_position(spec[0], spec[1])
		_cams.append(cam)
	_cams[0].current = true
