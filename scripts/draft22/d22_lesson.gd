class_name D22Lesson
extends Node
## Draft 22, step 5: the lesson when he takes the pistol. Time nearly stands still; AIM, one shot in the
## HEAD of a guard who has his back to him, two quick ones in the BODY of a second, then a LAMP. Shots
## cost nothing, nobody notices him until the lamp is out. `place_guards` puts the two there when the
## palace is made. Whatever takes longer than `patience` seconds is left out. Numbers: [d22_lesson].

signal over

var pistol: D22Pistol
var watch: D22Watch
var walk: D22Walk
var quiet := false       # nobody sees or hears him
var step := ""           # "aim", "head", "body", "lamp", "end"

var _from := Vector3.ZERO  # there it began
static var first: D22Sentry
static var second: D22Sentry

var _lamp := -1
var _t := 0.0
var _hit := ""
var _view: Control
var _big: Label
var _small: Label
var _turn: Variant = null
var _turn_t := 0.0


static func _s(key: String) -> String:
	return str(Config.value("d22_lesson", key))


static func _f(key: String) -> float:
	return float(Config.value("d22_lesson", key))


static func allowed() -> bool:
	return Config.has_value("d22_lesson", "enabled") and bool(Config.value("d22_lesson", "enabled"))


## Two guards of the library stand where one sees them from the pistol, their backs to it.
static func place_guards(w: D22Watch) -> void:
	first = null
	second = null
	var eye := D22Guide.place(0) + Vector3.UP * 1.5
	var men := w.guards.filter(func(g: D22Sentry) -> bool: return g.house == 1 and not g.lamp and not str(g._round[0][3]) in ["tv", "doze", "talk", "phone"])
	if men.size() < 2:
		men = w.guards.filter(func(g: D22Sentry) -> bool: return g.house == 1 and not g.lamp)
	if men.size() < 2:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var r := D22Plan.rect(1).grow(-0.8)
	var spots: Array = []
	for tries in 260:
		var l := rng.randi_range(0, 1)
		var c := w.palace.routes.cell(l, Vector3(rng.randf_range(r.position.x, r.end.x), 0, rng.randf_range(r.position.y, r.end.y)), 2)
		if c.x == 9999 or w._tiny(l, c):
			continue
		var p := w.palace.routes.place(l, c)
		var far := p.distance_to(eye)
		if far < 7.0 or far > 15.0 or not w.ray(eye, p + Vector3.UP * 1.55).is_empty() or not w.ray(eye, p + Vector3.UP * 0.9).is_empty():
			continue
		spots.append([absf(far - 9.0) - w.palace.light_at(p) * 3.0, l, p])
	spots.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for e: Array in spots:
		var g: D22Sentry = men[0] if first == null else men[1]
		if first and ((e[2] - eye) as Vector3).normalized().dot((first.position - eye).normalized()) > 0.95:
			continue
		var away: Vector3 = e[2] - eye
		away.y = 0.0
		g._level0 = e[1]
		g._round = [[e[2], 60.0, away.normalized(), "stand"]]
		g.reset()
		if first == null:
			first = g
		else:
			second = g
			break
	print("[D22Lesson] guards at %s and %s" % [first.position if first else null, second.position if second else null])


## Anywhere ([d22_pistol] in_library = false): the nearest guard in sight who knows nothing, and another one beside him
## or further off. False: there is none.
static func find_guards(p: D22Pistol) -> bool:
	first = null
	second = null
	var w := p.watch
	var eye := p.walk.at + Vector3.UP * 1.5
	var list: Array = []
	for g in w.guards:
		if not is_instance_valid(g) or not g.alive() or g.held or g is D22SniperMan or not g.shown or g.position.distance_to(p.walk.at) > _f("far"):
			continue
		if g.awake() or g.mode in [D22Sentry.Mode.SEEN, D22Sentry.Mode.SHOOT]:  # somebody is after him: later
			return false
		list.append([g.position.distance_to(p.walk.at), g])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for e: Array in list:
		var g: D22Sentry = e[1]
		if e[0] < _f("near") or not w.ray(eye, g.position + Vector3.UP * 1.4).is_empty() or not w.ray(eye, g.position + Vector3.UP * 0.9).is_empty():
			continue
		if first == null:
			first = g
		else:
			second = g
			break
	return first != null


func begin(p: D22Pistol) -> void:
	pistol = p
	watch = p.watch
	walk = p.walk
	_from = walk.at
	quiet = true
	pistol.free = true
	pistol.shot.connect(func(what: String, _g: D22Sentry) -> void: _hit = what)
	_make_view()
	_run()


func _good(g: D22Sentry) -> bool:
	return is_instance_valid(g) and g.alive() and not g.held and g.position.distance_to(walk.at) < 22.0 and watch.ray(walk.at + Vector3.UP * 1.5, g.position + Vector3.UP * 1.4).is_empty()


func _run() -> void:
	D17GameSpeed.slow("d22_lesson", _f("slow"))
	AudioCues.play("fight_slowmo_in")
	if watch.instinct:
		watch.instinct.off()
	var done := true
	if _good(first):
		_look_at(first)
		done = await _until("aim", func() -> bool: return pistol.aiming and pistol.blend >= 1.0)
		done = done and await _until("head", func() -> bool: return not first.alive() or first.held)
	if done and second and _good(second):
		await _pause(0.5)
		_look_at(second)
		done = await _until("body", func() -> bool: return not second.alive() or second.held)
	if done:
		await _pause(0.5)
		_lamp = _find_lamp()
		if _lamp >= 0:
			_look_at(_lamp)
			await _until("lamp", func() -> bool: return not watch.palace.lamps[_lamp]["on"] or _hit == "lamp")
	step = "end"
	D17GameSpeed.clear("d22_lesson")
	AudioCues.play("fight_slowmo_out")
	pistol.free = false
	pistol.loaded = maxi(pistol.loaded, int(D22Pistol._f("magazine")))
	_big.text = _s("end_big") if _hit == "lamp" else ""  # (he did not play it to the end)
	_small.text = _s("end_small") if _hit == "lamp" else D22Pistol._t("hint_taken")
	_t = 0.0
	quiet = false
	await _pause(4.5)
	pistol.lesson = null
	over.emit()
	_view.queue_free()
	queue_free()


func _until(what: String, test: Callable) -> bool:
	step = what
	_t = 0.0
	_hit = ""
	AudioCues.play("choice_tick", 1.2)
	while not test.call():
		if _t > _f("patience") or walk.at.distance_to(_from) > 7.0 or walk.scoped or watch.arena:
			return false
		var aim_first := what != "aim" and not pistol.aiming
		_big.text = _s("aim_big" if aim_first else what + "_big")
		_small.text = _s("aim_small" if aim_first else what + "_small")
		await get_tree().process_frame
	return true


func _pause(s: float) -> void:
	_t = 0.0
	while _t < s:
		await get_tree().process_frame


func _look_at(what: Variant) -> void:
	_turn = what
	_turn_t = 0.7


func _find_lamp() -> int:
	var best := -1
	var least := INF
	var a := walk.at + Vector3.UP * 1.5
	for i in watch.palace.lamps.size():
		var l: Dictionary = watch.palace.lamps[i]
		var d := a.distance_to(l["at"])
		if l["on"] and not l.has("bulbs") and d > 3.0 and d < 18.0 and D22Lights.free_line(watch, a, l["at"]):
			var turn := absf(wrapf(atan2(-(l["at"].x - a.x), -(l["at"].z - a.z)) - walk.yaw, -PI, PI))
			if d + turn * 6.0 < least:
				least = d + turn * 6.0
				best = i
	return best


## D22Pistol: a hit the lesson does not count (true).
func takes(g: D22Sentry, in_head: bool) -> bool:
	if step == "head":
		if g == first and in_head:
			return false
		_small.text = _s("head_again")
		return true
	return step == "body" and g != second or step in ["aim", "lamp"]


func _process(delta: float) -> void:
	if not is_instance_valid(_view):
		return
	var real := delta / maxf(Engine.time_scale, 0.05)
	_t += real
	_view.queue_redraw()
	if _turn_t > 0.0:
		_turn_t -= real
		var p: Vector3
		if _turn is D22Sentry:
			p = D22Pistol.chest(_turn) if (_turn as D22Sentry).rig else (_turn as D22Sentry).position + Vector3.UP * 1.15
		else:
			p = watch.palace.lamps[_turn]["at"]
		pistol._turn_to(p, 1.0 - exp(-9.0 * real))


func _make_view() -> void:
	_view = Control.new()
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	walk.ui.add_child(_view)
	for k in 2:
		var l := Label.new()
		l.set_anchors_preset(Control.PRESET_TOP_WIDE)
		l.offset_top = 150 + k * 92
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 76 if k == 0 else 34)
		l.add_theme_color_override("font_color", Color(1.0, 0.82, 0.3) if k == 0 else Color.WHITE)
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		l.add_theme_constant_override("outline_size", 14)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_view.add_child(l)
		if k == 0:
			_big = l
		else:
			_small = l
	_view.draw.connect(func() -> void:
		if step == "end":
			return
		var b := pistol._shoot if pistol.aiming else pistol._aim
		var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.007)
		_view.draw_arc(b.position + b.size / 2.0, b.size.x / 2.0 + 10.0 + beat * 12.0, 0, TAU, 48, Color(1.0, 0.82, 0.3, 1.0 - beat * 0.5), 7.0, true))


func _exit_tree() -> void:
	D17GameSpeed.clear("d22_lesson")
