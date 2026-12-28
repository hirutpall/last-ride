class_name D28Senses
extends CanvasLayer
## Draft 28: what Player 1 feels without looking ([d28_senses] in data/draft4.cfg):
##   the edge of the picture darkens a little: hardly any health (red, slow pulse), a guard notices him, a heavy blow can be countered
##       (a short pulse of split colours). One rectangle, one shader (shaders/d28_edge.gdshader); not drawn when nothing happens.
##   ticks near the edge of the screen point at an enemy outside the picture who strikes, or who has noticed him
##   a low hum when somebody has nearly seen him ([d28_senses] hum_from) or he is in a house with guards
## D28Senses.walk(w: D22Watch) for the palace and the island, D28Senses.fight(f: D4Fight) for the fights.

var watch: D22Watch
var brawl: D4Fight
var low := 0.0                  # 0 .. 1
var alarm := 0.0
var window := 0.0
var threats: Array = []         # [place, how much 0 .. 1]
var hum := 0.0
var _rect: ColorRect
var _mat: ShaderMaterial
var _ticks: Control
var _shown := {}                # who -> [strength, place]
var _most := 0.0
var _look := 0.0
var _open := false
var _player: AudioStreamPlayer
var _hum_to := 0.0


static func on() -> bool:
	return Config.has_value("d28_senses", "enabled") and bool(Config.value("d28_senses", "enabled"))


static func f(key: String) -> float:
	return float(Config.value("d28_senses", key))


static func walk(w: D22Watch) -> void:
	if on():
		var s := D28Senses.new()
		s.watch = w
		w.add_child(s)


static func fight(fi: D4Fight) -> void:
	if on():
		var s := D28Senses.new()
		s.brawl = fi
		fi.add_child(s)


func _ready() -> void:
	name = "Senses"
	layer = 3
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/d28_edge.gdshader")
	_rect = ColorRect.new()
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.material = _mat
	_rect.visible = false
	add_child(_rect)
	_ticks = Control.new()
	_ticks.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ticks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not D29Alarm.none():      # (Draft 30.1: no signs; `_shown` is still kept)
		_ticks.draw.connect(_draw_ticks)
	add_child(_ticks)
	if watch:
		_player = AudioStreamPlayer.new()
		_player.stream = _pulse()
		_player.volume_db = -60.0
		_player.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
		add_child(_player)


## Two soft beats of a deep tone, made here: 44 Hz, and its overtones for the small speaker of a phone.
static func _pulse() -> AudioStreamWAV:
	var rate := 11025
	var long := int(rate * 1.6)
	var data := PackedByteArray()
	data.resize(long * 2)
	for i in long:
		var t := float(i) / rate
		var beat := exp(-pow((t - 0.3) / 0.13, 2.0)) + 0.6 * exp(-pow((t - 0.68) / 0.15, 2.0)) + 0.22 * sin(PI * t / 1.6)
		var x := (sin(TAU * 43.75 * t) * 0.62 + sin(TAU * 87.5 * t) * 0.3 + sin(TAU * 131.25 * t) * 0.14) * beat * 0.8
		data.encode_s16(i * 2, int(clampf(x, -1.0, 1.0) * 32000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = rate
	s.data = data
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = long
	return s


func _process(delta: float) -> void:
	delta = minf(delta / maxf(Engine.time_scale, 0.05), 0.05)
	_look -= delta
	if _look <= 0.0:
		_look = 0.08
		threats.clear()
		if watch:
			_ask_walk()
		elif is_instance_valid(brawl):
			_ask_fight()
	alarm = move_toward(alarm, 0.0, delta * 1.6)
	window = move_toward(window, 0.0, delta * 3.2)
	var beat := 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.005)
	var much := maxf(maxf(low * beat * f("low_power"), alarm * f("alarm_power")), window * f("window_power"))
	_rect.visible = much > 0.01
	if _rect.visible:
		var c: Color = Config.value("d28_senses", "window_colour") if window * f("window_power") >= much - 0.001 else Config.value("d28_senses", "alarm_colour") if alarm * f("alarm_power") >= much - 0.001 else Config.value("d28_senses", "low_colour")
		_mat.set_shader_parameter("tint", c)
		_mat.set_shader_parameter("power", much)
		_mat.set_shader_parameter("split", maxf(alarm, window) * f("split"))
	_step_ticks(delta)
	if _player:
		hum = move_toward(hum, _hum_to, delta * (1.1 if _hum_to > hum else 0.7))
		if hum > 0.01 and not _player.playing:
			_player.play()
		elif hum <= 0.01 and _player.playing:
			_player.stop()
		_player.volume_db = lerpf(-46.0, f("hum_db"), sqrt(hum))
		_player.pitch_scale = lerpf(1.0, 1.25, clampf((_most - 0.7) / 0.3, 0.0, 1.0))


func _ask_walk() -> void:
	var w := watch.walk
	var quiet: bool = w == null or w.ui == null or w.filmed or watch.arena != null or watch.blind and watch.shootout == null
	if quiet:
		low = 0.0
		_hum_to = 0.0
		_most = 0.0
		return
	low = 1.0 - smoothstep(f("low_from") * 0.4, f("low_from"), w.health)
	var most := 0.0
	var home := D22Palace._house_at(w.at) if D22Plan.HOUSES.size() > 0 and watch._in_house(w.at) else -1
	var guarded := false
	for g in watch.guards:
		if not g.alive() or g.held:
			continue
		var d := g.position - w.at
		if home >= 0 and g.house == home:
			guarded = true
		if d.length_squared() > 1600.0:
			continue
		var n := g.notice
		var sure: bool = g.mode in [D22Sentry.Mode.SEEN, D22Sentry.Mode.SHOOT]
		if not sure:
			most = maxf(most, n)
		if sure or n > f("tick_from") or g.mode == D22Sentry.Mode.HUNT and d.length() < 14.0:
			threats.append([g, watch.to_global(g.position + Vector3.UP * 1.3), 1.0 if sure else maxf(n, 0.35)])
	if most > _most + 0.04 and most > f("spike_from") and _most <= f("spike_from") or _new_eyes():
		alarm = 1.0
	_most = most
	_hum_to = 0.0 if watch.shootout else 1.0 if most > f("hum_from") else f("hum_zone") if guarded else 0.0


var _known := {}      # guard -> when he last saw him (ms)


## Draft 30.1: has a guard just seen him? Once for each; again only when he had lost him for 3 seconds. (Before, everybody who was IN
## the picture counted as new all the time: the glow at the rim stayed on and flickered whenever somebody left the picture.)
func _new_eyes() -> bool:
	var now := Time.get_ticks_msec()
	var fresh := false
	for e: Array in threats:
		if e[2] >= 1.0:
			fresh = fresh or now - int(_known.get(e[0], -100000)) > 3000
			_known[e[0]] = now
	return fresh


func _ask_fight() -> void:
	var p := brawl.player
	if p == null or brawl.over or not p.is_inside_tree() or not p.is_visible_in_tree():
		low = 0.0
		return
	low = 1.0 - smoothstep(f("low_from") * 0.4, f("low_from"), p.health / maxf(p.max_health, 1.0))
	var open := false
	for d: Node3D in brawl.drivers:
		if not is_instance_valid(d) or not d.has_method("is_winding_up") or d.is_out() or d.is_down():
			continue
		if d.is_winding_up():
			threats.append([d, d.global_position + Vector3.UP * 1.3, 1.0])
			if d.has_method("counter_open") and d.counter_open():
				open = true
	if open and not _open:
		window = 1.0
	_open = open


## Behind the camera or outside the picture (a little inside its edge)?
static func hidden(cam: Camera3D, p: Vector3) -> bool:
	if cam == null:
		return false
	if cam.is_position_behind(p):
		return true
	var s := cam.get_viewport().get_visible_rect().size
	var at := cam.unproject_position(p)
	return at.x < s.x * 0.02 or at.x > s.x * 0.98 or at.y < -s.y * 0.1 or at.y > s.y * 1.1


func _step_ticks(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var seen := {}
	for e: Array in threats:
		var steady := D29Alarm.on()
		if steady and brawl:      # (in a fight D29Alarm shows them: two signs lay over each other)
			break
		if is_instance_valid(e[0]) and (D29Alarm.hidden(cam, e[1], _shown.has(e[0])) if steady and cam else hidden(cam, e[1])):
			seen[e[0]] = true
			var s: Array = _shown.get(e[0], [0.0, e[1], 0.0, NAN])
			var a := NAN
			if steady and cam and watch.walk:      # Draft 29.8: seen from Player 1, gliding
				a = D29Alarm.angle_to(cam, watch.to_global(watch.walk.at), e[1])
				a = a if is_nan(s[3]) else D29Alarm.glide(s[3], a, delta)
			_shown[e[0]] = [move_toward(s[0], 1.0, delta * 7.0), e[1], e[2], a]
	for k: Variant in _shown.keys():
		if not seen.has(k):
			_shown[k][0] = move_toward(_shown[k][0], 0.0, delta * 4.0)
			if _shown[k][0] <= 0.0 or not is_instance_valid(k):
				_shown.erase(k)
	if not _shown.is_empty() or _ticks.has_meta("drawn"):
		_ticks.queue_redraw()


func _draw_ticks() -> void:
	if _ticks.has_meta("drawn"):
		_ticks.remove_meta("drawn")
	var cam := get_viewport().get_camera_3d()
	if cam == null or _shown.is_empty():
		return
	_ticks.set_meta("drawn", true)
	var size := _ticks.size
	var mid := size / 2.0
	for k: Variant in _shown:
		var e: Array = _shown[k]
		var d := cam.global_basis.inverse() * ((e[1] as Vector3) - cam.global_position)
		var a := atan2(d.z, d.x) if is_nan(e[3]) else float(e[3])                 # (ahead = up on the screen, behind = down)
		var way := Vector2(cos(a), sin(a))
		var at := mid + Vector2(way.x * (mid.x - 70.0), way.y * (mid.y - 60.0))
		var c: Color = (Config.value("d28_senses", "tick_soft") as Color).lerp(Config.value("d28_senses", "tick_sure"), smoothstep(0.4, 1.0, e[2]))
		c.a *= e[0]
		var out := (at - mid).normalized()
		var r := 150.0
		var from := at - out * r
		var half := 0.34 * (0.7 + 0.3 * float(e[0]))
		_ticks.draw_arc(from, r, out.angle() - half, out.angle() + half, 18, c, 7.0, true)
		_ticks.draw_arc(from, r - 13.0, out.angle() - half * 0.4, out.angle() + half * 0.4, 10, Color(c, c.a * 0.6), 4.0, true)
