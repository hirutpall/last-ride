class_name D39Grade
extends RefCounted
## Colour grading for every area, as in a film ([d39_grade]): a table of colours the finished picture goes through (one look-up a point, also on a phone).
## Dark parts lean to one colour, light parts to another; contrast; colour, more where there is little of it. The marks and buttons are not touched.
##   look(environment, "palace")   street(environment, night 0..1)   Numbers: `looks`, one line per area.

const N := 24
const STEPS := 6.0      # so many tables between day and night

static var _made := {}
static var _tasks := {}      # key -> [task, {bytes}]: the tables of the night are worked out beside the game


static func on() -> bool:
	return Config.has_value("d39_grade", "enabled") and bool(Config.value("d39_grade", "enabled"))


static func look(e: Environment, place: String) -> void:
	if on() and e:
		e.adjustment_enabled = true
		e.adjustment_color_correction = table(place)


## The street, the yard and the rooftops go from day to night (D18Night).
static func street(e: Environment, night: float) -> void:
	if on() and e:
		if night == 0.0:
			for i in range(1, int(STEPS) + 1):
				_ask("street", "night", i / STEPS)
		e.adjustment_color_correction = table("street", "night", roundf(night * STEPS) / STEPS)


static func table(a: String, b := "", t := 0.0) -> ImageTexture3D:
	var key := _ask(a, b, t)
	if not _made.has(key):
		var job: Array = _tasks[key]
		WorkerThreadPool.wait_for_task_completion(job[0])
		_tasks.erase(key)
		var list: Array[Image] = []
		for bytes: PackedByteArray in job[1]["bytes"]:
			list.append(Image.create_from_data(N, N, false, Image.FORMAT_RGB8, bytes))
		var made := ImageTexture3D.new()
		made.create(Image.FORMAT_RGB8, N, N, N, false, list)
		_made[key] = made
	return _made[key]


static func _ask(a: String, b: String, t: float) -> String:
	var key := "%s %s %.3f" % [a, b, t]
	if not _made.has(key) and not _tasks.has(key):
		var looks: Dictionary = Config.value("d39_grade", "looks")
		var p: Array = looks[a]
		if b != "":
			p = range(p.size()).map(func(i: int) -> Variant: return lerp(p[i], looks[b][i], t))
		var into := {}
		var s: float = Config.value("d39_grade", "strength")
		_tasks[key] = [WorkerThreadPool.add_task(func() -> void: into["bytes"] = _make(p, s)), into]
	return key


## p: [colour of the dark parts, of the light parts (grey 0.5 = none), contrast, colour, light]
static func _make(p: Array, s: float) -> Array:
	var grey := func(c: Vector3) -> float: return c.dot(Vector3(0.299, 0.587, 0.114))
	var tint: Array = [p[0], p[1]].map(func(c: Color) -> Vector3:
		var v := Vector3(c.r, c.g, c.b)
		return v - Vector3.ONE * float(grey.call(v)))
	var k: float = float(p[2]) * s
	var more: float = 1.0 + (float(p[3]) - 1.0) * s
	var gamma := 1.0 / lerpf(1.0, float(p[4]), s)
	# The picture is looked up from edge to edge of the table: a value stands in the middle of its field, not at its edge.
	var at: Array = range(N).map(func(i: int) -> float: return 0.0 if i == 0 else 1.0 if i == N - 1 else (i + 0.5) / N)
	var list: Array = []
	for b in N:
		var data := PackedByteArray()
		data.resize(N * N * 3)
		for g in N:
			for r in N:
				var c := Vector3(at[r], at[g], at[b])
				c = Vector3(pow(c.x, gamma), pow(c.y, gamma), pow(c.z, gamma))
				c += k * (c * c * (Vector3.ONE * 3.0 - 2.0 * c) - c)
				var l: float = grey.call(c)
				var full: float = maxf(c.x, maxf(c.y, c.z)) - minf(c.x, minf(c.y, c.z))
				# (Deep blue glares at night: the suits, moonlight. It gets a little quieter.)
				var blue := clampf((c.z - maxf(c.x, c.y)) * 3.0, 0.0, 1.0)
				c = Vector3.ONE * l + (c - Vector3.ONE * l) * lerpf(1.0 + (more - 1.0) * 1.5, 1.0 + (more - 1.0) * 0.4, full) * (1.0 - 0.22 * s * blue)
				# (Black stays black, white stays white: the colours lie in between.)
				c += tint[0] * s * 4.0 * l * pow(1.0 - l, 2.0) + tint[1] * s * 4.0 * l * l * (1.0 - l)
				var i := (g * N + r) * 3
				for a in 3:
					data[i + a] = roundi(clampf(c[a], 0.0, 1.0) * 255.0)
		list.append(data)
	return list
