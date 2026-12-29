class_name D4Blur
extends Node3D
## The stylised blur on Player 1 (GDD "Stylised blur"): short trails, not a
## full-screen blur, so it stays cheap on a phone.
##  - Trails: a thin fading ribbon behind each fist and foot while a strike
##    plays. A limb only leaves one while it moves fast, so it is the
##    striking fist or foot that shows a trail.
##  - Afterimage: on dashes, counter dodges and counter-strikes, faint
##    see-through copies of his body are left behind and fade out.
##   var blur := D4Blur.new(); blur.player = player; add_child(blur)
## Numbers: [d4_blur] in the data file.

const LIMBS := ["l_wrist", "r_wrist", "l_ankle", "r_ankle"]

var player: D4Player
## Draft 20 (D20Feel): the copies of his body are clear and bend the picture (D20Trail).
var clear := true      # (Draft 42: always; the old blue copies stood with spread arms since Player 1 is one skinned mesh)
var _was_at := Vector3.ZERO
## For tests: trail points showing now, and afterimages made so far.
var trail_points := 0
var afterimages := 0

var _n := {}
var _trail_mesh: ImmediateMesh
var _trail_node: MeshInstance3D
## Per limb: [[position, time], ...] newest last.
var _samples := {}
var _last_pos := {}
var _since_image := 99.0
var _clock := 0.0
var _image_material: StandardMaterial3D


func _ready() -> void:
	for key: String in ["trail_time", "trail_width", "trail_min_speed", "afterimage_interval", "afterimage_life"]:
		_n[key] = float(Config.value("d4_blur", key))
	_trail_mesh = ImmediateMesh.new()
	_trail_node = MeshInstance3D.new()
	_trail_node.mesh = _trail_mesh
	_trail_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	_trail_node.material_override = m
	_trail_node.top_level = true
	add_child(_trail_node)
	_image_material = StandardMaterial3D.new()
	_image_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_image_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_image_material.albedo_color = Config.value("d4_blur", "afterimage_color")
	for limb: String in LIMBS:
		_samples[limb] = []


func _process(delta: float) -> void:
	if player == null:
		return
	_clock += delta
	_update_trails(delta)
	# Afterimages while dashing.
	_since_image += delta
	var dashing := player.state == D4Player.State.DASH or player.state == D4Player.State.DASH_IN \
			or player.state == D4Player.State.COUNTER \
			or (player.state == D4Player.State.STRIKE and player.move == "counter_strike")
	if dashing and _since_image >= _n.afterimage_interval:
		_since_image = 0.0
		_afterimage()


func _update_trails(delta: float) -> void:
	var striking := player.state == D4Player.State.STRIKE
	var color: Color = Config.value("d4_blur", "trail_color")
	_trail_mesh.clear_surfaces()
	trail_points = 0
	var eye := get_viewport().get_camera_3d()
	for limb: String in LIMBS:
		var node: Node3D = player.rig.joints.get(limb)
		if node == null:
			continue
		var pos := node.global_position
		var list: Array = _samples[limb]
		var speed := 0.0
		if _last_pos.has(limb) and delta > 0.0:
			speed = (pos - _last_pos[limb]).length() / delta
		_last_pos[limb] = pos
		var fresh: bool = list.is_empty() or _clock - list[-1][1] >= 1.0 / 60.0  # at most 60 a second
		if striking and speed > _n.trail_min_speed and fresh:
			list.append([pos, _clock])
		while not list.is_empty() and _clock - list[0][1] > _n.trail_time:
			list.pop_front()
		if list.size() < 2 or eye == null:
			continue
		# A ribbon facing the camera, thinning and fading towards its tail.
		_trail_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in list.size():
			var p: Vector3 = list[i][0]
			var along: Vector3 = (list[mini(i + 1, list.size() - 1)][0] - list[maxi(i - 1, 0)][0])
			var side := along.cross(eye.global_position - p).normalized()
			var k := float(i) / float(list.size() - 1)  # 0 tail, 1 head
			var c := color
			c.a *= k
			var w: float = _n.trail_width * (0.3 + 0.7 * k)
			_trail_mesh.surface_set_color(c)
			_trail_mesh.surface_add_vertex(p + side * w)
			_trail_mesh.surface_set_color(c)
			_trail_mesh.surface_add_vertex(p - side * w)
		_trail_mesh.surface_end()
		trail_points += list.size()


## A faint copy of his body where he is now, fading out.
func _afterimage() -> void:
	afterimages += 1
	if clear:
		var went := player.global_position - _was_at
		_was_at = player.global_position
		var c := D20Trail.copy(player.rig)
		add_child(c)
		D20Trail.fade(c, went if went.length() < 4.0 else -player.global_basis.z, D20Trail._f("life"))
		return
	var ghost := Node3D.new()
	ghost.top_level = true
	add_child(ghost)
	var material := _image_material.duplicate() as StandardMaterial3D
	for piece: MeshInstance3D in player.rig.find_children("*", "MeshInstance3D", true, false):
		if not piece.visible or piece is D19Blob:  # (not the shadow under his feet)
			continue
		var copy := MeshInstance3D.new()
		copy.mesh = piece.mesh
		copy.material_override = material
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ghost.add_child(copy)
		copy.global_transform = piece.global_transform
	var start_alpha := material.albedo_color.a
	var t := ghost.create_tween()
	t.tween_method(func(a: float) -> void: material.albedo_color.a = a, start_alpha, 0.0, _n.afterimage_life)
	t.tween_callback(ghost.queue_free)
