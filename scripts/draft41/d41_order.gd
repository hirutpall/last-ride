class_name D41Order
extends Control
## Draft 41: Player 1 aims at a guard: a button over his head. Tapped (laptop: Z) the nearest friend or rebel who can get there runs and kills
## him, and does not mind who sees it: another guard who has him in sight for `seen` seconds shouts, and they all come. [d41_order].

const KEY := KEY_Z

var watch: D22Watch
var walk: D22Walk
var foe: D22Sentry            # over whom it is now
var spot := Vector2.INF
var sent := {}                # guard -> who goes
var done := 0                 # tests
var seen := 0
var _seen_t := {}


static func on() -> bool:
	return Config.has_value("d41_order", "enabled") and bool(Config.value("d41_order", "enabled"))


static func o_(key: String) -> float:
	return float(Config.value("d41_order", key))


func begin(w: D22Watch) -> void:
	watch = w
	walk = w.walk
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	walk.ui.add_child(self)


func _aimed() -> D22Sentry:
	var p := watch.pistol
	if p == null or not p.aiming or watch.story == null or walk.filmed:
		return null
	var g: D22Sentry = p.lock if p.lock else p.target.get("guard")
	if g == null or not is_instance_valid(g) or not g.alive() or g.held or g.rig == null or g is D22SniperMan or sent.has(g):
		return null
	return g


func _process(delta: float) -> void:
	foe = _aimed()
	spot = Vector2.INF
	if foe and not D41Hand.idle(watch).is_empty():
		var p := watch.to_global(D22Pistol.head(foe))
		if not walk.cam.is_position_behind(p):
			spot = (walk.cam.unproject_position(p) - Vector2(0, o_("icon") * 2.0 + 14.0)).clamp(Vector2(110, 120), size - Vector2(110, 120))
	for g: D22Sentry in sent.keys():
		if is_instance_valid(g) and is_instance_valid(sent[g]):
			_mind(sent[g], g, delta)
	queue_redraw()


## Does another guard see him run?
func _mind(m: Node3D, goal: D22Sentry, delta: float) -> void:
	if watch.shootout or watch.blind:
		return
	var by: D22Sentry = null
	for o in watch.guards:
		if o != goal and o.alive() and not o.held and o.position.distance_to(m.position) < o_("sees") and not o.doing() in ["doze", "tv"] and D36Stealth.sees(watch, o, m.position):
			by = o
			break
	_seen_t[m] = maxf(float(_seen_t.get(m, 0.0)) + (delta if by else -delta * 0.5), 0.0)
	if by == null or _seen_t[m] < o_("seen"):
		return
	_seen_t[m] = -6.0
	seen += 1
	AudioCues.play("driver_yell", 0.9)
	watch.sniper.say("%s:  %s" % [m.name, Config.value("d41_order", "seen_said")])
	var n := 0
	for g in watch.nearest(m.position, 40.0):
		if n < 5 and g != goal:
			n += 1
			g.hunt(m.position, 20.0)
			g.rush = D41Alarm.a_("rush")
	print("[D41Order] %s sees %s: %d come (d41_order.gd _mind; [d41_order] seen, sees)" % [by.name, m.name, n])


func send() -> void:
	var g := foe
	if g == null:
		return
	var who: Node3D = null
	var least := o_("reach")
	for m in D41Hand.idle(watch):
		if D41Hand.flat(m.position, g.position) < least:
			var d := D41Hand.far(watch, m, g)
			if d < least:
				least = d
				who = m
	if who == null:      # nobody can run there: whoever has him before his barrel shoots
		for m in D41Hand.idle(watch):
			if m is D22Mate and (m as D22Mate).gun and watch.ray(m.position + Vector3.UP * 1.45, g.position + Vector3.UP * 1.3).is_empty():
				watch.hear(m.position, D22Pistol._f("heard"))
				watch.story._shoot(m, g)
				done += 1
				return
		watch.sniper.say(str(Config.value("d41_order", "nobody")))
		return
	AudioCues.play("choice_tick", 1.2)
	watch.sniper.say("%s:  %s" % [who.name, Config.value("d41_order", "said")])
	sent[g] = who
	print("[D41Order] %s goes for %s, %.0f m (d41_order.gd send; [d41_order])" % [who.name, g.name, least])
	var ok := await D41Hand.go(watch, who, g, o_("speed"), func() -> bool: return is_instance_valid(walk) and not walk.filmed)
	if not is_instance_valid(self):
		return
	done += int(ok)
	sent.erase(g)
	for k: Variant in sent.keys():
		if not is_instance_valid(k):
			sent.erase(k)


func _input(event: InputEvent) -> void:
	if spot == Vector2.INF or not walk.ui.visible:
		return
	var press: bool = event is InputEventScreenTouch and event.pressed or event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED
	if press and event.position.distance_to(spot) < o_("icon") * 1.6:
		send()
		get_viewport().set_input_as_handled()


func _unhandled_key_input(event: InputEvent) -> void:
	if walk.keyboard and event.pressed and not event.echo and (event as InputEventKey).physical_keycode == KEY and foe:
		send()
		get_viewport().set_input_as_handled()


var _disc: D42Glass


func _draw() -> void:
	for g: Variant in sent:      # (whom somebody goes for)
		if is_instance_valid(g) and (g as D22Sentry).rig and (g as D22Sentry).shown:
			var p := watch.to_global(D22Pistol.head(g)) + Vector3.UP * 0.45
			if not walk.cam.is_position_behind(p):
				draw_arc(walk.cam.unproject_position(p), 9.0, 0, TAU, 20, D36Eye.GOLD, 3.0, true)
	if _disc:
		_disc.visible = false
	if spot == Vector2.INF:
		return
	var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008)
	var r := o_("icon") * (0.95 + 0.08 * beat)
	if _disc == null:
		_disc = D42Glass.behind(self)      # Draft 42: glass
	if _disc:
		_disc.put(spot, r * 2.1, Color(0.85, 0.12, 0.08), 0.0, 0.2 + 0.2 * beat)
	else:
		draw_circle(spot, r + 4.0, Color(0, 0, 0, 0.7))
		draw_circle(spot, r, Color(0.55, 0.06, 0.05).lerp(Color(0.85, 0.12, 0.08), beat))
		draw_arc(spot, r + 1.5, 0, TAU, 40, Color.WHITE, 2.5, true)
	var u := r * 0.62      # a knife, slanting
	draw_set_transform(spot, deg_to_rad(42.0))
	draw_colored_polygon(PackedVector2Array([Vector2(-0.18, 0.3) * u, Vector2(-0.18, -1.15) * u, Vector2(0.1, -0.8) * u, Vector2(0.24, -0.35) * u, Vector2(0.2, 0.3) * u]), Color.WHITE)
	draw_colored_polygon(PackedVector2Array([Vector2(-0.16, 0.4) * u, Vector2(0.16, 0.4) * u, Vector2(0.22, 1.15) * u, Vector2(-0.1, 1.15) * u]), Color(0.12, 0.12, 0.14))
	draw_set_transform(Vector2.ZERO)
	var font := ThemeDB.fallback_font
	var text := str(Config.value("d41_order", "text")) + ("  (Z)" if walk.keyboard and not DisplayServer.is_touchscreen_available() else "")
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	var t := spot + Vector2(-wide / 2.0, -r - 12.0)
	draw_string_outline(font, t, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 7, Color.BLACK)
	draw_string(font, t, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
