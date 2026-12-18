class_name D5CallWarning
extends Node3D
## The backup-call warning above the calling NPC's head (GDD "Backup call",
## HUD table: "A 3 s ring"): a big "!" inside a ring that runs down over the
## call, always facing the camera and drawn on top, so it can't be mistaken
## for the phone-call idle bystanders play. Numbers: [d5_backup].
##
##   var w := D5CallWarning.new(); enemy.add_child(w); w.start(3.0)

var _time := 0.0
var _left := 0.0
var _mark: Label3D
var _ring: MeshInstance3D
var _mesh: ImmediateMesh
var _mat: StandardMaterial3D


func _ready() -> void:
	position.y = float(Config.value("d5_backup", "warning_height"))
	var c: Color = Config.value("d5_backup", "warning_color")
	_mark = Label3D.new()
	_mark.text = "!"
	_mark.font_size = 96
	_mark.outline_size = 18
	_mark.modulate = c
	_mark.pixel_size = 0.004
	_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_mark.no_depth_test = true
	_mark.fixed_size = false
	add_child(_mark)
	_mesh = ImmediateMesh.new()
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_mat.no_depth_test = true
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.albedo_color = c
	_mat.render_priority = 1
	_ring = MeshInstance3D.new()
	_ring.mesh = _mesh
	_ring.material_override = _mat
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	visible = false


## Shows it for `seconds`; the ring runs down to nothing.
func start(seconds: float) -> void:
	_time = maxf(seconds, 0.01)
	_left = _time
	visible = true
	_draw()


func stop() -> void:
	_left = 0.0
	visible = false


func _process(delta: float) -> void:
	if not visible:
		return
	_left = maxf(_left - delta, 0.0)
	_draw()
	# The "!" throbs faster as time runs out.
	var k := 1.0 - _left / _time
	_mark.scale = Vector3.ONE * (1.0 + 0.15 * sin(TAU * (2.0 + 4.0 * k) * (_time - _left)))
	if _left <= 0.0:
		visible = false


## The ring: the part still left, clockwise from the top.
func _draw() -> void:
	_mesh.clear_surfaces()
	var share := _left / _time
	if share <= 0.0:
		return
	var r := float(Config.value("d5_backup", "ring_radius"))
	var w := float(Config.value("d5_backup", "ring_width"))
	var steps := maxi(int(48.0 * share), 2)
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in steps + 1:
		var a := PI * 0.5 - TAU * share * float(i) / float(steps)
		var dir := Vector3(cos(a), sin(a), 0.0)
		_mesh.surface_add_vertex(dir * (r + w * 0.5))
		_mesh.surface_add_vertex(dir * (r - w * 0.5))
	_mesh.surface_end()
