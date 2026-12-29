class_name D42Pair
## Draft 42 ([d42_bodies] pairs): two who hold, throw or strike each other: while they do, their capsules do not push each other apart
## (hands and blows would hit the air); walls, vehicles, the ground and everybody else stay solid. Afterwards they are only solid for each
## other again when they are clear of each other; before that they are moved apart softly, never with a jerk.
## D28Apart asks for every two figures close together. A pair is: a clip of [d28_holds], a hand that holds him (D27Grip), a counter, finisher
## or execution of Player 1 and the man it is meant for, a blow just landing on him (D20Contact).

static var _now := {}      # "id id" -> [body, body, seconds not wanted]


static func on() -> bool:
	return Config.has_value("d42_bodies", "pairs") and bool(Config.value("d42_bodies", "enabled")) and bool(Config.value("d42_bodies", "pairs"))


static func body_of(r: Node) -> CharacterBody3D:
	var n := r
	for i in 4:
		if n == null or n is CharacterBody3D:
			break
		n = n.get_parent()
	return n as CharacterBody3D


static func mind(a: D4Rig, b: D4Rig) -> void:
	var one := body_of(a)
	var two := body_of(b)
	if one == null or two == null or one == two or not (_at_him(a, one, b, two) or _at_him(b, two, a, one)):
		return
	var key := "%d %d" % [mini(one.get_instance_id(), two.get_instance_id()), maxi(one.get_instance_id(), two.get_instance_id())]
	if not _now.has(key):
		one.add_collision_exception_with(two)
		two.add_collision_exception_with(one)
		_now[key] = [one, two, 0.0]
	_now[key][2] = 0.0


static func _at_him(a: D4Rig, one: CharacterBody3D, b: D4Rig, two: CharacterBody3D) -> bool:
	if D28Holds.on() and D28Holds._pairs.has(D28Holds.clip(a) + " > " + D28Holds.clip(b)):
		return true
	var g := a.skeleton.get_node_or_null("HandGrip") as D27Grip
	if g:
		for side: String in g.arms:
			var h: Dictionary = g.arms[side]
			if h["goal"] > 0.0 and (h.get("body") == b or h.has("wrist") and h["wrist"][0] == b):
				return true
	var p := one as D4Player
	if p:
		var c: D20Contact = p.contact
		var whom: Variant = c._who if c and is_instance_valid(c._who) else p.target
		if whom == two:
			return p.state in [D4Player.State.COUNTER, D4Player.State.FINISHER, D4Player.State.EXECUTE] or c != null and c._w > 0.05
	return false


## Once a frame, after all pairs.
static func step(delta: float) -> void:
	for key: String in _now.keys():
		var e: Array = _now[key]
		if not is_instance_valid(e[0]) or not is_instance_valid(e[1]):
			_now.erase(key)
			continue
		e[2] += delta
		if e[2] < 0.12:
			continue
		var one: CharacterBody3D = e[0]
		var two: CharacterBody3D = e[1]
		var way := (one.global_position - two.global_position) * Vector3(1, 0, 1)
		var gap := way.length() - _wide(one) - _wide(two)
		var lies: bool = two.has_method("is_down") and two.call("is_down") or one.has_method("is_down") and one.call("is_down")
		if gap >= -0.01 or e[2] > 2.5 and not lies:
			one.remove_collision_exception_with(two)
			two.remove_collision_exception_with(one)
			_now.erase(key)
		elif not lies:      # (over somebody who lies he may stand)
			var step_ := (way.normalized() if way.length() > 0.02 else one.global_basis.x) * minf(-gap, float(Config.value("d42_bodies", "apart")) * delta) * 0.5
			D28Solid.push(one, step_)
			D28Solid.push(two, -step_)


static func _wide(b: CharacterBody3D) -> float:
	for c in b.get_children():
		if c is CollisionShape3D and c.shape is CapsuleShape3D:
			return c.shape.radius
	return 0.24
