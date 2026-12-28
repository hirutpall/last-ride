class_name D33Campus
extends Node3D
## Draft 33: the grounds of the colleges and schools in the city (areas "campus" and "school" of the plan):
##   at(p)      true on such grounds: nobody attacks there. Asked by D29Metors._may_fight (metors, groups, rides), D29Slash (katana)
##   people     pupils and students stand and talk there (D33Crowd), placed when he comes near, on free ground only
## [d33_campus] enabled = false: as before.

static var _all: Array = []         # [polygon, box, school?]
static var _read := false

var scene: D29Scene
var crowd: D33Crowd
var _tried := {}                    # number of the area -> places not looked at yet
var _wait := 0.0
var _was := false
var _rng := RandomNumberGenerator.new()


static func on() -> bool:
	return Config.has_value("d33_campus", "enabled") and bool(Config.value("d33_campus", "enabled"))


static func pair(key: String) -> float:
	return float((Config.value("d33_campus", key) as Array)[0 if D19Detail.low() else 1])


static func areas() -> Array:
	if not _read:
		_read = true
		for q: Array in D29Plan.polys():
			if q[0] in ["campus", "school"]:
				_all.append([q[1], q[2], q[0] == "school" or "School" in str(q[3])])
	return _all


static func at(p: Vector3) -> bool:
	if not on():
		return false
	var v := Vector2(p.x, p.z)
	for a: Array in areas():
		if (a[1] as Rect2).has_point(v) and Geometry2D.is_point_in_polygon(v, a[0]):
			return true
	return false


func begin(s: D29Scene) -> void:
	scene = s
	_rng.seed = 334
	crowd = D33Crowd.new()
	add_child(crowd)
	var kinds := [D33Crowd.BOY, D33Crowd.GIRL, D33Crowd.SIR, D33Crowd.MADAM]
	for k: int in kinds:      # (so that nothing is loaded in the middle of the game)
		crowd._kinds[k] = crowd._kind(k)
	crowd.begin(s.walk)
	var i := 0
	for a: Array in areas():
		var box: Rect2 = a[1]
		var spots: Array = []
		for k in int(box.get_area() / float(Config.value("d33_campus", "every"))):
			var q := box.position + Vector2(_rng.randf(), _rng.randf()) * box.size
			if Geometry2D.is_point_in_polygon(q, a[0]):
				spots.append(Vector3(q.x, 0, q.y))
		_tried[i] = spots
		i += 1


func _free(p: Vector3) -> bool:
	if scene.city.on_path(p) > -1.5:
		return false
	var down := scene.walk._ray(p + Vector3.UP * 6.0, p + Vector3.DOWN * 3.0)
	if down.is_empty() or absf((down["position"] as Vector3).y) > 0.5:
		return false
	for k in 4:
		var o := Vector3(0.9, 0, 0).rotated(Vector3.UP, k * PI / 2)
		if not scene.walk._ray(p + Vector3.UP, p + Vector3.UP + o).is_empty():
			return false
	return scene.walk._fits(p + Vector3.UP * 0.12)


func _process(delta: float) -> void:
	if scene == null or not scene.ready_ or scene.walk.ui == null:
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.3
	var p := scene.walk.at
	var here := at(p) and p.y < 3.0 and not (scene.jet and scene.jet.on())
	if here != _was:
		_was = here
		scene.map.say(str(Config.value("d33_campus", "enter" if here else "leave")))
	var near := pair("near")
	for e: Dictionary in crowd.folk.duplicate():
		if (e["at"] as Vector3).distance_to(p) > near * 1.5:
			crowd.folk.erase(e)
	for i: int in _tried:
		var a: Array = areas()[i]
		if not (a[1] as Rect2).grow(near).has_point(Vector2(p.x, p.z)):
			continue
		var looked := 0
		for q: Vector3 in _tried[i]:
			if crowd.folk.size() + 2 > int(pair("people")) or looked > 5:
				return
			var l := q.distance_to(p)
			if l > near or l < 9.0 or crowd.folk.any(func(e: Dictionary) -> bool: return (e["at"] as Vector3).distance_to(q) < 5.0):
				continue
			looked += 1
			if not _free(q):
				continue
			var turn := _rng.randf() * TAU
			var o := Vector3(0, 0, 0.55).rotated(Vector3.UP, turn)
			var who := [D33Crowd.BOY, D33Crowd.GIRL] if a[2] else [D33Crowd.SIR, D33Crowd.MADAM]
			crowd.add(q - o, turn, who[_rng.randi() % 2], "talk")
			crowd.add(q + o, turn + PI, who[_rng.randi() % 2], "talk")
