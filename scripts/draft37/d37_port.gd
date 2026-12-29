class_name D37Port
extends RefCounted
## The buildings upgrade, step 2: what made the port look like boxes, with pieces of the kit (D37Kit; blender_buildings/kit37.py): containers,
## barriers of concrete, the roof of the hangar, pillars and barbed wire on the long walls, crosses in the watchtowers, roofs of tin over the
## doors, boards, and on the roofs tanks, houses of stairs, ventilators, antennas. D36Port keeps the solid things and says where they are (stack,
## barriers, blank). New solid things stand only in the back corners of the roofs and on the hangar. [d37_port]; enabled = false = as before.

const UP := Vector3.UP


static func on() -> bool:
	return Config.has_value("d37_port", "enabled") and bool(Config.value("d37_port", "enabled")) and D37Kit.on() and D36Walls.on()


static func dress(p: D36Port) -> void:
	p._block_mat = D37Kit.material()
	var rng := RandomNumberGenerator.new()
	rng.seed = 372
	# What stands close together is one group (it is drawn or left out together).
	for q: Array in [[-1000, 0, -1000, 56], [0, 1000, -1000, 56], [-1000, 0, 56, 1000], [0, 1000, 56, 1000]]:
		var k := _new(p, 100 + int(q[0] == 0) + 2 * int(q[2] == 56))
		var here := func(v: Vector3) -> bool: return v.x >= q[0] and v.x < q[1] and v.z >= q[2] and v.z < q[3]
		for c: Array in p.stack:
			if here.call(c[0]):
				var turn := 1.0 if rng.randf() < 0.5 else -1.0      # (which end has the doors)
				k.put("container", c[0], Vector3.RIGHT * turn if c[1] else Vector3.BACK * turn, c[2])
		for c: Array in p.barriers:
			if here.call(c[0]):
				k.put("barrier", c[0], Vector3.BACK, Color.WHITE, c[1].x / 3.2)
		for e: Array in D36Plan.doors() + D36Plan.BACK_DOORS:
			if here.call(e[0]):
				k.put("awning", e[0] + UP * 2.66, e[1])
				p.juts.append({"p": e[0], "out": e[1], "half": 1.2, "low": 2.2, "high": 3.0, "deep": 0.95, "step": true})
		for t: Vector2 in D36Plan.TOWERS:
			if here.call(Vector3(t.x, 0, t.y)):
				for e: Array in p._sides(Rect2(t - Vector2(1.7, 1.7), Vector2(3.4, 3.4))):
					for l in 3:
						k.put("brace", e[0] + UP * (0.2 + l * 4.45), e[1])
		k._show()
	_walls(p)
	_roofs(p, rng)
	_hangar(p)
	p._block_mat = null


static func _new(p: D36Port, n: int) -> D37Kit:
	var k := D37Kit.new()
	k.isle = p
	k.number = n
	k.ever = true
	k._rng.seed = n
	return k


## Pillars and wire on the wall of the yard and on the wall with the gate; no wire where one climbs over (the boxes at x -44 .. -32).
static func _walls(p: D36Port) -> void:
	for w: Array in [[D36Plan.FRONT, 0.25, 3.4, 8.0], [D36Plan.GATE_Z, 0.6, 9.0, 14.6]]:
		for q: float in [-1.0, 1.0]:
			var k := _new(p, 110 + int(q > 0) + 2 * int(w[2] > 5))
			var x: float = w[3] + 1.5
			while x < D36Plan.SIDE - 1.6:
				var climb: bool = w[2] > 5 and q < 0 and x > 29.0 and x < 46.0
				if not climb:
					k.put("fence", Vector3(x * q, w[2], w[0]), Vector3.BACK)
				if int(x * 2) % 4 < 2 and not climb and not (w[2] > 5 and q > 0 and x < D36Plan.DOOR_X.y + 1.0):
					for out: Vector3 in [Vector3.BACK, Vector3.FORWARD]:
						k.put("pier", Vector3(x * q, 0, w[0]) + out * w[1], out, Color.WHITE, 1.0, w[2] / 9.0)
				x += 3.0
			k._show()


## Things in the back corners of a roof: away from its ladder, from the men on it and from the side where the port lies.
static func _roofs(p: D36Port, rng: RandomNumberGenerator) -> void:
	var men: Array = []
	for a: Dictionary in D36Cover.ACTS:
		for e: Variant in a["two"] + a["before"].map(func(b: Array) -> Variant: return b[0]) + a["hang"].map(func(b: Array) -> Variant: return b[0]) + a["after"].map(func(b: Array) -> Variant: return b[0]):
			if e is Array:
				men.append(Vector2(e[0], e[1]))
	var paints: Array = Config.value("d37_kit", "walls")
	var n := 0
	for h: Array in D36Plan.YARD + D36Plan.HOUSES + D36Plan.HIGHRISES.map(func(r: Rect2) -> Array: return [r, D36Plan.TOP]):
		var r: Rect2 = h[0]
		var y: float = h[1]
		var k := _new(p, 120 + n)
		n += 1
		for e: Array in p.blank:      # (small things: in the group of their house, so that they are there when one is near)
			if r.grow(0.3).has_point(Vector2(e[0].x, e[0].z)):
				var side := UP.cross(e[1])
				k.put("meters", e[0] + UP * 1.3 - side * 0.7 + e[1] * 0.02, e[1])
				if rng.randf() < 0.6:
					k.put("posters", e[0] + UP * 1.25 + side * 0.45 + e[1] * 0.02, e[1])
				else:
					k.put("cooler", e[0] + UP * 2.5 + side * 0.5, e[1])
		var free := func(at: Vector2, far: float) -> bool: return not men.any(func(m: Vector2) -> bool: return m.distance_to(at) < far)
		var left := Vector2(r.position.x + 1.75, r.end.y - 1.75)
		var right := Vector2(r.end.x - 1.75, r.end.y - 1.75)
		if n % 2:
			var other := left
			left = right
			right = other
		if y > 20.0:      # the high-rises have their house of the stairs
			var m := r.get_center() + Vector2(0, 3)
			k.put("door", Vector3(m.x, y, m.y), Vector3.FORWARD, Color(0.14, 0.25, 0.36))
			k.put("lamp", Vector3(m.x + 0.9, y + 2.3, m.y), Vector3.FORWARD)
			for x: float in [-2.5, -1.5, -0.5, 0.5, 1.5, 2.5]:
				k.put("cornice", Vector3(m.x + x, y + 3.0, m.y), Vector3.FORWARD)
			k.put("cooler", Vector3(m.x - 1.9, y + 1.5, m.y), Vector3.FORWARD)
		elif free.call(left, 2.4):
			k.put("stairroom", Vector3(left.x, y, left.y), Vector3.FORWARD, paints[rng.randi() % paints.size()])
			p._box("", Vector3(left.x - 1.1, y, left.y - 1.0), Vector3(left.x + 1.1, y + 2.95, left.y + 1.0), "")
		if free.call(right, 2.0):
			k.put("tank", Vector3(right.x, y, right.y), Vector3.BACK)
			p._box("", Vector3(right.x - 0.62, y, right.y - 0.62), Vector3(right.x + 0.62, y + 1.74, right.y + 0.62), "")
		var in_ := signf(r.get_center().x - right.x)
		var vent := right + Vector2(in_ * 2.6, 0.55)
		if free.call(vent, 1.6):
			k.put("vent", Vector3(vent.x, y, vent.y), Vector3.BACK)
			p._box("", Vector3(vent.x - 0.35, y, vent.y - 0.35), Vector3(vent.x + 0.35, y + 1.1, vent.y + 0.35), "")
		k.put("antenna" if n % 3 else "dish", Vector3(right.x - in_ * 1.1, y, right.y + 1.05), Vector3.BACK)
		k._show()


## The roof of the hangar: four bays like the teeth of a saw, light behind the glass. Its name over the door, and those of the warehouses.
static func _hangar(p: D36Port) -> void:
	var k := _new(p, 140)
	var r := D36Plan.HANGAR.grow(0.6)
	var y := D36Plan.HANGAR_HIGH + 0.5
	for i in 4:
		k.put("sawroof", Vector3(r.position.x + (i + 0.5) * r.size.x / 4, y, r.get_center().y), Vector3.BACK)
	p._box("", Vector3(r.position.x, y, r.position.y), Vector3(r.end.x, y + 2.4, r.end.y), "")
	var words: Array = Config.value("d37_port", "boards")
	var at := Vector3(D36Plan.HANGAR.position.x - 0.02, 8.5, D36Plan.HANGAR.get_center().y)
	k.put("board", at, Vector3.LEFT, Color(0.1, 0.13, 0.18), 1.7, 1.5)
	k._word(at + Vector3(-0.12, 0.47, 0), Vector3.LEFT, [words[0]])
	var n := 1
	for h: Array in D36Plan.HOUSES:
		var out := Vector3.RIGHT if h[2] == "east" else Vector3.LEFT
		var x: float = (h[0] as Rect2).end.x if h[2] == "east" else (h[0] as Rect2).position.x
		for e: Array in D36Plan.doors():
			if absf(e[0].x - x) < 0.1 and (h[0] as Rect2).grow(0.1).has_point(Vector2(e[0].x, e[0].z)):
				k.put("board", e[0] + UP * 3.3 + out * 0.02, out, Color(0.1, 0.13, 0.18), 1.0, 0.9)
				k._word(e[0] + UP * 3.58 + out * 0.14, out, [words[n]])
				break
		n += 1
	k._show()
