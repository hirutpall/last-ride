class_name DriverMarkers
extends Node3D
## Things shown above one driver's head (designer changes, Draft 3 M7):
##  - A small circle showing his knockdown stage: red while he works towards
##    knockdown 1 (6 strikes), orange towards 2, yellow towards 3, blue towards
##    4. Once he is finisher-ready it glows and blinks green.
##  - A comic-style speech bubble reading "naninina" that pops out of his
##    phone for the call and disappears when it ends. Its tail always points
##    at the phone, on whichever side of his head the phone is on screen.
## Seen through other objects, so they are never hidden. Numbers and colours
## come from [driver_markers] in the data file.

var circle: MeshInstance3D
var bubble: Node3D
## The phone in his hand and his head (set by the driver), so the bubble can
## come out of the phone.
var phone: Node3D
var head: Node3D

var _bubble_back: Sprite3D
var _bubble_words: Label3D

var _halo: MeshInstance3D
var _soft: ShaderMaterial  # Draft 18: soft edges and glow ([d18_marker]; null = the old ball)
var _circle_mat: StandardMaterial3D
var _halo_mat: StandardMaterial3D
var _colors: Array
var _finisher_color: Color
var _blink_rate := 3.0
var _blink_time := 0.0

static var _bubble_texture: ImageTexture


func _ready() -> void:
	_colors = Config.value("driver_markers", "stage_colors")
	_finisher_color = Config.value("driver_markers", "finisher_color")
	_blink_rate = Config.value("driver_markers", "finisher_blinks_per_second")
	var size: float = Config.value("driver_markers", "circle_size")

	circle = MeshInstance3D.new()
	circle.name = "StageCircle"
	var dot := SphereMesh.new()
	dot.radius = size / 2.0
	dot.height = size
	dot.radial_segments = 16
	dot.rings = 8
	circle.mesh = dot
	_circle_mat = _flat_material(_colors[0], 2)
	circle.material_override = _circle_mat
	circle.position.y = Config.value("driver_markers", "circle_height")
	add_child(circle)

	# A soft halo around the circle, only shown while it glows green.
	_halo = MeshInstance3D.new()
	var glow := SphereMesh.new()
	glow.radius = size
	glow.height = size * 2.0
	_halo.mesh = glow
	_halo_mat = _flat_material(Color(_finisher_color, 0.35), 1)
	_halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_halo.material_override = _halo_mat
	_halo.visible = false
	circle.add_child(_halo)
	if Config.has_value("d18_marker", "enabled") and bool(Config.value("d18_marker", "enabled")):
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * size * float(Config.value("d18_marker", "size"))
		circle.mesh = quad
		_soft = ShaderMaterial.new()
		_soft.shader = load("res://shaders/d18_marker.gdshader")
		_soft.render_priority = 2
		for k: String in ["size", "blur", "glow"]:
			_soft.set_shader_parameter(k, float(Config.value("d18_marker", k)))
		_soft.set_shader_parameter("color", _colors[0])
		circle.material_override = _soft
		_halo.mesh = null  # (still says "lit" for is_glowing)

	_build_bubble(str(Config.value("driver_markers", "call_bubble_text")))


## Shows `stage` (0-3 = working towards knockdown 1-4, 4 = finisher-ready).
## Hidden once he is out.
func update_stage(stage: int, out: bool, delta: float) -> void:
	circle.visible = not out
	if out:
		return
	if stage < _colors.size():
		_circle_mat.albedo_color = _colors[stage]
		_circle_mat.emission = _colors[stage]
		_circle_mat.emission_energy_multiplier = 0.6
		if _soft:
			_soft.set_shader_parameter("color", _colors[stage])
			_soft.set_shader_parameter("glow", float(Config.value("d18_marker", "glow")))
		_halo.visible = false
		circle.scale = Vector3.ONE
		return
	# Finisher-ready: glow and blink green.
	_blink_time += delta
	var on := fmod(_blink_time * _blink_rate, 1.0) < 0.5
	_circle_mat.albedo_color = _finisher_color if on else _finisher_color.darkened(0.6)
	_circle_mat.emission = _finisher_color
	_circle_mat.emission_energy_multiplier = 3.0 if on else 0.3
	if _soft:
		_soft.set_shader_parameter("color", _circle_mat.albedo_color)
		_soft.set_shader_parameter("glow", float(Config.value("d18_marker", "ready_glow")) if on else 0.2)
	_halo.visible = on
	circle.scale = Vector3.ONE * (1.25 if on else 1.0)


## Rooftop ([d20_roof] health_ring): a ring round the circle, emptied by every blow; `left` = share
## of the strikes still needed until he falls (0 = no ring).
var ring := false


func show_left(left: float) -> void:
	if _soft and ring:
		_soft.set_shader_parameter("ring", 1.0 if left > 0.0 else 0.0)
		_soft.set_shader_parameter("part", left)


## Keeps the tail of the bubble on the phone, facing away from his head.
func _process(_delta: float) -> void:
	if not bubble.visible or phone == null:
		return
	bubble.global_position = phone.global_position
	var cam := get_viewport().get_camera_3d()
	var left := false
	if cam and head:
		var right := cam.global_transform.basis.x
		left = (phone.global_position - head.global_position).dot(right) < 0.0
	_bubble_back.flip_h = left
	_bubble_back.offset.x = -BUBBLE_TAIL.x if left else BUBBLE_TAIL.x
	_bubble_words.offset.x = -BUBBLE_TEXT.x if left else BUBBLE_TEXT.x


## The finisher-ready circle is lit right now (for tests).
func is_glowing() -> bool:
	return _halo.visible


## Pops the speech bubble up, keeps it for `time` s, then it disappears.
func show_bubble(time: float) -> void:
	bubble.visible = true
	_process(0.0)
	bubble.scale = Vector3.ONE * 0.1
	var tween := create_tween()
	tween.tween_property(bubble, "scale", Vector3.ONE * 1.15, 0.12).set_trans(Tween.TRANS_BACK)
	tween.tween_property(bubble, "scale", Vector3.ONE, 0.08)
	tween.tween_interval(maxf(time - 0.32, 0.0))
	tween.tween_property(bubble, "scale", Vector3.ONE * 0.1, 0.12)
	tween.tween_callback(func() -> void: bubble.visible = false)


func _build_bubble(text: String) -> void:
	# The bubble node sits on the phone (the tail tip); the picture and the
	# words are shifted up and to the side from there, so the pop-up grows
	# out of the phone.
	bubble = Node3D.new()
	bubble.name = "CallBubble"
	bubble.position = Vector3(0.3, 1.7, 0)
	bubble.visible = false
	add_child(bubble)
	var back := Sprite3D.new()
	back.offset = BUBBLE_TAIL
	_bubble_back = back
	back.texture = _bubble_image()
	back.pixel_size = 0.0045
	back.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	back.no_depth_test = true
	back.render_priority = 3
	back.shaded = false
	bubble.add_child(back)
	var words := Label3D.new()
	words.text = text
	words.font_size = 48
	words.outline_size = 0
	words.modulate = Color.BLACK
	words.pixel_size = 0.0045
	words.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	words.no_depth_test = true
	words.render_priority = 4
	words.offset = BUBBLE_TEXT
	_bubble_words = words
	bubble.add_child(words)


## Picture offsets (pixels) from the tail tip, at (40, 166) in the picture,
## to the picture centre (150, 85) and to the words (150, 70). Up is +y.
const BUBBLE_TAIL := Vector2(110, 81)
const BUBBLE_TEXT := Vector2(110, 96)


## A white comic speech bubble with a black outline and a tail pointing down
## to the left (flipped when the phone is on the other side). Drawn once and
## shared by every driver.
static func _bubble_image() -> ImageTexture:
	if _bubble_texture:
		return _bubble_texture
	var w := 300
	var h := 170
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var centre := Vector2(w / 2.0, 70.0)
	var radii := Vector2(140.0, 62.0)
	var edge := 6.0
	# The tail: a triangle from under the bubble down to the bottom left.
	var tail := PackedVector2Array([Vector2(95, 110), Vector2(140, 118), Vector2(40, 166)])
	for y in h:
		for x in w:
			var p := Vector2(x + 0.5, y + 0.5)
			var q := (p - centre) / radii
			var r := q.length()
			var inside_ellipse := r <= 1.0
			var in_tail := Geometry2D.is_point_in_polygon(p, tail)
			if inside_ellipse:
				var border := r > 1.0 - edge / radii.y
				img.set_pixel(x, y, Color.BLACK if border and not in_tail else Color.WHITE)
			elif in_tail:
				img.set_pixel(x, y, Color.WHITE)
			else:
				# Outline around the tail and the ellipse.
				var near_tail := false
				for o in [Vector2(edge, 0), Vector2(-edge, 0), Vector2(0, edge), Vector2(0, -edge)]:
					if Geometry2D.is_point_in_polygon(p + o, tail):
						near_tail = true
						break
				if near_tail or r <= 1.0 + edge / radii.y:
					img.set_pixel(x, y, Color.BLACK)
	_bubble_texture = ImageTexture.create_from_image(img)
	return _bubble_texture


func _flat_material(color: Color, priority: int) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.no_depth_test = true
	m.render_priority = priority
	return m
