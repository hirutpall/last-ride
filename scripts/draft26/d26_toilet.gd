class_name D26Toilet
extends D26Stall
## Draft 26: the public toilet of stop 5 made in Blender
## (C:/game DeV/LAST RIDE/blender_map1/shop5_toilet.py), approved on 2026-12-24;
## [d26_toilet] in data/draft4.cfg; enabled = false: the old block (D18Stores._toilet).
## USE TOILET (D18Stops.bought) calls use(): the attendant points to the men's door and
## speaks, Player 1 runs in, the door shuts, a short wait, he comes out relieved.
## The tube light over the door flickers. The stretch round it is lonely
## (RoadBuilder._lonely) and the sky starts turning grey on the way here (`_process`,
## EnvAtmosphere.set_grey): the driver snaps after this stop.

const HINGE := Vector3(-0.97, 0.0, -2.16)      # the men's door (+ x = the road)
const LAMP := Vector3(-0.915, 2.5, -1.45)
const SEAT := Vector3(0.02, 0.0, -3.02)        # the attendant, turned to the doors
const TURN := -42.0
const HEAD := Vector3(0.135, 1.262, 0.0)       # from the seat: his head, his right shoulder
const SHOULDER := Vector3(0.05, 1.005, 0.185)

var _seller: Node3D
var _head: Node3D
var _arm: Node3D
var _door: Node3D
var _shut: CollisionShape3D  # closes the doorway while the door is shut
var _cam: Camera3D
var _calls: Node3D   # the place over which his speech bubble hangs
var _tube: ShaderMaterial
var _shine: MeshInstance3D
var _time := 0.0
var _bright := 1.0
var _grey := 0.0


static func on() -> bool:
	return Config.has_value("d26_toilet", "enabled") and bool(Config.value("d26_toilet", "enabled"))


func build(d: float, counter_side: float) -> void:
	name = "Toilet"
	tag = "toilet"
	section = "d26_toilet"
	add_to_group("d26_toilet")
	position = Track.point(d, counter_side)
	var far := D19Detail.value("shop_far")
	var near := D19Detail.value("toilet_near")
	piece("outside", self, far)
	piece("inside", self, near)
	_door = _place(HINGE, self)
	piece("door", _door, far)
	var tube := piece("tube_light", _place(LAMP, self), far)
	for i in tube.mesh.get_surface_count():
		if tube.mesh.surface_get_name(i) == "glow":
			_tube = tube.get_surface_override_material(i)
	_shine = _glow()
	_seller = _place(SEAT, self)
	_seller.rotation.y = deg_to_rad(TURN)
	piece("seller", _seller, near)
	_head = _place(HEAD, _seller)
	piece("seller_head", _head, near)
	_arm = _place(SHOULDER, _seller)
	piece("seller_arm", _arm, near)
	_calls = _place(HEAD + Vector3.UP * (0.2 - float(Config.value("d16_bubble", "head_height"))), _seller)
	_cam = Camera3D.new()
	_cam.fov = 48.0
	_cam.far = 1500.0
	add_child(_cam)
	# The block, open at the men's door; the step with a slope up to it; the attendant.
	solid(Vector3(3.3, 4.0, 4.35), Vector3(-2.65, 2.0, 1.025))
	solid(Vector3(3.3, 4.0, 0.95), Vector3(-2.65, 2.0, -2.725))
	solid(Vector3(2.0, 4.0, 1.2), Vector3(-3.3, 2.0, -1.7))
	solid(Vector3(3.0, 0.2, 6.6), Vector3(-1.75, 0.04, 0.0))
	solid(Vector3(0.80, 0.2, 6.6), Vector3(0.107, -0.018, 0.0))
	(get_child(-1) as Node3D).rotation.z = -0.36
	solid(Vector3(1.2, 1.3, 1.15), Vector3(0.24, 0.65, -2.84))
	solid(Vector3(0.2, 2.2, 1.2), Vector3(-1.1, 1.1, -1.7))
	_shut = get_child(-1).get_child(0)


func _place(at: Vector3, to: Node3D) -> Node3D:
	var n := Node3D.new()
	to.add_child(n)
	n.position = at
	return n


## The tube's light on the wall: a soft bright spot that flickers with it.
func _glow() -> MeshInstance3D:
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1))
	ramp.set_color(1, Color(0, 0, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = ramp
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = tex
	m.disable_fog = true
	var q := QuadMesh.new()
	q.size = v("shine_size")
	q.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.position = Vector3(-0.955, 2.35, LAMP.z)
	mi.rotation.y = PI / 2.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 60.0
	add_child(mi)
	return mi


func _process(delta: float) -> void:
	_turn_grey()
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_squared_to(global_position) > 6400.0:
		return
	# A tired tube: steady, then a few quick drops now and then.
	_time += delta
	var w := fposmod(_time, float(v("flicker_every")))
	var bright := 1.0
	if w < float(v("flicker_time")):
		bright = 0.12 if sin(w * 47.0) + sin(w * 29.0 + 1.0) > 0.1 else 0.85
	if bright != _bright or _time == delta:
		_bright = bright
		if _tube:
			_tube.set_shader_parameter("glow", float(v("glow")) * bright)
		((_shine.mesh as QuadMesh).material as StandardMaterial3D).albedo_color = (v("shine") as Color) * bright


## The festive day ends here: the sky goes grey while the auto comes closer (it stays so).
func _turn_grey() -> void:
	var main := get_tree().current_scene
	if main == null or not "auto" in main or main.auto == null:
		return
	var most := float(v("grey"))
	var way: Array = v("grey_from_to")
	var t := smoothstep(float(way[0]), float(way[1]), float(main.auto.distance)) * most
	if t > _grey + 0.004 or (t >= most and _grey < most):
		_grey = t
		var sky := get_parent().get_node_or_null("EnvAtmosphere")
		if sky:
			sky.set_grey(_grey)


## He uses the toilet. Returns when he may walk again.
func use(main: Node) -> void:
	var p: Player = main.player
	p.input_enabled = false
	main.hud.set_on_foot_controls(false)
	main.hud.show_message("")
	_cam.position = v("see_from")
	_cam.look_at(to_global(v("see_at")))
	_cam.make_current()
	# The attendant looks at him, points to the men's door and speaks.
	var time := float(v("line_time"))
	var t := create_tween().set_parallel()
	t.tween_property(_head, "rotation", gaze(_head, _seller, p), 0.35).set_trans(Tween.TRANS_SINE)
	t.tween_property(_arm, "rotation", v("point"), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	D16Bubble.say(self, _calls, "", str(v("line")), time)
	var way := _seller.global_position - p.global_position
	create_tween().tween_property(p._model, "rotation:y", p._model.rotation.y + wrapf(atan2(-way.x, -way.z) - p._model.rotation.y, -PI, PI), 0.3)
	await get_tree().create_timer(float(v("listen"))).timeout
	# He runs in; the door shuts behind him.
	_swing(float(v("door_open")), 0.3)
	_shut.disabled = true
	var slow := p._walk_speed
	p._walk_speed = float(v("run_speed"))
	await _go(p, [Vector3(0.35, 0, -1.7), Vector3(-1.72, 0, -1.7)])
	p._walk_speed = slow
	_swing(0.0, 0.22)
	await get_tree().create_timer(0.2).timeout
	AudioCues.play("door_slam")
	p.visible = false  # (nothing of him may show through the shut door)
	var rest := create_tween().set_parallel()
	rest.tween_property(_arm, "rotation", Vector3.ZERO, 0.8).set_trans(Tween.TRANS_SINE)
	rest.tween_property(_head, "rotation", Vector3.ZERO, 1.0).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(float(v("inside_time"))).timeout
	# Out again, slowly; a deep breath, his face to the sky.
	p.visible = true
	p._model.rotation.y = global_rotation.y - PI / 2.0
	_swing(float(v("door_open")), 0.5)
	await get_tree().create_timer(0.35).timeout
	p._walk_speed = float(v("out_speed"))
	await _go(p, [Vector3(-0.5, 0, -1.7), Vector3(0.8, 0, -0.75)])
	p._walk_speed = slow
	_swing(0.0, 0.6)
	_shut.disabled = false
	var rig := p._rig as D4Rig
	if rig:
		var above := _place(to_local(p.global_position) + (v("relief_look") as Vector3), self)
		var eyes := D26Look.at(rig, above)
		await get_tree().create_timer(float(v("relief_time"))).timeout
		eyes.done()
		above.queue_free()
	main.follow_camera.begin(p, -PI / 2.0)  # looking at the waiting auto
	main.hud.set_on_foot_controls(true)
	p.input_enabled = true


func _swing(degrees: float, time: float) -> void:
	create_tween().tween_property(_door, "rotation:y", deg_to_rad(degrees), time).set_trans(Tween.TRANS_SINE)


## Walks him through `places` (this block's own space).
func _go(p: Player, places: Array) -> void:
	for at: Vector3 in places:
		var goal := to_global(at)
		var left := 2.5
		while left > 0.0:
			var to := goal - p.global_position
			to.y = 0.0
			if to.length() < 0.15:
				break
			left -= get_physics_process_delta_time()
			p.guide_direction = to
			await get_tree().physics_frame
	p.guide_direction = Vector3.ZERO
