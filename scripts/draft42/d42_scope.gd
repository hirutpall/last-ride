class_name D42Scope
extends Control
## Draft 42: the sniper's scope and the binoculars ([d42_scope] in data/draft4.cfg; shaders/d42_scope.gdshader). Only inside the glass the
## picture is zoomed: it comes from a camera of its own (a SubViewport). Round it one sees the normal picture, blurred; it is drawn
## with fewer pixels meanwhile (`outside`, asked by D27Graphics), because nobody can see them.
##   open(kind, cam, bright)   "rifle" or "glass"; bright: exposure in the glass
##   follow(cam, fov, hot)     every frame: looks where `cam` looks, but with this narrow `fov`; hot: a man is in the cross
##   where(p)                  where a place is on the screen, seen through the glass
##   cross(on, at, hot)        the small cross while he does not look through it
## Used by D36Eye (port) and D22Sniper (palace tower).

static var _open := 0

var on := false
var far_ := 0.0               # metres to what is in the middle (shown in the glass; 0 = nothing)
var _view: SubViewport
var _cam: Camera3D
var _env: Environment
var _glass: ColorRect
var _mat := ShaderMaterial.new()
var _text: Control
var _wide := 1.0
var _k := 0.0
var _round := 0.6
var _apart := 0.0
var _glasses := false


static func allowed() -> bool:
	return Config.has_value("d42_scope", "enabled") and bool(Config.value("d42_scope", "enabled"))


static func n(key: String) -> float:
	var v: Variant = Config.value("d42_scope", key)
	return float(v[0 if D19Detail.low() else 1]) if v is Array else float(v)


## So many of the pixels are enough for the picture round the glass.
static func outside() -> float:
	return n("outside_pixels") if _open > 0 else 1.0


func _init() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func _ready() -> void:
	_view = SubViewport.new()
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	_cam = Camera3D.new()
	_view.add_child(_cam)
	_mat.shader = load("res://shaders/d42_scope.gdshader")
	_glass = ColorRect.new()
	_glass.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_glass.mouse_filter = MOUSE_FILTER_IGNORE
	_glass.material = _mat
	add_child(_glass)
	_text = Control.new()
	_text.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_text.mouse_filter = MOUSE_FILTER_IGNORE
	_text.draw.connect(_write)
	add_child(_text)
	visible = false


func open(kind: String, cam: Camera3D, bright: float) -> void:
	close()
	on = true
	visible = true
	_open += 1
	_k = 0.0
	_round = n("glass_radius" if kind == "glass" else "radius")
	_apart = n("apart") if kind == "glass" else 0.0
	_wide = 2.0 * (_round + _apart) + 0.02
	_glasses = kind == "glass"
	_mat.set_shader_parameter("big", _round)
	_mat.set_shader_parameter("apart", _apart)
	var root_ := get_tree().root
	root_.scaling_3d_scale *= outside()
	var h := minf(root_.size.y, 1080.0) * n("glass_pixels")
	_view.size = Vector2i(int(h * _wide), int(h))
	_view.msaa_3d = root_.msaa_3d
	_view.mesh_lod_threshold = root_.mesh_lod_threshold
	_view.positional_shadow_atlas_size = root_.positional_shadow_atlas_size
	_env = cam.environment.duplicate()
	_env.tonemap_exposure = bright
	_cam.environment = _env
	_cam.cull_mask = cam.cull_mask
	_cam.far = cam.far
	_cam.near = 0.3
	_view.render_target_update_mode = SubViewport.UPDATE_WHEN_PARENT_VISIBLE
	_mat.set_shader_parameter("lens", _view.get_texture())
	_mat.set_shader_parameter("kind", 1.0 if kind == "glass" else 0.0)
	_mat.set_shader_parameter("wide", _wide)
	_mat.set_shader_parameter("blur", n("blur"))
	_mat.set_shader_parameter("dim", n("dim"))
	_mat.set_shader_parameter("taps", n("taps"))
	_mat.set_shader_parameter("open", 0.0)


func close() -> void:
	if not on:
		return
	var was := outside()
	on = false
	visible = false
	_open = maxi(_open - 1, 0)
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if is_inside_tree() and _open == 0:
		get_tree().root.scaling_3d_scale = minf(get_tree().root.scaling_3d_scale / was, 1.0)


func _exit_tree() -> void:
	if on:
		_open = maxi(_open - 1, 0)      # (D27Graphics puts the pixels back)
		on = false


func follow(cam: Camera3D, fov: float, hot := false) -> void:
	_cam.global_transform = cam.global_transform
	_cam.fov = fov
	var real := get_process_delta_time() / maxf(Engine.time_scale, 0.02)
	_k = move_toward(_k, 1.0, real / maxf(n("seconds"), 0.01))
	_mat.set_shader_parameter("open", smoothstep(0.0, 1.0, _k))
	_mat.set_shader_parameter("hot", 1.0 if hot else 0.0)
	_text.queue_redraw()


func where(p: Vector3) -> Vector2:
	if _cam.is_position_behind(p):
		return Vector2.INF
	var s := _cam.unproject_position(p) - Vector2(_view.size) / 2.0
	return size / 2.0 + s * size.y / float(_view.size.y)


## Is this place of the screen in the glass?
func inside(s: Vector2) -> bool:
	var p := (s - size / 2.0) / size.y
	return minf(p.distance_to(Vector2(_apart, 0)), p.distance_to(Vector2(-_apart, 0))) < _round - 0.03


func _write() -> void:
	if far_ <= 0.0:
		return
	var w := "%d m" % int(round(far_))
	var font := ThemeDB.fallback_font
	var at := size / 2.0 + Vector2(size.y * (0.0 if _glasses else 0.075), size.y * (0.27 if _glasses else 0.075))
	if _glasses:
		at.x -= font.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x / 2.0
	_text.draw_string_outline(font, at, w, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 6, Color(0, 0, 0, 0.6))
	_text.draw_string(font, at, w, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.8, 1.0, 0.85, 0.9))


## The small cross on `c`, while he does not look through the scope: there the scope will look.
static func cross(c: CanvasItem, at: Vector2, hot: bool) -> void:
	var ink := Color(1.0, 0.2, 0.12) if hot else Color(1, 1, 1, 0.92)
	for pass_ in 2:
		var col := Color(0, 0, 0, 0.55) if pass_ == 0 else ink
		var w := 6.0 if pass_ == 0 else 2.5
		for d: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
			c.draw_line(at + d * 11.0, at + d * 27.0, col, w, true)
		c.draw_arc(at, 34.0, 0, TAU, 40, Color(col, col.a * 0.6), w * 0.7, true)
		c.draw_circle(at, 4.5 if pass_ == 0 else 2.8, col)


## Does this shot go into his head? (`from`, `way`: of the world.)
static func in_head(rig: D4Rig, from: Vector3, way: Vector3) -> bool:
	return off_head(rig, from, way) < n("head")


static func off_head(rig: D4Rig, from: Vector3, way: Vector3) -> float:
	var to := D28Head.mid(rig) - from
	return (to - way * to.dot(way)).length() if to.dot(way) > 0.0 else INF


## Bullet time: always into the head, else by chance.
static func slow(head: bool) -> bool:
	return D28Bullet.allowed() and allowed() and (head or randf() < n("chance"))
