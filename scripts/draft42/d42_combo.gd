class_name D42Combo
extends Control
## Draft 42 ([d42_combo]): the combo meter in the middle of the lower edge, and what it does: Player 1's strikes begin a little slower
## and get faster hit by hit, up to `fastest` times the speed there was before. A blow he takes breaks it.
## `place`: "hit" = small, beside the fist that lands, there for `stay` seconds at every hit (the count goes on while it is gone);
## "bottom" = big and always there, in the middle of the lower edge (the first one).
##   D42Combo.pace(hits)   asked by D4Player for every strike
##   D4HUD makes the meter; it only draws, touches go through it. Colours and words: `steps` = [from so many hits, word, colour].

var player: D4Player
var power: D15PowerL2    # what the hits have earned (it sets itself)
var _fire: ColorRect
var _warm := 4           # pictures in which the fire is drawn tiny, so its shader is there before the first hit
var _shown := 0          # the number on it
var _pop := 0.0          # 1 at a hit, falls to 0
var _fill := 0.0
var _broken := 0.0       # 1 when it breaks, falls to 0
var _lost := 0
var _step := -1
var _flash := 0.0        # 1 at a new word
var _bits: Array = []    # sparks: [place, speed, life]
var _slam := 0.0         # 1 at a hit: the number comes in big from above and lands with a spring
var _ghosts: Array = []  # rings of light and pale copies of the number that fly outwards: [number, life, colour]
var _speed := 0.0        # of the bar (it overshoots and swings back)
var _time := 0.0
var _side := 1.0


static func on() -> bool:
	return Config.has_value("d42_combo", "enabled") and bool(Config.value("d42_combo", "enabled"))


static func f(key: String) -> float:
	return float(Config.value("d42_combo", key))


## 0 at the first hit, 1 at a full combo: every blow lands harder with it (D4Impact).
static func heat(hits: int) -> float:
	return clampf(hits / f("full"), 0.0, 1.0) if on() else 0.0


## His dash to the next man.
static func dash(hits: int) -> float:
	return lerpf(1.0, maxf(pace(hits), 1.0), f("dash")) if on() else 1.0


## How fast he strikes with so many hits in a row (1 = as before Draft 42): near his full speed at `full`, then one step more every
## `step_hits` hits, up to `top`.
static func pace(hits: int) -> float:
	if not on():
		return 1.0
	var k := clampf(hits / f("full"), 0.0, 1.0)
	var steps := floorf(maxf(hits - f("full"), 0.0) / f("step_hits"))
	return minf(lerpf(f("slowest"), f("fastest"), 1.0 - pow(1.0 - k, f("curve"))) + steps * f("step"), f("top"))


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fire = ColorRect.new()
	_fire.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fire.show_behind_parent = true
	_fire.size = Vector2(2, 2)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/d42_fire.gdshader")
	_fire.material = m
	add_child(_fire)


func _process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	var real := delta / maxf(Engine.time_scale, 0.01)      # (in slow motion it lives on)
	var n := player.combo
	if n > _shown:
		_pop = 1.0
		_slam = 1.0
		_side = -_side
		_speed += f("kick")
		_ghosts.append([n, 1.0, _colour(n)])
		while _ghosts.size() > 3:
			_ghosts.pop_front()
		_spray(mini(5 + n / 2, 16) if not D19Detail.low() else 3, 1.0)
		_broken = 0.0
	elif n < _shown and _shown >= int(f("from")):
		_broken = 1.0
		_lost = _shown
	_shown = n
	var s := _step_of(n)
	if s > _step and n >= int(f("from")):
		_flash = 1.0
		if _tiny():
			D42Words.say(str((Config.value("d42_combo", "steps") as Array)[s][1]), player)
		_spray(26 if not D19Detail.low() else 8, 1.7)
	_step = s
	_pop = move_toward(_pop, 0.0, real * 5.0)
	_flash = move_toward(_flash, 0.0, real * 1.8)
	_broken = move_toward(_broken, 0.0, real * 1.5)
	_slam = move_toward(_slam, 0.0, real * 2.4)
	_time += real
	var dt := minf(real, 0.033)
	_speed += ((clampf(n / f("full"), 0.0, 1.0) - _fill) * 420.0 - _speed * 19.0) * dt
	_fill = clampf(_fill + _speed * dt, 0.0, 1.06)
	for g: Array in _ghosts:
		g[1] -= real * 3.0
	_ghosts = _ghosts.filter(func(g: Array) -> bool: return g[1] > 0.0)
	for b: Array in _bits:
		b[0] += b[1] * real
		b[1].y += 900.0 * real
		b[2] -= real * 2.2
	_bits = _bits.filter(func(b: Array) -> bool: return b[2] > 0.0)
	_follow(real)
	_step_glass()
	_burn(real)
	queue_redraw()


## Place "hit": the whole meter, small, hangs beside the point where the blow landed and goes away until the next one.
var _where := Vector3.ZERO
var _life := 0.0      # seconds it still stays


func _follow(real: float) -> void:
	if not _tiny():
		scale = Vector2.ONE
		position = Vector2.ZERO
		modulate.a = 1.0
		return
	if _pop >= 1.0 - real * 5.0 - 0.001 and _broken <= 0.0 and _shown > 0:      # (this very picture brought a hit)
		_where = _fist()
		_life = f("stay")
	elif _broken > 0.95:
		_where = player.global_position + Vector3.UP * 1.5
		_life = f("stay") * 0.7
	_life = maxf(_life - real, 0.0)
	modulate.a = clampf(_life / 0.3, 0.0, 1.0)
	var cam := get_viewport().get_camera_3d()
	if _life <= 0.0 or cam == null or cam.is_position_behind(_where):
		modulate.a = 0.0
		return
	var k := f("small")
	var at := Vector2(size.x / 2.0, size.y - f("above"))
	if _life > f("stay") - real * 1.5:
		_side_step = _free_place(cam)
	if _sign_on():      # somebody strikes at him: his sign comes first
		modulate.a *= f("faint")
	var to: Vector2 = cam.unproject_position(_where) + _side_step - Vector2(0, 14.0 * (1.0 - _life / f("stay")))
	var half := 90.0 * k
	to.x = clampf(to.x, half + 20.0, size.x * 0.66 - half)      # (never over the buttons nor the health bar)
	to.y = clampf(to.y, 170.0, size.y - 130.0)
	scale = Vector2.ONE * k
	position = to - at * k + Vector2(sin(_time * 91.0), cos(_time * 77.0)) * f("shake") * _pop * (0.5 + 0.5 * clampf(_shown / f("full"), 0.0, 1.0))


var _side_step := Vector2.ZERO


## The place beside the fist (left, right, high, low) that is farthest from every man's head, where the counter signs are.
func _free_place(cam: Camera3D) -> Vector2:
	var b: Vector2 = Config.value("d42_combo", "beside")
	var fist := cam.unproject_position(_where)
	var heads: Array = [cam.unproject_position(player.global_position + Vector3.UP * 1.6)]
	for d: Variant in player.fight.drivers:
		if is_instance_valid(d) and not d.out:
			for h: float in [1.3, 2.1]:
				var p: Vector3 = d.global_position + Vector3.UP * h
				if not cam.is_position_behind(p):
					heads.append(cam.unproject_position(p))
	var best := b
	var most := -1.0
	for q: Vector2 in [Vector2(b.x, b.y), Vector2(-b.x, b.y), Vector2(b.x, 0.0), Vector2(-b.x, 0.0), Vector2(b.x, -b.y), Vector2(-b.x, -b.y)]:
		var near := INF
		for h: Vector2 in heads:
			near = minf(near, h.distance_to(fist + q))
		if near > most + 12.0:
			most = near
			best = q
	return best


## A counter sign is on over somebody.
func _sign_on() -> bool:
	return player.fight.drivers.any(func(d: Variant) -> bool: return is_instance_valid(d) and not d.out and d.icon != null and d.icon.visible)


## Place "hit": glass: hot air round the number, and the number itself, both see-through (Godot copies the picture behind by itself).
var _air: ColorRect
var _glass: Control
var _edge: Control


func _build_glass() -> void:
	_air = ColorRect.new()
	_air.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_air)
	_glass = Control.new()
	_glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_glass)
	_glass.draw.connect(_draw_glass)
	_edge = Control.new()
	_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_edge)
	_edge.draw.connect(_draw_edge)
	for e: Array in [[_air, false], [_glass, true]]:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/d42_glass.gdshader")
		m.set_shader_parameter("number", e[1])
		(e[0] as Control).material = m


func _step_glass() -> void:
	if _glass == null:
		_build_glass()
	var there := _tiny() and modulate.a > 0.0 and (_shown > 0 or _broken > 0.0)
	_air.visible = there
	_glass.visible = there
	_edge.visible = there
	if not there:
		return
	var at := Vector2(size.x / 2.0, size.y - f("above") - 26.0)
	var r := Vector2(170, 150)
	_air.position = at - r
	_air.size = r * 2.0
	for e: Control in [_glass, _edge]:      # (at the number, not at the corner of the meter: Godot leaves out what begins outside the screen)
		e.position = _air.position
		e.size = _air.size
	var n := _shown if _broken <= 0.0 else _lost
	var c := _colour(n) if _broken <= 0.0 else Color(0.8, 0.15, 0.1)
	for e: Control in [_air, _glass]:
		var m := e.material as ShaderMaterial
		m.set_shader_parameter("clock", fmod(_time, 600.0))
		m.set_shader_parameter("puff", _pop)
		m.set_shader_parameter("bend", f("bend") * (1.0 + 1.5 * _pop))
		m.set_shader_parameter("tint", f("tint"))
		m.set_shader_parameter("flame", smoothstep(0.05, 0.3, f("stay") - _life) if _step_of(n) > 0 else 0.0)      # (first the number, then its flame)
		m.set_shader_parameter("fade", modulate.a)
		m.set_shader_parameter("flash", f("flash"))
		m.set_shader_parameter("flash_colour", c)
		m.set_shader_parameter("rim_white", f("rim"))
		m.set_shader_parameter("body", ((Config.value("d42_combo", "fires") as Array)[_step_of(n)] as Array)[1] if bool(Config.value("d42_combo", "fire_colour")) else Color(0.12, 0.12, 0.12))
	_glass.modulate = c.lerp(Color.WHITE, 0.35) if bool(Config.value("d42_combo", "fire_colour")) else Color.WHITE.lerp(c, clampf(_pop * f("flash"), 0.0, 1.0))      # (white again a moment later)
	_glass.queue_redraw()
	_edge.modulate = _glass.modulate
	_edge.queue_redraw()


func _letters() -> Array:      # [the text, its place and turn on the meter]
	var font := D42Words.bold()
	var num := str(Config.value("d42_combo", "text_before")) + str(_shown if _broken <= 0.0 else _lost)
	var way := 1.0 - _slam
	var spring := exp(-6.0 * way) * cos(way * 11.0) if _slam > 0.0 else 0.0
	var k := 1.0 + 0.6 * f("slam") * spring
	var turn := cos(0.9 * _side * _slam * _slam)      # it swings round as it lands
	var o := Vector2(-font.get_string_size(num, HORIZONTAL_ALIGNMENT_LEFT, -1, int(f("number"))).x / 2.0, 0)
	return [num, Transform2D(0.1 * _side * spring, Vector2(size.x / 2.0, size.y - f("above") + 8.0) - _glass.position) * Transform2D(Vector2(k * turn, -0.12 * _side), Vector2(-0.16, k), Vector2.ZERO) * Transform2D(0.0, o)]


func _draw_glass() -> void:
	var l := _letters()
	_glass.draw_set_transform_matrix(l[1])
	_glass.draw_string(D42Words.bold(), Vector2.ZERO, l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, int(f("number")), Color.WHITE)


## The edge of the letters, as lines along their real shapes: sharp at any size.
func _draw_edge() -> void:
	var l := _letters()
	var font := D42Words.bold()
	var px := int(f("number"))
	var x := 0.0
	for ch: String in l[0]:
		for line: PackedVector2Array in shape(font, px, ch):
			var pts: PackedVector2Array = (l[1] as Transform2D) * (Transform2D(0.0, Vector2(x, 0)) * line)
			_edge.draw_polyline(pts, Color(0, 0, 0, 0.22), f("edge") * 1.8, true)
			_edge.draw_polyline(pts, Color.WHITE, f("edge"), true)
		x += font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x


## The closed lines of one letter, from the font (curves cut into short pieces); kept for the next time.
static var _shapes := {}


static func shape(font: Font, px: int, ch: String) -> Array:
	var key := "%s%d" % [ch, px]
	if _shapes.has(key):
		return _shapes[key]
	var out: Array = []
	var ts := TextServerManager.get_primary_interface()
	for rid: RID in font.get_rids():
		var g := ts.font_get_glyph_index(rid, px, ch.unicode_at(0), 0)
		if g == 0:
			continue
		var d := ts.font_get_glyph_contours(rid, px, g)
		if d.is_empty():
			break
		var from := 0
		for last: int in d.contours:
			var p: Array = []      # with the hidden points between two controls put in
			for i in range(from, last + 1):
				var a: Vector3 = d.points[i]
				var b: Vector3 = d.points[i + 1 if i < last else from]
				p.append(a)
				if int(a.z) == TextServer.CONTOUR_CURVE_TAG_OFF_CONIC and int(b.z) == TextServer.CONTOUR_CURVE_TAG_OFF_CONIC:
					p.append(Vector3((a.x + b.x) / 2.0, (a.y + b.y) / 2.0, TextServer.CONTOUR_CURVE_TAG_ON))
			while not p.is_empty() and int(p[0].z) != TextServer.CONTOUR_CURVE_TAG_ON:
				p.push_back(p.pop_front())
			var line := PackedVector2Array()
			for i in p.size():
				var a: Vector3 = p[i]
				if int(a.z) == TextServer.CONTOUR_CURVE_TAG_ON:
					line.append(Vector2(a.x, a.y))
				else:
					var s := Vector2(p[i - 1].x, p[i - 1].y)
					var e3: Vector3 = p[(i + 1) % p.size()]
					var e := Vector2(e3.x, e3.y)
					var c := Vector2(a.x, a.y)
					for t: float in [0.25, 0.5, 0.75]:
						line.append(s.lerp(c, t).lerp(c.lerp(e, t), t))
			if line.size() > 2:
				line.append(line[0])
				line.append(line[1])
				out.append(line)
			from = last + 1
		break
	_shapes[key] = out
	return out


## The hand that is farthest in front of him: the one that strikes.
func _fist() -> Vector3:
	var sk: Skeleton3D = player.rig.skeleton
	var ahead := -player.global_transform.basis.z
	var best := player.global_position + Vector3.UP * 1.4 + ahead * 0.6
	var far := -INF
	for b: String in ["mixamorig_LeftHand", "mixamorig_RightHand"]:
		var i := sk.find_bone(b)
		if i < 0:
			continue
		var p := sk.global_transform * sk.get_bone_global_pose(i).origin
		var d := (p - player.global_position).dot(ahead)
		if d > far:
			far = d
			best = p
	return best


## The fire: higher with every hit, a puff at each, in the colours of the step ([d42_combo] fires).
func _burn(_real: float) -> void:
	if _warm > 0:
		_warm -= 1
		if _warm == 0 and _tiny():
			D42Words.warm(player)
		return
	var n := _shown if _broken <= 0.0 else _lost
	var step := _step_of(n)
	_fire.visible = not _tiny() and step > 0 and n >= int(f("from"))
	if not _fire.visible:
		return
	var w := f("wide") * 1.25
	var h := f("fire_high")
	_fire.size = Vector2(w, h)
	_fire.position = Vector2((size.x - w) / 2.0, size.y - f("above") + 30.0 - h)
	var m := _fire.material as ShaderMaterial
	var colours: Array = (Config.value("d42_combo", "fires") as Array)[step]
	m.set_shader_parameter("clock", fmod(_time, 600.0))
	m.set_shader_parameter("heat", clampf(n / f("full"), 0.0, 1.0) * (_broken if _broken > 0.0 else 1.0))
	m.set_shader_parameter("puff", maxf(_pop * _pop, _flash) if _broken <= 0.0 else 0.0)
	m.set_shader_parameter("fade", _broken if _broken > 0.0 else 1.0)
	m.set_shader_parameter("fine", 0.0 if D19Detail.low() else 1.0)
	m.set_shader_parameter("rim", f("rim"))
	m.set_shader_parameter("clear", f("fire_clear"))
	m.set_shader_parameter("core", colours[0])
	m.set_shader_parameter("body", colours[1])
	m.set_shader_parameter("edge", colours[2])


func _spray(many: int, hard: float) -> void:
	for i in many:
		var a := randf_range(-PI * 0.94, -PI * 0.06)
		_bits.append([Vector2(randf_range(-60, 60), randf_range(-14, 14)), Vector2(cos(a) * 1.5, sin(a)) * randf_range(160, 430) * hard, 1.0])
	while _bits.size() > 60:
		_bits.pop_front()


func _colour(n: int) -> Color:
	return (Config.value("d42_combo", "steps") as Array)[_step_of(n)][2]


## Small beside the fist (true) or big at the lower edge.
func _tiny() -> bool:
	return str(Config.value("d42_combo", "place")) == "hit"


func _step_of(n: int) -> int:
	var out := 0
	var list: Array = Config.value("d42_combo", "steps")
	for i in list.size():
		if n >= int(list[i][0]):
			out = i
	return out


func _draw() -> void:
	var n := _shown if _broken <= 0.0 else _lost
	var tiny := _tiny()
	if n < (1 if tiny else int(f("from"))):
		return
	var step: Array = (Config.value("d42_combo", "steps") as Array)[_step_of(n)]
	var c: Color = step[2]
	var a := 1.0
	var at := Vector2(size.x / 2.0, size.y - f("above"))
	if _broken > 0.0:      # it falls apart: grey red, shaking, sinking
		c = Color(0.75, 0.16, 0.12)
		a = _broken
		at += Vector2(sin(_broken * 60.0) * 10.0 * _broken, (1.0 - _broken) * 46.0)
	var heat := clampf(n / f("full"), 0.0, 1.0) if _broken <= 0.0 else 0.0
	at += Vector2(sin(_time * 91.0), cos(_time * 77.0)) * (f("shake") * (_pop * (0.5 + heat) + _flash) + 1.6 * maxf(heat - 0.7, 0.0) / 0.3)
	var font := ThemeDB.fallback_font
	if tiny:      # (the glass draws itself: _draw_glass)
		return
	var lean := Transform2D(Vector2(1, 0), Vector2(-0.2, 1), Vector2.ZERO)
	# The dark ribbon behind it, thinner to both ends.
	var w := f("wide") / 2.0
	var dark := Color(0.02, 0.02, 0.03, 0.62 * a)
	var none := Color(dark, 0.0)
	for s: float in ([] if tiny else [-1.0, 1.0]):
		draw_polygon(PackedVector2Array([at + Vector2(0, -46), at + Vector2(s * w * 1.25, -30), at + Vector2(s * w * 1.25, 40), at + Vector2(0, 44)]), PackedColorArray([dark, none, none, dark]))
	# Light behind it: a glow that beats, a flash at every hit, streaks to both sides at a new word.
	var glow := 0.16 * heat * (0.75 + 0.25 * sin(_time * (6.0 + 8.0 * heat))) + 0.4 * _pop * _pop + 0.35 * _flash
	if glow > 0.01 and not tiny:
		var hot := Color(c, minf(glow, 0.8) * a)
		var out := Color(c, 0.0)
		var hw_ := w * (0.7 + 0.5 * _pop + 0.4 * _flash)
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			draw_polygon(PackedVector2Array([at + Vector2(0, -8), at + Vector2(q.x * hw_, -8), at + Vector2(0, -8 + q.y * (62.0 + 30.0 * _pop))]), PackedColorArray([hot, out, out]))
	if _flash > 0.0 and not tiny:
		var far := (1.0 - _flash) * size.x * 0.42
		for i in 7:
			for s: float in [-1.0, 1.0]:
				var from := at + Vector2(s * (w * 0.4 + far * (0.6 + 0.07 * i)), -70.0 + i * 19.0)
				draw_line(from, from + Vector2(s * (60.0 + 150.0 * _flash), 0), Color(c.lightened(0.4), _flash * 0.8), 2.0 + 4.0 * _flash * float(i % 2))
	# A ring of light that runs outwards from the blow.
	for g: Array in _ghosts:
		var k: float = 1.0 - g[1]
		draw_set_transform(at + Vector2(0, -24), 0.0, Vector2(0.95, 0.8) if tiny else Vector2(1.9, 0.62))
		draw_arc(Vector2.ZERO, 34.0 + 150.0 * (1.0 - pow(1.0 - k, 3.0)), 0.0, TAU, 40, Color(g[2].lightened(0.4), g[1] * 0.75), 2.0 + 9.0 * g[1], true)
	draw_set_transform_matrix(Transform2D())
	# The bar: fills from the middle to both sides; notches at the words.
	var y := at.y + 26.0
	if not tiny:
		draw_rect(Rect2(at.x - w, y, w * 2.0, 9.0), Color(1, 1, 1, 0.14 * a))
	var long := w * _fill
	if _broken <= 0.0 and not tiny:
		draw_rect(Rect2(at.x - long, y - 2.0 * _pop, long * 2.0, 9.0 + 4.0 * _pop), Color(c.lightened(0.35 * _pop), a))
		draw_rect(Rect2(at.x - long, y - 2.0 * _pop, long * 2.0, 3.0), Color(1, 1, 1, 0.45 * a))
		for s: float in [-1.0, 1.0]:      # its hot ends, and a light that runs out to them
			draw_circle(Vector2(at.x + s * long, y + 4.5), 5.0 + 11.0 * _pop + 3.0 * heat, Color(c.lightened(0.5), 0.35 + 0.6 * _pop))
			if _pop > 0.0:
				var run := long * (1.0 - _pop)
				draw_rect(Rect2(at.x + s * run - 16.0, y - 4.0, 32.0, 17.0), Color(1, 1, 1, 0.8 * _pop))
	for e: Array in ([] if tiny else Config.value("d42_combo", "steps")):
		var x := w * clampf(int(e[0]) / f("full"), 0.0, 1.0)
		if x > 8.0:
			for s: float in [-1.0, 1.0]:
				draw_rect(Rect2(at.x + s * x - 1.5, y - 3.0, 3.0, 15.0), Color(0, 0, 0, 0.75 * a))
	# What the hits earn: a mark for the power taunt and one for the FINISHER; hollow = still to come, full and beating = ready.
	if power and power.by_combo and _broken <= 0.0 and not tiny:
		for e: Array in [["taunt_at", power.taunt.charged, "taunt_colour"], ["finisher_at", power.finisher_shown(), "finisher_colour"]]:
			var x := w * clampf((power.combo_from + f(e[0])) / f("full"), 0.0, 1.0)
			var mark: Color = Config.value("d42_combo", e[2])
			var r := 9.0 + (4.0 * absf(sin(_time * 6.0)) if e[1] else 0.0)
			for s: float in [-1.0, 1.0]:
				var o := Vector2(at.x + s * x, y + 4.5)
				var d := PackedVector2Array([o + Vector2(0, -r), o + Vector2(r, 0), o + Vector2(0, r), o + Vector2(-r, 0)])
				draw_colored_polygon(d, mark if e[1] else Color(0.05, 0.05, 0.05, 0.9))
				d.append(d[0])
				draw_polyline(d, mark.lightened(0.5) if e[1] else mark, 2.5, true)
	# The number, big, leaning; it jumps at every hit.
	# (it comes in at more than twice its size, lands, dips under its size and swings back)
	var land := 1.0 - _slam
	var spring := exp(-6.0 * land) * cos(land * 11.0) if _slam > 0.0 else 0.0
	var big := 1.0 + f("slam") * spring + 0.14 * heat + 0.25 * _flash
	var tilt := 0.13 * _side * spring
	var px := int(f("number"))
	var num := str(n)
	var nw := font.get_string_size(num, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var hits := "" if tiny else str(Config.value("d42_combo", "text"))
	var hw := font.get_string_size(hits, HORIZONTAL_ALIGNMENT_LEFT, -1, px / 3).x
	var left := -(nw + (0.0 if tiny else 12.0 + hw)) / 2.0
	for g: Array in _ghosts:      # pale copies of the number fly up and out
		var k: float = 1.0 - g[1]
		draw_set_transform_matrix(Transform2D(0.0, at + Vector2(0, 8 + 26.0 * k)) * lean.scaled(Vector2.ONE * (1.0 + 1.5 * k)))
		draw_string(font, Vector2(left, 0), str(g[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(g[2], g[1] * g[1] * 0.35))
	draw_set_transform_matrix(Transform2D(tilt, at + Vector2(0, 8)) * lean.scaled(Vector2.ONE * big))
	draw_string_outline(font, Vector2(left, 0), num, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 16, Color(0, 0, 0, 0.9 * a))
	draw_string(font, Vector2(left, 0), num, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(c.lerp(Color.WHITE, _pop), a))
	draw_string_outline(font, Vector2(left + nw + 12.0, 0), hits, HORIZONTAL_ALIGNMENT_LEFT, -1, px / 3, 9, Color(0, 0, 0, 0.9 * a))
	draw_string(font, Vector2(left + nw + 12.0, 0), hits, HORIZONTAL_ALIGNMENT_LEFT, -1, px / 3, Color(1, 1, 1, a))
	# The word of the step, over it.
	var word := str(step[1]) if _broken <= 0.0 else str(Config.value("d42_combo", "text_lost"))
	var wc := c
	if power and power.by_combo and _broken <= 0.0 and power.running == "" and _flash < 0.35:      # what he may press now
		var fin := power.finisher_shown()
		if fin or power.taunt.charged:
			word = str(Config.value("d42_combo", "text_finisher" if fin else "text_taunt"))
			wc = Config.value("d42_combo", "finisher_colour" if fin else "taunt_colour")
			wc = wc.lerp(Color.WHITE, 0.35 + 0.35 * sin(_time * 8.0))
	if word != "":
		var ww := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		draw_set_transform_matrix(Transform2D(0.0, at + Vector2(0, -px * 0.82 * minf(big, 1.35))) * lean.scaled(Vector2.ONE * (1.0 + 1.3 * _flash * _flash)))
		draw_string_outline(font, Vector2(-ww / 2.0, 0), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 9, Color(0, 0, 0, 0.9 * a))
		draw_string(font, Vector2(-ww / 2.0, 0), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(wc.lerp(Color.WHITE, _flash), a))
	draw_set_transform_matrix(Transform2D())
	for b: Array in _bits:
		draw_rect(Rect2(at + b[0] - Vector2(0, 30), Vector2.ONE * (3.0 + 5.0 * b[2])), Color(c.lightened(0.3), b[2]))
