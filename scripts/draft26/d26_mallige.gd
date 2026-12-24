class_name D26Mallige
extends D26Stall
## Draft 26: "Mallige Flowers", the flower stall of stop 2 made in Blender
## (C:/game DeV/LAST RIDE/blender_map1/shop2_flowers.py), approved on 2026-12-24;
## [d26_mallige] in data/draft4.cfg; enabled = false: the old stall (D18Stores._flowers)
## and the old bouquet. The counter's and the house's collision boxes are RoadBuilder's.
## BUY FLOWERS (D18Stops.bought) calls sell(): the seller looks at him, holds the bouquet
## out and says her line. bouquet_mesh(): the new bouquet for D18Props.bouquet.

const SEAT := Vector3(-0.42, 0.06, -1.22)      # her stool (+ x = the road)
const HEAD := Vector3(0.065, 1.215, 0.0)       # from the stool: her neck, her right shoulder
const SHOULDER := Vector3(0.02, 0.985, 0.175)
const HAND := Vector3(0.35, -0.27, 0.0)        # from the shoulder

var _seller: Node3D
var _head: Node3D
var _arm: Node3D
var _cam: Camera3D
var _awning: MeshInstance3D  # only its shadow is drawn while the camera is under it
var _calls: Node3D   # the place over which her speech bubble hangs


static func on() -> bool:
	return Config.has_value("d26_mallige", "enabled") and bool(Config.value("d26_mallige", "enabled"))


static func bouquet_mesh() -> MeshInstance3D:
	return make("mallige", "d26_mallige", "bouquet")


func build(d: float, counter_side: float) -> void:
	name = "Mallige"
	tag = "mallige"
	section = "d26_mallige"
	add_to_group("d26_mallige")
	position = Track.point(d, counter_side)
	var far := D19Detail.value("shop_far")
	var near := D19Detail.value("mallige_inside")
	piece("outside", self, far)
	_awning = piece("awning", self, far)
	_awning.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	piece("inside", self, near)
	_seller = Node3D.new()
	add_child(_seller)
	_seller.position = SEAT
	_seller.rotation.y = deg_to_rad(float(v("seller_turn")))
	piece("seller", _seller, near)
	_head = Node3D.new()
	_seller.add_child(_head)
	_head.position = HEAD
	piece("seller_head", _head, near)
	_arm = Node3D.new()
	_seller.add_child(_arm)
	_arm.position = SHOULDER
	piece("seller_arm", _arm, near)
	_calls = Node3D.new()
	_seller.add_child(_calls)
	_calls.position = HEAD + Vector3.UP * (0.2 - float(Config.value("d16_bubble", "head_height")))
	# From far away a warm pane stands for the room.
	var pane := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(7.2, 3.0)
	q.material = D18Shapes.material(v("far_color"), 0.9, 0.0, 0.2)
	pane.mesh = q
	pane.position = Vector3(-1.3, 1.5, 0)
	pane.rotation.y = PI / 2.0
	pane.visibility_range_begin = near
	pane.visibility_range_end = far
	add_child(pane)
	_cam = Camera3D.new()
	_cam.fov = 50.0
	_cam.far = 1500.0
	add_child(_cam)
	for e: float in [-1.0, 1.0]:
		solid(Vector3(1.4, 1.3, 2.3), Vector3(-0.3, 0.65, e * 2.8))  # the steps with the buckets
		solid(Vector3(0.1, 2.6, 0.1), Vector3(0.7, 1.3, e * 3.93))   # the awning's poles
	solid(Vector3(0.7, 0.4, 1.8), Vector3(0.4, 0.2, 0.72))    # the baskets
	solid(Vector3(0.7, 0.4, 1.2), Vector3(0.58, 0.2, -1.3))


## Walking back to the auto the camera comes out from under the awning: it would fill the screen.
func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var at := to_local(cam.global_position)
	var under := absf(at.z) < 4.3 and at.x > -6.0 and at.x < 1.0 and at.y < 3.6
	var want := GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if under else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if _awning.cast_shadow != want:
		_awning.cast_shadow = want


## He buys: she holds the bouquet out to him and speaks. Returns when he may walk again.
func sell(main: Node) -> void:
	var p: Player = main.player
	p.input_enabled = false
	main.hud.set_on_foot_controls(false)
	main.hud.show_message("")
	_cam.position = v("sell_from")
	_cam.look_at(to_global(v("sell_at")))
	_cam.make_current()
	var flowers := bouquet_mesh()
	_arm.add_child(flowers)
	_arm.rotation.z = deg_to_rad(float(v("arm_up")))
	flowers.position = HAND
	flowers.basis = _arm.basis.inverse() * Basis(Vector3.BACK, -deg_to_rad(float(v("held_out"))))
	flowers.position += flowers.basis * Vector3(0, -0.11, 0)
	await _stand(p, v("he_stands"))
	var rig := p._rig as D4Rig
	var eyes := D26Look.at(rig, _head) if rig else null
	var time := float(v("line_time"))
	D16Bubble.say(self, _calls, "", str(v("line")), time)
	var t := create_tween()  # she looks up at him, nods as she speaks
	var to := _head.global_position.direction_to(D26Look.head(rig) if rig else p.global_position + Vector3.UP * 1.6)
	var here := _seller.global_basis.orthonormalized().inverse() * to
	var turn := Vector3(0, clampf(atan2(-here.z, here.x), -1.1, 1.1), clampf(asin(here.y), -0.4, 0.45))
	t.tween_property(_head, "rotation", turn, 0.35).set_trans(Tween.TRANS_SINE)
	for k in 2:
		t.tween_property(_head, "rotation:z", turn.z - 0.12, 0.22).set_trans(Tween.TRANS_SINE)
		t.tween_property(_head, "rotation:z", turn.z, 0.28).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(time).timeout
	if eyes:
		eyes.done()
	flowers.queue_free()
	_arm.rotation = Vector3.ZERO
	create_tween().tween_property(_head, "rotation", Vector3.ZERO, 1.2).set_trans(Tween.TRANS_SINE)
	main.follow_camera.begin(p, -PI / 2.0)  # looking at the waiting auto
	main.hud.set_on_foot_controls(true)
	p.input_enabled = true


## He steps to `at` and turns to her.
func _stand(p: Player, at: Vector3) -> void:
	var goal := to_global(at)
	var left := 1.5
	while left > 0.0:
		var to := goal - p.global_position
		to.y = 0.0
		if to.length() < 0.15:
			break
		left -= get_physics_process_delta_time()
		p.guide_direction = to
		await get_tree().physics_frame
	p.guide_direction = Vector3.ZERO
	var her := _seller.global_position - p.global_position
	create_tween().tween_property(p._model, "rotation:y", p._model.rotation.y + wrapf(atan2(-her.x, -her.z) - p._model.rotation.y, -PI, PI), 0.3)
