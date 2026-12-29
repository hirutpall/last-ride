class_name D36Walls
extends RefCounted
## Draft 36: the outside of the houses of the port, as in old harbours: tall windows with stone sills (one sees a room behind the glass), steel
## doors, balconies, bands of stone and pillars, bays for goods with a hoist, pipes, boxes of air conditioners. Called by D36Port._house_ and
## _hangar. A pane is ONE square: where on it a point lies stands in its colour, the rest is drawn by shaders/d36_town (kinds PANE and DOOR).
## Balconies and hoists are solid. Numbers: [d36_walls]; enabled = false = the plain squares as before.

const PANE := 0.02
const DOOR := 0.045
const SIZE := Vector2(1.3, 1.9)      # of a window; the shader knows it too
const H := D24Plan.H

static var _rng := RandomNumberGenerator.new()


static func on() -> bool:
	return D36Look.on() and Config.has_value("d36_walls", "enabled") and bool(Config.value("d36_walls", "enabled"))


static func w_(key: String) -> float:
	return float(Config.value("d36_walls", key))


## `at` = the middle of its lower edge, on the wall.
static func pane(b: D24Boxes, at: Vector3, out: Vector3, size: Vector2, kind: float, seed_: float) -> void:
	var u := Vector3.UP * size.y / 2
	var v := out.cross(Vector3.UP) * size.x / 2
	var m := at + u + out * 0.03
	b._face(m - u - v, m + u - v, m + u + v, m - u + v, out, Color.BLACK)
	var i := b._c.size() - 4
	b._c[i] = Color(0, 0, seed_, kind)
	b._c[i + 1] = Color(0, 1, seed_, kind)
	b._c[i + 2] = Color(1, 1, seed_, kind)
	b._c[i + 3] = Color(1, 0, seed_, kind)


## Below 0.5: somebody has light on.
static func _seed() -> float:
	return _rng.randf_range(0.02, 0.48) if _rng.randf() < w_("lit") else _rng.randf_range(0.52, 0.98)


static func door(p: D36Port, at: Vector3, out: Vector3) -> void:
	at += out * 0.13      # (before the stone at the foot of the wall)
	pane(p._out, at, out, Vector2(1.5, 2.3), DOOR, _rng.randf())
	var side := out.cross(Vector3.UP)
	for q: float in [-0.83, 0.83]:
		p._at("g3", at + side * q - out * 0.02, out, 0.24, 0.16, 2.46, "out", false)
	p._at("g3", at - out * 0.02 + Vector3.UP * 2.3, out, 0.24, 1.5, 0.16, "out", false)
	p._at("lamp", at + out * 0.12 + Vector3.UP * 2.5, out, 0.16, 0.5, 0.07, "out", false)


## All four sides of a house. `taken`: places on the ground where nothing may stand (doors, the ladder).
static func house(p: D36Port, mat: String, r: Rect2, high: float, taken: Array, tall: bool) -> void:
	_rng.seed = int(r.position.x * 31 + r.position.y * 7) + 36
	var floors := int(high / H + 0.01)
	for e: Array in p._sides(r):
		var mid: Vector3 = e[0]
		var out: Vector3 = e[1]
		var half: float = e[2]
		var side := out.cross(Vector3.UP)
		var n := maxi(2, int(half * 2 / w_("every")))
		var wide := half * 2 / n
		if not tall:
			p._at("g3", mid + out * 0.075, out, 0.15, half * 2 + 0.3, 0.55, "out", false)
		for l in range(1, floors + 1):      # a band of stone at every floor, a thicker one under the roof
			var last := l == floors
			p._at("g3", mid + out * (0.1 if last else 0.08) + Vector3.UP * (l * H - (0.34 if last else 0.1)), out, 0.2 if last else 0.16, half * 2 + 0.32, 0.34 if last else 0.18, "out", false)
		if mat == "w2" or tall:
			for k in n + 1:
				p._at(mat, mid + side * clampf(k * wide - half, 0.3 - half, half - 0.3) + out * 0.06, out, 0.12, 0.55, high - 0.3, "out", false)
		_pipe(p, mid + side * (half - 0.85), out, high)
		# The bay for goods: not where a door or the ladder is.
		var bay := -1
		if not tall and absf(out.z) > 0.5:
			for k: int in [n - 2, 1]:
				if k >= 0 and _free(mid + side * ((k + 0.5) * wide - half), taken, 2.8):
					bay = k
					break
		for k in n:
			var at := mid + side * ((k + 0.5) * wide - half)
			if k == bay:
				_bay(p, at, out, floors, high)
				continue
			for l in floors:
				var y := at + Vector3.UP * (l * H)
				if l == 0:
					if not tall and _free(at, taken, 1.9):
						if _rng.randf() < 0.7:
							_window(p, y + Vector3.UP * 1.5, out, true)
						else:
							p.blank.append([y, out])
				elif (k + l * (2 if tall else 0) + int(absf(mid.x))) % 3 == 1 and l < floors - (1 if tall else 0) and _free(at, taken, 1.6):
					_balcony(p, y, out, not tall)
				else:
					_window(p, y + Vector3.UP * 1.3, out, false)


static func _free(at: Vector3, taken: Array, far: float) -> bool:
	for t: Vector3 in taken:
		if Vector2(t.x - at.x, t.z - at.z).length() < far:
			return false
	return true


static func _window(p: D36Port, at: Vector3, out: Vector3, bars: bool) -> void:
	var side := out.cross(Vector3.UP)
	pane(p._out, at, out, SIZE, PANE, _seed())
	p._at("g3", at + out * 0.09 - Vector3.UP * 0.12, out, 0.2, 1.7, 0.12, "in", false)
	p._at("g3", at + out * 0.06 + Vector3.UP * 1.9, out, 0.12, 1.75, 0.24, "in", false)
	for q: float in [-0.71, 0.71]:
		p._at("g3", at + side * q + out * 0.05, out, 0.1, 0.12, 1.9, "in", false)
	if bars:
		for k in 5:
			p._at("iron", at + side * (k - 2) * 0.24 + out * 0.1, out, 0.025, 0.025, 1.9, "in", false)
		p._at("iron", at + out * 0.1 + Vector3.UP * 0.95, out, 0.03, 1.3, 0.04, "in", false)
	elif _rng.randf() < w_("coolers"):
		p._at("g3", at + side * 0.1 + out * 0.2 - Vector3.UP * 0.8, out, 0.32, 0.85, 0.58, "in", false)
		p._at("iron", at + side * -0.05 + out * 0.37 - Vector3.UP * 0.75, out, 0.02, 0.46, 0.46, "in", false)
		p._at("iron", at + side * 0.1 + out * 0.2 - Vector3.UP * 0.86, out, 0.36, 0.9, 0.05, "in", false)


static func _balcony(p: D36Port, at: Vector3, out: Vector3, hard: bool) -> void:
	var side := out.cross(Vector3.UP)
	var deep := 1.05
	var wide := 2.7
	pane(p._out, at + Vector3.UP * 0.12, out, Vector2(1.3, 2.3), PANE, _seed())
	p._at("g3", at + out * 0.06 + Vector3.UP * 2.42, out, 0.12, 1.75, 0.24, "in", false)
	p._at("g3", at + out * deep / 2 - Vector3.UP * 0.06, out, deep, wide, 0.16, "out", false)
	if hard:
		p._at("", at + out * deep / 2 - Vector3.UP * 0.06, out, deep, wide, 1.12, "", true)
	for q: float in [-1.0, 1.0]:
		p._at("g3", at + side * q * 0.95 + out * 0.3 - Vector3.UP * 0.34, out, 0.6, 0.16, 0.3, "in", false)      # what carries it
		p._at("iron", at + side * q * (wide / 2 - 0.04) + out * deep / 2 + Vector3.UP * 1.0, out, deep, 0.06, 0.06, "out", false)
		for k in 4:
			p._at("iron", at + side * q * (wide / 2 - 0.04) + out * (0.1 + k * 0.27) + Vector3.UP * 0.1, out, 0.03, 0.03, 0.9, "in", false)
	p._at("iron", at + out * (deep - 0.04) + Vector3.UP * 1.0, out, 0.06, wide, 0.06, "out", false)
	for k in 12:
		p._at("iron", at + side * (k - 5.5) * 0.23 + out * (deep - 0.04) + Vector3.UP * 0.1, out, 0.03, 0.03, 0.9, "in", false)
	if _rng.randf() < 0.35:      # washing over the rail
		var x := _rng.randf_range(-0.8, 0.5)
		for k in 2:
			p._at(["boxr", "g3", "boxb", "boxg"][_rng.randi() % 4], at + side * (x + k * 0.62) + out * (deep + 0.01) + Vector3.UP * (0.4 + 0.1 * k), out, 0.03, 0.5, 0.67 - 0.1 * k, "in", false)


## Shutters above each other, and a beam with a hoist over them.
static func _bay(p: D36Port, at: Vector3, out: Vector3, floors: int, high: float) -> void:
	var side := out.cross(Vector3.UP)
	for l in floors:
		var y := at + Vector3.UP * (l * H)
		var wide := 3.0 if l == 0 else 2.2
		var tall := 3.0 if l == 0 else 2.5
		p._at("hangar" if l == 0 else "wood", y + out * 0.1 + Vector3.UP * (0.0 if l == 0 else 0.15), out, 0.2, wide, tall, "out", false)
		for q: float in [-1.0, 1.0]:
			p._at("iron", y + side * q * (wide / 2 + 0.08) + out * 0.13, out, 0.26, 0.16, tall + 0.15, "out", false)
		p._at("g3", y + out * 0.13 + Vector3.UP * (tall + 0.15), out, 0.26, wide + 0.5, 0.26, "out", false)
		if l > 0:
			p._at("g3", y + out * 0.16, out, 0.32, wide + 0.3, 0.14, "out", false)
			for q: float in [-0.7, 0.0, 0.7]:
				p._at("iron", y + side * q + out * 0.2 + Vector3.UP * 0.15, out, 0.05, 0.07, tall, "in", false)
	p._at("iron", at + out * 0.75 + Vector3.UP * (high - 0.72), out, 1.5, 0.18, 0.28, "out", true)
	p._at("iron", at + out * 1.25 + Vector3.UP * (high - 1.05), out, 0.3, 0.26, 0.33, "out", false)
	p._at("iron", at + out * 1.25 + Vector3.UP * (high - 2.6), out, 0.03, 0.03, 1.6, "in", false)
	p._at("boxy", at + out * 1.25 + Vector3.UP * (high - 2.8), out, 0.14, 0.14, 0.22, "in", false)


static func _pipe(p: D36Port, at: Vector3, out: Vector3, high: float) -> void:
	p._out.cyl("iron", 0.07, high - 0.4, at + out * 0.25 + Vector3.UP * (high / 2 + 0.1), "y", 6)
	p._at("iron", at + out * 0.14 + Vector3.UP * (high - 0.55), out, 0.22, 0.34, 0.3, "out", false)
	for k in int(high / 2.2):
		p._at("iron", at + out * 0.08 + Vector3.UP * (1.2 + k * 2.2), out, 0.16, 0.22, 0.06, "in", false)


## A row of windows high up in the steel walls of the hangar, gutters and pipes.
static func hangar(p: D36Port, r: Rect2, high: float) -> void:
	_rng.seed = 361
	for e: Array in p._sides(r):
		var mid: Vector3 = e[0]
		var out: Vector3 = e[1]
		var half: float = e[2]
		var side := out.cross(Vector3.UP)
		var n := int(half * 2 / 2.6)
		for k in n:
			pane(p._out, mid + side * ((k + 0.5) * half * 2 / n - half) + Vector3.UP * 9.7, out, SIZE, PANE, _seed())
		p._at("iron", mid + out * 0.06 + Vector3.UP * 9.5, out, 0.14, half * 2 - 0.6, 0.16, "out", false)
		p._at("iron", mid + out * 0.06 + Vector3.UP * 11.64, out, 0.14, half * 2 - 0.6, 0.16, "out", false)
		p._at("iron", mid + out * 0.72 + Vector3.UP * (high + 0.1), out, 0.22, half * 2 + 1.4, 0.2, "out", false)
		for q: float in [-1.0, 1.0]:
			p._out.cyl("iron", 0.1, high, mid + side * q * (half - 0.5) + out * 0.14 + Vector3.UP * high / 2, "y", 6)
			p._at("g3", mid + side * q * (half - 0.5) + out * 0.1, out, 0.4, 0.5, 0.5, "out", false)
