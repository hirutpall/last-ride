class_name D42Words
extends MeshInstance3D
## Draft 42 ([d42_words]), after the designer's drawing: the word of a combo step (QUICK, FAST …) appears on a surface the camera sees just now,
## a wall, a house or the ground, flat on it and along its lines, as clear glass that bends the picture. Where another house stands in front it
## goes on over that house (shaders/d42_word.gdshader). Down a road, or when all walls are far away, it stands upright
## across the road behind the men (_stand). It slides in letter by letter, stays a moment and fades.
##   D42Words.say("QUICK", player)

static var along := Vector3.ZERO  # which way the road and its footpath run (D5Session sets it)
static var road := Vector3.ZERO   # a point of its middle
static var _next: Array = []      # [word, player]: comes when the one that shows has gone

var _t := 0.0
var _mat: ShaderMaterial
var _rest: Transform3D
var _size := Vector2.ZERO
var _stands := false


static func f(key: String) -> float:
	return float(Config.value("d42_words", key))


static func on() -> bool:
	return Config.has_value("d42_words", "enabled") and bool(Config.value("d42_words", "enabled"))


static var _asked := 0


## No place in the picture just now: it looks again every 0.2 s, `again` times; a newer word takes its turn.
static func say(word: String, player: Node3D, again := 6) -> D42Words:
	if not on() or word == "" or not player.is_inside_tree():
		return null
	word = word.to_upper()
	_asked += 1
	for old: Node in player.get_tree().get_nodes_in_group("d42_words"):      # one after the other, never two
		if not old.is_queued_for_deletion():
			_next = [word, player]
			return null
	var cam := player.get_viewport().get_camera_3d()
	if cam == null:
		return null
	var size := bold().get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 100) * Vector2(f("letter_width"), 1)
	var box := AABB(Vector3(-size.x / 2.0, -36, 0), Vector3(size.x, 72, 0))
	var spot := _stand(cam, player, box) if _down_the_road(cam) else {}
	if spot.is_empty():
		spot = _find(cam, player, box)
	if spot.is_empty():
		if again > 0:
			var mine := _asked
			player.get_tree().create_timer(0.2, false, false, true).timeout.connect(func() -> void:
				if mine == _asked and is_instance_valid(player):
					say(word, player, again - 1))
		return null
	if spot.has("stands") and "Q" in word:      # (its tail would be in the road)
		spot.at.origin.y += spot.at.basis.y.length() * 20.0
	var w := _make(word, size, spot.at, player.get_parent(), cam.global_position.distance_to(spot.at.origin), spot.has("stands"))
	w.add_to_group("d42_words")
	return w


static func _make(word: String, size: Vector2, at: Transform3D, parent: Node, far: float, stands := false) -> D42Words:
	var w := D42Words.new()
	var k := at.basis.y.length()      # metres for one unit
	var ground := at.basis.z.normalized().y > 0.85
	var front := (0.5 if ground else clampf(far - 14.0, 1.0, f("front"))) / k
	var back := (0.3 if ground else 1.0) / k
	if stands:
		front = 1.0
		back = 1.0
	var room := 48.0
	var sheet := Vector2(size.x + room, size.y + room)
	var box := BoxMesh.new()
	var eye := at.affine_inverse() * parent.get_viewport().get_camera_3d().global_position
	var lean := eye.abs() * (front / maxf(eye.z, 1.0)) * (0.0 if stands else 2.0)      # (the way of the light from the eye leaves the straight box)
	box.size = Vector3(sheet.x * 1.25 + lean.x, sheet.y * 2.2 + lean.y, front + back)
	w.mesh = box
	w._size = size
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The letters, drawn once.
	var v := SubViewport.new()
	v.size = Vector2i(sheet.ceil())
	v.transparent_bg = true
	v.disable_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_ONCE
	var c := Control.new()
	c.draw.connect(func() -> void:
		c.draw_set_transform(Vector2(room / 2.0, room / 2.0 + bold().get_ascent(100)), 0.0, Vector2(f("letter_width"), 1))
		c.draw_string(bold(), Vector2.ZERO, word, HORIZONTAL_ALIGNMENT_LEFT, -1, 100, Color.WHITE))
	v.add_child(c)
	w.add_child(v)
	w._mat = ShaderMaterial.new()
	w._mat.shader = load("res://shaders/d42_word.gdshader")
	w._mat.set_shader_parameter("letters", v.get_texture())
	w._mat.set_shader_parameter("sheet", sheet)
	w._mat.set_shader_parameter("standing", stands)
	w._stands = stands
	w._mat.set_shader_parameter("wide", size.x)
	w._mat.set_shader_parameter("front", front)
	w._mat.set_shader_parameter("back", back)
	w._mat.set_shader_parameter("bend", f("bend"))
	w._mat.set_shader_parameter("ring_white", f("ring_white"))
	w._mat.set_shader_parameter("blur", f("blur"))
	w._mat.set_shader_parameter("fill", f("fill"))
	w._mat.set_shader_parameter("eye", eye)
	w.material_override = w._mat
	parent.add_child(w)
	w.global_transform = at * Transform3D(Basis(), Vector3(0, 0, (front - back) / 2.0))
	w._rest = at
	return w


## One word is drawn unseen when a fight begins (no hitch at the first one).
static func warm(player: Node3D) -> void:
	var cam := player.get_viewport().get_camera_3d() if on() else null
	if cam == null:
		return
	var w := _make("X", Vector2(70, 137), Transform3D(Basis().scaled(Vector3.ONE * 0.01), cam.global_position - cam.global_basis.z * 5.0), player.get_parent(), 5.0)
	w._t = f("come") + f("stay") + f("go") * 0.8


func _process(delta: float) -> void:
	_t += delta / maxf(Engine.time_scale, 0.01)
	# The blow: when its letters have landed it jumps at the eye, shakes and settles; the ring runs outwards.
	var since := _t - f("come") * 0.72
	var hard := exp(-maxf(since, 0.0) * 6.5) if since > 0.0 else 0.0
	var grow := 1.0 + f("slam") * hard * cos(maxf(since, 0.0) * 26.0)
	var off := Vector3(sin(_t * 97.0), cos(_t * 83.0), 0.0) * f("shake") * hard
	var now := _rest * Transform3D(Basis(Vector3.BACK, 0.05 * hard * sin(_t * 61.0)).scaled(Vector3(grow, grow, 1.0)), off)
	var out := clampf((_t - f("come") - f("stay")) / f("go"), 0.0, 1.0)
	if _stands:
		transform = now
	_mat.set_shader_parameter("to_word", now.affine_inverse())
	_mat.set_shader_parameter("ring_t", clampf(since / f("ring"), 0.0, 1.0) if since > 0.0 else 1.0)
	_mat.set_shader_parameter("come", clampf(_t / f("come"), 0.0, 1.0))
	_mat.set_shader_parameter("hot", hard)
	_mat.set_shader_parameter("gone", out * out)
	_mat.set_shader_parameter("clock", _t)
	if out >= 1.0:
		remove_from_group("d42_words")
		queue_free()
		if not _next.is_empty() and _size.x > 80.0:      # the one that waited, if the combo still lives
			var n := _next
			_next = []
			if is_instance_valid(n[1]) and int(n[1].get("combo")) > 0:
				say(n[0], n[1])


# --- Where ------------------------------------------------------------------------

## A flat place, seen by the camera, big enough for the word. Rays go through random points of the picture; walls and houses first,
## the ground only when there is none.
static func _find(cam: Camera3D, player: Node3D, box: AABB) -> Dictionary:
	var space := cam.get_world_3d().direct_space_state
	var view := cam.get_viewport().get_visible_rect().size
	var walls: Array = []
	var grounds: Array = []
	var floors: Array = []
	var lines: Array = []      # which way the walls run: the ground follows them
	for i in int(f("tries")):
		var p := Vector2(randf_range(0.1, 0.72), randf_range(0.14, 0.86)) * view
		var from := cam.project_ray_origin(p)
		var hit := _ray(space, from, from + cam.project_ray_normal(p) * f("far"))
		if hit.is_empty() or not hit.collider is StaticBody3D:
			continue
		var n: Vector3 = hit.normal
		var way: Vector3 = from - hit.position
		var far := way.length()
		var ground := n.y > 0.85
		if not ground and absf(n.y) < 0.3:
			lines.append(Vector3(n.x, 0, n.z).normalized())
		if far < (f("near_ground") if ground else f("near")) or n.dot(way / far) < (0.12 if ground else f("facing")):
			continue
		if not ground and absf(n.y) > 0.3:
			continue
		if ground:
			floors.append([hit, way, far])
			continue
		if walls.size() >= 4:
			break
		var up := Vector3.UP.slide(n).normalized()
		_try(walls, space, cam, view, hit.position, up, n, far, box)
	if not walls.is_empty() and (floors.is_empty() or randf() > f("ground_share")):
		return walls.pick_random()
	for e: Array in floors:
		if grounds.size() >= 3:
			break
		var n: Vector3 = e[0].normal
		var away: Vector3 = (-(e[1] as Vector3)).slide(n).normalized()
		# Along the lines of the place: the road and its footpath, else the nearest wall, else the piece of ground itself. It is read along the
		# line, from left to right in the picture or away from the eye.
		var line := along
		if line == Vector3.ZERO:
			line = Vector3.UP.cross(lines[0]) if not lines.is_empty() else (e[0].collider as Node3D).global_basis.z
		line = line.slide(n).normalized()
		var to_right := cam.global_basis.x.dot(line)
		if to_right * 1.4 + away.dot(line) * 0.6 < 0.0:
			line = -line
		var up := n.cross(line).normalized()
		_try(grounds, space, cam, view, e[0].position, up, n, e[2], box)
	if walls.is_empty() and randf() > f("ground_share"):
		var up := _stand(cam, player, box)
		if not up.is_empty():
			return up
	if not grounds.is_empty():
		return grounds.pick_random()
	return {} if walls.is_empty() else walls.pick_random()


## The camera looks along the road.
static func _down_the_road(cam: Camera3D) -> bool:
	var look := -cam.global_basis.z
	return along != Vector3.ZERO and absf(Vector3(look.x, 0, look.z).normalized().dot(along.normalized())) > f("road_view")


## Upright on the ground behind the men, across the road when the camera looks along it, else facing the camera.
static func _stand(cam: Camera3D, player: Node3D, box: AABB) -> Dictionary:
	var space := cam.get_world_3d().direct_space_state
	var view := cam.get_viewport().get_visible_rect().size
	var look := -cam.global_basis.z
	look = Vector3(look.x, 0, look.z).normalized()
	var by_road := _down_the_road(cam)
	var n := -look
	if by_road:
		n = along.normalized() * (-1.0 if along.dot(look) > 0.0 else 1.0)
	var right := Vector3.UP.cross(n).normalized()
	for far: float in Config.value("d42_words", "stand"):
		var mid := cam.global_position + look * far
		if by_road and road != Vector3.ZERO:      # on the middle of the road
			mid = road + along.normalized() * (mid - road).dot(along.normalized())
		if mid.distance_to(player.global_position) < 6.0:
			continue
		var floor_ := _ray(space, mid + Vector3.UP * 3.0, mid - Vector3.UP * 12.0)
		if floor_.is_empty():      # (the roof of the fight is no solid thing: the height of his feet)
			floor_ = {"position": Vector3(mid.x, player.global_position.y, mid.z)}
		if cam.is_position_behind(floor_.position):
			continue
		var across := 2.0 * far * tan(deg_to_rad(cam.fov) / 2.0)      # metres of the picture's height there
		var k := minf(across * view.x / view.y * f("stand_wide") / box.size.x, across * f("stand_high") / box.size.y)
		var at := Transform3D(Basis(right * k, Vector3.UP * k, n * k), floor_.position + Vector3.UP * (38.0 * k))
		var free := true
		for x: float in [-0.5, 0.0, 0.5]:
			for y: float in [-0.4, 0.5]:
				var q := at * Vector3(box.size.x * x, box.size.y * y, 0)
				if not Rect2(view * 0.02, view * Vector2(0.9, 0.96)).has_point(cam.unproject_position(q)) or not _ray(space, cam.global_position, q).is_empty():
					free = false
		if free:
			return {"at": at, "stands": true}
	return {}


static func _try(into: Array, space: PhysicsDirectSpaceState3D, cam: Camera3D, view: Vector2, mid: Vector3, up: Vector3, n: Vector3, far: float, box: AABB) -> void:
	for part: float in [1.0, 0.72, 0.5]:
		var at := _fits(space, cam, view, mid, up.cross(n).normalized(), up, n, clampf(far * f("size"), 0.4, 11.0) * part * (1.25 if n.y > 0.85 else 1.0), box)
		if at != Transform3D():
			into.append({"at": at})
			return


## The surface goes on, flat, under the whole word, and the camera sees both its ends.
static func _fits(space: PhysicsDirectSpaceState3D, cam: Camera3D, view: Vector2, mid: Vector3, right: Vector3, up: Vector3, n: Vector3, high: float, box: AABB) -> Transform3D:
	var k := high / 100.0
	var half := box.size.x * k / 2.0
	var tall := box.size.y * k / 2.0
	for x: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
		for y: float in [-1.0, 1.0]:
			var q := mid + right * x * half * 1.06 + up * y * tall * 1.15
			var under := _ray(space, q + n * 0.35, q - n * 0.12)
			if under.is_empty() or (under.normal as Vector3).dot(n) < 0.97 or absf((under.position - q).dot(n)) > 0.05:
				return Transform3D()
			if absf(x) == 1.0:
				var s := cam.unproject_position(q)
				if cam.is_position_behind(q) or not Rect2(view * 0.03, view * Vector2(0.75, 0.94)).has_point(s):
					return Transform3D()
				if not _ray(space, cam.global_position, q + n * 0.08).is_empty():
					return Transform3D()
	return Transform3D(Basis(right * k, up * k, n * k), mid)


static func _ray(space: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, D28Solid.WORLD))


# --- The letters ------------------------------------------------------------------

## A bold font: its strokes are wide, so there is room inside the edge.
static var _bold: FontVariation


static func bold() -> Font:
	if _bold == null:
		_bold = FontVariation.new()
		_bold.base_font = ThemeDB.fallback_font
		_bold.variation_embolden = f("bold")
		_bold.spacing_glyph = int(f("apart"))
	return _bold
