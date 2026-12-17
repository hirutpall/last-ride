extends Node3D
## Draft 3 test scene: the whole freeflow fight (FreeflowSession) on a flat
## roadside strip, without playing the ride first. The real game starts the
## same fight after the snap (scripts/main.gd).
## Open scenes/test/freeflow_arena.tscn and press F6.
##
## Controls:  WASD / left stick   move (and choose the target by direction)
##            F / ATTACK          lunge and strike; tap again to chain
##            Q / COUNTER         only while the red ! shows above a driver
##            Space / DODGE       roll away from the nearest driver
##            drag the right side of the screen to turn the camera
## Debug (FreeflowSession, also in the real game's fight):
##            Z  slow motion (x1, x0.5, x0.25, x0.1)
##            P  drivers passive on/off (stop attacking, for practising)
##            B  bring in Drivers B to F at once (no call; autos already parked)
##            K  put the current target (or nearest driver) one strike from
##               a knockdown
##            J  skip the current target (or nearest driver) to his
##               finisher stage (4 knockdowns done)
##            H  set Player 1's health: 400, 200, 100 (low), 20, 400...
##            O  countdown -10 s
## Arena only:
##            R  restart the arena
##            C  call on first strike on/off (off: practise on Driver A alone)
##            V  show / hide the strike counts over the drivers (debug only:
##               the real game shows no counts)

var session: FreeflowSession
var fight: FreeflowFight
var player: FreeflowPlayer
var camera: FightCamera
var hud: FreeflowHud
var ending: FreeflowEnding
var reinforcements: FreeflowReinforcements
var show_counts := true
var _count_labels := {}


func _ready() -> void:
	Engine.time_scale = 1.0
	_build_world()
	session = FreeflowSession.new()
	add_child(session)
	# The road runs along z at x = -12 (see _build_world).
	session.start(Vector3.ZERO, Vector3(0, 0, -4.0), Vector3(-12, 0, 0), Vector3(0, 0, -1))
	session.restart_requested.connect(restart)
	fight = session.fight
	player = session.player
	camera = session.camera
	hud = session.hud
	ending = session.ending
	reinforcements = session.reinforcements
	for d in fight.drivers:
		_add_count_label(d)
	fight.driver_added.connect(_add_count_label)


func restart() -> void:
	Engine.time_scale = 1.0
	get_tree().reload_current_scene()


func cycle_health() -> void:
	session.cycle_health()


func spawn_extra_drivers() -> void:
	session.spawn_extra_drivers()


func one_from_knockdown() -> void:
	session.one_from_knockdown()


func skip_to_finisher() -> void:
	session.skip_to_finisher()


## Debug strike-count label over each driver's head.
func _add_count_label(driver: FreeflowDriver) -> void:
	var label := Label3D.new()
	label.font_size = 64
	label.outline_size = 14
	label.pixel_size = 0.004
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.position = Vector3(0, 3.1, 0)
	driver.add_child(label)
	_count_labels[driver] = label


func _count_text(d: FreeflowDriver) -> String:
	if d.is_out():
		return "%s  OUT" % d.letter
	if d.is_down():
		return "%s  DOWN (%d)" % [d.letter, d.knockdowns]
	if d.is_finisher_ready():
		return "%s  FINISHER-READY" % d.letter
	return "%s  %d/%d" % [d.letter, d.stage_strikes, d.strikes_needed()]


func _build_world() -> void:
	# A flat strip of ground with a piece of road along one side, like the
	# roadside where the snap stops the auto.
	_box(Vector3(60, 0.2, 60), Vector3(0, -0.1, 0), Color(0.45, 0.42, 0.35))
	_box(Vector3(8, 0.02, 60), Vector3(-12, 0.01, 0), Color(0.25, 0.25, 0.27))
	for z in range(-28, 30, 6):
		_box(Vector3(0.2, 0.03, 3), Vector3(-12, 0.02, z), Color(0.9, 0.9, 0.9))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 35, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.7, 0.85)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.7, 0.75)
	env.environment.ambient_light_energy = 0.6
	add_child(env)


func _box(size: Vector3, at: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.position = at
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	mesh.material_override = m
	body.add_child(mesh)
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	shape.shape = bs
	body.add_child(shape)
	add_child(body)


func _process(_delta: float) -> void:
	for d in fight.out_drivers:
		var out_label: Label3D = _count_labels.get(d)
		if out_label:
			out_label.visible = show_counts
			out_label.text = _count_text(d)
			out_label.modulate = Color(0.6, 0.6, 0.6)
	for d in fight.drivers:
		var label: Label3D = _count_labels.get(d)
		if label:
			label.visible = show_counts
			label.text = _count_text(d)
			label.modulate = Color(1, 0.85, 0.2) if d.is_wobbling() else Color.WHITE
	var lines: Array[String] = ["DRAFT 3 - Milestone 7: test arena   [%s]" % (
		FreeflowReinforcements.Phase.keys()[reinforcements.phase] if reinforcements.enabled else "CALL OFF")]
	lines.append_array(session.debug_lines())
	lines.append("Arena: R restart  C call on/off  V counts")
	hud.debug_label.text = "\n".join(lines)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_R:
				restart()
			KEY_C:
				reinforcements.enabled = not reinforcements.enabled
			KEY_V:
				show_counts = not show_counts


func _exit_tree() -> void:
	Engine.time_scale = 1.0
