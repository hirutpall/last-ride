class_name D28RoofHelp
extends Node
## Draft 28: in the rooftop fight a friend whom a hard blow has sent down on his knee (D20Friend, Act.KNEE) sometimes stays there with
## HELP over his head until Player 1 stands beside him and presses REVIVE (E); by himself he gets up after roof_most seconds.
## Made by D20RoofSession. Numbers, words: [d28_downed].

var session: D20RoofSession
var who: D20Friend
var help: D28Help
var button: TouchButton
var counts := {"down": 0, "revived": 0, "alone": 0}
var _wait := 0.0
var _seen := {}             # friend -> his knee has been thought about
var _reviving := false
var _t := 0.0


static func start(on: D20RoofSession) -> D28RoofHelp:
	if not D28Downed.allowed() or on.friends == null:
		return null
	var h := D28RoofHelp.new()
	h.name = "RoofHelp"
	h.session = on
	on.add_child(h)
	h._make()
	return h


func _make() -> void:
	var ui := CanvasLayer.new()
	ui.layer = 9
	add_child(ui)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(root)
	button = TouchButton.new()
	button.setup(D28Downed.s("text"), 150.0, Color(0.1, 0.45, 0.85))
	var at: Vector2 = Config.value("d28_downed", "roof_button")
	button.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	button.offset_left = at.x
	button.offset_top = at.y
	button.offset_right = at.x + 150.0
	button.offset_bottom = at.y + 150.0
	button.pressed.connect(revive)
	button.visible = false
	root.add_child(button)
	help = D28Help.make(root)
	D21Moves.give(session.player.rig)


func near() -> bool:
	return who != null and is_instance_valid(who) and D4Player.flat_distance(who.global_position, session.player.global_position) < D28Downed.f("roof_reach")


func _unhandled_input(e: InputEvent) -> void:
	if button and button.visible and e.is_action_pressed("interact"):
		revive()


func _physics_process(delta: float) -> void:
	_wait = maxf(_wait - delta, 0.0)
	var fight := session.fight
	if who and (not is_instance_valid(who) or who.rig == null or not who.on_knee() or fight.over):
		if is_instance_valid(who) and who.rig and who.on_knee():
			who._act_long = 0.0
		who = null
	if who == null and not fight.over:
		for f: D20Friend in session.friends.list:
			if not f.on_knee():
				_seen.erase(f)
			elif not _seen.has(f):
				_seen[f] = true
				if _wait <= 0.0 and randf() < D28Downed.f("roof_chance"):
					stay(f)
					break
	if who:
		_t += delta
		if who.rig.current() != D28Downed.LIB + "/down" and who._time > 0.3:
			who.rig.play(D28Downed.LIB + "/down", 1.0, 0.2)
		if _t > D28Downed.f("roof_most") and not _reviving:
			counts["alone"] += 1
			_up()
	help.at = {_name(who): who.global_position + Vector3.UP * 1.75} if who else {}
	button.visible = near() and not _reviving and not fight.finisher_running and session.player.state == D4Player.State.FREE


func _name(f: D20Friend) -> String:
	var names: Array = Config.value("d20_taunt", "friends")
	return str(names[f.number % names.size()])


func stay(f: D20Friend) -> void:
	who = f
	_t = 0.0
	counts["down"] += 1
	D28Downed.give(f.rig)
	f._act_long = INF
	AudioCues.play("heavy_warning", 1.3)
	print("[D28RoofHelp] %s needs help (d28_roof_help.gd stay; [d28_downed] roof_chance)" % _name(f))


func revive() -> void:
	var p := session.player
	if _reviving or not near() or session.fight.finisher_running or p.state != D4Player.State.FREE:
		return
	_reviving = true
	var f := who
	p._face((f.global_position - p.global_position) * Vector3(1, 0, 1))
	var long := D28Downed.f("roof_seconds")
	if p.start_execute("hg/use") > 0.0:
		p.rig.play("hg/use", p.rig.length_of("hg/use") / long, 0.0)
		p._execute_length = long
	AudioCues.play("cloth_change", 1.2)
	var t := 0.0
	while t < long and who == f:
		await get_tree().physics_frame
		if not is_inside_tree():
			return
		t += get_physics_process_delta_time()
		help.done = clampf(t / long, 0.0, 1.0)
	help.done = 0.0
	_reviving = false
	if who == f and is_instance_valid(f):
		counts["revived"] += 1
		AudioCues.play("counter_success", 1.1)
		_up()


func _up() -> void:
	print("[D28RoofHelp] %s is up again (d28_roof_help.gd _up)" % _name(who))
	who._set_act(D20Friend.Act.FREE)
	who = null
	_wait = D28Downed.f("roof_wait")
