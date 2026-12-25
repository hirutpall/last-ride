class_name D26Raju
extends D26Stall
## Draft 26: "Raju Stores", the petty shop of stop 4 made in Blender
## (C:/game DeV/LAST RIDE/blender_map1/shop4_raju.py), approved on 2026-12-24;
## [d26_raju] in data/draft4.cfg; enabled = false: the old pan shop
## (RoadBuilder._build_shop_front). The counter's and the house's collision boxes are
## RoadBuilder's. BUY CIGARETTES (D18Stops.bought) calls sell(): Raju, cross-legged among
## his jars, turns to him, talks with his hand and holds a plain packet out to him.
## Two men drink tea beside it (their tea arms move while they are near the camera).

const SEAT := Vector3(-0.98, 0.86, 0.02)       # Raju on his platform (+ x = the road)
const HEAD := Vector3(0.085, 0.80, 0.0)        # from the seat: his head, his right shoulder
const SHOULDER := Vector3(0.010, 0.535, 0.185)
const PALM := Vector3(0.385, -0.030, 0.070)    # from the shoulder: his open hand
const TEA := [[Vector3(-0.296, 0.775, 3.335), 8.0], [Vector3(0.193, 1.2, 2.146), -72.0]]  # their elbows, how they are turned

var _seller: Node3D
var _head: Node3D
var _arm: Node3D
var _cam: Camera3D
var _calls: Node3D   # the place over which his speech bubble hangs
var _house: MeshInstance3D
var _room: Array[Node3D] = []
var _teas: Array[Node3D] = []
var _folk: Array = []   # Draft 27: [the rig, his glass]
var _time := 0.0
var _shoulder := SHOULDER
var _palm := PALM


static func on() -> bool:
	return Config.has_value("d26_raju", "enabled") and bool(Config.value("d26_raju", "enabled"))


func build(d: float, counter_side: float) -> void:
	name = "Raju"
	tag = "raju"
	section = "d26_raju"
	add_to_group("d26_raju")
	position = Track.point(d, counter_side)
	var far := D19Detail.value("shop_far")
	var near := D19Detail.value("raju_inside")
	var shop := D27Real.on("shop")  # Draft 27: the front with real surfaces
	if shop:
		near = float((D27Real.v("inside_far") as Array)[0 if D19Detail.low() else 1])
	if shop:
		_house = D27Real.piece("rstore", "outside", "rstore_outside", far)
		add_child(_house)
		for p: Array in [["inside", "rstore_inside"], ["goods", "labels"], ["jars", "sweets"]]:
			var mi := D27Real.piece("rstore", p[0], p[1], near)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if p[0] == "inside" and D27Real.on("baked"):
				mi.layers = 1 << 11  # (its light is in the picture: the lamp below leaves it out)
			add_child(mi)
			_room.append(mi)
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(-0.6, 2.12, -0.42)
		lamp.light_color = D27Real.v("lamp_color")
		lamp.light_energy = float(D27Real.v("lamp"))
		lamp.omni_range = float(D27Real.v("lamp_far"))
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 25.0
		lamp.distance_fade_length = 10.0
		if D27Real.on("baked"):
			lamp.light_cull_mask = 0xFFFFF & ~(1 << 11)
		add_child(lamp)
		D27Real.beside(self)
		D27Real.mirror(self)
	else:
		_house = piece("outside", self, far)
		_room.append(piece("inside", self, near))
	var folk := shop and D27People.on() and D27Real.on("tea_men")   # Draft 27: two of the street people
	var men := not folk and (not shop or bool(D27Real.v("men")))  # (the two men made the old way)
	_seller = Node3D.new()
	add_child(_seller)
	_seller.position = SEAT
	_room.append(_seller)
	var real := D27Real.on("raju")
	if real:
		_shoulder = D27Real.v("raju_shoulder")
		_palm = D27Real.v("raju_palm")
		_seller.add_child(_real("seller", "raju_body", Vector3.ZERO, near))
	else:
		piece("seller", _seller, near)
	_head = Node3D.new()
	_seller.add_child(_head)
	_head.position = D27Real.v("raju_neck") if real else HEAD
	if real:
		_head.add_child(_real("seller_head", "raju_head", _head.position, near))
		_head.add_child(_real("seller_hair", "hero_hair", _head.position, near))
	else:
		piece("seller_head", _head, near)
	_arm = Node3D.new()
	_seller.add_child(_arm)
	_arm.position = _shoulder
	if real:
		_arm.add_child(_real("seller_arm", "raju_body", _shoulder, near))
	else:
		piece("seller_arm", _arm, near)
	_calls = Node3D.new()
	_seller.add_child(_calls)
	_calls.position = HEAD + Vector3.UP * (0.2 - float(Config.value("d16_bubble", "head_height")))
	_room.append(pane(Vector2(3.1, 1.55), Vector3(-0.2, 1.68, 0), near, far))
	if men:
		piece("men", self, near)
	for e: Array in TEA if men else []:
		var arm := Node3D.new()
		add_child(arm)
		arm.position = e[0]
		arm.rotation.y = deg_to_rad(e[1])
		piece("tea_arm", arm, near)
		_teas.append(arm)
	if folk:
		for i in 2:
			_drinker(i, near)
	_cam = Camera3D.new()
	_cam.fov = 42.0
	_cam.far = 1500.0
	add_child(_cam)
	solid(Vector3(0.95, 1.4, 1.9), Vector3(-0.25, 0.7, 3.0))   # the bench and the man on it
	if men or folk:
		solid(Vector3(0.5, 1.8, 0.5), Vector3(0.42, 0.9, 2.02))    # the man who stands
	solid(Vector3(0.12, 2.4, 0.12), Vector3(0.32, 1.2, 4.08))  # the bamboo pole
	solid(Vector3(0.6, 1.1, 0.9), Vector3(-0.38, 0.55, -2.2))  # the tea table
	solid(Vector3(1.15, 1.2, 1.95), Vector3(0.35, 0.6, -3.8))  # the scooter


## Draft 27: one of the people of the street with a glass of tea: 0 sits on the bench, 1 stands beside him.
func _drinker(i: int, near: float) -> void:
	var r := D4Rig.new()
	r.setup(HumanoidRig.Look.PLAYER, Color.WHITE, false)
	add_child(r)
	D19Body._join(r)
	D19Moves.give_street(r)
	D27People.dress(r, int((D27Real.v("tea_who") as Array)[i]))
	for mi: Node in r.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).visibility_range_end = near
	if i == 0:
		r.sit("ride")
		r.position = Vector3(D27Real.v("tea_seat")) - Vector3.UP * r.seated_hip_height() * r.scale.y
		r.rotation.y = -PI / 2.0
	else:
		D18Stand.play(r)
		r.position = Vector3(0.42, 0.0, 2.02)
		r.rotation.y = -PI / 2.0 - deg_to_rad(72.0)
	var glass := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.03
	c.bottom_radius = 0.023
	c.height = 0.085
	c.radial_segments = 10
	c.rings = 1
	c.material = D18Shapes.material(Color(0.36, 0.16, 0.06), 0.12)
	glass.mesh = c
	glass.visibility_range_end = near
	add_child(glass)
	D27Grip.of(r).hold("Right", func() -> Vector3: return glass.global_position - Vector3.UP * 0.025, 0.01, 0.085)
	_folk.append([r, glass])


func _sip() -> void:
	for i in _folk.size():
		var r: D4Rig = _folk[i][0]
		var glass: MeshInstance3D = _folk[i][1]
		var w := fposmod(_time + 3.7 * i, float(v("sip_every")))
		var up := smoothstep(0.0, 0.9, w) * (1.0 - smoothstep(2.1, 3.1, w))
		var head := r.skeleton.get_bone_global_pose(r.skeleton.find_bone(D4Rig.B + "Head")).origin
		head = to_local(r.skeleton.to_global(head))
		var ahead := -r.basis.z.normalized()
		var side := r.basis.x.normalized()
		var low := head + ahead * 0.27 + side * 0.15 - Vector3.UP * 0.36
		var lips := head + ahead * 0.145 + Vector3.UP * 0.005
		glass.position = low.lerp(lips, up)
		glass.basis = Basis(side, 0.75 * up)


## Draft 27: a piece of the new Raju, hung on the joint it turns about.
func _real(part: String, skin: String, joint: Vector3, near: float) -> MeshInstance3D:
	var mi := D27Real.piece("raju", part, skin, near)
	mi.position = -joint
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var at := to_local(cam.global_position)
	if at.length_squared() < 900.0:  # the men sip now and then, never together
		_time += delta
		_sip()
		for i in _teas.size():
			var w := fposmod(_time + 3.7 * i, float(v("sip_every")))
			_teas[i].rotation.z = deg_to_rad(float(v("sip_up"))) * smoothstep(0.0, 0.9, w) * (1.0 - smoothstep(2.1, 3.1, w))
	# Walking back to the auto the camera comes out through the kiosk: only its shadow then.
	var within := absf(at.z) < 2.3 and at.x > -4.5 and at.x < 0.75 and at.y < 4.2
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
	await stand(p, v("he_stands"), _seller)
	var rig := p._rig as D4Rig
	var eyes := D26Look.at(rig, _head) if rig else null
	var time := float(v("line_time"))
	var turn := gaze(_head, _seller, p)
	var nod := create_tween()
	nod.tween_property(_head, "rotation", turn, 0.35).set_trans(Tween.TRANS_SINE)
	for k in 2:
		nod.tween_property(_head, "rotation:x", 0.10 if k == 0 else -0.08, 0.35).set_trans(Tween.TRANS_SINE)  # the head wobbles as he chats
		nod.tween_property(_head, "rotation:x", 0.0, 0.3).set_trans(Tween.TRANS_SINE)
	D16Bubble.say(self, _calls, "", str(v("line")), time)
	var t := create_tween()
	for k in 2:
		t.tween_property(_arm, "rotation", Vector3(0.0, 0.18, 0.22), 0.3).set_trans(Tween.TRANS_SINE)
		t.tween_property(_arm, "rotation", Vector3.ZERO, 0.32).set_trans(Tween.TRANS_SINE)
	var packet := _packet()
	t.tween_callback(func() -> void: packet.visible = true)
	t.tween_property(_arm, "rotation", Vector3(0.0, -0.12, float(v("give_up"))), 0.45).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(_arm, "position:x", _shoulder.x + float(v("give")), 0.45).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(time).timeout
	if eyes:
		eyes.done()
	packet.queue_free()
	var back := create_tween().set_parallel()
	back.tween_property(_arm, "rotation", Vector3.ZERO, 0.8)
	back.tween_property(_arm, "position", _shoulder, 0.8)
	back.tween_property(_head, "rotation", Vector3.ZERO, 1.2).set_trans(Tween.TRANS_SINE)
	main.follow_camera.begin(p, -PI / 2.0)  # looking at the waiting auto
	main.hud.set_on_foot_controls(true)
	p.input_enabled = true


## A plain cigarette packet on his open hand (no brand, no words).
func _packet() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.088, 0.024, 0.058)
	b.material = D18Shapes.material(v("packet"), 0.8, 0.0, 0.2)
	mi.mesh = b
	mi.position = _palm
	mi.rotation.z = 0.45
	mi.visible = false
	_arm.add_child(mi)
	return mi
