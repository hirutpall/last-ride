class_name D18Escape
extends Node3D
## Draft 18 M6: the run for the lane ([d18_escape] in data/draft4.cfg). The six
## drivers are dead: everyone else runs away, "Cops are on the way ! RUN !",
## a countdown, sirens growing louder, chevrons on the ground and an arrow
## that points Player 1 to the yard's entrance lane. In the lane: `escaped`.
## Out of time: the police car comes and the game is over; RETRY runs again.

signal escaped

var main: Node
var session: D5Session
var yard: Node3D
var time_left := 20.0
var total := 20.0
var state := "run"  # run, caught, done
var _start_at := Vector3.ZERO
var _lane := 67.5
var _arrow: Node3D
var _marks: Array[Node3D] = []
var _beam: MeshInstance3D
var _ui: CanvasLayer
var _clock: Label
var _alert: Label
var _siren: AudioStreamPlayer
var _t := 0.0
var _dark: ColorRect


static func on() -> bool:
	return Config.has_value("d18_escape", "enabled") and bool(Config.value("d18_escape", "enabled"))


static func _c(key: String) -> Variant:
	return Config.value("d18_escape", key)


func begin(m: Node, s: D5Session, fight_yard: Node3D) -> void:
	main = m
	session = s
	yard = fight_yard
	_lane = float(Config.value("env_yard", "entrance_at"))
	_start_at = s.player.global_position
	s.fight.escaping = true
	s.camera.chase()
	for c in s.hud._root.get_children():
		if c is TouchButton or c is D5TauntButton or c is D6ExecuteButton:
			(c as Control).visible = false
			c.process_mode = Node.PROCESS_MODE_DISABLED
	s.hud.drivers_left_label.visible = false
	s.joins.process_mode = Node.PROCESS_MODE_DISABLED
	s.pulling.process_mode = Node.PROCESS_MODE_DISABLED
	_everyone_runs()
	_build_marks()
	_build_ui()
	_siren = AudioStreamPlayer.new()
	_siren.stream = AudioCues.stream_of("police_siren")
	if _siren.stream == null:
		_siren.stream = PlaceholderSounds.siren()
	_siren.bus = AudioCues.BUS
	add_child(_siren)
	if bool(_c("walk_first")):
		_walk_to_spot()
	else:
		_start_clock()


## Player 1 first walks by himself to a clear spot about 40 m from the lane, so
## the run is the same wherever the fight ended; then the countdown starts.
## Too far away or something in between: a short black, and he comes walking.
func _walk_to_spot() -> void:
	if main.night:
		main.night.go(float(D18Night._c("after_walk")), 6.0)
	state = "walk"
	_ui.visible = false
	session.hud.touch.visible = false
	var p := session.player
	p.collision_mask &= ~D28Solid.PEOPLE  # Draft 28: nobody of the crowd can hold him up now
	var wait := 3.0  # his last hit first
	while p.state != D4Player.State.FREE and wait > 0.0:
		await get_tree().physics_frame
		wait -= get_physics_process_delta_time()
	var pair := _find_spot()
	var spot: Vector3 = pair[0]
	if p.global_position.distance_to(spot) > float(_c("walk_max")) or not _clear(p.global_position, spot):
		await _black(1.0)
		p.global_position = pair[1]
		_look(spot)
		session.camera.begin(session.fight)
		await _black(0.0)
	var left := float(_c("walk_time"))
	while left > 0.0:
		var to := spot - p.global_position
		to.y = 0.0
		if to.length() < 0.35:
			break
		p.auto_walk = to.normalized() * float(_c("walk_pace"))
		await get_tree().physics_frame
		left -= get_physics_process_delta_time()
	p.auto_walk = Vector3.ZERO
	if left <= 0.0:  # held up by something: put him there
		await _black(1.0)
		p.global_position = spot
		await _black(0.0)
	_start_at = spot
	_ui.visible = true
	session.hud.touch.visible = true
	_start_clock()


## [the spot, where he comes walking from]: the first free pair of `spots`
## (metres along the yard from the lane, metres left of the road's centre).
func _find_spot() -> Array:
	var best := []
	for s: Vector2 in _c("spots"):
		var spot := _world(_lane + s.x, s.y)
		var go := (_world(_lane, float(_c("turn_side"))) - spot).normalized()
		var from := spot - go * float(_c("walk_from"))
		if best.is_empty():
			best = [spot, from]
		if _clear(from, spot) and _clear(spot, spot + go * 8.0):
			return [spot, from]
	return best


## Nothing solid on the way from a to b (a body's width).
func _clear(a: Vector3, b: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.4
	q.shape = ball
	q.collision_mask = session.player.collision_mask & D28Solid.VIEW
	q.exclude = [session.player.get_rid()]
	q.transform = Transform3D(Basis(), a + Vector3.UP * 0.8)
	var space := get_world_3d().direct_space_state
	if not space.intersect_shape(q, 1).is_empty():
		return false
	q.motion = b - a
	return space.cast_motion(q)[0] >= 0.999


func _look(at: Vector3) -> void:
	var to := at - session.player.global_position
	session.player.rotation.y = atan2(-to.x, -to.z)


func _black(to: float) -> void:
	var t := create_tween()
	t.tween_property(_dark, "color:a", to, 0.25)
	await t.finished


func _start_clock() -> void:
	# About 40 m in 20 s; from a far corner he gets the time the run needs.
	total = maxf(float(_c("seconds")), _path_length() / float(Config.value("d4_freeflow", "run_speed")) * float(_c("slack")) + float(_c("extra")))
	time_left = total
	state = "run"
	_t = 0.0
	if main.night:
		main.night.go(float(D18Night._c("after_escape")), total)
	_siren.volume_db = float(_c("siren_from_db"))
	_siren.play()
	var to := next_point() - session.player.global_position  # he (and the camera) turns to the lane
	session.player.rotation.y = atan2(-to.x, -to.z)


## (distance along the yard's road, metres left of its centre)
func yard_at(p: Vector3) -> Vector2:
	var l := yard.to_local(p)
	return Vector2(-l.z, -l.x)


func _world(d: float, s: float, h := 0.0) -> Vector3:
	return yard.to_global(Track.point(d, s, h))


## First to the lane's mouth in front of the shops, then into the lane.
func next_point() -> Vector3:
	var at := yard_at(session.player.global_position)
	if absf(at.x - _lane) > float(_c("lane_half")) and at.y < float(_c("turn_side")) + 6.0:
		return _world(_lane, float(_c("turn_side")))
	return _world(_lane, float(_c("goal_side")) + 2.0)


func _path_length() -> float:
	var at := yard_at(session.player.global_position)
	return at.distance_to(Vector2(_lane, float(_c("turn_side")))) + float(_c("goal_side")) - float(_c("turn_side"))


func _everyone_runs() -> void:
	var from := session.player.global_position
	for n: D5Npc in session.crowd.everyone:
		if not is_instance_valid(n) or not n.is_inside_tree() or not n.visible:
			continue
		var away := n.global_position - from
		away.y = 0.0
		away = away.normalized() if away.length() > 0.1 else Vector3.FORWARD
		n.home = n.global_position + away * float(_c("npc_run"))
		n.mind = D5Npc.Mind.WALKING
	for d in session.fight.drivers:
		if is_instance_valid(d) and d.is_npc and not d.out and d.has_method("flee"):
			d.flee()
	for a in session.joins.allies_fighting():
		if a.has_method("flee"):
			a.flee()


func _process(delta: float) -> void:
	if state != "run":
		return
	_t += delta
	time_left = maxf(time_left - delta, 0.0)
	_clock.text = "%d" % ceili(time_left)
	var hot := time_left <= 6.0
	_clock.add_theme_color_override("font_color", Color(1, 0.25, 0.2) if hot else Color.WHITE)
	_alert.modulate.a = 0.75 + 0.25 * sin(_t * TAU * 1.5)
	_siren.volume_db = lerpf(float(_c("siren_from_db")), float(_c("siren_to_db")), 1.0 - time_left / total)
	for n: D5Npc in session.crowd.everyone:
		if is_instance_valid(n) and n.visible and n.global_position.distance_to(session.player.global_position) > 45.0:
			n.visible = false
			n.process_mode = Node.PROCESS_MODE_DISABLED
	var p := session.player.global_position
	var to := next_point() - p
	to.y = 0.0
	_arrow.visible = to.length() > 1.0
	_arrow.global_position = p + to.normalized() * (1.5 + 0.2 * sin(_t * 9.0)) + Vector3.UP * 0.08
	_arrow.rotation.y = atan2(-to.x, -to.z)
	for i in _marks.size():
		_marks[i].scale = Vector3.ONE * (1.0 + 0.35 * maxf(sin(_t * 7.0 - i * 0.7), 0.0))
	var at := yard_at(p)
	if at.y >= float(_c("goal_side")) and absf(at.x - _lane) < float(_c("lane_half")) + 1.0:
		state = "done"
		escaped.emit()
	elif time_left <= 0.0:
		_caught()


func _caught() -> void:
	state = "caught"
	session.fight.escaping = false
	_siren.stop()
	_arrow.visible = false
	_ui.visible = false
	var p := session.player.global_position
	var cam := -session.camera.global_transform.basis.z
	cam.y = 0.0
	cam = cam.normalized()
	var across := cam.cross(Vector3.UP).normalized()
	var stop := p + cam * 4.5
	stop.y = 0.0
	var police := session.ending.police
	police.arrive(stop - across * 30.0, stop, float(_c("cops_time")))
	await police.arrived
	await get_tree().create_timer(float(_c("over_delay"))).timeout
	if state == "caught":
		session.hud.show_end_screen(str(_c("over_title")), str(_c("over_text")), str(_c("retry")))


## RETRY: the run again from where the fight ended.
func retry() -> void:
	session.hud.clear_end_screen()
	session.ending.police.visible = false
	session.ending.police._siren.stop()
	if main.night:
		main.night.jump(float(D18Night._c("after_walk")))
	session.player.global_position = _start_at
	session.fight.escaping = true
	_ui.visible = true
	_start_clock()


func _build_marks() -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = _c("mark_color")
	var s := D18Shapes.new()
	for side: float in [-1.0, 1.0]:
		s.box("m", Vector3(0.95, 0.03, 0.3), Vector3(side * 0.36, 0.0, 0.0), Basis(Vector3.UP, side * -0.75))
	var chevron := s.mesh({"m": mat})
	var from := float(_c("marks_from"))
	var side := from
	while side <= float(_c("goal_side")) + 6.0:
		var mi := MeshInstance3D.new()
		mi.mesh = chevron
		add_child(mi)
		mi.global_position = _world(_lane, side, 0.07)
		var dir := _world(_lane, side + 1.0) - _world(_lane, side)
		mi.rotation.y = atan2(-dir.x, -dir.z)
		_marks.append(mi)
		side += float(_c("marks_every"))
	var a := D18Shapes.new()
	a.box("m", Vector3(0.22, 0.04, 0.7), Vector3(0, 0, 0.3))
	for x: float in [-1.0, 1.0]:
		a.box("m", Vector3(0.22, 0.04, 0.75), Vector3(x * 0.2, 0, -0.18), Basis(Vector3.UP, x * 0.7))
	_arrow = MeshInstance3D.new()
	(_arrow as MeshInstance3D).mesh = a.mesh({"m": mat})
	add_child(_arrow)
	_arrow.visible = false
	# A beam of light over the lane, seen from every corner of the yard.
	_beam = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 1.3
	c.bottom_radius = 1.3
	c.height = 22.0
	c.cap_top = false
	c.cap_bottom = false
	_beam.mesh = c
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	bm.albedo_color = Color(_c("mark_color"), 0.22)
	_beam.material_override = bm
	add_child(_beam)
	_beam.global_position = _world(_lane, float(_c("goal_side")) + 2.0, 11.0)


func _build_ui() -> void:
	var over := CanvasLayer.new()
	over.layer = 90
	add_child(over)
	_dark = ColorRect.new()
	_dark.color = Color(0, 0, 0, 0)
	_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.add_child(_dark)
	_ui = CanvasLayer.new()
	_ui.layer = 70
	add_child(_ui)
	_alert = _label(str(_c("alert")), 64, Color(1, 0.3, 0.2))
	_alert.offset_top = 90
	_clock = _label("", 110, Color.WHITE)
	_clock.offset_top = 165


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.anchor_right = 1.0
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 14)
	_ui.add_child(l)
	return l
