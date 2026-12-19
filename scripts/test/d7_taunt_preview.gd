extends Node3D
## Draft 7 Milestone 1: the taunt preview (scenes/test/taunt_preview.tscn,
## F6). Player 1 on a plain floor plays "taunt_cigarette".
##   Space        play / pause (at the end: plays again)
##   Left, Right  step one frame back / forward (pauses)
##   R            restart from 0
##   Tab          behind camera / side camera
## The time, the pose being reached and the events reached so far show at
## the top (the markers lit, drop and stomp are what the fight listens to).
## The poses are numbers in [d7_taunt_anim]; change one and run again.

const FRAME := 1.0 / 30.0

var rig: D4Rig
var props: D7TauntProps
var _cams: Array[Camera3D] = []
var _cam := 0
var _label: Label
## The clip shown (C switches: the taunt or the attackers' step back).
var clip := D7TauntAnim.NAME


func _ready() -> void:
	_build_world()
	rig = D4Rig.new()
	rig.setup(HumanoidRig.Look.PLAYER, Config.value("humanoid", "player_shirt_color"))
	add_child(rig)
	D7TauntAnim.install(rig, true)
	D7StepBackAnim.install(rig, true)
	D7RageAnim.install(rig, true)
	props = D7TauntProps.attach(rig)
	rig.play("fight_idle")
	_build_cameras()
	_build_label()
	await get_tree().create_timer(0.6).timeout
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


## Player 1 faces -Z, so "behind" is +Z; his right side is +X.
func _build_cameras() -> void:
	for spot: Array in [[Vector3(0.6, 1.7, 3.0), Vector3(0, 1.0, 0)], [Vector3(2.6, 1.3, -0.2), Vector3(0, 1.0, -0.2)]]:
		var c := Camera3D.new()
		c.fov = 50.0
		add_child(c)
		c.look_at_from_position(spot[0], spot[1])
		_cams.append(c)
	_cams[0].current = true


func _build_label() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_label = Label.new()
	_label.position = Vector2(20, 14)
	_label.add_theme_font_size_override("font_size", 22)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 6)
	layer.add_child(_label)


func _restart(blend := 0.15) -> void:
	props.fired.clear()
	rig.anim.play(clip, blend)
	rig.anim.seek(0.0, true)


func _process(_delta: float) -> void:
	if _label == null:
		return
	var playing := rig.anim.assigned_animation == clip
	var t := rig.anim.current_animation_position if playing else 0.0
	var sec: String = {D7TauntAnim.NAME: "d7_taunt_anim", D7StepBackAnim.NAME: "d7_step_back", D7StepBackAnim.IN_NAME: "d7_step_in", D7RageAnim.NAME: "d7_rage"}[clip]
	var names: Array = Config.value(sec, "pose_names")
	var times: Array = Config.value(sec, "pose_times")
	var pose := ""
	for i in times.size():
		if t <= float(times[i]) + 0.001:
			pose = "%s (%.2f s)" % [names[i], times[i]]
			break
	var reached: Array[String] = []
	for ev: Array in (Config.value("d7_taunt_anim", "events") if clip == D7TauntAnim.NAME else []):
		if t >= float(ev[0]) - 0.001:
			reached.append("%s %.2f" % [ev[1], ev[0]])
	_label.text = "PREVIEW  %s   %.2f / %.2f s   %s\nnext pose: %s\nevents reached: %s\nSpace play/pause   Left/Right one frame   R restart   Tab camera (%s)   C clip" % [clip,
			t, rig.length_of(clip), "playing" if rig.anim.is_playing() else "paused",
			pose, ", ".join(reached), "behind" if _cam == 0 else "side"]


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed):
		return
	match event.physical_keycode:
		KEY_SPACE:
			if event.echo:
				return
			if rig.anim.assigned_animation != clip or rig.anim.current_animation_position >= rig.length_of(clip) - 0.001:
				_restart()
			elif rig.anim.is_playing():
				rig.anim.pause()
			else:
				rig.anim.play()
		KEY_LEFT, KEY_RIGHT:
			_step(-FRAME if event.physical_keycode == KEY_LEFT else FRAME)
		KEY_R:
			if not event.echo:
				_restart()
		KEY_C:
			if not event.echo:
				var all := [D7TauntAnim.NAME, D7StepBackAnim.NAME, D7StepBackAnim.IN_NAME, D7RageAnim.NAME]
				clip = all[(all.find(clip) + 1) % all.size()]
				_restart()
		KEY_TAB:
			if not event.echo:
				_cam = (_cam + 1) % _cams.size()
				_cams[_cam].current = true
	get_viewport().set_input_as_handled()


func _step(by: float) -> void:
	if rig.anim.assigned_animation != clip:
		_restart(0.0)  # no blend: stepping shows the clip itself
	rig.anim.pause()
	var t := clampf(rig.anim.current_animation_position + by, 0.0, rig.length_of(clip))
	rig.anim.seek(t, true)
