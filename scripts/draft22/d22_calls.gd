class_name D22Calls
extends Control
## Draft 22: two buttons that stand over guards. The golden one between two guards who are together: Player 1
## and a friend take both at the same time (D22Take.both, D22Story.chain). The blue one over a guard who passes a
## doorway beside which Player 1 hides in cover: a low whistle, and the guard comes in to look (D22Sentry.puzzle);
## the world is slow for a moment so that he can be tapped. Keys: F (when nobody is near enough to be taken down), K.
## Numbers and texts: [d22_calls]. First time: hints "chain" and "whistle" (D22First).

const KEY := KEY_K
const GOLD := Color(1.0, 0.72, 0.12)
const BLUE := Color(0.25, 0.72, 1.0)

static var _sound: AudioStreamWAV

var watch: D22Watch
var walk: D22Walk
var pair: Array[D22Sentry] = []   # whom he and whom the friend takes
var caller: D22Sentry             # who can be whistled in
var inside := Vector3.INF         # where he comes to
var pair_spot := Vector2.INF      # on the screen
var whistle_spot := Vector2.INF
var _wait := 0.0
var _slow := 0.0
var _last := {}                   # guard -> when the world was last slow for him (ms)
var _player: AudioStreamPlayer
var _touched := -1000


static func _f(key: String) -> float:
	return float(Config.value("d22_calls", key))


static func allowed() -> bool:
	return Config.has_value("d22_calls", "enabled") and bool(Config.value("d22_calls", "enabled"))


func begin(w: D22Watch) -> void:
	watch = w
	walk = w.walk
	name = "Calls"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	walk.ui.add_child(self)
	_player = AudioStreamPlayer.new()
	_player.bus = "SFX"
	if _sound == null:
		_sound = _whistle()
	_player.stream = _sound
	_player.volume_db = _f("whistle_db")
	add_child(_player)


func _exit_tree() -> void:
	D17GameSpeed.clear("d22_calls")


# --- when ---------------------------------------------------------------------------------------------------------------------

func ready_() -> bool:
	var p := watch.pistol
	return walk.ui.visible and not walk.busy and not walk.flying and not walk.scoped and not walk.on_ladder and watch.shootout == null and watch.arena == null and not (p and (p.lesson or p.aiming or p.picking or p.shield and p.shield.guard)) and not (watch.sniper and (watch.sniper._down or watch.sniper.carrying)) and (walk.cover.on or walk.body.is_on_floor())


static func calm(g: D22Sentry) -> bool:
	return unaware(g) and g.shown and g.rig != null


static func unaware(g: D22Sentry) -> bool:
	return is_instance_valid(g) and g.alive() and not g.held and g.mode not in [D22Sentry.Mode.SEEN, D22Sentry.Mode.SHOOT] and not g is D22SniperMan


func _process(delta: float) -> void:
	if walk == null or walk.ui == null:
		return
	var real := delta / maxf(Engine.time_scale, 0.05)
	_wait -= real
	if _wait <= 0.0:
		_wait = 0.1
		var ok := ready_()
		pair = _find_pair() if ok else ([] as Array[D22Sentry])
		_find_caller(ok)
	if _slow > 0.0:
		_slow -= real
		if _slow <= 0.0 or caller == null:
			_fast()
	pair_spot = _on_screen((D22Pistol.head(pair[0]) + D22Pistol.head(pair[1])) / 2.0) if pair.size() == 2 and calm(pair[0]) and calm(pair[1]) else Vector2.INF
	whistle_spot = _at_edge(D22Pistol.head(caller) if caller.rig else caller.position + Vector3.UP * 1.65) if unaware(caller) else Vector2.INF
	queue_redraw()


func _on_screen(p: Vector3) -> Vector2:
	p += Vector3.UP * _f("over_head")
	if not walk.cam.current or walk.cam.is_position_behind(watch.to_global(p)):
		return Vector2.INF
	var s := walk.cam.unproject_position(watch.to_global(p))
	var edge := _f("icon_px") * 1.4
	return s if Rect2(Vector2.ZERO, size).grow(-edge * 0.4).has_point(s) else Vector2.INF


## The same, but never out of the picture nor under the big buttons: whoever is not to be seen has it at the edge.
func _at_edge(p: Vector3) -> Vector2:
	if not walk.cam.current:
		return Vector2.INF
	p = watch.to_global(p + Vector3.UP * _f("over_head"))
	var s := walk.cam.unproject_position(p)
	if walk.cam.is_position_behind(p):
		s.x = 0.0 if walk.cam.to_local(p).x < 0.0 else size.x
	var m := _f("icon_px") * 2.4
	s.x = clampf(s.x, m, size.x - m)
	return Vector2(s.x, clampf(s.y, m + 60.0, size.y * (0.75 if s.x < size.x * 0.68 and s.x > size.x * 0.3 else 0.42)))


## The nearest two who stand together, know nothing, and can be reached by him and by a friend.
func _find_pair() -> Array[D22Sentry]:
	var none: Array[D22Sentry] = []
	if watch.story == null or watch.story.mates.is_empty():
		return none
	for g in watch.nearest(walk.at, _f("pair_far")):
		if not calm(g) or g.lying() or absf(g.position.y - walk.at.y) > 0.8:
			continue
		var o := watch.story.partner(g)
		if o == null or not calm(o):
			continue
		var w := watch.way(walk.level(), walk.at, g.level, g.position)
		if not w.is_empty() and D22Routes.length(w) < _f("pair_far") * 1.5 and (not D41Gap.on() or (w[-1][1] as Vector3).distance_to(g.position) < 1.6 or D41Gap.can(walk, g)):
			return [g, o]
	return none


## The doorway beside which he has his back to the wall: {at (its middle), out (through it), near (its edge on his side)}.
func door() -> Dictionary:
	if not walk.cover.on or not walk.cover.tall:
		return {}
	var n := walk.cover.normal
	var r := walk.cover.right()
	for s: float in [1.0, -1.0]:
		var from := -1.0
		for i in range(1, 40):
			var t := i * 0.15
			var a := walk.at + r * s * t + n * 0.12
			if from < 0.0 and t > _f("door_near") or from >= 0.0 and t - from > 3.8:
				break
			if not watch.ray(walk.at + n * 0.12 + Vector3.UP * 0.6, a + Vector3.UP * 0.6).is_empty():
				break
			var open := [0.45, 1.6].all(func(y: float) -> bool: return watch.ray(a + Vector3.UP * y, a - n * 1.1 + Vector3.UP * y).is_empty())
			if open and from < 0.0:
				from = t
			elif not open and from >= 0.0:
				if t - from < 0.7:
					from = -1.0
					continue
				var mid := walk.at + r * s * (from + t) / 2.0
				if walk._floor(mid - n * 0.9, 0.6, 0.6) == -INF:
					break
				return {"at": mid - n * D22Cover.OFF, "out": -n, "near": walk.at + r * s * from}
	return {}


## A guard on the other side of that doorway.
func _find_caller(ok: bool) -> void:
	var was := caller
	caller = null
	if not ok:
		return
	var d := door()
	if d.is_empty():
		return
	var out: Vector3 = d["out"]
	for g in watch.nearest(walk.at, _f("whistle_far")):
		if not unaware(g) or g in pair or g == watch.take.victim or g.doing() == "doze" or absf(g.position.y - walk.at.y) > 0.8 or g.mode in [D22Sentry.Mode.LOOK, D22Sentry.Mode.GO]:
			continue
		if (g.position - d["at"]).dot(out) < 0.4:
			continue
		if not watch.ray(d["at"] + Vector3.UP * 1.3, g.position + Vector3.UP * 1.3).is_empty():  # he passes the doorway: one sees him through it
			continue
		var c := watch.palace.routes.cell(walk.level(), d["at"] - out * _f("inside"), 5)
		if c.x == 9999:
			return
		var to := watch.palace.routes.place(walk.level(), c)
		var w := watch.way(g.level, g.position, walk.level(), to)
		if w.is_empty() or D22Routes.length(w) > _f("whistle_far") * 1.6:
			continue
		caller = g
		inside = to
		break
	if caller == null or caller == was:
		return
	var now := Time.get_ticks_msec()
	if not caller._way.is_empty() and now - int(_last.get(caller, -1000000)) > _f("again") * 1000.0:  # he walks by
		_last[caller] = now
		if _f("slow") < 1.0 and Engine.time_scale > 0.95:
			_slow = _f("slow_seconds")
			D17GameSpeed.slow("d22_calls", _f("slow"))
			AudioCues.play("fight_slowmo_in")


func _fast() -> void:
	_slow = 0.0
	D17GameSpeed.clear("d22_calls")


# --- pressed ------------------------------------------------------------------------------------------------------------------

func whistle() -> void:
	if not unaware(caller) or not ready_():
		return
	var g := caller
	caller = null
	_fast()
	_player.pitch_scale = randf_range(0.96, 1.04)
	_player.play()
	if watch.first:
		watch.first.done("whistle")
	g.puzzle(inside)
	g.lured = true
	print("[D22Calls] whistle: %s comes to %s (d22_calls.gd whistle; [d22_calls])" % [g.name, inside.snapped(Vector3.ONE * 0.1)])


func kill_both() -> void:
	if pair_spot == Vector2.INF or not ready_():
		return
	var a := pair[0]
	var b := pair[1]
	pair = []
	pair_spot = Vector2.INF
	_fast()
	watch.take.both(a, b)


func tapped(p: Vector2) -> bool:
	var r := _f("icon_px") * 1.5
	var a := pair_spot.distance_to(p) if pair_spot != Vector2.INF else INF
	var b := whistle_spot.distance_to(p) if whistle_spot != Vector2.INF else INF
	if minf(a, b) > r:
		return false
	if a <= b:
		kill_both()
	else:
		whistle()
	return true


func _input(event: InputEvent) -> void:
	if walk == null or walk.ui == null or not walk.ui.visible or pair_spot == Vector2.INF and whistle_spot == Vector2.INF:
		return
	var press: bool = event is InputEventScreenTouch and event.pressed or event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION and event.button_index == MOUSE_BUTTON_LEFT and event.pressed
	if not press or watch.pistol and watch.pistol._on_a_button(event.position):
		return
	if tapped(event.position):
		get_viewport().set_input_as_handled()


func _unhandled_key_input(event: InputEvent) -> void:
	if walk and walk.keyboard and event.pressed and not event.echo and (event as InputEventKey).physical_keycode == KEY and whistle_spot != Vector2.INF:
		whistle()
		get_viewport().set_input_as_handled()


# --- drawn --------------------------------------------------------------------------------------------------------------------

func _draw() -> void:
	var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.001 * TAU * 1.6)
	if pair_spot != Vector2.INF:
		for g in pair:
			var h := _on_screen(D22Pistol.head(g) - Vector3.UP * 0.35)
			if h != Vector2.INF:
				draw_line(pair_spot, h, Color(0, 0, 0, 0.5), 7.0, true)
				draw_line(pair_spot, h, GOLD, 3.0, true)
		var u := _icon(pair_spot, GOLD, beat, str(Config.value("d22_calls", "pair_text")), "F")
		for x: float in [-0.42, 0.42]:  # two heads with shoulders
			draw_circle(pair_spot + Vector2(x, -0.3) * u, u * 0.3, Color.WHITE)
			draw_arc(pair_spot + Vector2(x, 0.62) * u, u * 0.36, PI, TAU, 16, Color.WHITE, u * 0.28, true)
	if whistle_spot != Vector2.INF:
		var u := _icon(whistle_spot, BLUE, beat, str(Config.value("d22_calls", "whistle_text")), OS.get_keycode_string(KEY))
		draw_circle(whistle_spot + Vector2(-0.5, 0) * u, u * 0.26, Color.WHITE)
		for i in 3:
			draw_arc(whistle_spot + Vector2(-0.45, 0) * u, u * (0.55 + 0.32 * i), -0.75, 0.75, 14, Color.WHITE, maxf(u * 0.14, 2.0), true)


func _icon(s: Vector2, c: Color, beat: float, text: String, key: String) -> float:
	var r := _f("icon_px") * (0.94 + 0.1 * beat)
	draw_circle(s, r + 9.0 + 7.0 * beat, Color(c, 0.12 + 0.2 * beat))
	draw_circle(s, r + 3.0, Color(0, 0, 0, 0.75))
	draw_circle(s, r, c.darkened(0.25).lerp(c, beat))
	draw_arc(s, r + 1.5, 0, TAU, 40, Color.WHITE, 3.0, true)
	var font := ThemeDB.fallback_font
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	var at := s + Vector2(-wide / 2.0, -r - 16.0)
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 8, Color.BLACK)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
	if walk.keyboard and not DisplayServer.is_touchscreen_available():
		var k := s + Vector2(r * 0.8, -r * 0.8)
		draw_circle(k, 14.0, Color(0, 0, 0, 0.95))
		draw_string(font, k + Vector2(-6.5, 7.0), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
	return r * 0.62


## Two soft notes, the second one goes up.
static func _whistle() -> AudioStreamWAV:
	const RATE := 22050
	var data := PackedByteArray()
	var phase := 0.0
	for note: Array in [[1500.0, 1650.0, 0.2], [0.0, 0.0, 0.07], [1450.0, 2100.0, 0.34]]:
		var n := int(RATE * float(note[2]))
		for i in n:
			var t := float(i) / n
			phase += TAU * lerpf(note[0], note[1], t * t) / RATE
			var loud := 0.0 if note[0] == 0.0 else minf(t * 9.0, 1.0) * minf((1.0 - t) * 6.0, 1.0)
			var s := (sin(phase) * 0.5 + sin(phase * 2.0) * 0.05 + randf_range(-0.05, 0.05)) * loud
			data.append_array([0, 0])
			data.encode_s16(data.size() - 2, int(s * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w
