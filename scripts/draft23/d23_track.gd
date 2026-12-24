class_name D23Track
extends RefCounted
## Draft 23: the way of a runner through many steps on one clock (seconds since the start of the run). It is built
## piece by piece (run, over, jump, up_wall ...), marks remember moments; slice() gives D23Film the "path" and
## "clips" of one step. Friends run on the same track a little later (lag) and beside it (lane), so nobody
## jumps from one place to another between two steps and everybody does every vault.

const RUN := "pk/sprint"
const OVER := 0.87   # over a thing a little slower than the run, as [d19_parkour] over_speed

var t := 0.0
var at := Vector3.ZERO
var path: Array = []
var clips: Array = []
var marks := {}
var events: Array = []   # [t, kind, power, place]: blows, steps; D23Escape makes sounds, dust and shakes of them
var speed := 9.4
var reach := 2.1
var rig: D4Rig   # who shows where the hands are (D23Moves10.hands)


func _init(from: Vector3, hands := 2.1, who: D4Rig = null) -> void:
	rig = who
	at = from
	reach = hands
	path.append([0.0, from, 0.0, 0.0, 0.0, 0.0])


func mark(named: String) -> void:
	marks[named] = t


func event(kind: String, power := 1.0, after := 0.0) -> void:
	events.append([t + after, kind, power, at])


## To `to` in `secs`, with a clip that fits into it (`fit` 0: at its own speed `pace`). arc: height of the jump.
func go(to: Vector3, secs: float, clip := "", arc := 0.0, fit := -1.0, pace := 1.0, pitch := 0.0, roll := 0.0, yaw := 0.0) -> void:
	path[-1][3] = arc
	if clip != "":
		play(clip, secs if fit < 0.0 else fit, pace)
	t += secs
	at = to
	path.append([t, to, yaw, 0.0, roll, pitch])


func play(clip: String, fit := 0.0, pace := 1.0) -> void:
	if not clips.is_empty() and clips[-1][1] == clip and clip == RUN and is_equal_approx(clips[-1][3], pace):
		return
	clips.append([t, clip, fit, pace])


## Somewhere else from now on (a cut hides it).
func jump_to(to: Vector3) -> void:
	at = to
	path.append([t, to, 0.0, 0.0, 0.0, 0.0])


func run(z: float, x := INF) -> void:
	var to := Vector3(at.x if x == INF else x, at.y, z)
	go(to, maxf(at.distance_to(to), 0.001) / speed, RUN, 0.0, 0.0, speed / 5.6)


func wait(secs: float, clip := "") -> void:
	go(at, secs, clip, 0.0, 0.0)


func roll(far := 3.7) -> void:
	event("roll")
	go(at + Vector3(0, 0, -far), 0.48 * far / 3.7, "pk/roll")


## Over a thing from side to side of the corridor: its middle, height and depth (as D19Runner._over).
func over(how: String, z: float, h: float, deep := 0.9) -> void:
	var tail := deep / 2 + float({"vault": 1.35, "hurdle": 1.5, "kong": 1.9, "boxspin": 0.0, "slide": 1.75}[how])
	if how == "boxspin":
		run(z + 2.05)
		event("whoosh")
		event("hand", 0.45, 0.2)
		var from := t
		for k: Array in D23Jailer._spin(t, 0.98, Vector3(at.x, at.y, z)):
			path.append([k[0], k[1], 0.0, 0.0, 0.0, 0.0])
		play("pk/boxspin", 0.95)
		t = from + 0.98
		at = path[-1][1]
		event("land", 0.9, -0.12)
		return
	run(z + tail * 0.42 / 0.58)
	var secs := tail / 0.58 / (speed * OVER)
	event("whoosh")
	if how == "slide":  # over it on his hip: off, down on it, along it, off its edge
		event("off", 0.6)
		event("slide", 1.0, secs * 0.36)
		event("land", 1.1, secs * 0.9)
		go(Vector3(at.x, at.y, z - tail), secs, "pk/slide", maxf(h - 0.38, 0.3))
		return
	event("hand", 0.55, secs * 0.36)
	event("land", 0.7, secs * 0.88)
	go(Vector3(at.x, at.y, z - tail), secs, "pk/" + how, maxf(h - (0.4 if how == "kong" else 0.58), 0.3))


## A jump in `secs`; grav: how steep, 16 = as on the rooftops.
func leap(to: Vector3, secs: float, clip := "pk/leap", grav := 16.0) -> void:
	event("off", 0.5)
	go(to, secs, clip, grav * secs * secs / 8.0)


func _pull(edge: Vector3, secs := 0.6) -> void:
	event("grunt")
	play("pk/mantle", secs)
	go(Vector3(edge.x, edge.y - 0.45, edge.z + 0.46), secs * 0.62)
	go(edge + Vector3(0, 0, -0.45), secs * 0.38)


func hang(edge: Vector3) -> Vector3:
	return edge + Vector3(0, -reach, 0.3)


## Two steps up a wall, hands on its edge, over it.
func up_wall(edge: Vector3) -> void:
	run(edge.z + 1.15, edge.x)
	event("kick", 0.6, 0.1)
	event("kick", 0.5, 0.27)
	var h := hang(edge)
	play("pk/wallrun", 0.5)
	go(Vector3(h.x, lerpf(at.y, h.y, 0.6), h.z + 0.24), 0.3)
	go(h + Vector3(0, 0.1, 0), 0.2)
	event("catch", 0.8)
	go(hang(edge), 0.16, "pk/grab")
	_pull(edge)


## From wall to wall up a shaft (walls at x = +-wide) and over the edge ahead.
func up_shaft(edge: Vector3, wide: float, first: float, each: float, hops: int, z: float) -> void:
	var x := wide - 0.68
	go(Vector3(-x, first, z), 0.36, "pk/towall", 0.25)
	event("kick", 0.6)
	var side := -1.0
	for i in hops:
		side = -side
		go(Vector3(x * side, first + each * (i + 1), z), 0.42, "pk/wallwall" + ("" if side > 0.0 else "_r"), 0.25)
		event("kick", 0.55)
		event("whoosh")
	var h := hang(Vector3(side * 0.7, edge.y, edge.z))
	go(h + Vector3(0, 0.12, 0), 0.34, "pk/toedge" + ("" if side < 0.0 else "_r"), 0.12)
	event("catch", 0.8)
	go(h, 0.16, "pk/grab")
	_pull(Vector3(side * 0.7, edge.y, edge.z))


## From ledge to ledge up a house wall.
func hop(edge: Vector3, secs := 0.62) -> void:
	event("whoosh")
	event("catch", 0.6, secs * 0.86)
	go(hang(edge), secs, "pk/ledgeleap", 0.1)


# --- the ten moves of the video (D23Moves10) ----------------------------------------------------------------------------------

## The weight of a landing: down into his knees and out of it into the run.
func sink(far := 1.6, secs := 0.3) -> void:
	go(at + Vector3(0, 0, -far), secs, "ten/sink")


## A clip of the library "ten" in `secs` to `to`. holds: [[from, to (0 .. 1), where both hands are], ...]: there the
## body hangs on its hands; between them (and before and after) it flies: straight on, up and down as gravity has it.
func grip(clip: String, secs: float, to: Vector3, holds: Array) -> void:
	var from := t
	var keys: Array = []
	var last := [0.0, at]
	for h: Array in holds + [[1.0, 1.0, null]]:
		var first: Vector3 = to if h[2] == null else (h[2] as Vector3) - D23Moves10.hands(rig, "ten/" + clip, h[0])
		var gap := (float(h[0]) - float(last[0])) * secs
		var parts := maxi(ceili(gap / 0.04), 1)
		if gap > 0.001:
			for j in parts:
				var w := (j + 1.0) / parts
				keys.append([from + (float(last[0]) + (float(h[0]) - float(last[0])) * w) * secs, (last[1] as Vector3).lerp(first, w) + Vector3(0, 4.9 * gap * gap * w * (1.0 - w), 0)])
		if h[2] == null:
			break
		parts = maxi(ceili((float(h[1]) - float(h[0])) * secs / 0.025), 1)
		for j in parts:
			var u := lerpf(h[0], h[1], (j + 1.0) / parts)
			keys.append([from + u * secs, (h[2] as Vector3) - D23Moves10.hands(rig, "ten/" + clip, u)])
		last = [h[1], keys[-1][1]]
	path[-1][3] = 0.0
	play("ten/" + clip, secs)
	for k: Array in keys:
		path.append([k[0], k[1], 0.0, 0.0, 0.0, 0.0])
	t = from + secs
	at = path[-1][1]


func dive_roll(z: float) -> void:
	run(z + 2.7)
	mark("diveroll")
	event("off", 0.6)
	event("hand", 0.6, 0.62)
	event("land", 1.0, 0.68)
	event("roll", 1.0, 0.8)
	play("ten/diveroll", 1.35)
	go(Vector3(at.x, at.y, z - 1.5), 0.65, "", 0.42)
	go(Vector3(at.x, at.y, z - 4.9), 0.7)


func dash_bomb(z: float, h: float) -> void:
	run(z + 2.2)
	mark("dashbomb")
	event("off", 0.5)
	event("hand", 0.8, 0.36)
	event("whoosh", 1.0, 0.6)
	event("land", 1.8, 1.3)
	grip("dashbomb", 1.3, Vector3(at.x, at.y, z - 4.1), [[0.27, 0.38, Vector3(at.x, at.y + h, z + 0.12)]])
	sink(1.5)


## Over a thing `deep` metres deep on his back, then off its far edge in one more flip.
func roll_bomb(z: float, h: float, deep: float) -> void:
	run(z + deep / 2 + 1.2)
	mark("rollbomb")
	event("off", 0.6)
	event("hand", 0.7, 0.2)
	event("roll", 1.0, 0.3)
	event("off", 0.7, 0.68)
	event("land", 1.9, 1.36)
	play("ten/rollbomb", 1.38)
	go(Vector3(at.x, at.y + h, z + deep / 2 - 0.2), 0.21)
	go(Vector3(at.x, at.y, z - deep / 2 + 0.22), 0.45)
	go(Vector3(at.x, at.y - h, z - deep / 2 - 3.0), 0.72, "", 4.9 * 0.72 * 0.72 / 4.0)
	sink(1.35)


## Off an edge, flat on his back, a half turn, over; round and on.
func trapdoor(to: Vector3, secs: float) -> void:
	mark("trapdoor")
	event("off", 0.8)
	event("whoosh", 1.0, 0.7)
	grip("trapdoor", secs, to, [])
	event("land", 2.4)
	sink(2.6, 0.44)


## Up to a bar, once round it, off it to `to`.
func giant(bar: Vector3, to: Vector3) -> void:
	run(bar.z + 2.3)
	mark("giant")
	event("off", 0.6)
	go(bar - D23Moves10.hands(rig, "ten/giant", 0.0), 0.42, "ten/tobar", 0.12)
	event("catch", 1.0)
	event("whoosh", 1.0, 0.45)
	event("grunt", 1.0, 0.8)
	event("whoosh", 1.0, 1.25)
	grip("giant", 1.85, Vector3.ZERO, [[0.0, 1.0, bar]])
	event("off", 0.5)
	grip("offbar", 0.5, to, [])
	event("land", 1.8)
	sink(1.9)


## From a bar to the next one, half round over it, down behind it.
func swing180(a: Vector3, b: Vector3, to: Vector3) -> void:
	mark("swing180")
	event("off", 0.7)
	go(a - D23Moves10.hands(rig, "ten/swing180", 0.0), 0.44, "ten/tobar", 0.16)
	event("catch", 1.0)
	event("whoosh", 1.0, 0.55)
	event("catch", 1.2, 0.95)
	grip("swing180", 1.42, Vector3.ZERO, [[0.0, 0.43, a], [0.67, 1.0, b]])
	event("iron", 1.8, 0.33)
	grip("dropturn", 0.66, to, [])


## Hands on a low wall at an edge, the knees through, over backwards, down to `to`.
func kong_gainer(z: float, h: float, to: Vector3, secs: float) -> void:
	run(z + 2.1)
	mark("gainer")
	event("off", 0.6)
	event("hand", 0.9, secs * 0.12)
	event("whoosh", 1.0, secs * 0.45)
	grip("gainer", secs, to, [[0.12, 0.22, Vector3(at.x, at.y + h, z)]])


## Backwards at a pole, head down on it, down it, round it to his feet. top: how high his hips are when he has it.
func koala(pole: Vector3, top: float) -> void:
	mark("koala")
	event("off", 0.9)
	event("catch", 1.3, 0.9)
	event("grunt", 1.0, 0.95)
	event("slide", 0.6, 1.05)
	event("land", 1.8, 2.1)
	var s := 2.12
	play("ten/koala", s)
	go(at + Vector3(0, 0, -0.35), s * 0.15)
	go(Vector3(pole.x, top - 1.0, pole.z + 0.36), s * 0.3, "", 4.9 * (s * 0.3) * (s * 0.3) / 4.0)
	go(Vector3(pole.x, pole.y + 0.12, pole.z + 0.36), s * 0.33)
	go(Vector3(pole.x - 0.7, pole.y, pole.z - 0.5), s * 0.22)


func when(named: String) -> float:
	return marks[named]


## When he comes to z (he runs towards -z).
func passes(z: float) -> float:
	for i in range(1, path.size()):
		var a: Vector3 = path[i - 1][1]
		var b: Vector3 = path[i][1]
		if b.z <= z:
			return lerpf(path[i - 1][0], path[i][0], clampf((a.z - z) / maxf(a.z - b.z, 0.001), 0.0, 1.0))
	return t


func slice(from: float, lag := 0.0, lane: Array = []) -> Dictionary:
	var s := lag - from
	var out := {"path": path.map(func(k: Array) -> Array: return [float(k[0]) + s] + k.slice(1)), "clips": clips.map(func(k: Array) -> Array: return [float(k[0]) + s] + k.slice(1))}
	if not lane.is_empty():
		out["lane"] = lane
	return out
