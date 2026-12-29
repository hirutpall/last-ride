class_name D41Guide
extends CanvasLayer
## Draft 41: a small gold mark with a word and the metres for the next thing to do in the port: what to look at with the binoculars, the
## man to shoot or the roof to look at with the rifle, the ladder, the ring. Outside the picture it stands at the edge (places only, never
## a man). Words and sizes: [d41_guide].

var mission: D36Mission
var at := Vector3.INF          # what it shows now (tests)
var word := ""
var _pad: Control
var _shown := 0.0


static func on() -> bool:
	return Config.has_value("d41_guide", "enabled") and bool(Config.value("d41_guide", "enabled"))


static func g_(key: String) -> Variant:
	return Config.value("d41_guide", key)


func begin(m: D36Mission) -> void:
	mission = m
	layer = 39
	_pad = Control.new()
	_pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pad.draw.connect(_draw)
	add_child(_pad)


func _process(delta: float) -> void:
	var old := word
	_find()
	_shown = move_toward(_shown, 1.0, delta * 3.0) if at != Vector3.INF and word == old else 0.0
	_pad.queue_redraw()


func _find() -> void:
	at = Vector3.INF
	word = ""
	var eye := mission.eye
	if eye.mode == "glass":
		if not eye.rings.is_empty():
			word = str((g_("scout") as Array)[mission.scout.looks])
			at = (eye.rings[0]["at"] as Callable).call()
		return
	if eye.mode == "rifle":
		word = str(g_("roof")) % [mission.roof + 1, D36Cover.ACTS.size()]
		at = D36Cover._middle(mission.roof) + Vector3.UP * 3.0
		return
	var walk := mission.scene.walk
	if walk.filmed or walk.ui == null or not walk.ui.visible or mission.sneak == null or not mission.sneak._ring.visible:
		return
	at = mission.sneak._ring.position + Vector3.UP * 1.2
	word = str(g_(mission.step)) if Config.has_value("d41_guide", mission.step) else ""
	if mission.step == "yard" and walk.at.y > 4.0:      # (first down from the roof)
		var r: Rect2 = D36Plan.YARD[3][0]
		if r.grow(1.5).has_point(Vector2(walk.at.x, walk.at.z)):
			at = Vector3(r.get_center().x, D36Plan.YARD[3][1] + 1.2, r.end.y - 0.4)
			word = str(g_("ladder"))


func _draw() -> void:
	if _shown <= 0.0 or at == Vector3.INF:
		return
	var eye := mission.eye
	var cam: Camera3D = eye.cam if eye.mode != "" else mission.scene.walk.cam
	if eye.mode == "rifle":      # (over the men to shoot, only while one sees them)
		for r: Dictionary in eye.rings:
			var p: Vector3 = (r["at"] as Callable).call()
			var s := eye.where(p)
			if s != Vector2.INF:
				if _inside(s, eye) == s:
					_mark(s - Vector2(0, D36Eye.e_("ring") + 26.0), str(g_("shoot")), Vector2.ZERO)
					return      # (one after the other)
	var d := cam.global_position.distance_to(at) if eye.mode != "" else mission.scene.walk.at.distance_to(at)
	if eye.mode == "" and d < float(g_("near")):
		return
	var size := _pad.size
	var to := cam.global_transform.affine_inverse() * at
	var s := Vector2.INF if to.z >= -0.1 else eye.where(at) if eye.mode != "" else cam.unproject_position(at)
	if s == Vector2.INF or _inside(s, eye) != s:
		var way := Vector2(to.x, -to.y)
		if to.z > -0.1 and absf(way.x) < 0.5:
			way.x = 0.5
		if to.z > -0.1:
			way.y = maxf(way.y, 0.0)
		way = way.normalized()
		var e := _inside(size / 2.0 + way * size.length(), eye)
		_mark(e, word, way)
	elif eye.mode == "":
		_mark(s, "%s  %d m" % [word, int(d)], Vector2.ZERO)
	else:
		_mark(s - Vector2(0, D36Eye.e_("ring") + 26.0) if eye.mode == "glass" else s, word, Vector2.ZERO)


## `s` or the nearest place in the picture (in the glass: in the round of it).
func _inside(s: Vector2, eye: D36Eye) -> Vector2:
	var size := _pad.size
	if eye.mode == "glass" or eye.zoomed:
		return size / 2.0 + (s - size / 2.0).limit_length(size.y * 0.42)
	var e := float(g_("edge"))
	return s.clamp(Vector2(e * 2.0, e), size - Vector2(e * 2.0, e))


func _mark(s: Vector2, text: String, way: Vector2) -> void:
	var r := float(g_("size")) * (1.0 + 0.12 * sin(Time.get_ticks_msec() * 0.005)) * (2.0 - _shown)
	var a := _shown
	var gold := Color(D36Eye.GOLD, a)
	for e: Array in [[r + 3.0, Color(0, 0, 0, 0.6 * a)], [r, gold]]:
		var q: float = e[0]
		_pad.draw_colored_polygon(PackedVector2Array([s + Vector2(0, -q), s + Vector2(q * 0.8, 0), s + Vector2(0, q), s + Vector2(-q * 0.8, 0)]), e[1])
	if way != Vector2.ZERO:
		var tip := s + way * (r + 16.0)
		var side := way.orthogonal() * 8.0
		_pad.draw_colored_polygon(PackedVector2Array([tip, tip - way * 11.0 + side, tip - way * 11.0 - side]), gold)
	if text == "":
		return
	var font := ThemeDB.fallback_font
	var px := int(g_("text"))
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var t := s + Vector2(-wide / 2.0, -r - 10.0)
	t.x = clampf(t.x, 12.0, _pad.size.x - wide - 12.0)
	_pad.draw_string_outline(font, t, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 7, Color(0, 0, 0, a))
	_pad.draw_string(font, t, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(1, 0.95, 0.8, a))
