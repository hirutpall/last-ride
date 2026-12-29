class_name D36Cover
extends Node3D
## Draft 36, M3, second half: the rebels clear the six rooftops of the outer yard, two and two; he covers them with the silenced rifle.
## Whoever is about to see them gets a red ring that fills; they wait where they are until he is gone. Ring full: seen, this rooftop
## begins anew. Who stands where: ACTS; times: [d36_cover].

const RIGHT := [0, 1]         # Basava, Manja
const LEFT := [2, 3]          # Deva, Hussain
## roof: number in D36Plan.YARD. from: the roof they come from (-1: they wait below). leap: they jump over from there.
## two: the men the rebels take [x, z]; before / hang / after: the men he has to shoot, all of one list at the same time:
## [tower number or [x, z], seconds until he sees them].
const ACTS := [
	{"roof": 3, "team": RIGHT, "from": -1, "two": [[16, 93], [25, 92]], "before": [[2, 45]], "hang": [], "after": []},
	{"roof": 2, "team": LEFT, "from": -1, "two": [[-26, 91], [-16, 90]], "before": [[1, 20]], "hang": [[[-21, 88], 18]], "after": []},
	{"roof": 4, "team": RIGHT, "from": 3, "two": [[51, 90], [61, 91]], "before": [[3, 18]], "hang": [[[56, 88], 16]], "after": []},
	{"roof": 1, "team": LEFT, "from": 2, "leap": true, "two": [[-50, 96], [-52, 102]], "before": [[[-58, 95], 16], [[-60, 103], 20]], "hang": [], "after": []},
	{"roof": 5, "team": RIGHT, "from": 4, "leap": true, "two": [[83, 94], [85, 101]], "before": [[[92, 93], 14], [[94, 102], 18]], "hang": [], "after": [[[97, 97], 12]]},
	{"roof": 0, "team": LEFT, "from": 1, "two": [[-93, 94], [-84, 92]], "before": [[0, 13], [[-89, 100], 18]], "hang": [[[-97, 91], 12], [[-81, 98], 16]], "after": []},
]

var mission: D36Mission
var guards := {}              # "act list number" -> D36Man
var all: Array[D36Man] = []
var seen := 0                 # tests
var _taught := false


static func c_(key: String) -> Variant:
	return Config.value("d36_cover", key)


static func rect(n: int) -> Rect2:
	return D36Plan.YARD[n][0]


static func high(n: int) -> float:
	return D36Plan.YARD[n][1]


func make() -> void:
	for a in ACTS.size():
		for list: String in ["two", "before", "hang", "after"]:
			var l: Array = ACTS[a][list]
			for i in l.size():
				var at := _place(a, l[i] if list == "two" else l[i][0])
				var r := D22Guard._man(all.size())
				var m := D36Man.make(mission, r, "Guard%d" % all.size())
				m.moves()
				D20Capture._give_pistol(r)
				if list != "two" and l[i][0] is int:
					var gun := r.find_child("Pistol", true, false)
					if gun:
						gun.queue_free()
					D22Sniper.give_rifle(r)
				mission.scene.port.shape_light(r)
				m.home = at
				m.home_yaw = 0.0 + 0.5 * sin(all.size() * 2.1)      # (towards the port, their backs to the city)
				m.doing = "hg/watch" if all.size() % 3 else "hg/alert"
				m.reset()
				guards[[a, list, i]] = m
				all.append(m)
				if all.size() % 2 == 0:
					await get_tree().process_frame
	await get_tree().create_timer(0.4).timeout
	for m in all:
		m.rest(true)
	if D41Stir.on():
		var stir := D41Stir.new()
		stir.cover = self
		add_child(stir)


func _place(a: int, e: Variant) -> Vector3:
	if e is int:
		var t: Vector2 = D36Plan.TOWERS[e]
		return Vector3(t.x, D36Plan.TOWER_HIGH, t.y + 1.0)
	return Vector3(e[0], high(ACTS[a]["roof"]), e[1])


func _list(a: int, list: String) -> Array[D36Man]:
	var out: Array[D36Man] = []
	for i in (ACTS[a][list] as Array).size():
		out.append(guards[[a, list, i]])
	return out


func of_act(a: int) -> Array[D36Man]:
	return _list(a, "two") + _list(a, "before") + _list(a, "hang") + _list(a, "after")


func show_all() -> void:
	for m in all:
		m.reset()


func clear_roof(a: int) -> void:
	for m in of_act(a):
		m.rig.process_mode = Node.PROCESS_MODE_INHERIT
		m.lie()


func all_clear() -> void:
	for m in all:
		m.visible = false
		m.rest(true)
	for i in 4:
		mission.rebels[i].visible = false
		D19Street.sleep(mission.rebels[i].rig, true)


# --- one rooftop ----------------------------------------------------------------------------------------------------------------------------------

func play(a: int) -> void:
	var me := mission.turn
	var eye := mission.eye
	mission.scene.show_test(false)
	mission.up_here(false)
	for m in all:      # (Draft 41: they move, D41Stir; LOW: only those of this roof)
		m.rest(not D41Stir.on() or D19Detail.low() and not m in of_act(a))
	for b in a:      # (after a restart: the roofs before it are clear)
		for m in of_act(b):
			m.visible = false
			m.alive = false
	eye.men = all
	if eye.mode != "rifle":
		eye.start("rifle", D36Plan.START + Vector3(0, 1.62, -0.7))
		eye.look(_middle(a))
	while true:
		_ready_for(a)
		eye.zoom(false)
		eye.pan(_middle(a))
		var ok := await _roof(a)
		if ok:
			break
		if mission.turn != me and not _again:      # (skipped, or the scene goes)
			return
		_again = false
		me = mission.turn
		await eye.dark(1.0, 0.4)
		if mission.turn != me:
			return
		eye.dark(0.0, 0.6)
	eye.rings.clear()
	AudioCues.play("counter_success", 1.0)
	eye.big(str(c_("clear")) % [a + 1, ACTS.size()])


var _again := false


static func _middle(a: int) -> Vector3:
	var c := rect(ACTS[a]["roof"]).get_center()
	return Vector3(c.x, high(ACTS[a]["roof"]) - 2.0, c.y)


## Everybody at the beginning of this rooftop.
func _ready_for(a: int) -> void:
	var act: Dictionary = ACTS[a]
	for m in of_act(a):
		m.reset()
	for t in 2:
		for q: int in [RIGHT[t], LEFT[t]]:
			D19Street.sleep(mission.rebels[q].rig, false)
		var i: int = act["team"][t]
		var m := mission.rebels[i]
		m.rig.in_air = false
		m.rig.play("pal/low")
		if int(act["from"]) < 0:
			m.put(_foot(a, t) + Vector3(1.0 if t else -1.0, 0, 2.2), 0.0)
		elif not act.has("leap"):
			var r := rect(act["from"])
			m.put(Vector3(r.get_center().x + (2.5 if t else -2.5), high(act["from"]), r.end.y - 1.4), 0.0)
		else:
			m.put(_edge(a, t), 0.0)
			m.face(_middle(a))
	if a == 0:
		for t in 2:      # the others wait at the foot of theirs
			mission.rebels[LEFT[t]].put(_foot(1, t) + Vector3(1.0 if t else -1.0, 0, 2.2), 0.0)
			mission.rebels[LEFT[t]].rig.play("pal/low")


## Where he runs up the wall.
func _foot(a: int, t: int) -> Vector3:
	var r := rect(ACTS[a]["roof"])
	return Vector3(r.get_center().x + (3.2 if t else -3.2), 0, r.end.y + 0.42)


## At the edge of the roof before, where they jump from.
func _edge(a: int, t: int) -> Vector3:
	var from: int = ACTS[a]["from"]
	var r := rect(from)
	var right := rect(ACTS[a]["roof"]).position.x > r.position.x
	return Vector3(r.end.x - 0.9 if right else r.position.x + 0.9, high(from), clampf(ACTS[a]["two"][t][1], r.position.y + 1.5, r.end.y - 1.5) + (1.2 if t else -1.2))


## Both at the same time; true when both came to the end.
func _both(one: Callable, two: Callable) -> bool:
	var me := mission.turn
	var left := [2]
	for c: Callable in [one, two]:
		_count(c, left)
	while left[0] > 0:
		await mission.tick
		if mission.turn != me:
			return false
	return true


func _count(c: Callable, left: Array) -> void:
	if await c.call():
		left[0] -= 1


func _roof(a: int) -> bool:
	var act: Dictionary = ACTS[a]
	var n: int = act["roof"]
	var r := rect(n)
	var h := high(n)
	var m: Array = [mission.rebels[act["team"][0]], mission.rebels[act["team"][1]]]
	var two := _list(a, "two")
	var x := [_foot(a, 0).x, _foot(a, 1).x]
	mission.eye.say(str(m[0].name), str((c_("lines") as Array)[a]))
	if int(act["from"]) >= 0 and not act.has("leap"):      # down there, along the back of the houses
		var f := rect(act["from"])
		var c := f.get_center().x
		var travel := func(t: int) -> bool:
			var man: D36Man = m[t]
			if not await man.wait(t * 0.5) or not await man.down(c + (2.5 if t else -2.5), f, high(act["from"])):
				return false
			if not await man.go([Vector3(man.position.x, 0, 107.0 - t * 0.9), Vector3(x[t], 0, 107.0 - t * 0.9), Vector3(x[t] + (1.0 if t else -1.0), 0, r.end.y + 2.6)], D36Man.c_("run"), "pk/sprint", 1.1):
				return false
			man.face(Vector3(man.position.x, 0, -100))
			man.rig.play("pal/low")
			return true
		if not await _both(travel.bind(0), travel.bind(1)):
			return false
	elif not await m[0].wait(1.2):
		return false
	if not await _threats(a, "before", m):
		return false
	if act.has("leap"):
		var jump := func(t: int) -> bool:
			return await m[t].wait(t * 0.25) and await m[t].leap_on(two[t], D36Man.c_("leap"), "pk/frontflip" if t else "pk/leap")
		if not await _both(jump.bind(0), jump.bind(1)):
			return false
	else:
		if not await _both(m[0].climb.bind(x[0], r, h), m[1].climb.bind(x[1], r, h)):
			return false
		if not await _threats(a, "hang", m):
			return false
		var kill := func(t: int) -> bool:
			if not await m[t].over(r, h):
				return false
			var g: D36Man = two[t]
			if g.alive:
				if not await m[t].go([g.position + g.basis.z * 0.75], D36Man.c_("sneak"), "pal/creep", 1.6):
					return false
			else:
				m[t].rig.play("pal/low")
			return await m[t].choke(g)
		if not await _both(kill.bind(0), kill.bind(1)):
			return false
	if not await _threats(a, "after", m):
		return false
	m[0].face(Vector3(D36Plan.START.x, 0, D36Plan.START.z))
	m[0].rig.play("d36/signal")
	return await m[0].wait(1.6)


## The men of this list turn round: each has a ring that fills. True when all of them are down.
func _threats(a: int, list: String, team: Array) -> bool:
	var them := _list(a, list).filter(func(g: D36Man) -> bool: return g.alive)
	if them.is_empty():
		return true
	var eye := mission.eye
	var me := mission.turn
	var secs: Array = (ACTS[a][list] as Array).map(func(e: Array) -> float: return float(e[1]) * float(c_("patience")))
	var mid := Vector3.ZERO
	eye.rings.clear()
	for g: D36Man in them:
		var ring := {"at": g.head, "k": 0.0, "who": g, "secs": secs[_list(a, list).find(g)]}
		eye.rings.append(ring)
		mid += g.position / them.size()
		g.rig.play("hg/alert")
		g.turn_to(team[0].position, float(c_("turn_seconds")))
	eye.pan(mid.lerp(_middle(a), 0.35) + Vector3.UP * 1.5)
	AudioCues.play("counter_warning", 1.0)
	if not _taught:
		_taught = true
		eye.say("", str(c_("teach")))
	else:
		eye.say(str(team[0].name), str((c_("warn") as Array)[(a + eye.shots) % (c_("warn") as Array).size()]) if them.size() == 1 else str(c_("warn_two")))
	while not eye.rings.is_empty():
		var d: float = await mission.tick
		if mission.turn != me:
			return false
		eye.rings = eye.rings.filter(func(r: Dictionary) -> bool: return (r["who"] as D36Man).alive)
		for r: Dictionary in eye.rings:
			r["k"] = float(r["k"]) + d / float(r["secs"])
			if r["k"] >= 1.0:
				_was_seen(team)
				return false
	return await team[0].wait(0.45)


## Everything stops; this rooftop once more.
func _was_seen(team: Array) -> void:
	seen += 1
	_again = true
	mission.turn += 1
	mission.eye.rings.clear()
	AudioCues.play("reply_timeout", 0.8)
	mission.eye.big(str(c_("seen")) % team[0].name)
	print("[D36Cover] seen on rooftop %d (d36_cover.gd _was_seen; [d36_cover] patience)" % (mission.roof + 1))
