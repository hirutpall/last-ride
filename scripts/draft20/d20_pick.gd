class_name D20Pick
extends Node
## Draft 21 fixes: a small round icon over every stick and machete that lies on the roof
## ([d20_pick]). Tap it (or click it, or press the key for the nearest one): Player 1 bursts
## there, over whatever stands in the way, and has it in his hands. With a weapon in his hands
## only the other kind shows its icon; he puts down what he holds and takes that one.
## Walking over a weapon with bare hands still picks it up (D20Weapon).
##   var k := D20Pick.new(); weapon.add_child(k); k.watch(weapon)

var weapon: D20Weapon
var player: D4Player
var fight: D4Fight
## Sticks of fallen men and sticks he put down: they lie there, no place of their own.
var fallen: Array = []
var going := {}  # the weapon he bursts to
## For tests.
var counts := {"bursts": 0, "taken": 0, "swapped": 0, "lost": 0}
var shown: Array = []  # [icon, weapon], the nearest first
var _icons: Array = []
var _from := Vector3.ZERO
var _t := 0.0
var _secs := 0.0
var _high := 0.0
var _touch := false


static func on() -> bool:
	return Config.has_value("d20_pick", "enabled") and bool(Config.value("d20_pick", "enabled"))


static func _f(key: String) -> float:
	return float(Config.value("d20_pick", key))


func watch(w: D20Weapon) -> void:
	name = "Pick"
	weapon = w
	player = w.player
	fight = w.fight
	process_physics_priority = 9  # (after Player 1, before D20Roof looks where he is)
	process_priority = 50  # (after the camera)
	_touch = DisplayServer.is_touchscreen_available()
	if not InputMap.has_action("pick_weapon"):
		InputMap.add_action("pick_weapon")
		var k := InputEventKey.new()
		k.physical_keycode = OS.find_keycode_from_string(str(Config.value("d20_pick", "key")))
		InputMap.action_add_event("pick_weapon", k)
	if w.hud == null:
		return
	for i in int(_f("icons")):
		var b := Icon.new()
		b.setup("", _f("size"), Config.value("d20_pick", "color"))
		b.visible = false
		b.pressed.connect(func() -> void: go(b.what))
		w.hud._root.add_child(b)
		w.hud._root.move_child(b, w.hud.touch.get_index() + 1)  # (every other button is above it)
		_icons.append(b)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pick_weapon", false, true) and player.keyboard_enabled and not shown.is_empty():
		go(shown[0][1])


## Everything he can take now: {"kind", "node", "entry"}.
func list() -> Array:
	var out: Array = []
	if weapon.kind != "stick":
		for s: Array in weapon.spots:
			if s[1]:
				out.append({"kind": "stick", "node": s[1], "entry": s})
		fallen = fallen.filter(func(n: Variant) -> bool: return is_instance_valid(n) and not n.is_queued_for_deletion())
		for n: Node3D in fallen:
			out.append({"kind": "stick", "node": n, "entry": []})
	if weapon.kind != "machete":
		for e: Array in weapon.lying:
			if e[1] <= 0.0:
				out.append({"kind": "machete", "node": e[0], "entry": e})
	return out


func _there(w: Dictionary) -> bool:
	return not w.is_empty() and is_instance_valid(w.node) and not w.node.is_queued_for_deletion()


func bursting() -> bool:
	return not going.is_empty()


func ready_now() -> bool:
	if bursting() or fight.over or fight.finisher_running or fight.taunt_chain or player.locked or player.held or weapon.away or weapon.dancing:
		return false
	return player.state == D4Player.State.FREE or (player.state == D4Player.State.STRIKE and player._impact_done)


# --- the burst -------------------------------------------------------------------------------------

func go(w: Dictionary) -> bool:
	if not _there(w) or not ready_now():
		return false
	var to := _flat(w.node.global_position - player.global_position)
	player._stop_tween()
	player.state = D4Player.State.FREE
	if player.start_execute("dash") <= 0.0:
		return false
	going = w
	_t = 0.0
	_from = player.global_position
	_secs = clampf(to.length() / _f("speed"), 0.12, _f("most_seconds"))
	player._execute_length = INF
	player._face(to)
	var clip: float = player._n.dash_clip_to - player._n.dash_clip_from
	player.rig.play("dash", clip / _secs, player._n.dash_clip_from)
	_high = 0.0
	var roof: Variant = weapon.get_parent().get("roof")
	if roof is D20Roof and to.length() > 0.5:
		var o: Dictionary = roof.obstacle(_from, to.normalized(), to.length())
		if not o.is_empty():
			_high = float(o.high) + 0.35
	counts.bursts += 1
	var feel := weapon._feel()
	if feel:
		feel.burst(to)
	print("[D20Pick] burst to a %s, %.1f m (d20_pick.gd go; [d20_pick])" % [w.kind, to.length()])
	return true


func _physics_process(delta: float) -> void:
	if not bursting():
		return
	if player.state != D4Player.State.EXECUTE or fight.over:
		_stop()
		return
	if not _there(going):  # a friend was quicker
		counts.lost += 1
		_stop()
		_free()
		return
	_t += delta
	var k := clampf(_t / _secs, 0.0, 1.0)
	var to: Vector3 = going.node.global_position
	var way := _flat(to - _from)
	var end := _from + way.normalized() * maxf(way.length() - 0.25, 0.0)
	var at := _from.lerp(end, 1.0 - (1.0 - k) * (1.0 - k))
	player.global_position = Vector3(at.x, 0.0, at.z)
	player.rig.position.y = _high * 4.0 * k * (1.0 - k)
	if k >= 1.0:
		var w := going
		_stop()
		_free()
		_take(w)


func _stop() -> void:
	going = {}
	player.rig.position.y = 0.0


func _free() -> void:
	player.state = D4Player.State.FREE
	player.state_time = 0.0


func _take(w: Dictionary) -> void:
	if weapon.kind != "none":
		put_down()
		counts.swapped += 1
	counts.taken += 1
	if w.kind == "machete":
		weapon.take_blade(w.entry)
		return
	if (w.entry as Array).is_empty():
		fallen.erase(w.node)
		w.node.queue_free()
	weapon.take(w.entry)


## What he holds goes to the ground beside him.
func put_down() -> void:
	var at := player.global_position + player.global_basis.x * 0.7
	if weapon.kind == "machete":
		weapon.lose()
		weapon.lay_blade(at)
		return
	var spot: Array = weapon.stick.get_meta("spot")
	weapon.lose()
	if not spot.is_empty():
		spot[2] = 0.0  # (back to its place)
		return
	var m := D20Stick.make_model(float(Config.value("d20_stick", "long")))
	weapon.add_child(m)
	m.global_position = Vector3(at.x, 0.03, at.z)
	m.global_rotation.y = player.global_rotation.y + 0.6
	fallen.append(m)


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


# --- the icons --------------------------------------------------------------------------------------

func _process(_delta: float) -> void:
	shown.clear()
	var cam := get_viewport().get_camera_3d()
	var ok := cam == weapon.camera and not fight.over and not bursting() and not player.locked and not weapon.dancing and not weapon.away \
			and not fight.finisher_running and not player.is_defeated()
	if ok:
		var near: Array = []
		for w: Dictionary in list():
			var d := D4Player.flat_distance(w.node.global_position, player.global_position)
			if d <= _f("far") and not cam.is_position_behind(w.node.global_position):
				near.append([d, w])
		near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		var busy := _taken_places()
		for e: Array in near:
			if shown.size() >= _icons.size():
				break
			var b: Icon = _icons[shown.size()]
			var scale_ := lerpf(1.0, _f("far_scale"), clampf(e[0] / _f("far"), 0.0, 1.0))
			var half := b.size * 0.5 * scale_
			var at := cam.unproject_position(e[1].node.global_position + Vector3.UP * _f("above"))
			var box := Rect2(at - half, half * 2.0)
			if not Rect2(Vector2.ZERO, b.get_parent_control().size).encloses(box) or busy.any(func(r: Rect2) -> bool: return r.intersects(box)):
				continue
			busy.append(box)
			b.scale = Vector2.ONE * scale_
			b.position = at - half
			b.modulate.a = 1.0 if ready_now() else 0.55
			b.show_it(e[1], str(Config.value("d20_pick", "key")) if shown.is_empty() and not _touch else "")
			shown.append([b, e[1]])
	for i in range(shown.size(), _icons.size()):
		_icons[i].visible = false


## Where no icon may be: the walking stick and the other buttons.
func _taken_places() -> Array:
	var out: Array = [weapon.hud.touch._stick_area.get_global_rect()]
	for c: Node in weapon.hud._root.get_children():
		if c is TouchButton and not c is Icon and c.visible:
			out.append(c.get_global_rect())
	return out


## A round button with a little drawing of the weapon.
class Icon extends TouchButton:
	var what := {}
	var _kind := ""
	var _letter := ""

	func setup(text: String, diameter: float, color: Color) -> void:
		super(text, diameter, color)
		_style.set_border_width_all(3)
		var top := Control.new()
		top.name = "Art"
		top.set_anchors_preset(Control.PRESET_FULL_RECT)
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top.draw.connect(_art.bind(top))
		add_child(top)

	func show_it(w: Dictionary, letter: String) -> void:
		what = w
		visible = true
		if w.kind != _kind or letter != _letter:
			_kind = w.kind
			_letter = letter
			get_node("Art").queue_redraw()

	func _art(c: Control) -> void:
		var s := c.size.x
		var p := func(x: float, y: float) -> Vector2: return Vector2(x, y) * s
		if _kind == "stick":
			c.draw_line(p.call(0.24, 0.76), p.call(0.76, 0.24), Color(0.25, 0.12, 0.06), s * 0.13, true)
			c.draw_line(p.call(0.25, 0.75), p.call(0.75, 0.25), Color(0.86, 0.52, 0.27), s * 0.08, true)
		else:
			c.draw_colored_polygon(PackedVector2Array([p.call(0.36, 0.55), p.call(0.72, 0.17), p.call(0.82, 0.24), p.call(0.8, 0.38), p.call(0.47, 0.66)]), Color(0.92, 0.95, 1.0))
			c.draw_line(p.call(0.23, 0.79), p.call(0.41, 0.6), Color(0.3, 0.14, 0.07), s * 0.12, true)
		if _letter != "":
			var f := ThemeDB.fallback_font
			var at: Vector2 = p.call(0.64, 1.0)
			c.draw_string_outline(f, at, _letter, HORIZONTAL_ALIGNMENT_LEFT, -1, int(s * 0.42), 10, Color.BLACK)
			c.draw_string(f, at, _letter, HORIZONTAL_ALIGNMENT_LEFT, -1, int(s * 0.42), Color.WHITE)
