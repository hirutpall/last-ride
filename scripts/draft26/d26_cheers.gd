class_name D26Cheers
extends D26Stall
## Draft 26: "Cheers Corner", the wine shop of stop 3 made in Blender
## (C:/game DeV/LAST RIDE/blender_map1/shop3_wines.py), approved on 2026-12-24;
## [d26_cheers] in data/draft4.cfg; enabled = false: the old shop (D18Stores._wine) and
## the old bag. The counter's and the house's collision boxes are RoadBuilder's.
## BUY DRINKS (D18Stops.bought) calls sell(): the seller, dozing on his hand, lifts his
## head, says his line and pushes the paper bag over the counter.
## bag_mesh(): the new bag for D18Props.bag.

const SEAT := Vector3(-1.28, 0, -0.04)         # the seller (+ x = the road)
const HEAD := Vector3(0.29, 1.475, 0.0)        # from the seat: his head, his right shoulder
const SHOULDER := Vector3(0.135, 1.215, 0.18)
const BAG := Vector3(-0.52, 1.0, 0.22)         # the bag on the counter, beside his hand

var _seller: Node3D
var _head: Node3D
var _arm: Node3D
var _cam: Camera3D
var _calls: Node3D   # the place over which his speech bubble hangs
var _house: MeshInstance3D
var _room: Array[Node3D] = []
var _doze := Basis(Vector3.LEFT, deg_to_rad(13.0)) * Basis(Vector3.FORWARD, deg_to_rad(9.0))  # as in seller3.py


static func on() -> bool:
	return Config.has_value("d26_cheers", "enabled") and bool(Config.value("d26_cheers", "enabled"))


static func bag_mesh() -> MeshInstance3D:
	return make("cheers", "d26_cheers", "bag")


func build(d: float, counter_side: float) -> void:
	name = "Cheers"
	tag = "cheers"
	section = "d26_cheers"
	add_to_group("d26_cheers")
	position = Track.point(d, counter_side)
	var far := D19Detail.value("shop_far")
	var near := D19Detail.value("cheers_inside")
	_house = piece("outside", self, far)
	_room.append(piece("inside", self, near))
	_seller = Node3D.new()
	add_child(_seller)
	_seller.position = SEAT
	_room.append(_seller)
	piece("seller", _seller, near)
	_head = Node3D.new()
	_seller.add_child(_head)
	_head.position = HEAD
	_head.basis = _doze
	piece("seller_head", _head, near)
	_arm = Node3D.new()
	_seller.add_child(_arm)
	_arm.position = SHOULDER
	piece("seller_arm", _arm, near)
	_calls = Node3D.new()
	_seller.add_child(_calls)
	_calls.position = HEAD + Vector3.UP * (0.2 - float(Config.value("d16_bubble", "head_height")))
	_room.append(pane(Vector2(8.2, 2.1), Vector3(-1.3, 2.05, 0), near, far))
	_cam = Camera3D.new()
	_cam.fov = 42.0
	_cam.far = 1500.0
	add_child(_cam)
	for e: float in [-1.0, 1.0]:
		solid(Vector3(0.9, 1.3, 2.9), Vector3(-0.55, 0.65, e * 2.95))  # the side counters, the crates


## Walking back to the auto the camera comes out through the shop: the grille and the
## counter would stand before it, so only the house's shadow is drawn then.
func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var at := to_local(cam.global_position)
	var within := absf(at.z) < 4.7 and at.x > -6.5 and at.x < 0.35 and at.y < 7.2
	if _room[0].visible == within:
		for n in _room:
			n.visible = not within
		_house.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if within else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## He buys. Returns when he may walk again.
func sell(main: Node) -> void:
	var p: Player = main.player
	p.input_enabled = false
	main.hud.set_on_foot_controls(false)
	main.hud.show_message("")
	_cam.position = v("sell_from")
	_cam.look_at(to_global(v("sell_at")))
	_cam.make_current()
	var bag := bag_mesh()
	add_child(bag)
	bag.position = BAG
	await stand(p, v("he_stands"), _seller)
	var rig := p._rig as D4Rig
	var eyes := D26Look.at(rig, _head) if rig else null
	var time := float(v("line_time"))
	var wake := float(v("wake_time"))
	var turn := Basis.from_euler(gaze(_head, _seller, p))
	var t := create_tween()  # his head comes up slowly, sinks once more, then he looks at him
	t.tween_property(_head, "basis", _doze.slerp(turn, 0.55), wake * 0.45).set_trans(Tween.TRANS_SINE)
	t.tween_property(_head, "basis", _doze.slerp(turn, 0.3), wake * 0.25).set_trans(Tween.TRANS_SINE)
	t.tween_property(_head, "basis", turn, wake * 0.3).set_trans(Tween.TRANS_SINE)
	t.tween_callback(func() -> void: D16Bubble.say(self, _calls, "", str(v("line")), time))
	t.tween_interval(time * 0.45)
	t.tween_property(_arm, "position:x", SHOULDER.x + float(v("push")), 0.5).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(bag, "position:x", BAG.x + float(v("push")), 0.5).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(wake + time).timeout
	if eyes:
		eyes.done()
	bag.queue_free()
	_arm.position = SHOULDER
	create_tween().tween_property(_head, "basis", _doze, 2.5).set_trans(Tween.TRANS_SINE)  # and sleeps on
	main.follow_camera.begin(p, -PI / 2.0)  # looking at the waiting auto
	main.hud.set_on_foot_controls(true)
	p.input_enabled = true
