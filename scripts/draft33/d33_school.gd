class_name D33School
extends D24Island
## Draft 33: the area of the school (scenes/school.tscn): a D22Palace, so that D22Walk can walk in it. Solids in squares of 12 m,
## light and air of the city (D29City), a lamp of its own for all that is inside (layer D33Building.IN).
##   solid(), solid_points()   for everything          fence()   only for his body: the camera and the rays pass

const FENCE := 1 << 20
const GATE := 15.6       # further out than this he is back in the city

var building: D33Building
var rooms: D33Rooms
var crowd: D33Crowd
var green: D29Green
var sun: DirectionalLight3D
var lamp: DirectionalLight3D
var env: Environment
var inside := false
var _bodies := {}
var _who: Array[GeometryInstance3D] = []
var _rig: Node


static func on() -> bool:
	return Config.has_value("d33_school", "enabled") and bool(Config.value("d33_school", "enabled")) and D29School.on()


func outside(_p: Vector3) -> bool:
	return false


func light_at(_p: Vector3) -> float:
	return 0.8


func air() -> Environment:
	return env


func shape_light(who: Node) -> void:
	_rig = who


## Draft 34 (D34Steps): floors and the paved yard; the boards of the stage and the balcony stairs; the field; earth round it.
func ground_kind(p: Vector3) -> String:
	if p.z < -66.0 and p.z > -84.0 and (p.x < -45.9 and p.x > -55.0 and p.y > 0.12 or p.z < -82.3 and p.x < -27.0 and p.x > -33.3 and p.y > 0.12):
		return "wood"
	if is_in(p) or p.y > 0.3 or p.x > -29.0 and p.x < 30.0 and p.z > 0.0 and p.z < 13.0 or p.x > -16.0 and p.x < 18.0 and p.z < -20.9 and p.z > -24.0:
		return "concrete"
	return "grass" if p.x > -97.0 and p.x < -37.0 and p.z < -8.0 and p.z > -62.0 else "gravel"


## He is under a roof, between walls: the sun lets go of him, the lamps take him.
static func is_in(p: Vector3) -> bool:
	if p.x < -19.0 and p.x > -55.0 and p.z < -66.0 and p.z > -84.0:
		return true
	if p.z > -21.0 and p.z < 0.0 and absf(p.x) < 30.0 and p.y < 14.0:
		return p.z < -1.6 if p.y < 7.0 else p.z < (-3.5 if p.y > 10.5 else 0.0)
	if p.z > -64.0 and p.z <= -21.0:
		return p.x > 21.0 and p.x < 30.0 or p.x > -30.0 and p.x < (-19.0 if p.y < 3.0 else -16.0)
	return false


func step_lights(p: Vector3, _delta: float) -> void:
	var now := is_in(p)
	if _who.is_empty() and _rig:
		for m: Node in _rig.find_children("*", "GeometryInstance3D", true, false):
			_who.append(m)
	elif now == inside:
		return
	inside = now
	for m in _who:
		if is_instance_valid(m) and m.layers & (1 | D33Building.IN):
			m.layers = m.layers & ~(1 | D33Building.IN) | (D33Building.IN if inside else 1)
	if green:
		green.stream(Vector2(p.x, p.z))


func body(k: Vector2i, layer: int) -> StaticBody3D:
	var key := [k, layer]
	if not _bodies.has(key):
		var b := StaticBody3D.new()
		b.collision_layer = layer
		b.collision_mask = 0
		add_child(b)
		_bodies[key] = b
	return _bodies[key]


func solid(size: Vector3, at: Vector3, basis_ := Basis(), layer := LAYER) -> void:
	boxes += 1
	D29City._put(body(Vector2i(floori(at.x / 12.0), floori(at.z / 12.0)), layer), size.abs(), Transform3D(basis_, at))


func solid_points(p: PackedVector3Array) -> void:
	D29City._put(body(Vector2i(floori(p[0].x / 12.0), floori(p[0].z / 12.0)), LAYER), p, Transform3D())


func fence(size: Vector3, at: Vector3, turn: float) -> void:
	solid(size, at, Basis(Vector3.UP, turn), FENCE)


func tree(p: Vector3) -> void:
	green.stand(p, true)
	solid(Vector3(0.5, 3.0, 0.5), p + Vector3.UP * 1.5)


func build() -> void:
	var t := Time.get_ticks_msec()
	town = true
	rim = DirectionalLight3D.new()
	rim.visible = false
	add_child(rim)
	var c := D29City.new()      # (only for its sky and its sun)
	c._sun()
	sun = c.sun
	c.remove_child(sun)
	add_child(sun)
	env = c.air()
	D39Grade.look(env, "school")
	c.free()
	sun.light_cull_mask = 0xFFFFF & ~D33Building.IN
	lamp = DirectionalLight3D.new()
	lamp.light_color = Config.value("d33_school", "lamp_color")
	lamp.light_energy = float(Config.value("d33_school", "lamp"))
	lamp.light_cull_mask = D33Building.IN
	lamp.shadow_enabled = false
	lamp.basis = Basis.looking_at(Vector3(-0.35, -1.0, -0.55).normalized())
	add_child(lamp)
	green = D29Green.new()
	add_child(green)
	building = D33Building.new()
	add_child(building)
	building.build_in(self)
	await get_tree().process_frame
	crowd = D33Crowd.new()
	add_child(crowd)
	rooms = D33Rooms.new()
	add_child(rooms)
	await rooms.build(self)
	crowd.rooms = building.rooms
	green.flush()
	green.stream(Vector2(0, 0), true)
	print("[D33School] %d solids, %d rooms, %d people, %d triangles of the building, %d of what stands in it: %d ms (d33_school.gd)" % [boxes, building.rooms.size(), crowd.folk.size(), building.tris, rooms.tris, Time.get_ticks_msec() - t])
