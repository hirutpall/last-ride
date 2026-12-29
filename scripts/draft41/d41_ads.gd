class_name D41Ads
extends Control
## Draft 41: advertising in Gauhati: huge boards on some roofs and small posters on walls, scattered but always at the same places (worked out
## from the number of the square and the house). Player 1 looks at one: a small ring fills, then a small card beside it; tapped it opens
## the page in the browser of the phone. The board of the restaurant SUNFLOWER does the same. Pictures, links, numbers: [d41_ads] (one more
## picture = one more line in `list`; the places take turns). Not near temples, mosques, churches, courts, schools.

var city: D29City
var walk: D22Walk
var watch: D29Watch
var ads: Array = []               # {at, out, half (Vector2), ad, big, node, key}
var opened: Array = []            # tests
var looks: Dictionary = {}        # the one in his eye
var k := 0.0                      # how full the ring is
var card: Dictionary = {}         # whose card is there
static var quiet := false         # tests: no browser

var _done := {}                   # square -> its ads
var _want: Array = []
var _t := 0.0
var _rays := 0.0
var _card_t := 0.0
var _card_at := Rect2()
var _shut: Array = []             # Vector3 (x, z, radius)
var _meshes := {}
var _pics: Array = []


static func on() -> bool:
	return Config.has_value("d41_ads", "enabled") and bool(Config.value("d41_ads", "enabled"))


static func a_(key: String) -> float:
	return float(Config.value("d41_ads", key))


func begin(w: D29Watch, c: D29City) -> void:
	watch = w
	walk = w.walk
	city = c
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	walk.ui.add_child(self)
	_pics = Config.value("d41_ads", "list")
	var far := a_("holy")
	for e: Dictionary in D29Plan.d["areas"]:
		if e["k"] in (Config.value("d41_ads", "no_areas") as Array):
			var p := D29Plan.flat(e["p"])
			var m := Vector2.ZERO
			for q in p:
				m += q / p.size()
			var r := 0.0
			for q in p:
				r = maxf(r, q.distance_to(m))
			_shut.append(Vector3(m.x, m.y, r + far * 0.5))
	for s: Dictionary in D29Plan.d["sites"]:
		if (Config.value("d41_ads", "no_sites") as Array).any(func(n: String) -> bool: return str(s["n"]).contains(n)):
			_shut.append(Vector3(s["c"][0], s["c"][1], far))
	if city.places.sunflower != Transform3D():
		var f := city.places.sunflower
		ads.append({"at": f * Vector3(0, 5.72, 1.25), "out": f.basis.z.normalized(), "half": Vector2(4.0, 1.15), "ad": Config.value("d41_ads", "sunflower"), "big": true, "node": null, "key": null})


func _process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		_t = 0.5
		_stream()
	if not _want.is_empty():      # (one square in a frame)
		_make(_want.pop_front())
	_look(delta)
	queue_redraw()


# --- where they are -------------------------------------------------------------------------------------------------------------------------------

func _stream() -> void:
	var at := walk.at
	var r := int(ceilf(a_("draw") / D29City.CELL))
	var here := Vector2i(floori(at.x / D29City.CELL), floori(at.z / D29City.CELL))
	for key: Vector2i in _done.keys():
		if maxi(absi(key.x - here.x), absi(key.y - here.y)) > r + 1:
			for e: Dictionary in _done[key]:
				if is_instance_valid(e["node"]):
					(e["node"] as Node).queue_free()
				ads.erase(e)
			_done.erase(key)
	_want.clear()
	for x in range(here.x - r, here.x + r + 1):
		for z in range(here.y - r, here.y + r + 1):
			if not _done.has(Vector2i(x, z)):
				_want.append(Vector2i(x, z))
	_want.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (a - here).length_squared() < (b - here).length_squared())


static func dice(key: Vector2i, n: int) -> float:
	return float(posmod(hash([key.x, key.y, n]), 10007)) / 10007.0


func _make(key: Vector2i) -> void:
	var list: Array = []
	for e: Dictionary in places(key):
		e["node"] = _build(e)
		list.append(e)
		ads.append(e)
	_done[key] = list


## The ads of one square, always the same.
func places(key: Vector2i) -> Array:
	var out: Array = []
	var houses: Array = city.cell(key)["houses"]
	var mid := (Vector2(key) + Vector2.ONE * 0.5) * D29City.CELL
	if _shut.any(func(s: Vector3) -> bool: return mid.distance_to(Vector2(s.x, s.y)) < s.z + D29City.CELL * 0.5):
		return out
	var ad: Dictionary = _pics[int(dice(key, 3) * _pics.size()) % _pics.size()]
	if dice(key, 1) < a_("boards"):
		var best := {}
		var most := -INF
		for h: Dictionary in houses:
			if not D29Roofs.flat(h) or h["back"] or int(h["f"]) < 2 or not D38Houses.tin(h).is_empty():
				continue
			for e: Array in D29City._edges(h["poly"]):
				var m: Vector3 = e[0] + (e[1] as Vector3) * float(e[3]) / 2.0
				var open := -city.on_road(m + (e[2] as Vector3) * 7.0) if e[3] > a_("board_wide") + 0.6 else -INF
				var worth := float(h["f"]) * 2.0 + minf(open, 4.0) * 1.5
				if e[3] > a_("board_wide") + 0.6 and worth > most and city.on_path(m + (e[2] as Vector3) * 5.0) > -4.0:
					most = worth
					best = {"h": h, "e": e, "m": m}
		if not best.is_empty():
			var e: Array = best["e"]
			var high := a_("board_wide") * float(ad["tall"])
			var at: Vector3 = best["m"] - (e[2] as Vector3) * 0.75 + Vector3.UP * (float(best["h"]["top"]) + 1.9 + high / 2)
			out.append({"at": at, "out": e[2], "half": Vector2(a_("board_wide"), high) / 2.0, "ad": ad, "big": true, "key": key})
	var n := 0
	for i in houses.size():
		var h: Dictionary = houses[i]
		if n >= int(a_("posters")) or dice(key, 10 + i) > a_("poster_share") or h["k"] == "college" or h["k"] == "assam":
			continue
		var edges := D29City._edges(h["poly"])
		for e: Array in edges:
			var wide := a_("poster_wide")
			if h["shops"][e[4]] or float(e[3]) < 3.0:
				continue
			# (as D38Houses.sides: not behind the pipe, not behind the box of the meter)
			var pipe := float(e[3]) * lerpf(0.12, 0.3, D38Houses.dice(h, 40 + int(e[4])))
			var spots := [0.7 + wide / 2, float(e[3]) - 0.7 - wide / 2, float(e[3]) * 0.56]
			if dice(key, 40 + i) < 0.5:
				spots.reverse()
			spots = spots.filter(func(x: float) -> bool: return absf(x - pipe) > wide / 2 + 0.75 and absf(x - float(e[3]) * 0.86) > wide / 2 + 0.4)
			if spots.is_empty():
				continue
			var along: float = spots[0]
			var at: Vector3 = e[0] + (e[1] as Vector3) * along + (e[2] as Vector3) * 0.09 + Vector3.UP * 1.85
			var before := at + (e[2] as Vector3) * 2.2
			if city.on_path(at + (e[2] as Vector3) * 4.0) < -6.0 or houses.any(func(o: Dictionary) -> bool: return Geometry2D.is_point_in_polygon(Vector2(before.x, before.z), o["poly"])):
				continue
			out.append({"at": at, "out": e[2], "half": Vector2(wide, wide * float(ad["tall"])) / 2.0, "ad": ad, "big": false, "key": key})
			n += 1
			break
	return out


# --- how they look --------------------------------------------------------------------------------------------------------------------------------

func _build(e: Dictionary) -> Node3D:
	var ad: Dictionary = e["ad"]
	var id := "%s %s" % [ad["picture"], e["big"]]
	if not _meshes.has(id):
		_meshes[id] = _mesh(ad, e["half"], e["big"])
	var m := MeshInstance3D.new()
	m.mesh = _meshes[id]
	var z: Vector3 = e["out"]
	m.transform = Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), e["at"])
	m.visibility_range_end = a_("draw") if e["big"] else a_("poster_draw")
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if not e["big"] or D19Detail.low() else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	city.add_child(m)
	if e["big"]:      # (one can land on the roof: not through it)
		var b := StaticBody3D.new()
		b.collision_layer = D22Palace.LAYER
		b.collision_mask = 0
		var s := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(e["half"].x * 2 + 0.3, e["half"].y * 2 + 0.3, 0.3)
		s.shape = box
		s.position.z = -0.2
		b.add_child(s)
		m.add_child(b)
	return m


func _mesh(ad: Dictionary, half: Vector2, big: bool) -> ArrayMesh:
	var s := D18Shapes.new()
	var paint := {"iron": D18Shapes.material(Color(0.2, 0.21, 0.23), 0.6, 0.4), "back": D18Shapes.material(Color(0.42, 0.43, 0.44), 0.8, 0.1), "white": D18Shapes.material(Color(0.86, 0.85, 0.8), 0.9, 0.0)}
	if big:
		var w := half.x
		var h := half.y
		s.box("back", Vector3(w * 2 + 0.2, h * 2 + 0.2, 0.1), Vector3(0, 0, -0.08))
		for q: float in [-1.0, 1.0]:      # the rim
			s.box("iron", Vector3(0.14, h * 2 + 0.3, 0.2), Vector3(q * (w + 0.1), 0, -0.05))
			s.box("iron", Vector3(w * 2 + 0.34, 0.14, 0.2), Vector3(0, q * (h + 0.1), -0.05))
		for x: float in [-0.8, 0.0, 0.8]:      # posts, slanting stays, down to the roof
			s.box("iron", Vector3(0.18, h * 2 + 1.9, 0.18), Vector3(x * w, -0.95, -0.26))
			var a := Vector3(x * w, h * 0.55, -0.3)
			var b := Vector3(x * w, -h - 1.9, -2.6)
			var way := a - b
			s.box("iron", Vector3(0.1, way.length(), 0.1), (a + b) / 2, Basis(Vector3.RIGHT, atan2(way.z, way.y)))
		for y: float in [-0.6, 0.1, 0.8]:
			s.box("iron", Vector3(w * 2, 0.1, 0.1), Vector3(0, y * h, -0.2))
		s.box("iron", Vector3(w * 2, 0.06, 0.7), Vector3(0, -h - 0.3, 0.3))      # a gangway for whoever pastes it, lamps on arms
		for x: float in [-0.66, 0.0, 0.66]:
			s.box("iron", Vector3(0.05, 0.05, 0.9), Vector3(x * w, h + 0.24, 0.4))
			s.box("white", Vector3(0.42, 0.1, 0.2), Vector3(x * w, h + 0.2, 0.85), Basis(Vector3.RIGHT, 0.6))
	else:
		s.box("white", Vector3(half.x * 2 + 0.05, half.y * 2 + 0.05, 0.012), Vector3(0, 0, -0.012))      # (its paper rim)
	var out := s.mesh(paint)
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-half.x, half.y, 0), Vector3(half.x, half.y, 0), Vector3(half.x, -half.y, 0), Vector3(-half.x, -half.y, 0)])
	a[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(ad["picture"])
	m.roughness = 0.75
	m.metallic_specular = 0.2
	m.emission_enabled = true      # (its lamps: one can read it at dusk too)
	m.emission_texture = m.albedo_texture
	m.emission_energy_multiplier = a_("glow") if big else a_("glow") * 0.4
	out.surface_set_material(out.get_surface_count() - 1, m)
	return out


# --- he looks at one ------------------------------------------------------------------------------------------------------------------------------

func _free() -> bool:
	return walk.ui.visible and not walk.busy and not walk.fighting and not walk.filmed and walk.cam.current and not (watch.garage and watch.garage.driving)


func _look(delta: float) -> void:
	_card_t = maxf(_card_t - delta, 0.0)
	_rays -= delta
	if _rays <= 0.0:
		_rays = 0.12
		var was := looks
		looks = _find() if _free() else {}
		if looks != was and not (looks.is_empty() or was.is_empty()):
			k = 0.0
	if looks.is_empty():
		k = maxf(k - delta * 2.5, 0.0)
	else:
		k = minf(k + delta / a_("seconds"), 1.0)
		if k >= 1.0:
			if card != looks:
				AudioCues.play("choice_tick", 1.3)
			card = looks
			_card_t = a_("stays")
	if _card_t <= 0.0 or not _free():
		card = {}


## The one nearest to the middle of the picture, seen from the front, nothing before it.
func _find() -> Dictionary:
	var cam := walk.cam
	var from := cam.global_position
	var ahead := -cam.global_basis.z
	var best := {}
	var least := INF
	for e: Dictionary in ads:
		var to: Vector3 = (e["at"] as Vector3) - from
		var d := to.length()
		if d > (a_("see_board") if e["big"] else a_("see_poster")) or (e["out"] as Vector3).dot(to / d) > -0.25:
			continue
		var off := rad_to_deg(ahead.angle_to(to)) - rad_to_deg(atan((e["half"] as Vector2).length() * 0.6 / d))
		if off > a_("angle") or off >= least:
			continue
		if walk._ray(from, (e["at"] as Vector3) + (e["out"] as Vector3) * 0.35).is_empty():
			least = off
			best = e
	return best


func _spot(e: Dictionary) -> Vector2:
	var cam := walk.cam
	if e.is_empty() or cam.is_position_behind(e["at"]):
		return Vector2.INF
	return cam.unproject_position(e["at"])


func open(e: Dictionary) -> void:
	var link := str(e["ad"]["link"])
	if not link.begins_with("https://"):
		return
	AudioCues.play("choice_tick", 1.0)
	opened.append(link)
	print("[D41Ads] opens %s (d41_ads.gd open; [d41_ads] list)" % link)
	if not quiet:
		OS.shell_open(link)


func _input(event: InputEvent) -> void:
	if card.is_empty() or _card_at.size == Vector2.ZERO:
		return
	var press: bool = event is InputEventScreenTouch and event.pressed or event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION and event.button_index == MOUSE_BUTTON_LEFT and event.pressed
	if press and _card_at.grow(8).has_point(event.position):
		open(card)
		_card_t = 0.0
		get_viewport().set_input_as_handled()


func _draw() -> void:
	_card_at = Rect2()
	if card.is_empty():
		var s := _spot(looks)
		if s != Vector2.INF and k > 0.02:
			draw_arc(s, 17.0, 0, TAU, 32, Color(0, 0, 0, 0.45), 8.0, true)
			draw_arc(s, 17.0, 0, TAU, 32, Color(1, 1, 1, 0.35), 3.0, true)
			draw_arc(s, 17.0, -PI / 2, -PI / 2 + TAU * k, 32, Color.WHITE, 5.0, true)
		return
	var s := _spot(card)
	if s == Vector2.INF:
		return
	var ad: Dictionary = card["ad"]
	var font := ThemeDB.fallback_font
	var name_ := str(ad["name"])
	var tap := str(Config.value("d41_ads", "tap"))
	var wide := maxf(font.get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x, font.get_string_size(tap, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x) + 78.0
	var box := Vector2(wide, 70.0)
	var right := walk.cam.global_basis.x * (card["half"] as Vector2).x
	var edge := walk.cam.unproject_position((card["at"] as Vector3) + right).x
	var at := Vector2(maxf(edge, s.x) + 18.0, s.y - 35.0)
	at = at.clamp(Vector2(24, 110), size - box - Vector2(24, 330))      # (not on the buttons)
	_card_at = Rect2(at, box)
	var fade := minf(_card_t * 2.5, 1.0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.07, 0.1, 0.9 * fade)
	style.set_corner_radius_all(14)
	style.set_border_width_all(2)
	style.border_color = Color(1, 1, 1, 0.75 * fade)
	draw_style_box(style, _card_at)
	var c := at + Vector2(33, 35)      # an arrow out of a frame
	var w := Color(1, 1, 1, fade)
	draw_polyline(PackedVector2Array([c + Vector2(0, -9), c + Vector2(-11, -9), c + Vector2(-11, 12), c + Vector2(10, 12), c + Vector2(10, 2)]), w, 3.0, true)
	draw_line(c + Vector2(-2, 3), c + Vector2(12, -12), w, 3.0, true)
	draw_polyline(PackedVector2Array([c + Vector2(4, -13), c + Vector2(13, -13), c + Vector2(13, -4)]), w, 3.0, true)
	draw_string(font, at + Vector2(60, 32), name_, HORIZONTAL_ALIGNMENT_LEFT, -1, 25, w)
	draw_string(font, at + Vector2(60, 56), tap, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.75, 0.88, 1.0, fade))
