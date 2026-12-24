class_name D24Quests
extends Node3D
## Draft 24: the side quests: four rebels stand about in the town; each asks for something first, then he joins (D24Crew).
##   car    bring him the black car of the Mafia (parked in one of their yards)
##   yard   empty a yard of the Mafia
##   run    over the roofs through golden rings against the time
##   drive  medicine to several doors, in a vehicle, against the time
## One at a time is active; TALK to another one changes over. Who, where, words, times: [d24_quests] rebels.

signal joined(who: String)
signal failed(who: String)

var watch: D24Watch
var walk: D22Walk
var crew: D24Crew
var garage: D24Garage
var rebels: Array[D24Rebel] = []
var active := -1            # index of the rebel whose quest runs
var left := 0.0             # seconds, where time counts
var stops: Array[Vector3] = []
var at_stop := 0
var _rings: Array[Node3D] = []
var _car: D24Car
var _text := ""
var _wait := 0.0
var _free_car := {}


static func _f(key: String) -> float:
	return float(Config.value("d24_quests", key))


static func _s(key: String) -> String:
	return str(Config.value("d24_quests", key))


func begin(w: D24Watch, c: D24Crew, g: D24Garage) -> void:
	watch = w
	walk = w.walk
	crew = c
	garage = g
	var got: Array = D24Save.value("rebels", [])
	var list: Array = Config.value("d24_quests", "rebels")
	for i in list.size():
		var d: Dictionary = list[i]
		var m := D24Rebel.new()
		add_child(m)
		m.dress(crew, i, d)
		var l := int(d["level"])
		var r := w.palace.routes
		var p: Vector3 = d["at"]
		var cell := r.cell(l, p, 14)
		if cell.x != 9999:
			p = r.place(l, cell)
		m.position = p
		m.rotation = Vector3.ZERO
		m.look(Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(float(d["yaw"]))))
		var doing := str(d["doing"])
		m.rig.play("do/" + doing if D22Doings.CLIPS.has(doing) else doing)
		D22Doings.hold(m.rig, doing)
		rebels.append(m)
		if m.name in got:
			crew.join.call_deferred(m)
		await get_tree().process_frame
	watch.yard_cleared.connect(_yard)
	garage.left.connect(_car_left)
	var before := walk.extra
	walk.extra = func() -> Dictionary:
		var a := _offer()
		return a if not a.is_empty() else before.call() if before.is_valid() else {}
	print("[D24Quests] %d rebels in the town, %d of them with him already (d24_quests.gd; [d24_quests] rebels)" % [rebels.size(), got.size()])


func is_with(i: int) -> bool:
	return rebels[i] in crew.mates


func open_() -> Array[int]:
	var out: Array[int] = []
	for i in rebels.size():
		if not is_with(i):
			out.append(i)
	return out


func _offer() -> Dictionary:
	if watch.shootout or walk.running:
		return {}
	for i in open_():
		if rebels[i].position.distance_to(walk.at) < _f("reach") and absf(rebels[i].position.y - walk.at.y) < 1.0:
			return {"kind": "do", "text": _s("text"), "do": talk.bind(i)}
	return {}


func talk(i: int) -> void:
	var m := rebels[i]
	var d := m.data
	if active == i:
		await crew.converse(m, d["again"])
		return
	stop()
	await crew.converse(m, d["ask"])
	_start(i)


func _start(i: int) -> void:
	active = i
	var d := rebels[i].data
	at_stop = 0
	stops.clear()
	left = float(d.get("seconds", 0.0))
	match str(d["job"]):
		"car":
			_car = null
			var y: Dictionary = watch.island.yards.filter(func(e: Dictionary) -> bool: return e["block"] == int(d["block"]))[0]
			for c in garage.cars:
				if c.kind == "black" and (y["rect"] as Rect2).has_point(Vector2(c.home.origin.x, c.home.origin.z)):
					_car = c
			if garage.driving != _car:
				_car.park(_car.home.origin, _car.home.basis.get_euler().y)
			stops = [_beside_road(rebels[i].position)]
		"yard":
			if watch.cleared.has(_yard_of(d)):
				_done(i)
				return
		"run":
			for k: int in d["crossings"]:
				var e := D24Plan.crossing(k)
				var way: Vector3 = (e[1] - e[0]).normalized()
				stops.append(e[0] - way * 1.6)
				stops.append(e[1] + way * 1.6)
		"drive":
			for p: Vector3 in d["doors"]:
				stops.append(p)
	_make_rings(str(d["job"]))
	watch.sniper.say(str(d["task"]))
	AudioCues.play("counter_success", 1.0)
	print("[D24Quests] begun: %s (%s), %d places (d24_quests.gd _start; [d24_quests] rebels)" % [d["name"], d["job"], stops.size()])


func _yard_of(d: Dictionary) -> int:
	for i in watch.island.yards.size():
		if watch.island.yards[i]["block"] == int(d["block"]):
			return i
	return -1


static func _beside_road(p: Vector3) -> Vector3:
	return D24Plan.road_point(p)


func _make_rings(job: String) -> void:
	for r in _rings:
		r.queue_free()
	_rings.clear()
	for i in stops.size():
		var t := TorusMesh.new()
		t.inner_radius = 0.95 if job == "run" else 2.2
		t.outer_radius = t.inner_radius + 0.09
		t.rings = 28
		t.ring_segments = 6
		var m := MeshInstance3D.new()
		m.mesh = t
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(1.0, 0.78, 0.2)
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.position = stops[i] + Vector3.UP * (1.15 if job == "run" else 0.12)
		if job == "run":
			var way := (stops[i + 1] - stops[i] if i % 2 == 0 else stops[i] - stops[i - 1]).normalized()
			m.basis = Basis.looking_at(way) * Basis(Vector3.RIGHT, PI / 2)
		add_child(m)
		_rings.append(m)
	_show_rings()


func _show_rings() -> void:
	for i in _rings.size():
		_rings[i].visible = i == at_stop or i == at_stop + 1
		((_rings[i] as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.78, 0.2) if i == at_stop else Color(0.4, 0.33, 0.15)


## What the map shows as the way to go (INF = nothing).
func goal() -> Vector3:
	if active < 0:
		return Vector3.INF
	match str(rebels[active].data["job"]):
		"car":
			return stops[0] if garage.driving == _car else _car.position
		"yard":
			return D24Island._c3(D24Plan.block(int(rebels[active].data["block"])).get_center())
	return stops[at_stop] if at_stop < stops.size() else Vector3.INF


## The line under the map.
func line() -> String:
	if active < 0:
		return ""
	var d := rebels[active].data
	match str(d["job"]):
		"car":
			return str(d["task2"]) if garage.driving == _car else str(d["task"])
		"yard":
			return "%s  (%d)" % [d["task"], watch.left_in(_yard_of(d))]
	return "%s  %d / %d   %d s" % [d["task"], at_stop, stops.size(), ceili(left)]


func stop() -> void:
	active = -1
	stops.clear()
	_make_rings("")


func _process(delta: float) -> void:
	if active < 0 or walk.ui == null or crew.talking:
		return
	var i := active
	var d := rebels[i].data
	var job := str(d["job"])
	for r in _rings:
		r.scale = Vector3.ONE * (1.0 + 0.05 * sin(Time.get_ticks_msec() * 0.006))
	if job in ["run", "drive"]:
		left -= delta
		if left <= 0.0:
			stop()
			watch.sniper.say(_s("too_late") % d["name"])
			AudioCues.play("reply_timeout", 0.8)
			failed.emit(str(d["name"]))
			return
		var p := walk.at + Vector3.UP
		var near := 2.1 if job == "run" else 5.0
		if at_stop < stops.size() and p.distance_to(stops[at_stop] + Vector3.UP) < near and (job == "run" or garage.driving != null and absf(garage.driving.speed) < 6.0):
			at_stop += 1
			AudioCues.play("choice_tick", 1.0 + 0.06 * at_stop)
			_show_rings()
			if at_stop >= stops.size():
				_done(i)
	elif job == "car" and garage.driving == _car and stops.size() > 0 and _car.position.distance_to(stops[0]) < 6.0 and absf(_car.speed) < 3.0:
		_done(i)


func _yard(y: int) -> void:
	if active >= 0 and str(rebels[active].data["job"]) == "yard" and _yard_of(rebels[active].data) == y:
		_done(active)


func _car_left(_c: D24Car) -> void:
	pass


func _done(i: int) -> void:
	var m := rebels[i]
	stop()
	AudioCues.play("counter_success", 0.8)
	D22Tokens.add(int(_f("pay")))
	while garage.driving or walk.busy or watch.shootout or not walk.body.is_on_floor():   # (he hears it once Player 1 stands on his feet)
		if garage.driving and absf(garage.driving.speed) < 2.0 and garage.driving.position.distance_to(m.position) < 14.0:
			garage.leave()
		if garage.driving:
			watch.sniper.say(_s("get_out") % m.name)
		await get_tree().create_timer(0.4, false).timeout
		if not is_inside_tree():
			return
	walk.busy = true
	if m.position.distance_to(walk.at) > 5.0:      # he comes to him
		var spot := walk.at
		for k in 12:
			var q := walk.at + Vector3(1.6, 0, 0).rotated(Vector3.UP, TAU * k / 12.0 + walk.yaw)
			if crew.free_from(walk.at, q):
				spot = q
				break
		m.position = spot
	await crew.converse(m, m.data["thanks"])
	walk._after()
	crew.join(m)
	var got: Array = D24Save.value("rebels", [])
	if not str(m.name) in got:
		got.append(str(m.name))
	D24Save.put("rebels", got)
	watch.sniper.say(_s("joined") % [m.name, rebels.size() - open_().size(), rebels.size(), int(_f("pay"))])
	joined.emit(str(m.name))
	print("[D24Quests] %s has joined (d24_quests.gd _done)" % m.name)
