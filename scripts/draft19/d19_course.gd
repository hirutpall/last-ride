class_name D19Course
extends Node3D
## Draft 19 parkour: the way over the rooftops, a part of D19Parkour: the
## buildings, the things to jump over and climb, the glass, the weapons.
## Places are (x, y, s): x = metres to the right, y = metres over the first
## roof (D19Highrise.TOP), s = metres from the front of the first building,
## always growing on the way. at() turns them into this node's frame.
##
## FLOORS  where one can stand; FEATURES  what happens where, in order of s:
##   over   something to get over: how = vault, hurdle, kong, stepon, dive, boxspin
##   block  one can only run round it
##   climb  a wall: up = hut, alley, tall, last (D19Runner makes the moves)
##   (a jump with pool = into the hotel's pool: D19Runner._dive_in)
##   drop   down from the hut
##   jump   to the next building (the JUMP button): clip, land = [y, s] (secs: his time in the air),
##          lanes = where he may jump off, edge = [this roof's, the next one's]

const HOLE := 3.7  # half the width of the hallway
const MID := Vector3(0, 0, 33.7)  # how far the building site to the high roof were moved for the alley
const END := Vector3(0, -53.0, 161.9)  # the last two roofs: for the shed and the edge too
const AFTER := Vector3(0, -41.5, 44.0)  # the narrow house: how far it was moved for the hotel
const DIG := 30.0  # so much lower the street is there (the ground sinks while he is in the second hallway)
const HALLS := [[171.7, 205.7], [264.6, 292.0]]  # indoors, from - to
const STRIP := [357.0, 387.9, -5.7, -4.8]  # he runs along the edge: from s, to s, between x
const ALLEY := [72.6, 103.0, 2.9]  # from s, to s, half its width
const FLOORS := [
	{"name": "first", "s0": 0.6, "s1": 21.5, "x0": -3.4, "x1": 11.3, "y": 0.0},
	{"name": "vents", "s0": 24.6, "s1": 68.0, "x0": -9.3, "x1": 9.3, "y": -1.6},
	{"name": "hut", "s0": 47.0, "s1": 51.0, "x0": -3.6, "x1": 3.6, "y": 1.4},
	{"name": "scaffold", "s0": 69.3, "s1": 72.6, "x0": -2.0, "x1": 2.0, "y": -4.4},
	{"name": "alley", "s0": 72.6, "s1": 102.6, "x0": -2.0, "x1": 2.0, "y": -7.6},
	{"name": "site", "s0": 103.0, "s1": 140.9, "x0": -10.0, "x1": 10.0, "y": -3.0},
	{"name": "plain", "s0": 144.3, "s1": 169.3, "x0": -10.0, "x1": 10.0, "y": -4.5},
	{"name": "hall", "s0": 171.7, "s1": 205.7, "x0": -3.2, "x1": 3.2, "y": -4.8},
	{"name": "low", "s0": 208.2, "s1": 233.1, "x0": -10.0, "x1": 10.0, "y": -9.0},
	{"name": "high", "s0": 235.2, "s1": 261.7, "x0": -11.0, "x1": 11.0, "y": 4.5},
	{"name": "hall2", "s0": 265.0, "s1": 292.0, "x0": -3.2, "x1": 3.2, "y": -3.2},
	{"name": "hotel", "s0": 318.5, "s1": 336.0, "x0": -5.6, "x1": 5.6, "y": -47.0, "rim": -13.4},
	{"name": "edge", "s0": 338.5, "s1": 389.0, "x0": -5.7, "x1": 5.5, "y": -48.5},
	{"name": "yard", "s0": 392.5, "s1": 435.9, "x0": -10.0, "x1": 10.0, "y": -50.0},
	{"name": "last", "s0": 437.9, "s1": 479.5, "x0": -21.2, "x1": 21.2, "y": -44.6},
]
## [s, y] of what breaks: window in, window out, the shed's roof, the window behind it, the floor under the shed.
const PANES := [Vector2(171.8, -3.0), Vector2(205.6, -3.0), Vector2(266.9, 3.86), Vector2(291.9, -1.4), Vector2(267.3, -0.2)]
const BEAMS := [-4.5, 0.0, 4.5]
const FEATURES := [
	{"k": "jump", "s": 20.2, "long": 1.5, "clip": "sideflip", "land": [-1.6, 25.9], "secs": 0.82, "slow": true, "lanes": [[2.8, 6.4]], "edge": [22.0, 24.6]},
	{"k": "over", "how": "vault", "s0": 33.0, "s1": 34.0, "x0": -2.4, "x1": 0.6, "h": 1.0, "y": -1.6},
	{"k": "over", "how": "vault", "s0": 35.6, "s1": 36.6, "x0": 3.4, "x1": 6.6, "h": 1.0, "y": -1.6},
	{"k": "over", "how": "dive", "s0": 41.0, "s1": 41.9, "x0": -9.6, "x1": 9.6, "h": 0.85, "y": -1.6},
	{"k": "climb", "up": "hut", "s0": 47.0, "s1": 51.0, "x0": -3.8, "x1": 3.8, "y": -1.6, "top": 1.4},
	{"k": "over", "how": "stepon", "s0": 48.4, "s1": 49.6, "x0": 5.2, "x1": 8.0, "h": 0.9, "y": -1.6},
	{"k": "drop", "s": 50.4, "y": 1.4, "clip": "fly", "land": [-1.6, 54.3], "roll": true},
	{"k": "jump", "s": 66.7, "clip": "leap", "land": [-4.4, 70.7], "lanes": [[-1.8, 1.8]], "edge": [68.0, 69.3]},
	{"k": "drop", "s": 72.2, "y": -4.4, "clip": "frontflip", "land": [-7.6, 75.6], "roll": true},
	# The alley: the first four seconds of the anime video.
	{"k": "over", "how": "boxspin", "s0": 85.4, "s1": 86.6, "x0": -3.2, "x1": 3.2, "h": 0.95, "y": -7.6},
	{"k": "climb", "up": "alley", "s0": 100.6, "s1": 102.9, "x0": -3.4, "x1": 3.4, "y": -7.6, "top": -3.0},
	{"k": "over", "how": "kong", "s0": 114.7, "s1": 115.7, "x0": -10.2, "x1": 10.2, "h": 0.9, "y": -3.0},
	{"k": "over", "how": "stepon", "s0": 123.7, "s1": 124.9, "x0": -6.4, "x1": -3.0, "h": 0.9, "y": -3.0},
	{"k": "over", "how": "vault", "s0": 124.7, "s1": 125.9, "x0": 2.6, "x1": 6.2, "h": 0.8, "y": -3.0},
	{"k": "jump", "s": 140.6, "clip": "splitkick", "land": [-4.5, 145.7], "slow": true, "roll": true, "lanes": [[-4.5, -4.5], [0.0, 0.0], [4.5, 4.5]], "edge": [141.0, 144.3], "beam": true},
	{"k": "over", "how": "stepon", "s0": 154.1, "s1": 155.2, "x0": -3.4, "x1": -0.4, "h": 0.9, "y": -4.5},
	{"k": "over", "how": "hurdle", "s0": 154.5, "s1": 154.9, "x0": 1.6, "x1": 7.6, "h": 0.5, "y": -4.5},
	{"k": "jump", "s": 168.3, "clip": "crash", "land": [-4.8, 173.0], "slow": true, "lanes": [[-2.4, 2.4]], "edge": [169.3, 171.7], "glass": 0},
	{"k": "block", "s0": 178.7, "s1": 196.7, "x0": 1.75, "x1": 3.6, "y": -4.8},
	{"k": "over", "how": "vault", "s0": 180.9, "s1": 181.8, "x0": -2.6, "x1": 0.6, "h": 0.8, "y": -4.8},
	{"k": "over", "how": "vault", "s0": 187.1, "s1": 187.7, "x0": -1.0, "x1": 0.2, "h": 0.75, "y": -4.8},
	{"k": "over", "how": "stepon", "s0": 192.9, "s1": 193.8, "x0": -2.9, "x1": 1.7, "h": 0.85, "y": -4.8},
	{"k": "jump", "s": 204.5, "clip": "crash", "land": [-9.0, 210.3], "secs": 0.88, "slow": true, "roll": true, "lanes": [[-2.4, 2.4]], "edge": [205.7, 208.2], "glass": 1},
	{"k": "over", "how": "dive", "s0": 220.1, "s1": 221.0, "x0": -10.2, "x1": 10.2, "h": 0.8, "y": -9.0},
	{"k": "jump", "s": 232.2, "clip": "tall", "land": [4.5, 235.8], "lanes": [[-7.0, 7.0]], "edge": [233.1, 235.2], "up": "tall"},
	{"k": "over", "how": "hurdle", "s0": 244.2, "s1": 245.3, "x0": -4.4, "x1": 4.4, "h": 0.55, "y": 4.5},
	# On to the shed, through its roof, two floors down, out of the window.
	{"k": "jump", "s": 260.6, "clip": "leap", "land": [3.9, 266.4], "secs": 0.72, "lanes": [[-2.4, 2.4]], "edge": [261.7, 264.0], "shed": true, "down": [-3.2, 268.6]},
	{"k": "over", "how": "vault", "s0": 278.6, "s1": 279.5, "x0": -3.6, "x1": 3.6, "h": 0.8, "y": -3.2},
	{"k": "jump", "s": 290.8, "clip": "crash", "land": [-47.2, 306.5], "secs": 2.75, "slow": true, "lanes": [[-2.4, 2.4]], "edge": [292.0, 297.0], "glass": 3, "pool": true},
	# The hotel: out of the pool, over the sun loungers, on to the narrow house.
	{"k": "over", "how": "hurdle", "s0": 324.4, "s1": 325.1, "x0": -5.9, "x1": 5.9, "h": 0.5, "y": -47.0},
	{"k": "jump", "s": 334.8, "clip": "spinkick", "land": [-48.5, 340.6], "roll": true, "lanes": [[-5.0, 5.0]], "edge": [336.0, 338.5]},
	{"k": "over", "how": "kong", "s0": 348.0, "s1": 348.9, "x0": -6.2, "x1": 6.2, "h": 0.85, "y": -48.5},
	# Along the edge (STRIP), then over the street corner.
	{"k": "over", "how": "hurdle", "s0": 370.0, "s1": 370.4, "x0": -6.2, "x1": -4.4, "h": 0.45, "y": -48.5},
	{"k": "jump", "s": 387.9, "clip": "gainer", "land": [-50.0, 394.4], "secs": 0.86, "slow": true, "roll": true, "lanes": [[-5.7, -4.8]], "edge": [389.0, 392.5]},
	{"k": "over", "how": "hurdle", "s0": 402.9, "s1": 403.3, "x0": -10.2, "x1": 10.2, "h": 0.5, "y": -50.0},
	{"k": "over", "how": "vault", "s0": 407.9, "s1": 408.9, "x0": -7.4, "x1": -2.6, "h": 1.0, "y": -50.0},
	{"k": "over", "how": "stepon", "s0": 408.5, "s1": 409.7, "x0": 1.0, "x1": 5.4, "h": 0.9, "y": -50.0},
	{"k": "over", "how": "kong", "s0": 414.5, "s1": 415.5, "x0": -10.2, "x1": 10.2, "h": 0.9, "y": -50.0},
	{"k": "over", "how": "dive", "s0": 423.9, "s1": 424.8, "x0": -10.2, "x1": 10.2, "h": 0.85, "y": -50.0},
	{"k": "jump", "s": 434.8, "clip": "last", "land": [-44.6, 438.5], "lanes": [[-7.5, 7.5]], "edge": [435.9, 437.9], "up": "last"},
]
## The tall wall: tops of its ledges (y), the wall is at s = TALL.
const TALL := 235.2
const LEDGES := [-6.75, -4.4, -4.0, -1.7, 2.15, 4.5]  # (the second and third are short pieces side by side)
const DEEP := 0.42  # how far a ledge stands out
const LAST := 437.9
const LAST_LEDGE := -47.3
const FINISH := 452.9
const DOOR := Vector3(-13.3, -44.6, 458.9)  # the last roof's stairs, opening to the right
## [x, s, 0 = stick, 1 = machete] on the last roof.
const WEAPONS := [[-4.6, 460.9, 1], [-2.7, 461.6, 0], [-0.7, 461.0, 1], [1.5, 461.7, 0], [3.4, 461.1, 1], [5.3, 461.6, 0]]

var highrise: D19Highrise
var glass := [[], [], [], [], []]  # what breaks (PANES), three pieces side by side
var weapons: Array[Node3D] = []
var _chips: Array[CPUParticles3D] = []
var _puffs: Array[CPUParticles3D] = []
var _bits: Array[CPUParticles3D] = []
var _mats := {}
var _lights: Array[OmniLight3D] = []
var moon: MeshInstance3D  # only while the camera looks back over the edge of the alley
var _shift := Vector3.ZERO
var _cars: MultiMeshInstance3D
var _drive := 0.0
var pool: D19Pool  # the hotel's roof
var _soft := D39Lamps.new()


## The same for the builders: buildings that were moved keep their old numbers.
func _at(p: Vector3) -> Vector3:
	return at(p + _shift)


static func at(p: Vector3) -> Vector3:
	return Vector3(p.x, D19Highrise.TOP + p.y, -p.z)


# --- questions ------------------------------------------------------------------------------------

static func floor_named(n: String) -> Dictionary:
	for f: Dictionary in FLOORS:
		if f.name == n:
			return f
	return {}


static func inside(s: float) -> bool:
	for h: Array in HALLS:
		if s > float(h[0]) - 0.7 and s < float(h[1]) + 0.3:
			return true
	return false


static func floor_of(p: Vector3) -> Dictionary:
	for f: Dictionary in FLOORS:
		if absf(float(f.y) - p.y) < 0.4 and p.z > float(f.s0) - 1.5 and p.z < float(f.s1) + 1.5:
			return f
	return {}


## The next jump at or after `s` ({} = none).
static func jump_after(s: float) -> Dictionary:
	for f: Dictionary in FEATURES:
		if f.k == "jump" and float(f.s) >= s - 0.6:
			return f
	return {}


static func lane(f: Dictionary, x: float) -> float:
	if not f.has("lanes"):
		return x
	var best := INF
	var out := x
	for l: Array in f.lanes:
		var to := clampf(x, l[0], l[1])
		if absf(to - x) < best:
			best = absf(to - x)
			out = to
	return out


# --- building it -------------------------------------------------------------------------------------

func build(h: D19Highrise) -> void:
	highrise = h
	_materials()
	var tree := get_tree()
	_houses()
	for part: Array in [[_vents, Vector3.ZERO], [_alley, Vector3.ZERO], [_site, MID], [_plain, MID], [_hall, MID], [_low, MID], [_tall, MID], [_shed, Vector3.ZERO], [_edge, AFTER], [_yard, END], [_last, END]]:
		await tree.process_frame
		var make: Callable = part[0]
		_shift = part[1]
		var s := D18Shapes.new()
		make.call(s)
		_show(s)
	await tree.process_frame
	_panes()
	_weapons()
	pool = D19Pool.new()
	add_child(pool)
	await pool.build(self)


func _materials() -> void:
	add_child(_soft)      # (here: the arena of the rooftop fight does not call `build`)
	var m := func(c: Color, rough := 0.85, metal := 0.0, glow := 0.0) -> StandardMaterial3D: return D18Shapes.material(c, rough, metal, glow)
	var brick := StandardMaterial3D.new()
	brick.albedo_color = Color(0.56, 0.27, 0.19)
	var deck := StandardMaterial3D.new()
	deck.albedo_color = Color(0.4, 0.4, 0.41)
	_mats = {"deck": D39Lamps.shine(D19Look.surface(deck, "plaster")), "deck2": D39Lamps.shine(m.call(Color(0.47, 0.44, 0.4))), "brick": D19Look.surface(brick, "brick"), "white": m.call(Color(0.8, 0.8, 0.78)), "joint": m.call(Color(0.45, 0.45, 0.45)),
			"hold": m.call(Color(0.86, 0.78, 0.52)), "trim": m.call(Color(0.68, 0.64, 0.57)), "dark": m.call(Color(0.05, 0.05, 0.06), 0.6), "steel": m.call(Color(0.5, 0.53, 0.56), 0.4, 0.5),
			"beam": m.call(Color(0.45, 0.09, 0.07), 0.55), "wood": m.call(Color(0.5, 0.35, 0.2)), "ply": m.call(Color(0.66, 0.49, 0.29)), "tank": m.call(Color(0.03, 0.03, 0.035), 0.4),
			"green": m.call(Color(0.3, 0.45, 0.38), 0.6), "yellow": m.call(Color(0.85, 0.62, 0.08), 0.6), "wall": m.call(Color(0.62, 0.6, 0.55)), "carpet": m.call(Color(0.16, 0.18, 0.23), 1.0),
			"desk": m.call(Color(0.62, 0.68, 0.74), 0.5), "frame": m.call(Color(0.1, 0.12, 0.15), 0.5), "pane": m.call(Color(0.1, 0.16, 0.22), 0.15), "door": m.call(Color(0.13, 0.32, 0.2), 0.5),
			"blade": m.call(Color(0.82, 0.86, 0.9), 0.25, 0.3, 0.12), "stick": m.call(Color(0.72, 0.5, 0.27), 0.7, 0.0, 0.06), "lit": m.call(Color(1, 0.86, 0.62), 0.5, 0.0, 2.4), "red": m.call(Color(1, 0.08, 0.05), 0.5, 0.0, 3.0), "clay": m.call(Color(0.3, 0.22, 0.17)), "red2": m.call(Color(0.4, 0.07, 0.05), 0.7), "redlit": m.call(Color(0.55, 0.08, 0.05), 0.6, 0.0, 0.25), "tin": m.call(Color(0.42, 0.45, 0.47), 0.45, 0.5), "tower": m.call(Color(0.3, 0.33, 0.38), 0.95),
			"road": m.call(Color(0.11, 0.11, 0.12), 0.8), "line": m.call(Color(0.8, 0.8, 0.75), 0.8, 0.0, 0.4), "pool": m.call(Color(0.42, 0.33, 0.2), 1.0, 0.0, 0.5), "beamlit": m.call(Color(0.5, 0.5, 0.42), 1.0, 0.0, 0.7), "tube": m.call(Color(0.8, 0.92, 1.0), 0.5, 0.0, 2.0)}


func _show(s: D18Shapes) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = s.mesh(_mats)
	mi.visibility_range_end = D19Detail.value("parkour_sight")
	add_child(mi)


## Windowed boxes from the street up to the roofs (d18_city.gdshader).
func _houses() -> void:
	var places := []
	var colors := []
	var top := D19Highrise.TOP
	var add := func(x0: float, x1: float, s0: float, s1: float, y0: float, y1: float, c: Color) -> void:
		places.append(Transform3D(Basis().scaled(Vector3(x1 - x0, y1 - y0, s1 - s0)), Vector3((x0 + x1) / 2.0, (y0 + y1) / 2.0, -(s0 + s1) / 2.0)))
		colors.append(c)
	var walls: Array = D19Parkour._c("walls")
	add.call(-10.0, 10.0, 24.6, 68.0, 0.0, top - 1.7, walls[0])
	add.call(-10.3, 10.3, 69.4, 102.9, 0.0, top - 7.75, walls[3])  # under the alley
	var m := MID.z
	add.call(-10.6, 10.6, 69.3 + m, 104.0 + m, 0.0, top - 3.1, walls[1])
	add.call(-10.6, 10.6, 110.6 + m, 135.6 + m, 0.0, top - 4.6, walls[2])
	add.call(-13.0, 13.0, 138.0 + m, 172.0 + m, 0.0, top - 4.9, walls[3])  # the one with the hallway
	add.call(-13.0, 13.0, 138.0 + m, 172.0 + m, top - 1.1, top + 10.0, Color(walls[3], 0.0))
	for e: float in [-1.0, 1.0]:
		add.call(minf(e * HOLE, e * 13.0), maxf(e * HOLE, e * 13.0), 138.0 + m, 172.0 + m, top - 4.9, top - 1.1, Color(walls[3], 0.0))
	add.call(-10.6, 10.6, 174.5 + m, 199.4 + m, 0.0, top - 9.1, walls[4])
	add.call(-11.6, 11.6, TALL, 228.0 + m, 0.0, top - 9.4, walls[5])
	add.call(-11.0, 11.0, 264.0, 292.0, -DIG, top - 3.3, walls[1])  # with the shed
	for e: float in [-1.0, 1.0]:
		add.call(minf(e * (HOLE + 0.06), e * 11.0), maxf(e * (HOLE + 0.06), e * 11.0), 264.0, 292.0, top - 3.3, top + 1.7, Color(walls[1], 0.0))
	add.call(-14.0, 14.0, 297.0, 336.0, -DIG, top - 52.6, walls[4])  # the hotel with the pool
	add.call(16.0, 30.0, 299.0, 340.0, -DIG, top - 14.0, walls[2])
	add.call(-6.1, 6.1, 338.5, 389.0, -DIG, top - 48.6, walls[2])  # the narrow one
	for h: Array in [[-38.0, -24.0, 302.0, 326.0, -6.0], [-36.0, -23.5, 330.0, 356.0, -1.0], [-40.0, -24.0, 360.0, 382.0, -9.0], [-37.0, -23.5, 386.0, 416.0, -3.0]]:  # across the street
		add.call(h[0], h[1], h[2], h[3], -DIG, h[4], walls[absi(int(h[4])) % 3])
	add.call(-10.6, 10.6, 230.6 + END.z, 274.0 + END.z, -DIG, top + 2.9 + END.y, walls[0])
	add.call(-22.0, 22.0, LAST, 318.0 + END.z, -DIG, top + 8.3 + END.y, walls[2])
	if D42Roofs.on():      # Draft 42: beside the way all round, under it only at the left and right
		var beside := [[], []]
		var under := [[], []]
		for i in places.size():
			var to: Array = beside if absf((places[i] as Transform3D).origin.x) > 20.0 else under
			to[0].append(places[i])
			to[1].append(colors[i])
		var d := D42Roofs.new()
		d.dress(under[0], under[1], 1, 0.5)
		d.dress(beside[0], beside[1])
		d.show_all(self)
		places = beside[0] + under[0]
		colors = beside[1] + under[1]
	highrise._boxes(places, colors, self)


## A roof: the deck, seams, low walls at both sides and (`ends`) front and back.
func _roof(s: D18Shapes, half: float, s0: float, s1: float, y: float, deck := "deck", low := 0.55, ends := [true, true]) -> void:
	var mid := (s0 + s1) / 2.0
	s.box(deck, Vector3(half * 2.0, 0.12, s1 - s0), _at(Vector3(0, y - 0.06, mid)))
	for k in int((s1 - s0) / 5.0):
		s.box("dark", Vector3(half * 2.0, 0.008, 0.035), _at(Vector3(0, y + 0.002, s0 + 2.5 + k * 5.0)))
	for e: float in [-1.0, 1.0]:
		s.box("wall", Vector3(0.24, low, s1 - s0), _at(Vector3(e * (half - 0.12), y + low / 2.0, mid)))
		s.box("trim", Vector3(0.36, 0.07, s1 - s0), _at(Vector3(e * (half - 0.12), y + low + 0.03, mid)))
	for i in 2:
		if ends[i]:
			var z := s0 + 0.12 if i == 0 else s1 - 0.12
			s.box("trim", Vector3(half * 2.0, 0.24, 0.24), _at(Vector3(0, y + 0.12, z)))
	s.box("trim", Vector3(half * 2.0 + 0.4, 0.3, s1 - s0 + 0.4), _at(Vector3(0, y - 0.35, mid)))


func _lamp(s: D18Shapes, p: Vector3) -> void:
	s.cyl("steel", 0.035, 2.6, _at(p + Vector3(0, 1.3, 0)), "y", 6)
	s.box("dark", Vector3(0.5, 0.07, 0.2), _at(p + Vector3(-signf(p.x) * 0.2, 2.6, 0)))
	s.box("lit", Vector3(0.4, 0.03, 0.14), _at(p + Vector3(-signf(p.x) * 0.2, 2.55, 0)))
	if D19Detail.value("parkour_lamps") > 0.5:
		var l := OmniLight3D.new()
		l.light_color = Color(1, 0.86, 0.62)
		l.light_energy = D19Parkour._f("lamp_light")
		l.omni_range = 9.0
		l.position = _at(p + Vector3(-signf(p.x) * 0.6, 2.4, 0))
		l.distance_fade_enabled = true
		l.distance_fade_begin = 35.0
		l.distance_fade_length = 12.0
		_soft.soft(l, true)
		add_child(l)
		_lights.append(l)


## An air conditioner: a box with a round fan towards the runner.
func _ac(s: D18Shapes, x0: float, x1: float, s0: float, s1: float, y: float, h: float, mat := "white") -> void:
	var c := Vector3((x0 + x1) / 2.0, y + h / 2.0, (s0 + s1) / 2.0)
	s.box(mat, Vector3(x1 - x0, h - 0.08, s1 - s0), _at(c + Vector3(0, 0.02, 0)))
	s.box("dark", Vector3(x1 - x0 - 0.2, 0.1, s1 - s0 - 0.2), _at(Vector3(c.x, y + 0.04, c.z)))
	s.box("steel", Vector3(x1 - x0 + 0.05, 0.05, s1 - s0 + 0.05), _at(Vector3(c.x, y + h - 0.02, c.z)))
	var n := maxi(int((x1 - x0) / 1.3), 1)
	for i in n:
		var x := x0 + (i + 0.5) * (x1 - x0) / n
		s.cyl("dark", h * 0.34, 0.03, _at(Vector3(x, y + h * 0.52, s0 - 0.005)), "z", 18)
		s.cyl("steel", h * 0.09, 0.05, _at(Vector3(x, y + h * 0.52, s0 - 0.01)), "z", 10)
		for b in 2:
			s.box("steel", Vector3(h * 0.66, 0.02, 0.03), _at(Vector3(x, y + h * 0.52, s0 - 0.02)), Basis(Vector3.BACK, PI / 4.0 + b * PI / 2.0))


## The row of white blocks (Reference 1) for the handspring.
func _blocks(s: D18Shapes, s0: float, s1: float, y: float, h: float, half: float) -> void:
	s.box("white", Vector3(half * 2.0, h, s1 - s0), _at(Vector3(0, y + h / 2.0, (s0 + s1) / 2.0)))
	for k in int(half * 2.0 / 1.6):
		s.box("joint", Vector3(0.03, h + 0.01, s1 - s0 + 0.01), _at(Vector3(-half + 0.8 + k * 1.6, y + h / 2.0, (s0 + s1) / 2.0)))


func _pallets(s: D18Shapes, x0: float, x1: float, s0: float, s1: float, y: float, h: float) -> void:
	var n := int(h / 0.15)
	for k in n:
		var top := y + (k + 1) * h / n
		for i in 4:
			var d := (s1 - s0) / 4.0
			s.box("ply" if k % 2 else "wood", Vector3(x1 - x0, 0.03, d * 0.82), _at(Vector3((x0 + x1) / 2.0, top - 0.015, s0 + d * (i + 0.5))))
		for e in 3:
			s.box("wood", Vector3(0.1, h / n - 0.03, s1 - s0), _at(Vector3(lerpf(x0 + 0.06, x1 - 0.06, e / 2.0), top - 0.03 - (h / n - 0.03) / 2.0, (s0 + s1) / 2.0)))


func _tank(s: D18Shapes, p: Vector3) -> void:
	for c in 4:
		s.box("steel", Vector3(0.1, 1.2, 0.1), _at(p + Vector3(-0.7 if c % 2 else 0.7, 0.6, -0.7 if c < 2 else 0.7)))
	s.box("deck", Vector3(1.9, 0.12, 1.9), _at(p + Vector3.UP * 1.25))
	s.cyl("tank", 0.95, 1.7, _at(p + Vector3.UP * 2.15), "y", 18)
	s.cyl("tank", 0.95, 0.35, _at(p + Vector3.UP * 3.17), "y", 18, 0.3)


func _mast(s: D18Shapes, p: Vector3, h: float) -> void:
	s.cyl("steel", 0.05, h, _at(p + Vector3.UP * h / 2.0), "y", 6)
	s.box("steel", Vector3(1.4, 0.04, 0.04), _at(p + Vector3.UP * h * 0.8))
	s.ball("red", 0.13, _at(p + Vector3.UP * h), 8)


## The second roof: air conditioners, a row of vents, the brick hut.
func _vents(s: D18Shapes) -> void:
	var y := -1.6
	_roof(s, 10.0, 24.6, 68.0, y)
	_ac(s, -2.4, 0.6, 33.0, 34.0, y, 1.0)
	_ac(s, 3.4, 6.6, 35.6, 36.6, y, 1.0, "green")
	for k in 12:
		_ac(s, -9.6 + k * 1.6, -9.6 + k * 1.6 + 1.5, 41.0 + 0.1 * (k % 2), 41.8 + 0.1 * (k % 2), y, 0.85)
	s.box("brick", Vector3(7.2, 2.85, 4.0), _at(Vector3(0, y + 1.42, 49.0)))
	s.box("hold", Vector3(7.6, 0.16, 4.4), _at(Vector3(0, 1.32, 49.0)))
	s.box("dark", Vector3(0.9, 0.5, 0.05), _at(Vector3(2.4, y + 1.9, 46.98)))
	s.box("lit", Vector3(0.5, 0.1, 0.1), _at(Vector3(-2.6, y + 2.2, 46.95)))
	_ac(s, 5.2, 8.0, 48.4, 49.6, y, 0.9, "green")
	_tank(s, Vector3(-7.6, y, 56.0))
	_mast(s, Vector3(8.6, y, 57.0), 5.0)
	s.cyl("steel", 0.06, 38.0, _at(Vector3(-9.5, y + 0.2, 46.0)), "z", 6)
	for p: Vector3 in [Vector3(-9.5, y, 30.0), Vector3(9.5, y, 43.5), Vector3(-9.5, y, 60.0)]:
		_lamp(s, p)


## The building site: blocks, pallets, columns, red beams that stick out, a crane.
func _site(s: D18Shapes) -> void:
	var y := -3.0
	_roof(s, 10.6, 69.3, 104.0, y, "deck2", 0.3)
	_blocks(s, 81.0, 82.0, y, 0.9, 10.3)
	_pallets(s, -6.4, -3.0, 90.0, 91.2, y, 0.9)
	_pallets(s, 2.6, 6.2, 91.0, 92.2, y, 0.8)
	for z: float in [77.0, 87.0, 97.0]:
		for e: float in [-1.0, 1.0]:
			s.box("deck", Vector3(0.6, 3.4, 0.6), _at(Vector3(e * 9.6, y + 1.7, z)))
			for c in 4:
				s.cyl("beam", 0.02, 0.9, _at(Vector3(e * 9.6 + (0.18 if c % 2 else -0.18), y + 3.8, z + (0.18 if c < 2 else -0.18))), "y", 5)
	for x: float in BEAMS:  # an I beam: he runs out on it
		for h: float in [0.02, 0.26]:
			s.box("beam", Vector3(0.5, 0.045, 9.4), _at(Vector3(x, y + h, 102.6)))
		s.box("beam", Vector3(0.06, 0.24, 9.4), _at(Vector3(x, y + 0.14, 102.6)))
		s.box("ply", Vector3(0.9, 0.04, 1.6), _at(Vector3(x, y + 0.13, 97.3)), Basis(Vector3.RIGHT, 0.17))
		s.box("yellow", Vector3(0.52, 0.05, 0.3), _at(Vector3(x, y + 0.27, 107.1)))
	for p: Vector3 in [Vector3(-1.6, y + 0.02, 76.0), Vector3(6.4, y + 0.02, 86.0), Vector3(-7.4, y + 0.02, 94.0), Vector3(2.2, y + 0.02, 99.0)]:
		s.box("ply", Vector3(2.4, 0.04, 1.2), _at(p), Basis(Vector3.UP, p.z))
	# The crane beside it: a lattice mast and its arm over the gap.
	for c in 4:
		s.box("yellow", Vector3(0.14, 66.0, 0.14), _at(Vector3(17.0 + (0.8 if c % 2 else -0.8), -15.0, 109.0 + (0.8 if c < 2 else -0.8))))
	for k in 22:
		s.box("yellow", Vector3(2.2, 0.08, 0.08), _at(Vector3(17.0, -20.0 + k * 1.7, 108.2)), Basis(Vector3.BACK, 0.75 if k % 2 else -0.75))
	for h: float in [13.0, 14.4]:
		s.box("yellow", Vector3(46.0, 0.13, 0.13), _at(Vector3(4.0, h, 109.0)))
	for k in 30:
		s.box("yellow", Vector3(2.05, 0.07, 0.07), _at(Vector3(-18.0 + k * 1.5, 13.7, 109.0)), Basis(Vector3.BACK, 0.75 if k % 2 else -0.75))
	s.box("dark", Vector3(0.04, 7.0, 0.04), _at(Vector3(-12.0, 9.5, 109.0)))
	s.box("yellow", Vector3(0.5, 0.7, 0.5), _at(Vector3(-12.0, 6.0, 109.0)))
	s.ball("red", 0.2, _at(Vector3(17.0, 18.0, 109.0)), 8)
	for p: Vector3 in [Vector3(9.9, y, 79.0), Vector3(-9.9, y, 85.0), Vector3(9.9, y, 95.0)]:
		_lamp(s, p)


func _plain(s: D18Shapes) -> void:
	var y := -4.5
	_roof(s, 10.6, 110.6, 135.6, y, "deck", 0.55, [true, false])
	_ac(s, -3.4, -0.4, 120.4, 121.5, y, 0.9, "green")
	s.cyl("steel", 0.16, 6.0, _at(Vector3(4.6, y + 0.32, 121.0)), "x", 12)
	for x: float in [2.2, 4.6, 7.0]:
		s.box("deck2", Vector3(0.3, 0.32, 0.5), _at(Vector3(x, y + 0.16, 121.0)))
	_tank(s, Vector3(-8.0, y, 127.0))
	_mast(s, Vector3(8.8, y, 129.0), 4.5)
	s.box("yellow", Vector3(6.0, 0.02, 0.35), _at(Vector3(0, y + 0.012, 135.2)))
	for p: Vector3 in [Vector3(10.0, y, 117.0), Vector3(-10.0, y, 131.0)]:
		_lamp(s, p)


## Through the building: window, desks, cubicles, cupboards, window.
func _hall(s: D18Shapes) -> void:
	var y := -4.8
	var mid := 155.0
	s.box("carpet", Vector3(HOLE * 2.0, 0.1, 34.0), _at(Vector3(0, y - 0.05, mid)))
	s.box("wall", Vector3(HOLE * 2.0, 0.1, 34.0), _at(Vector3(0, y + 3.65, mid)))
	for e: float in [-1.0, 1.0]:
		s.box("wall", Vector3(0.1, 3.7, 34.0), _at(Vector3(e * (HOLE - 0.05), y + 1.85, mid)))
		s.box("frame", Vector3(0.12, 0.14, 34.0), _at(Vector3(e * (HOLE - 0.09), y + 0.07, mid)))
	for k in 6:
		s.box("tube", Vector3(0.16, 0.05, 1.8), _at(Vector3(-0.9, y + 3.57, 142.0 + k * 5.4)))
	for z: float in [138.1, 171.9]:  # both window frames, standing out from the wall
		for x: float in [-3.65, -1.22, 1.22, 3.65]:
			s.box("frame", Vector3(0.1, 3.7, 0.26), _at(Vector3(x, y + 1.85, z)))
		s.box("frame", Vector3(7.4, 0.14, 0.26), _at(Vector3(0, y + 3.6, z)))
	for z: float in [137.9, 172.1]:
		s.box("trim", Vector3(8.2, 0.35, 0.5), _at(Vector3(0, y + 3.95, z)))
		s.box("trim", Vector3(8.2, 0.2, 0.4), _at(Vector3(0, y - 0.12, z)))
	var desk := func(x0: float, x1: float, z0: float, z1: float, h: float) -> void:
		var c := Vector3((x0 + x1) / 2.0, 0, (z0 + z1) / 2.0)
		s.box("desk", Vector3(x1 - x0, 0.06, z1 - z0), _at(Vector3(c.x, y + h - 0.03, c.z)))
		for x: float in [x0 + 0.3, x1 - 0.3]:
			s.box("desk", Vector3(0.5, h - 0.06, z1 - z0 - 0.1), _at(Vector3(x, y + (h - 0.06) / 2.0, c.z)))
			for d in 3:
				s.box("frame", Vector3(0.4, 0.015, 0.02), _at(Vector3(x, y + 0.2 + d * 0.22, z0 + 0.04)))
	desk.call(-2.6, 0.6, 147.2, 148.1, 0.8)
	s.box("frame", Vector3(0.5, 0.34, 0.04), _at(Vector3(-2.1, y + 1.05, 147.8)))
	for c: Vector3 in [Vector3(-0.4, y, 153.7), Vector3(2.4, y, 151.0), Vector3(2.5, y, 157.0)]:  # chairs
		s.cyl("frame", 0.03, 0.4, _at(c + Vector3(0, 0.25, 0)), "y", 6)
		s.box("frame", Vector3(0.6, 0.05, 0.08), _at(c + Vector3(0, 0.07, 0)))
		s.box("frame", Vector3(0.08, 0.05, 0.6), _at(c + Vector3(0, 0.07, 0)))
		s.box("carpet", Vector3(0.5, 0.09, 0.5), _at(c + Vector3(0, 0.48, 0)))
		s.box("carpet", Vector3(0.46, 0.5, 0.08), _at(c + Vector3(0, 0.8, 0.24)))
	for k in 4:  # cubicles on the right
		s.box("desk", Vector3(1.9, 1.7, 0.08), _at(Vector3(2.7, y + 0.85, 145.0 + k * 6.0)))
		if k < 3:
			s.box("ply", Vector3(0.7, 0.05, 3.0), _at(Vector3(3.25, y + 0.75, 147.5 + k * 6.0)))
			s.box("tube", Vector3(0.03, 0.34, 0.5), _at(Vector3(3.3, y + 1.05, 147.5 + k * 6.0)))
	s.box("desk", Vector3(4.6, 0.85, 0.9), _at(Vector3(-0.6, y + 0.425, 159.65)))
	for k in 5:
		s.box("frame", Vector3(0.03, 0.8, 0.02), _at(Vector3(-2.9 + 0.46 + k * 0.92, y + 0.43, 159.19)))
	if D19Detail.value("parkour_lamps") > 0.5:
		for z: float in [146.0, 164.0]:
			var l := OmniLight3D.new()
			l.light_color = Color(0.8, 0.92, 1.0)
			l.light_energy = D19Parkour._f("lamp_light")
			l.omni_range = 11.0
			l.position = _at(Vector3(-0.9, y + 3.0, z))
			l.distance_fade_enabled = true
			l.distance_fade_begin = 40.0
			_soft.soft(l)
			add_child(l)


func _low(s: D18Shapes) -> void:
	var y := -9.0
	_roof(s, 10.6, 174.5, 199.4, y, "deck2", 0.55, [true, false])
	for k in 13:
		_ac(s, -10.2 + k * 1.58, -10.2 + k * 1.58 + 1.48, 186.4, 187.2, y, 0.8, "white" if k % 3 else "green")
	_tank(s, Vector3(8.0, y, 192.0))
	s.box("yellow", Vector3(14.0, 0.02, 0.35), _at(Vector3(0, y + 0.012, 199.0)))
	for p: Vector3 in [Vector3(-10.0, y, 180.0), Vector3(10.0, y, 189.0)]:
		_lamp(s, p)


## The wall with the ledges, windows, pipes and air conditioners to climb.
func _tall(s: D18Shapes) -> void:
	var y0 := -9.5
	s.box("brick", Vector3(23.2, 14.0, 26.5), _at(Vector3(0, y0 + 7.0 - 0.1, (201.5 + 228.0) / 2.0)))
	var front := func(size: Vector3, x: float, y: float, mat: String) -> void:
		s.box(mat, size, _at(Vector3(x, y, 201.5 - size.z / 2.0)))
	for i in [0, 3, 4]:
		front.call(Vector3(22.6, 0.22, DEEP), 0.0, LEDGES[i] - 0.11, "hold")
		front.call(Vector3(22.6, 0.12, DEEP * 0.6), 0.0, float(LEDGES[i]) - 0.28, "trim")
	for k in range(-2, 3):  # short pieces: from one he leaps sideways to the next
		front.call(Vector3(2.4, 0.22, DEEP), k * 5.0, float(LEDGES[1]) - 0.11, "hold")
		for e: float in [-2.5, 2.5]:
			if k == 2 or e < 0.0:
				front.call(Vector3(1.5, 0.22, DEEP), k * 5.0 + e, float(LEDGES[2]) - 0.11, "hold")
	for k in range(-2, 3):
		var x := k * 5.0
		for w: Array in [[-8.9, 1.5], [-6.6, 1.5], [-3.7, 1.5], [-1.5, 2.6], [2.3, 1.35]]:  # windows between the ledges
			var h: float = w[1]
			front.call(Vector3(1.7, h, 0.05), x, float(w[0]) + 0.25 + h / 2.0, "pane")
			for b: float in [-0.85, 0.0, 0.85]:
				front.call(Vector3(0.07, h, 0.1), x + b, float(w[0]) + 0.25 + h / 2.0, "white")
			for b in 3:
				front.call(Vector3(1.75, 0.06, 0.1), x, float(w[0]) + 0.25 + b * h / 2.0, "white")
		if k % 2 == 0:  # an air conditioner under a window
			front.call(Vector3(0.95, 0.6, 0.4), x, -0.4 + 1.9, "white")
			s.cyl("dark", 0.2, 0.03, _at(Vector3(x, 1.5, 201.5 - 0.42)), "z", 14)
	for k in range(-3, 3):  # the drain pipes: up from the third ledge to the fourth
		for x: float in [k * 5.0 + 2.5]:
			if absf(x) < 11.3:
				s.cyl("steel", 0.06, 13.4, _at(Vector3(x, -2.3, 201.5 - 0.1)), "y", 8)
				for h in 8:
					s.box("steel", Vector3(0.2, 0.06, 0.18), _at(Vector3(x, -8.2 + h * 1.6, 201.5 - 0.09)))
	front.call(Vector3(23.6, 0.3, 0.3), 0.0, 4.35, "hold")
	_roof(s, 11.6, 201.5 + 0.05, 228.0, 4.5, "deck", 0.55, [false, true])
	s.box("pane", Vector3(8.8, 0.45, 1.1), _at(Vector3(0, 4.72, 211.05)))  # a skylight
	s.box("frame", Vector3(8.9, 0.06, 1.2), _at(Vector3(0, 5.0, 211.05)))
	for k in 8:
		s.box("frame", Vector3(0.06, 0.5, 1.14), _at(Vector3(-4.2 + k * 1.2, 4.75, 211.05)))
	_tank(s, Vector3(-9.0, 4.5, 218.0))
	_tank(s, Vector3(-9.0, 4.5, 221.0))
	_mast(s, Vector3(9.6, 4.5, 214.0), 6.0)
	for p: Vector3 in [Vector3(11.0, 4.5, 206.0), Vector3(-11.0, 4.5, 224.0)]:
		_lamp(s, p)
	for x: float in [-7.0, 0.0, 7.0]:  # lamps over the climb
		front.call(Vector3(0.5, 0.1, 0.35), x, 4.05, "lit")
	if D19Detail.value("parkour_lamps") > 0.5:
		for x: float in [-6.0, 6.0]:
			var l := OmniLight3D.new()
			l.light_color = Color(1, 0.86, 0.62)
			l.light_energy = D19Parkour._f("lamp_light") * 1.3
			l.omni_range = 13.0
			l.position = _at(Vector3(x, 0.0, 201.5 - 3.0))
			l.distance_fade_enabled = true
			l.distance_fade_begin = 40.0
			_soft.soft(l)
			add_child(l)


## The roof full of obstacles.
func _yard(s: D18Shapes) -> void:
	var y := 3.0
	_roof(s, 10.6, 230.6, 274.0, y, "deck2", 0.55, [true, false])
	for z: float in [241.1, 241.32]:
		s.cyl("steel", 0.09, 20.4, _at(Vector3(0, y + 0.36, z)), "x", 10)
	for k in 7:
		s.box("deck", Vector3(0.25, 0.3, 0.6), _at(Vector3(-9.0 + k * 3.0, y + 0.15, 241.2)))
	_ac(s, -7.4, -2.6, 246.0, 247.0, y, 1.0)
	_pallets(s, 1.0, 5.4, 246.6, 247.8, y, 0.9)
	_blocks(s, 252.6, 253.6, y, 0.9, 10.3)
	for k in 13:
		_ac(s, -10.2 + k * 1.58, -10.2 + k * 1.58 + 1.48, 262.0, 262.8, y, 0.85, "green" if k % 4 == 1 else "white")
	_tank(s, Vector3(8.3, y, 257.5))
	_mast(s, Vector3(-9.0, y, 266.0), 5.0)
	s.box("yellow", Vector3(15.0, 0.02, 0.35), _at(Vector3(0, y + 0.012, 273.6)))
	for p: Vector3 in [Vector3(-10.0, y, 238.0), Vector3(10.0, y, 250.0), Vector3(-10.0, y, 259.0), Vector3(10.0, y, 270.0)]:
		_lamp(s, p)


## The last roof: large and empty in the middle, room for the fight.
func _last(s: D18Shapes) -> void:
	var y := 8.4
	s.box("brick", Vector3(44.0, 6.4, 0.3), _at(Vector3(0, y - 3.4, 276.0 + 0.14)))
	s.box("hold", Vector3(20.0, 0.22, DEEP), _at(Vector3(0, 5.7 - 0.11, 276.0 - DEEP / 2.0)))
	s.box("hold", Vector3(44.2, 0.3, 0.3), _at(Vector3(0, y - 0.15, 276.0 - 0.15)))
	_roof(s, 22.0, 276.0, 318.0, y, "deck", 1.05, [false, false])
	s.box("wall", Vector3(44.0, 1.05, 0.24), _at(Vector3(0, y + 0.525, 317.88)))
	s.box("trim", Vector3(44.0, 0.1, 0.4), _at(Vector3(0, y + 1.08, 317.88)))
	for x in range(-4, 5):
		s.box("dark", Vector3(0.035, 0.008, 42.0), _at(Vector3(x * 5.0, y + 0.002, 297.0)))
	for x: float in [-7.0, 0.0, 7.0]:  # lamps on the wall he climbs
		s.box("lit", Vector3(0.6, 0.12, 0.3), _at(Vector3(x, y - 0.5, 276.0 - 0.15)))
	if D19Detail.value("parkour_lamps") > 0.5:
		var l := OmniLight3D.new()
		l.light_color = Color(1, 0.86, 0.62)
		l.light_energy = D19Parkour._f("lamp_light") * 1.3
		l.omni_range = 14.0
		l.position = _at(Vector3(0, y - 0.6, 276.0 - 3.5))
		l.distance_fade_enabled = true
		l.distance_fade_begin = 45.0
		_soft.soft(l)
		add_child(l)
	# The stair house: a dark open door to the right.
	s.box("brick", Vector3(4.0, 3.0, 5.0), _at(Vector3(-13.3 - 2.4, y + 1.5, 297.0)))
	s.box("trim", Vector3(4.4, 0.18, 5.4), _at(Vector3(-13.3 - 2.4, y + 3.05, 297.0)))
	s.box("tank", Vector3(0.05, 2.2, 1.3), _at(Vector3(-13.3 - 0.39, y + 1.1, 297.0)))
	s.box("door", Vector3(1.15, 2.15, 0.07), _at(Vector3(-13.3 + 0.2, y + 1.1, 297.0 - 0.68)))
	s.box("lit", Vector3(0.14, 0.14, 0.7), _at(Vector3(-13.3 - 0.3, y + 2.55, 297.0)))
	for t: Vector3 in [Vector3(17.5, y, 283.0), Vector3(17.5, y, 286.5), Vector3(-18.0, y, 311.0)]:
		_tank(s, t)
	for k in 5:
		_ac(s, 14.0 + k * 1.3, 15.2 + k * 1.3, 312.5, 313.4, y, 0.9)
	_pallets(s, -10.5, -8.0, 306.0, 307.2, y, 0.9)
	_pallets(s, 9.0, 11.4, 300.0, 301.3, y, 0.6)
	_mast(s, Vector3(19.5, y, 306.0), 7.0)
	for e: float in [-1.0, 1.0]:
		s.ball("red", 0.14, _at(Vector3(e * 21.8, y + 1.25, 317.8)), 8)
		for z: float in [281.0, 300.0, 314.0]:
			_lamp(s, Vector3(e * 21.0, y, z))
	for x: float in [-7.0, 7.0]:
		_lamp(s, Vector3(x, y, 317.4))


## Video "anime", the first four seconds: a dark, narrow alley between two houses:
## a scaffold to jump down on, crates, a slanting beam with a ladder, at its end a
## shop front with an awning and a sign, a small window, the edge of the next roof.
func _alley(s: D18Shapes) -> void:
	var y := -7.6
	var half := float(ALLEY[2])
	var mid := 86.15
	s.box("deck", Vector3(half * 2.0, 0.12, 33.8), _at(Vector3(0, y - 0.06, mid)))
	for k in 9:
		s.box("dark", Vector3(half * 2.0, 0.008, 0.05), _at(Vector3(0, y + 0.004, 72.0 + k * 3.6)))
	for e: float in [-1.0, 1.0]:  # the houses beside it
		s.box("clay" if e < 0.0 else "deck2", Vector3(7.4, 9.6, 33.9), _at(Vector3(e * (half + 3.7), y + 4.7, mid)))
		s.box("trim", Vector3(7.8, 0.22, 34.2), _at(Vector3(e * (half + 3.7), y + 9.6, mid)))
		s.box("dark", Vector3(0.12, 0.3, 33.8), _at(Vector3(e * (half - 0.05), y + 0.15, mid)))
		for k in 4:  # posts, wires and small windows
			s.box("wood", Vector3(0.16, 9.4, 0.2), _at(Vector3(e * (half - 0.06), y + 4.7, 76.0 + k * 6.4)))
			s.cyl("dark", 0.025, 6.4, _at(Vector3(e * (half - 0.08), y + 4.4 + 0.5 * (k % 2), 78.0 + k * 6.4)), "z", 5)
			if k % 2 == (0 if e < 0.0 else 1):
				s.box("pane", Vector3(0.06, 0.9, 1.3), _at(Vector3(e * (half - 0.02), y + 3.3, 79.0 + k * 6.4)))
				for h: float in [2.8, 3.3, 3.8]:
					s.box("trim", Vector3(0.1, 0.07, 1.45), _at(Vector3(e * (half - 0.03), y + h, 79.0 + k * 6.4)))
	# The scaffold he lands on.
	s.box("ply", Vector3(half * 2.0, 0.08, 3.4), _at(Vector3(0, -4.44, 70.95)))
	for x: float in [-2.7, 0.0, 2.7]:
		for z: float in [69.4, 72.5]:
			s.cyl("steel", 0.045, 5.0, _at(Vector3(x, y + 2.2, z)), "y", 6)
		s.cyl("steel", 0.035, 4.4, _at(Vector3(x, y + 1.6, 70.95)), "z", 6)
	s.cyl("steel", 0.035, half * 2.0, _at(Vector3(0, y + 1.6, 72.5)), "x", 6)
	# Crates over the whole width: he goes over them on one hand.
	for k in 4:
		var x := -2.18 + k * 1.45
		s.box("wood" if k % 2 else "ply", Vector3(1.38, 0.95, 1.2), _at(Vector3(x, y + 0.475, 86.0)))
		for h: float in [0.08, 0.86]:
			s.box("trim", Vector3(1.42, 0.09, 1.24), _at(Vector3(x, y + h, 86.0)))
	# The slanting beam he tucks away under, a ladder beside it.
	s.box("wood", Vector3(6.6, 0.26, 0.26), _at(Vector3(0, y + 3.05, 88.6)), Basis(Vector3.BACK, 0.42))
	for x: float in [2.42, 2.82]:
		s.box("wood", Vector3(0.07, 6.0, 0.07), _at(Vector3(x, y + 2.95, 90.0)), Basis(Vector3.RIGHT, 0.14))
	for h in 13:
		s.box("wood", Vector3(0.4, 0.05, 0.05), _at(Vector3(2.62, y + 0.4 + h * 0.42, 90.38 - (0.4 + h * 0.42) * 0.14)), Basis())
	# Barrels, bins, a cart.
	for p: Vector3 in [Vector3(2.62, y, 80.0), Vector3(2.62, y, 80.9), Vector3(-2.62, y, 92.4)]:
		s.cyl("tank", 0.32, 0.95, _at(p + Vector3.UP * 0.475), "y", 14)
		s.cyl("steel", 0.33, 0.04, _at(p + Vector3.UP * 0.7), "y", 14)
	# The end: a wall one goes up over the awning of a shop.
	s.box("wall", Vector3(half * 2.0, 4.9, 0.3), _at(Vector3(0, y + 2.3, 103.1)))
	s.box("hold", Vector3(half * 2.0 + 0.4, 0.26, 0.42), _at(Vector3(0, -3.13, 103.0)))
	s.box("red2", Vector3(half * 2.0, 0.12, 0.95), _at(Vector3(0, y + 2.44, 102.55)))
	for k in 9:
		s.box("dark" if k % 2 else "red2", Vector3(half * 2.0 / 9.0, 0.24, 0.03), _at(Vector3(-half + (k + 0.5) * half * 2.0 / 9.0, y + 2.28, 102.07)))
	s.box("dark", Vector3(2.5, 0.5, 0.08), _at(Vector3(0.7, y + 2.02, 102.6)))
	for k in 5:  # the letters of the sign
		s.box("yellow", Vector3(0.24, 0.26, 0.02), _at(Vector3(-0.25 + k * 0.47, y + 2.02, 102.54)))
	s.box("redlit", Vector3(1.2, 1.7, 0.05), _at(Vector3(0.7, y + 0.85, 102.98)))
	s.box("dark", Vector3(0.05, 1.7, 0.07), _at(Vector3(0.7, y + 0.85, 102.96)))
	for x: float in [-1.45, 2.1]:
		s.ball("lit", 0.14, _at(Vector3(x, y + 1.95, 102.4)), 10)
	s.box("pane", Vector3(1.0, 0.55, 0.05), _at(Vector3(1.2, y + 3.5, 102.98)))
	s.box("trim", Vector3(1.25, 0.09, 0.2), _at(Vector3(1.2, y + 3.83, 102.95)))
	s.box("trim", Vector3(1.25, 0.09, 0.2), _at(Vector3(1.2, y + 3.17, 102.95)))
	if D19Detail.value("parkour_lamps") > 0.5:
		for l: Array in [[Vector3(0.6, y + 1.9, 101.2), Color(1, 0.62, 0.4), 8.0], [Vector3(-1.6, y + 3.6, 84.0), Color(0.75, 0.82, 1.0), 9.0]]:
			_light(l[0], l[1], l[2], 1.3)
	# The moon he rolls past, only there while the camera looks back (see `moon`).
	var ball := SphereMesh.new()
	ball.radius = 5.4
	ball.height = 10.8
	ball.radial_segments = 32
	ball.rings = 16
	ball.material = D18Shapes.material(Color(0.78, 0.95, 1.0), 1.0, 0.0, 2.6)
	moon = MeshInstance3D.new()
	moon.mesh = ball
	moon.position = _at(Vector3(-9.0, 13.5, 10.0))
	moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	moon.visible = false
	add_child(moon)


func _light(p: Vector3, c: Color, wide: float, power := 1.0) -> void:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = D19Parkour._f("lamp_light") * power
	l.omni_range = wide
	l.position = _at(p)
	l.distance_fade_enabled = true
	l.distance_fade_begin = 40.0
	_soft.soft(l)
	add_child(l)


## A shed on a roof. It does not hold: through its roof and the floor below it (their
## boards: _panes) two floors down into a hallway, and out of the window at its end.
func _shed(s: D18Shapes) -> void:
	var y := -3.2
	var deck := 1.8
	for e: float in [-1.0, 1.0]:  # the roof round it
		s.box("deck", Vector3(7.3, 0.12, 28.0), _at(Vector3(e * (HOLE + 3.65), deck - 0.06, 278.0)))
		s.box("wall", Vector3(0.24, 0.55, 28.0), _at(Vector3(e * 10.9, deck + 0.27, 278.0)))
		s.box("tin", Vector3(0.1, 2.0, 4.4), _at(Vector3(e * 3.72, deck + 1.0, 266.9)))
		for z: float in [264.8, 269.0]:
			s.box("wood", Vector3(0.14, 2.1, 0.14), _at(Vector3(e * 3.65, deck + 1.05, z)))
		s.box("clay", Vector3(0.12, 5.2, 7.0), _at(Vector3(e * HOLE, y + 2.4, 267.6)))
		s.box("wall", Vector3(0.1, 3.7, 21.2), _at(Vector3(e * (HOLE - 0.05), y + 1.85, 281.4)))
		s.box("frame", Vector3(0.12, 0.14, 27.2), _at(Vector3(e * (HOLE - 0.09), y + 0.07, 278.4)))
		s.box("wood", Vector3(0.7, 0.14, 4.4), _at(Vector3(e * 3.45, -0.2, 267.4)))  # what is left of the floor
	s.box("deck", Vector3(HOLE * 2.0, 1.4, 21.5), _at(Vector3(0, 1.16, 281.2)))
	s.box("clay", Vector3(HOLE * 2.0, 5.2, 0.12), _at(Vector3(0, y + 2.4, 264.3)))
	s.box("tin", Vector3(7.4, 0.9, 0.08), _at(Vector3(0, deck + 1.55, 269.1)))
	for z: float in [264.75, 269.05]:
		s.box("wood", Vector3(7.7, 0.12, 0.12), _at(Vector3(0, deck + 2.0, z)))
	for k in 5:  # broken ends of the boards
		s.box("ply", Vector3(0.24, 0.05, 0.8), _at(Vector3(-2.9 + k * 1.45, -0.2, 269.6)), Basis(Vector3.RIGHT, 0.25 - 0.1 * (k % 3)))
	s.box("carpet", Vector3(HOLE * 2.0, 0.1, 27.7), _at(Vector3(0, y - 0.05, 278.15)))
	s.box("wall", Vector3(HOLE * 2.0, 0.1, 21.4), _at(Vector3(0, y + 3.65, 281.3)))
	for k in 4:
		s.box("tube", Vector3(0.16, 0.05, 1.8), _at(Vector3(0.8, y + 3.57, 273.5 + k * 5.2)))
		for e: float in [-1.0, 1.0]:  # doors along it
			s.box("door", Vector3(0.06, 2.2, 1.1), _at(Vector3(e * (HOLE - 0.11), y + 1.1, 275.4 + k * 4.4)))
			s.box("trim", Vector3(0.05, 2.35, 1.3), _at(Vector3(e * (HOLE - 0.1), y + 1.17, 275.4 + k * 4.4)))
	s.box("desk", Vector3(7.0, 0.74, 0.8), _at(Vector3(0, y + 0.37, 279.05)))
	s.box("ply", Vector3(7.2, 0.07, 0.92), _at(Vector3(0, y + 0.77, 279.05)))
	for p: Vector3 in [Vector3(-2.8, y, 284.0), Vector3(3.0, y, 286.0)]:
		s.box("wood", Vector3(0.6, 0.6, 0.6), _at(p + Vector3.UP * 0.3), Basis(Vector3.UP, 0.4))
	for x: float in [-3.65, -1.22, 1.22, 3.65]:
		s.box("frame", Vector3(0.1, 3.7, 0.26), _at(Vector3(x, y + 1.85, 291.9)))
	s.box("frame", Vector3(7.4, 0.14, 0.26), _at(Vector3(0, y + 3.6, 291.9)))
	s.box("trim", Vector3(8.2, 0.35, 0.5), _at(Vector3(0, y + 3.95, 292.1)))
	s.box("trim", Vector3(8.2, 0.2, 0.4), _at(Vector3(0, y - 0.12, 292.1)))
	if D19Detail.value("parkour_lamps") > 0.5:
		_light(Vector3(0.8, y + 3.0, 274.0), Color(1.0, 0.9, 0.72), 11.0)
		_light(Vector3(0.8, y + 3.0, 286.0), Color(1.0, 0.9, 0.72), 11.0)
		_light(Vector3(6.5, deck + 2.6, 264.8), Color(1, 0.86, 0.62), 10.0, 1.2)


## The narrow house: a tall block leaves only its edge to run on, 41 m over the street.
func _edge(s: D18Shapes) -> void:
	var y := -7.0
	s.box("deck2", Vector3(12.2, 0.12, 50.5), _at(Vector3(0, y - 0.06, 319.75)))
	s.box("trim", Vector3(12.6, 0.3, 50.9), _at(Vector3(0, y - 0.3, 319.75)))
	s.box("wall", Vector3(0.24, 0.55, 50.5), _at(Vector3(5.98, y + 0.27, 319.75)))
	s.box("wall", Vector3(0.24, 0.55, 17.0), _at(Vector3(-5.98, y + 0.27, 303.0)))
	s.box("yellow", Vector3(0.14, 0.02, 33.0), _at(Vector3(-6.0, y + 0.012, 328.4)))
	_blocks(s, 304.0, 304.9, y, 0.85, 5.8)
	s.box("tower", Vector3(9.9, 4.4, 30.4), _at(Vector3(0.9, y + 2.2, 328.4)))  # the block
	s.box("trim", Vector3(10.2, 0.2, 30.7), _at(Vector3(0.9, y + 4.45, 328.4)))
	for k in 9:
		s.box("lit" if k % 4 == 1 else "pane", Vector3(0.05, 1.5, 2.0), _at(Vector3(-4.06, y + 2.3, 315.2 + k * 3.3)))
		s.box("trim", Vector3(0.12, 4.4, 0.22), _at(Vector3(-4.05, y + 2.2, 313.5 + k * 3.3)))
	s.box("dark", Vector3(4.0, 0.9, 3.0), _at(Vector3(1.5, y + 4.95, 322.0)))
	s.cyl("steel", 0.14, 1.6, _at(Vector3(-5.2, y + 0.3, 326.2)), "x", 10)
	s.box("yellow", Vector3(1.6, 0.02, 0.35), _at(Vector3(-5.2, y + 0.012, 344.6)))
	_lamp(s, Vector3(5.6, y, 299.0))
	_lamp(s, Vector3(-5.8, y, 311.0))
	if D19Detail.value("parkour_lamps") > 0.5:
		_light(Vector3(-6.4, y + 3.4, 322.0), Color(1, 0.86, 0.62), 9.0)
		_light(Vector3(-6.4, y + 3.4, 335.0), Color(1, 0.86, 0.62), 9.0)
	# Far below: the street, its lamps, the cars.
	var g := -47.8 - DIG - AFTER.y
	s.box("road", Vector3(13.0, 0.1, 150.0), _at(Vector3(-14.5, g, 367.5)))
	for e: float in [-1.0, 1.0]:
		s.box("trim", Vector3(1.6, 0.2, 150.0), _at(Vector3(-14.5 + e * 7.2, g + 0.05, 367.5)))
	for k in 24:
		s.box("line", Vector3(0.2, 0.02, 3.0), _at(Vector3(-14.5, g + 0.07, 295.0 + k * 6.2)))
	for k in 10:
		var x := -21.6 if k % 2 else -7.4
		s.cyl("steel", 0.09, 8.0, _at(Vector3(x, g + 4.0, 300.0 + k * 15.0)), "y", 5)
		s.box("lit", Vector3(1.8, 0.16, 0.5), _at(Vector3(x + (0.9 if k % 2 else -0.9), g + 8.0, 300.0 + k * 15.0)))
		s.cyl("pool", 3.2, 0.02, _at(Vector3(x + (2.0 if k % 2 else -2.0), g + 0.1, 300.0 + k * 15.0)), "y", 20)
	_make_cars(g)


## Little cars down in the street: one mesh for all, moved in _process.
func _make_cars(g: float) -> void:
	var s := D18Shapes.new()
	s.box("tower", Vector3(1.8, 0.7, 4.2), Vector3(0, 0.65, 0))
	s.box("pane", Vector3(1.6, 0.6, 2.2), Vector3(0, 1.25, 0.2))
	s.box("tube", Vector3(1.5, 0.18, 0.08), Vector3(0, 0.75, -2.12))
	s.box("beamlit", Vector3(2.0, 0.02, 5.0), Vector3(0, 0.13, -4.8))
	s.box("red", Vector3(1.5, 0.16, 0.08), Vector3(0, 0.8, 2.12))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = s.mesh(_mats)
	mm.instance_count = 14
	_cars = MultiMeshInstance3D.new()
	_cars.multimesh = mm
	_cars.position = _at(Vector3(-14.5, g, 367.5))
	_cars.custom_aabb = AABB(Vector3(-8, -1, -80), Vector3(16, 5, 160))
	_cars.visibility_range_end = 150.0
	_cars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_cars)


func _process(delta: float) -> void:
	if _cars == null or not is_visible_in_tree():
		return
	_drive += delta
	for i in _cars.multimesh.instance_count:
		var way := 1.0 if i % 2 else -1.0
		var z := fposmod(i * 23.7 + _drive * (9.0 + i % 3), 150.0) - 75.0
		_cars.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, PI if way > 0.0 else 0.0), Vector3(-way * (2.0 + 2.4 * float(i % 3 == 0)), 0, z * way)))


func _panes() -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.55, 0.78, 0.92, 0.3)
	m.roughness = 0.05
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.emission_enabled = true
	m.emission = Color(0.25, 0.4, 0.5)
	m.emission_energy_multiplier = 0.25
	var box := BoxMesh.new()
	box.size = Vector3(2.35, 3.45, 0.03)
	box.material = m
	var tin := BoxMesh.new()
	tin.size = Vector3(2.4, 0.07, 4.3)
	tin.material = _mats.tin
	var boards := BoxMesh.new()
	boards.size = Vector3(2.4, 0.12, 4.4)
	boards.material = _mats.ply
	for w in PANES.size():
		for i in 3:
			var p := MeshInstance3D.new()
			p.mesh = [box, box, tin, box, boards][w]
			p.position = at(Vector3((i - 1) * 2.44, PANES[w].y, PANES[w].x))
			if w != 2 and w != 4:
				p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(p)
			(glass[w] as Array).append(p)
	for k in 4:  # splinters of wood and tin
		var b := _burst(maxi(int(D19Detail.value("parkour_glass") * 0.7), 1), 1.6, Vector3(1.1, 0.1, 1.6), Vector3(0, 1, -0.3), 70.0, 1.5, 5.5)
		var chip := BoxMesh.new()
		chip.size = Vector3(0.12, 0.03, 0.55)
		chip.material = _mats.tin if k % 2 else _mats.ply
		b.mesh = chip
		_chips.append(b)
	for k in 6:
		var b := _burst(maxi(int(D19Detail.value("parkour_dust")), 1), 0.7, Vector3(0.25, 0.02, 0.25), Vector3(0, 0.5, -0.4), 80.0, 0.6, 2.4)
		b.gravity = Vector3(0, -0.6, 0)
		b.damping_min = 1.5
		b.damping_max = 3.0
		b.scale_amount_min = 0.5
		b.scale_amount_max = 1.6
		var puff := QuadMesh.new()
		puff.size = Vector2(0.55, 0.55)
		var dm := StandardMaterial3D.new()
		dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		dm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		dm.vertex_color_use_as_albedo = true
		var g := GradientTexture2D.new()
		g.fill = GradientTexture2D.FILL_RADIAL
		g.fill_from = Vector2(0.5, 0.5)
		g.fill_to = Vector2(0.5, 0.0)
		g.width = 32
		g.height = 32
		g.gradient = Gradient.new()
		g.gradient.colors = PackedColorArray([Color(0.6, 0.6, 0.62, 0.3), Color(0.6, 0.6, 0.62, 0.0)])
		dm.albedo_texture = g
		puff.material = dm
		b.mesh = puff
		var fade := Gradient.new()
		fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
		b.color_ramp = fade
		_puffs.append(b)
	for k in 3:
		var b := CPUParticles3D.new()
		b.amount = maxi(int(D19Detail.value("parkour_glass")), 1)
		b.one_shot = true
		b.emitting = false
		b.explosiveness = 0.97
		b.lifetime = 1.5
		b.local_coords = false
		b.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		b.emission_box_extents = Vector3(1.1, 1.5, 0.05)
		b.direction = Vector3(0, 0.15, -1)
		b.spread = 40.0
		b.initial_velocity_min = 2.0
		b.initial_velocity_max = 8.0
		b.angular_velocity_min = -500.0
		b.angular_velocity_max = 500.0
		b.particle_flag_rotate_y = true
		b.scale_amount_min = 0.35
		b.scale_amount_max = 1.5
		var sm := PrismMesh.new()
		sm.size = Vector3(0.17, 0.22, 0.012)
		var gm := m.duplicate() as StandardMaterial3D
		gm.albedo_color = Color(0.75, 0.92, 1.0, 0.75)
		gm.emission_energy_multiplier = 0.8
		sm.material = gm
		b.mesh = sm
		add_child(b)
		_bits.append(b)


func _burst(count: int, life: float, room: Vector3, way: Vector3, wide: float, slow: float, fast: float) -> CPUParticles3D:
	var b := CPUParticles3D.new()
	b.amount = count
	b.one_shot = true
	b.emitting = false
	b.explosiveness = 0.95
	b.lifetime = life
	b.local_coords = false
	b.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	b.emission_box_extents = room
	b.direction = way
	b.spread = wide
	b.initial_velocity_min = slow
	b.initial_velocity_max = fast
	b.angular_velocity_min = -400.0
	b.angular_velocity_max = 400.0
	b.particle_flag_rotate_y = true
	add_child(b)
	return b


## Dust where he comes down, `size` 0..1.
func puff(p: Vector3, size: float) -> void:
	if D19Detail.value("parkour_dust") < 1.0:
		return
	var b: CPUParticles3D = _puffs.pop_front()
	_puffs.append(b)
	b.position = at(p + Vector3(0, 0.06, 0))
	b.scale_amount_max = lerpf(0.8, 2.4, size)
	b.initial_velocity_max = lerpf(1.2, 4.0, size)
	b.restart()


## Someone goes through window `w` at `x`: true if the pane was still whole.
func smash(w: int, x: float) -> bool:
	var i := clampi(roundi(x / 2.44) + 1, 0, 2)
	var pane: MeshInstance3D = glass[w][i]
	if not pane.visible:
		return false
	pane.visible = false
	if w in [2, 4]:
		for c in 2:
			var chips: CPUParticles3D = _chips.pop_front()
			_chips.append(chips)
			chips.position = pane.position
			chips.restart()
		return true
	var b: CPUParticles3D = _bits.pop_front()
	_bits.append(b)
	b.position = pane.position
	b.restart()
	return true


# --- sticks and machetes ---------------------------------------------------------------------------

func _weapons() -> void:
	for w: Array in WEAPONS:
		var n := Node3D.new()
		var s := D18Shapes.new()
		if w[2] == 0:
			s.cyl("stick", 0.03, 1.1, Vector3(0, 0, -0.35), "z", 8)
			s.cyl("dark", 0.027, 0.2, Vector3(0, 0, 0.03), "z", 8)
		else:
			s.box("wood", Vector3(0.035, 0.045, 0.16), Vector3.ZERO)
			s.box("blade", Vector3(0.012, 0.095, 0.55), Vector3(0, 0.01, -0.33))
			s.box("blade", Vector3(0.012, 0.07, 0.14), Vector3(0, 0.035, -0.62), Basis(Vector3.RIGHT, -0.25))
		var mi := MeshInstance3D.new()
		mi.mesh = s.mesh(_mats)
		n.add_child(mi)
		add_child(n)
		weapons.append(n)
	lay_weapons()


func lay_weapons() -> void:
	for i in weapons.size():
		var n := weapons[i]
		if n.get_parent() != self:
			n.reparent(self, false)
		n.transform = Transform3D(Basis(Vector3.UP, 0.7 * i) * Basis(Vector3.BACK, PI / 2.0), at(Vector3(WEAPONS[i][0], DOOR.y + 0.03, WEAPONS[i][1])))


## Into his right hand.
func hand_over(i: int, r: D4Rig) -> void:
	var n := weapons[i]
	var hand: BoneAttachment3D = r.joints["r_wrist"]
	n.reparent(hand, false)
	var wrist := r._rest("RightHand")
	var dir := (wrist - r._rest("RightForeArm")).normalized()
	var rest := r.skeleton.get_bone_global_rest(r.skeleton.find_bone(hand.bone_name))
	n.transform = rest.affine_inverse() * Transform3D(Basis(Vector3.UP, PI), wrist + dir * 0.07)


func reset() -> void:
	if pool:
		pool.reset()
	for w: Array in glass:
		for p: MeshInstance3D in w:
			p.visible = true
	lay_weapons()
