class_name D29Rides
extends Node3D
## Draft 32: riding for money in Gauhati ([d32_rides] in data/draft4.cfg).
##   1. Player 1 as a passenger: autos that drive past have the round button BOOK over them. It stops beside him, he gets in (blue button), the
##      big map asks where to (D29Map.choose): RIDE or SKIP RIDE. At the end: PAY (D22Tokens) or not; then the driver gets out and fights, and
##      calls his friends, who come in autos (`call_autos`).  cab_: "", called, waits, asks, ride, pay, angry
##   2. Player 1 as the driver of an auto, tomtom or cycle rickshaw: men at the roadside wave; button RIDE over them; he stops, they get in, a
##      place near by is marked on the map; there he gets his tokens. Leaves he the vehicle before: 55 % of them fight, alone.
##      guest_: "", hail, yes, in
## The way of the auto: `route` (one-way streets are respected), driven by D29Drive (`next_for`, `drives`). The fights: D29Metors.foreign.

const TAXIS := ["auto", "driver", "erick", "cycle"]

var walk: D22Walk
var watch: D29Watch
var garage: D29Drive
var people: D29People
var map: D29Map
var city: D29City
var metors: D29Metors          # null: nobody fights
var cab: D29Car
var cab_ := ""
var goal := {}                 # D29Plan.near of where the auto goes
var guest := {}                # one of D29People.people
var guest_ := ""
var to := Vector3.INF          # where he wants to go
var luck := -1.0               # tests: 0 / 1 = he never / always fights
var counts := {"booked": 0, "rides": 0, "skips": 0, "paid": 0, "unpaid": 0, "driver_fights": 0, "hails": 0, "picked": 0, "dropped": 0, "left": 0, "guest_fights": 0}      # tests
var ui: CanvasLayer
var _rng := RandomNumberGenerator.new()
var _t := 0.0
var _gt := 0.0
var _plan: Array = []
var _last := INF
var _town := 5.0
var _halt := false
var _stuck := 0.0
var _passing := 0.0
var _icons: Array[TouchButton] = []
var _on: Array = [null, null, null]
var _skip: TouchButton
var _pay: TouchButton
var _no: TouchButton
var _ask: Label
var _dark: ColorRect
var _word: Label3D
var _said := -1.0
var _next_hail := 4.0
var _crew: Array = []          # the driver and his friends, dressed (D5Rig)
var _look := 0
static var _law: AStar3D


static func n_(key: String) -> float:
	return float(Config.value("d32_rides", key))


static func s_(key: String) -> String:
	return str(Config.value("d32_rides", key))


static func on() -> bool:
	return Config.has_value("d32_rides", "enabled") and bool(Config.value("d32_rides", "enabled"))


func begin(scene: D29Scene) -> void:
	name = "Rides"
	watch = scene.watch
	walk = scene.walk
	garage = scene.garage
	people = scene.people
	map = scene.map
	city = scene.city
	metors = scene.metors
	garage.rides = self
	people.rides = self
	map.rides = self
	if metors:
		metors.rides = self
	_rng.randomize()
	_word = people.word()
	_word.reparent(self, false)
	_word.pixel_size = 0.004
	ui = CanvasLayer.new()
	ui.layer = 40
	add_child(ui)
	for i in 3:
		var b := _button("", n_("icon"), Config.value("d32_rides", "book_colour"), Vector2.ZERO, _pressed.bind(i))
		for side: String in ["left", "right", "top", "bottom"]:
			b.set("anchor_" + side, 0.0)
		_icons.append(b)
	_skip = _button(s_("skip"), 170.0, Color(0.15, 0.35, 0.6), Vector2(-270, -290), skip)
	_pay = _button(s_("pay") % int(n_("price")), 200.0, Color(0.15, 0.42, 0.27), Vector2(-270, -300), pay)
	_no = _button(s_("no_pay"), 200.0, Color(0.6, 0.2, 0.14), Vector2(-500, -300), refuse)
	_ask = Label.new()
	_ask.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_ask.offset_left = -500
	_ask.offset_right = 500
	_ask.offset_top = 150
	_ask.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ask.add_theme_font_size_override("font_size", 38)
	_ask.add_theme_constant_override("outline_size", 11)
	_ask.add_theme_color_override("font_outline_color", Color.BLACK)
	_ask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ask.visible = false
	ui.add_child(_ask)
	_dark = ColorRect.new()
	_dark.color = Color(0, 0, 0, 0)
	_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dark.visible = false
	ui.add_child(_dark)
	garage.left.connect(_left)
	var before := walk.extra
	walk.extra = func() -> Dictionary:
		if cab_ == "waits" and _beside(cab, walk.at) < n_("reach"):
			return {"kind": "do", "text": s_("get_in"), "do": get_in}
		return before.call() if before.is_valid() else {}


func _button(text: String, size: float, colour: Color, at_: Vector2, what: Callable) -> TouchButton:
	var b := TouchButton.new()
	b.setup(text, size, colour)
	for side: String in ["left", "right", "top", "bottom"]:
		b.set("anchor_" + side, 1.0)
	b.offset_left = at_.x
	b.offset_top = at_.y
	b.offset_right = at_.x + size
	b.offset_bottom = at_.y + size
	var l := _label(b)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 28)
	b.pressed.connect(what)
	b.visible = false
	ui.add_child(b)
	return b


func _label(b: TouchButton) -> Label:
	return b.find_children("*", "Label", true, false)[0] as Label


## Metres from the sides of the vehicle to `p`.
func _beside(c: D24Car, p: Vector3) -> float:
	var l := c.to_local(p)
	var s: Vector3 = c.spec["size"]
	return Vector2(maxf(absf(l.x) - s.x / 2, 0.0), maxf(absf(l.z) - s.z / 2, 0.0)).length() if absf(l.y) < 1.6 else INF


func _fight_on() -> bool:
	return metors != null and metors.brawl != null or watch.arena != null


func _on_foot() -> bool:
	return garage.driving == null and not walk.busy and not walk.filmed and not walk.flying and not watch.sniper._down and not (watch.jet and watch.jet.on())


## Words over a head (the city's place).
func _speak(key: String, at_: Vector3) -> void:
	var words: Array = Config.value("d32_rides", key)
	_word.text = str(words[_rng.randi() % words.size()])
	_word.set_meta("at", at_)
	_said = 0.0
	AudioCues.play("driver_yell", _rng.randf_range(0.85, 1.0))


func _hint(key: String) -> void:
	if not bool(D29Save.value(key, false)):
		D29Save.put({key: true})
		map.say(s_(key))


func _physics_process(delta: float) -> void:
	if walk == null or walk.ui == null:
		return
	_t += delta
	_gt += delta
	if _said >= 0.0:
		_said += delta
		D19Street.show_word(_word, _word.get_meta("at"), _said, 2.4)
		if _said > 2.4:
			_said = -1.0
	_step_cab()
	_step_guest(delta)


func _process(_delta: float) -> void:
	if walk == null or walk.ui == null:
		return
	_look += 1
	if _look % 6 == 0:
		_choose_icons()
	var cam := get_viewport().get_camera_3d()
	for i in 3:
		var b := _icons[i]
		var what: Variant = _on[i]
		var show_ := what != null and cam != null
		if show_:
			var p := (what as D29Car).global_position + Vector3.UP * 2.75 if what is D29Car else Vector3(guest.at) + Vector3.UP * 2.35
			show_ = not cam.is_position_behind(p)
			if show_:
				var s := cam.unproject_position(p)
				var screen := ui.get_viewport().get_visible_rect().size
				show_ = Rect2(Vector2.ZERO, screen).grow(20).has_point(s)
				s -= Vector2(b.size.x / 2, b.size.y)
				if s.x > screen.x - 760.0:      # (not over the other buttons)
					s.y = minf(s.y, screen.y - 620.0)
				b.position = s.clamp(Vector2(330, 60), screen - b.size - Vector2(20, 20))
		b.visible = show_


func _choose_icons() -> void:
	_on = [null, null, null]
	if _fight_on() or get_tree().paused or map.is_open():
		return
	if guest_ == "hail" and _taxi():
		_on[0] = guest
		_label(_icons[0]).text = s_("ride")
		_icons[0].recolour(Config.value("d32_rides", "ride_colour"))
		return
	if cab_ != "" or not _on_foot():
		return
	var list: Array = []
	for c in garage.town:
		if c.visible and c.kind in ["auto", "erick"] and c.rider and c.position.distance_to(walk.at) < n_("see") and absf(c.position.y - walk.at.y) < 4.0:
			list.append(c)
	list.sort_custom(func(a: D24Car, b: D24Car) -> bool: return a.position.distance_squared_to(walk.at) < b.position.distance_squared_to(walk.at))
	for i in mini(list.size(), 3):
		_on[i] = list[i]
		_label(_icons[i]).text = s_("book")
		_icons[i].recolour(Config.value("d32_rides", "book_colour"))
	if not list.is_empty():
		_hint("book_hint")


func _pressed(i: int) -> void:
	var what: Variant = _on[i]
	if what is D29Car:
		book(what)
	elif what != null and guest_ == "hail":
		accept()


func _unhandled_key_input(event: InputEvent) -> void:
	if walk == null or not walk.keyboard or not event.pressed or event.is_echo() or get_tree().paused:
		return
	var k := (event as InputEventKey).physical_keycode
	if k == KEY_T:
		if _pay.visible:
			pay()
		elif _skip.visible:
			skip()
		elif _on[0] != null:
			_pressed(0)
	elif k == KEY_Y and _no.visible:
		refuse()


# --- 1. he is the passenger ---------------------------------------------------------------------------------------------------------------------

func book(c: D29Car) -> void:
	if cab_ != "" or not _on_foot():
		return
	counts.booked += 1
	cab = c
	_town = float(c.spec["town"])
	_go("called")
	_last = INF
	_halt = false
	AudioCues.play("choice_tick", 1.2)
	AudioCues.play("honk_auto", 1.2)
	map.say(s_("comes"))


func _go(what: String) -> void:
	cab_ = what
	_t = 0.0


## D29Drive: is this one mine now? Then it drives (or stands) as I say.
func drives(c: D29Car, delta: float) -> bool:
	if c != cab or cab_ == "":
		return false
	if c.lane.is_empty() and not _halt:
		if c.after.is_empty():
			c.after = garage._choose(c)
		if c.after.is_empty():
			_halt = true
		else:
			garage._onward(c)
	if Engine.get_physics_frames() % 6 == 0:
		var free := garage._is_free(c) and garage._may_cross(c)
		_stuck = 0.0 if free or _halt else _stuck + 6.0 * delta
		if _stuck > n_("stuck"):      # (two who wait for each other)
			free = true
			if _stuck > n_("stuck") + 2.5:
				_stuck = 0.0
		c.set_meta("free", free)
	if cab_ == "ride":
		var node: Vector3 = D29Plan.nodes[c.ahead()]
		var near_ := c.position.distance_to(node) < 15.0 or (goal["at"] as Vector3).distance_to(c.position) < 15.0
		c.spec["town"] = n_("slow") if near_ else n_("speed")
		_first_over(c)
		_passing -= delta
		if _passing <= 0.0 and Engine.get_physics_frames() % 12 == 0:
			_overtake(c)
	c.follow(delta, c.get_meta("free", true) and not _halt)
	return true


## With Player 1 in it the auto goes first over the next crossing, if nobody is on it already.
func _first_over(c: D29Car) -> void:
	var n := c.ahead()
	var room := garage._room(n)
	if room == 0.0 or c.position.distance_to(D29Plan.nodes[n]) > n_("first_over"):
		return
	var o: Variant = garage._held.get(n)
	if o == null or not is_instance_valid(o) or (o as D29Car).position.distance_to(D29Plan.nodes[n]) > room + 1.0:
		garage._held[n] = c


## Round a slow one ahead, over the middle of the road, when nobody comes from there; then back into the lane.
func _overtake(c: D29Car) -> void:
	var e: Dictionary = D29Plan.edges[c.edge]
	var aside := n_("aside")
	if float(e["w"]) < 7.5 or D29Drive.lane_of(e, c.number) - aside - 0.8 < -float(e["w"]) / 2:
		return
	var slow := false
	for o: D24Car in garage.town:
		if o == c or not o.visible or o.position.distance_squared_to(c.position) > 2500.0:
			continue
		var l := c.to_local(o.position)
		var with := o.basis.z.dot(c.basis.z) > 0.7
		if absf(l.x) < 1.0 and l.z < 0.0 and l.z > -11.0 and with and o.speed < 5.5:
			slow = true
		elif absf(l.x - aside) < 1.9 and l.z < 4.0 and l.z > (-14.0 if with else -48.0):
			return
	if not slow:
		return
	var mid := D29Plan.along(c.edge, c.dir)
	var s := 0.0
	var gone := 0.0
	var least := INF
	for i in range(1, mid.size()):
		var q := Geometry3D.get_closest_point_to_segment(c.position, mid[i - 1], mid[i])
		if q.distance_to(c.position) < least:
			least = q.distance_to(c.position)
			s = gone + q.distance_to(mid[i - 1])
		gone += mid[i].distance_to(mid[i - 1])
	var long := n_("passes_in")
	if s + long + 12.0 > gone:
		return
	var first := D29Plan.piece(D29Plan.beside(mid, D29Drive.lane_of(e, c.number) - aside), s + 5.0, s + long)
	var rest := D29Plan.piece(D29Plan.beside(mid, D29Drive.lane_of(e, c.number)), s + long + 7.0, gone)
	if first.size() < 2 or rest.size() < 2:
		return
	# (the bend at the end stays as it was planned: what of the old lane lies behind the last piece)
	var tail := PackedVector3Array()
	for q in c.lane:
		if (q - rest[0]).dot(rest[1] - rest[0]) > 0.0:
			tail.append(q)
	if tail.is_empty():
		return
	first.append(rest[0])
	first.append_array(tail)
	c.lane = first
	_passing = 3.0
	counts["passed"] = int(counts.get("passed", 0)) + 1


func _step_cab() -> void:
	if cab_ == "":
		return
	if not is_instance_valid(cab):
		_free_cab()
		return
	match cab_:
		"called":
			if _fight_on() or garage.driving or _t > 25.0:
				_free_cab()
				return
			var d := cab.position.distance_to(walk.at)
			if d < n_("stop_near") or d > _last + 0.02:
				_halt = true
			_last = d
			if _halt and cab.speed < 0.1:
				_go("waits")
				_speak("where", cab.position + Vector3.UP * 0.5)
		"waits":
			if _fight_on() or garage.driving or _t > n_("patience"):
				_free_cab()
		"ride":
			var g: Vector3 = goal["at"]
			var d := Vector2(cab.position.x - g.x, cab.position.z - g.z).length()
			if not _halt and absf(cab.position.y - g.y) < 2.5 and d < float(D29Plan.edges[goal["edge"]]["w"]) / 2 + 2.5 and (d > _last or d < 2.0):
				_halt = true
			_last = d
			if not _halt and _plan.is_empty() and cab.edge != goal["edge"] and (cab.after.is_empty() or cab.after[0] != goal["edge"]):
				_plan = route(cab, goal)
			if _halt and cab.speed < 0.1 and not _dark.visible:
				_arrived()


## The blue button beside the auto that waits.
func get_in() -> void:
	if cab_ != "waits":
		return
	var c := cab
	_go("asks")
	garage.passenger = true
	garage.driving = c
	garage._out = false
	walk.busy = true
	walk.cover.leave()
	if walk.gun:
		walk.gun.drop_all()
	if watch.instinct:
		watch.instinct.off()
	walk._face((c.position - walk.at) * Vector3(1, 0, 1))
	walk.rig.play("hg/use", 2.0)
	await get_tree().create_timer(0.22, false).timeout
	c.take(true)
	walk.rig.sit("ride")
	walk.rig.anim.speed_scale = 1.0
	garage._cam_yaw = walk.yaw
	garage._cam_at = walk.cam.position
	garage._look = Vector2.ZERO
	garage._look_t = 9.0
	garage._fov = walk.cam.fov
	walk.filmed = true
	walk.ui.visible = false
	garage.ui.visible = true
	_wheel(false)
	await get_tree().create_timer(0.5, false).timeout
	if cab_ == "asks" and garage.driving == c:
		map.choose(_chosen)


## The buttons to drive with: not for a passenger (OUT stays).
func _wheel(yes: bool) -> void:
	for b: Node in garage.ui.get_children():
		if b is TouchButton and _label(b).text != D24Garage._s("text_out"):
			(b as TouchButton).visible = yes


## From the big map: where to (INF: nowhere), and does he skip the way?
func _chosen(p: Vector3, skips: bool) -> void:
	if cab_ != "asks" or garage.driving != cab:
		return
	if p == Vector3.INF:
		_out(false)
		return
	goal = D29Plan.near(p, false)
	map.target = goal["at"]
	counts.rides += 1
	_plan = route(cab, goal)
	_last = INF
	_halt = false
	_stuck = 0.0
	_go("ride")
	_skip.visible = true
	AudioCues.play("engine_rev", 0.8)
	if skips:
		skip()


## D29Drive._choose: the next piece of the way.
func next_for(c: D29Car) -> Array:
	return _plan.pop_front() if c == cab and cab_ == "ride" and not _plan.is_empty() else []


## [[piece of road, direction], ...] from the end of the one that `c` turns into next; one-way streets are respected if there is such a way.
static func route(c: D29Car, g: Dictionary) -> Array:
	if _law == null:
		_law = AStar3D.new()
		_law.reserve_space(D29Plan.nodes.size())
		for i in D29Plan.nodes.size():
			_law.add_point(i, D29Plan.nodes[i])
		for e: Dictionary in D29Plan.edges:
			if e["a"] != e["b"]:
				_law.connect_points(int(e["a"]), int(e["b"]), false)
				if not e["one"]:
					_law.connect_points(int(e["b"]), int(e["a"]), false)
	var e0: int = c.edge if c.after.is_empty() else c.after[0]
	var d0: int = c.dir if c.after.is_empty() else c.after[1]
	var from: int = D29Plan.edges[e0]["b"] if d0 > 0 else D29Plan.edges[e0]["a"]
	var last: Dictionary = D29Plan.edges[g["edge"]]
	for star: AStar3D in [_law, D29Plan._star]:
		var best: Array = []
		var least := INF
		for s: int in ([1] if last["one"] and star == _law else [1, -1]):
			var enter: int = last["a"] if s > 0 else last["b"]
			var ids := star.get_id_path(from, enter)
			if ids.is_empty():
				continue
			var out: Array = []
			var long := (D29Plan.nodes[enter] as Vector3).distance_to(g["at"])
			for i in range(1, ids.size()):
				var pick: Array = []
				for o: Array in D29Plan.out(ids[i - 1]):
					var x: Dictionary = D29Plan.edges[o[0]]
					if (x["b"] if int(o[1]) > 0 else x["a"]) == ids[i] and not (star == _law and x["one"] and int(o[1]) < 0) and (pick.is_empty() or float(x["len"]) < float(D29Plan.edges[pick[0]]["len"])):
						pick = o
				if pick.is_empty():
					long = INF
					break
				out.append(pick)
				long += float(D29Plan.edges[pick[0]]["len"])
			if long < least:
				least = long
				out.append([g["edge"], s])
				best = out
		if not best.is_empty():
			return best
	return []


## At once at the end of the way.
func skip() -> void:
	if cab_ != "ride" or _dark.visible:
		return
	_skip.visible = false
	counts.skips += 1
	_halt = true
	_dark.visible = true
	var tw := create_tween()
	tw.tween_property(_dark, "color:a", 1.0, 0.35)
	await tw.finished
	if cab_ == "ride" and garage.driving == cab:
		_set_down()
		walk.at = cab.position
		garage._cam_yaw = cab.rotation.y
		await city.near_now(walk.at)
		await get_tree().create_timer(0.3, false).timeout
	var back := create_tween()
	back.tween_property(_dark, "color:a", 0.0, 0.5)
	await back.finished
	_dark.visible = false


## The auto stands in its lane at the goal.
func _set_down() -> void:
	garage._let_go(cab)
	var g: Vector3 = goal["at"]
	var e: Dictionary = D29Plan.edges[goal["edge"]]
	var end: Array = _plan[-1] if not _plan.is_empty() else [goal["edge"], 1 if e["one"] else cab.dir if cab.edge == goal["edge"] else 1]
	_plan.clear()
	cab.edge = goal["edge"]
	cab.dir = end[1]
	cab.after = garage._choose(cab)
	var line := garage._lane(cab, 0.0)
	var k := 1
	var least := INF
	for i in range(1, line.size()):
		var q := Geometry3D.get_closest_point_to_segment(g, line[i - 1], line[i])
		if q.distance_to(g) < least:
			least = q.distance_to(g)
			k = i
			cab.position = q
	cab.lane = line.slice(k)
	var way := line[k] - line[k - 1]
	cab.rotation = Vector3(0, atan2(-way.x, -way.z), 0)
	cab.speed = 0.0


func _arrived() -> void:
	_go("pay")
	_halt = true
	_skip.visible = false
	map.target = Vector3.INF
	_speak("asks_money", cab.position + Vector3.UP * 0.5)
	var has := D22Tokens.total()
	_ask.text = s_("bill") % [int(n_("price")), has]
	if has < int(n_("price")):
		_ask.text += "\n" + s_("too_poor")
	_ask.visible = true
	_pay.visible = has >= int(n_("price"))
	_no.visible = true
	garage.ui.visible = false


## OUT while it drives (D29Drive.leave): it stops, and he has to pay all the same.
func get_out() -> void:
	if cab_ == "ride" and not _dark.visible:
		_halt = true
		_arrived_early()


func _arrived_early() -> void:
	while cab_ == "ride" and cab.speed > 0.1:
		await get_tree().physics_frame


func pay() -> void:
	if cab_ != "pay" or not D22Tokens.spend(int(n_("price"))):
		return
	counts.paid += 1
	AudioCues.play("counter_success", 1.0)
	_speak("thanks", cab.position + Vector3.UP * 0.5)
	map.say(s_("paid") % [int(n_("price")), D22Tokens.total()])
	_out(false)


func refuse() -> void:
	if cab_ != "pay":
		return
	counts.unpaid += 1
	_out(true)


func _hide_ask() -> void:
	_ask.visible = false
	_pay.visible = false
	_no.visible = false
	_skip.visible = false


## Player 1 gets down. `angry`: the driver, too.
func _out(angry: bool) -> void:
	_hide_ask()
	var c := cab
	_go("angry" if angry else "out")
	_halt = true
	var p := garage._place_beside(c, -1.0)
	garage._leave(c, p if p != Vector3.INF else c.to_global(Vector3(-1.4, 0.1, 0)))
	if angry:
		_driver_out(c)
	else:
		_free_cab()


## (D24Garage.left: also when somebody pulls him out)
func _left(c: D24Car) -> void:
	if c == cab:
		garage.passenger = false
		_wheel(true)
		_hide_ask()
		if c._view is D27Traffic:
			c._view.set_process(true)
		if map.is_open():
			map.open(false)
		if cab_ in ["asks", "ride", "pay"]:
			map.target = Vector3.INF
			_free_cab()
	elif guest_ == "in":
		_leaves_guest()


func _free_cab() -> void:
	if is_instance_valid(cab):
		cab.spec["town"] = _town
		cab.blocked = 0.0
	cab = null
	cab_ = ""
	_plan.clear()


## A fighter's body: D5Rig, dressed as `look`.
func _fighter(look: Array) -> D4Rig:
	var r := D5Rig.new()
	r.setup(HumanoidRig.Look.PLAYER, Color.WHITE, false)
	D27Cast.person(r, look)
	add_child(r)
	D19Moves.give(r)
	D22Doings.give(r)
	D19Street.sleep(r, true)
	return r


func _driver_out(c: D29Car) -> void:
	_speak("no_money", c.position + Vector3.UP * 0.5)
	AudioCues.play("driver_yell", 1.15)
	if metors == null or not metors._may_fight(walk.at):
		await get_tree().create_timer(2.0, false).timeout
		_free_cab()
		return
	var looks: Array = Config.value("d27_people", "gauhati")
	var me := _fighter(looks[int(c.get_meta("look", 1)) % looks.size()])
	await get_tree().create_timer(0.7, false).timeout
	if cab_ != "angry" or not is_instance_valid(c):
		me.queue_free()
		return
	c.rider.visible = false
	var p := _by_the_nose(c)
	AudioCues.play("door_slam", 1.1)
	var m := metors.foreign(me, p, c.rotation.y, c, "driver")
	m.far = n_("chases")
	m.patience = 25.0
	metors._go(m, D29Metors.S.ANGRY)
	var fr: Array = Config.value("d32_rides", "friends_looks")
	for i in int(n_("friends")):      # (bodies cost time: one after the other, before they are needed)
		await get_tree().create_timer(0.25, false).timeout
		_crew.append(_fighter(fr[i % fr.size()]))


## Where the driver gets out: beside the nose of his auto, on Player 1's side, so that it does not stand between them.
func _by_the_nose(c: D29Car) -> Vector3:
	var s: Vector3 = c.spec["size"]
	var side := signf(c.to_local(walk.at).x + 0.001)
	for e: Vector2 in [Vector2(side, -0.65), Vector2(side, -0.4), Vector2(side, 0.65), Vector2(side, 0.95), Vector2(0, -0.8), Vector2(-side, -0.65)]:
		var p := c.to_global(Vector3(e.x * (s.x / 2 + 0.6), 0, e.y * s.z))
		var y := walk._floor(p + Vector3.UP * 0.5, 0.6, 1.4)
		p.y = y
		if y > -INF and p.distance_to(walk.at) > 0.9 and walk._fits(p) and walk._ray(p + Vector3.UP, walk.at + Vector3.UP).is_empty():
			return p
	return c.to_global(Vector3(side * 1.4, 0, -1.4))


## D29Metors: he has lost Player 1 and goes back.
func gave_up(m: D29Metors.Metor) -> void:
	if m.kind == "driver":
		if is_instance_valid(cab) and cab.rider:
			cab.rider.visible = true
		_free_cab()
		_drop_crew()
	metors.drop(m)


func _drop_crew() -> void:
	for r: D4Rig in _crew:
		if is_instance_valid(r):
			r.queue_free()
	_crew.clear()


## D29Metors.brawl_with: the auto stands there from now on; another one drives in the town for it.
func fight_began(m: D29Metors.Metor) -> void:
	if m.kind == "guest":
		counts.guest_fights += 1
		return
	counts.driver_fights += 1
	var c := cab
	if is_instance_valid(c):
		garage._let_go(c)
		garage.town.erase(c)
		if c.rider:
			c.rider.queue_free()
			c.rider = null
		c.lane.clear()
		c.speed = 0.0
		garage.add_town(garage.town.size(), c.kind, 48.0)
	_free_cab()


## The driver's friends, in autos from both sides. How many come.
func call_autos(where: Vector3) -> int:
	var many := int(n_("friends"))
	var two := metors._ways_to(where) if metors.at(0, metors.nearest(0, where)).distance_to(where) > 14.0 else [0, 1]
	var sits: Array = Config.value("d32_rides", "in_autos")      # (how many in the first, in the second)
	var fr: Array = Config.value("d32_rides", "friends_looks")
	var left := many
	for n in sits.size():
		if left <= 0:
			break
		var w: int = two[n % 2]
		var s := metors.nearest(w, where) - D29Metors.n_("friends_from")
		if s < 4.0:
			w = two[1 - n % 2]
			s = metors.nearest(w, where) - D29Metors.n_("friends_from")
		var in_ := mini(int(sits[n]), left)
		left -= in_
		var bodies: Array = []
		for i in in_:
			bodies.append(_crew.pop_front() if not _crew.is_empty() else _fighter(fr[i % fr.size()]))
		var m := metors._make(w, maxf(s - (n / 2) * 8.0, 1.0), "auto", bodies[0])
		for i in range(1, in_):
			var r: D4Rig = bodies[i]
			D19Street.sleep(r, false)
			r.reparent(m.car._view, false)
			r.sit("ride")
			r.position = (m.car.spec["seats"][i] as Vector3) - Vector3.UP * r.seated_hip_height()
			r.rotation = Vector3.ZERO
			m.along.append(r)
		m.v = D29Metors.n_("friends_fast")
		metors._put(m, 0.0)
		metors._send_in(m, where, n)
	return many - maxi(left, 0)


# --- 2. he drives others ---------------------------------------------------------------------------------------------------------------------------

func _taxi() -> bool:
	return garage.driving != null and not garage.passenger and garage.driving.kind in TAXIS


func _step_guest(delta: float) -> void:
	if guest_ == "":
		_next_hail -= delta
		if _next_hail <= 0.0 and _taxi() and not _fight_on():
			_next_hail = 1.0
			_somebody_waves()
		return
	if guest_ != "in" and (guest.does not in ["hail", "come"] or _fight_on()):      # (he has been frightened away)
		if guest.does in ["hail", "come"]:
			_walks_on(guest)
		_no_guest()
		return
	var c := garage.driving
	var r: D4Rig = guest.rig
	match guest_:
		"hail", "yes":
			var gone := c == null or Vector3(guest.at).distance_to(c.position) > n_("wave_far") * 1.3
			if not _taxi() or gone or _gt > n_("waves"):
				_walks_on(guest)
				_no_guest()
				return
			var d := c.position - Vector3(guest.at)
			if guest.does == "hail":
				guest.yaw = lerp_angle(guest.yaw, D24People._yaw(d), 1.0 - exp(-6.0 * delta))
				people._put2(guest)
				if r.current() != "do/hail":
					r.play("do/hail", _rng.randf_range(0.95, 1.1))
			if guest_ == "yes" and absf(c.speed) < 1.0 and _beside(c, guest.at) < n_("walks_to"):
				_comes(c, delta)
			elif guest.does == "come":
				guest.does = "hail"
		"in":
			if c == null:
				return
			guest.at = c.position
			if not map.rides_to(to):
				map.target = to
			if absf(c.speed) < 1.0 and Vector2(c.position.x - to.x, c.position.z - to.z).length() < n_("there") and absf(c.position.y - to.y) < 4.0:
				_dropped(c)


## One of the men on the footpath ahead.
func _somebody_waves() -> void:
	var c := garage.driving
	var fwd := -c.basis.z
	var looks: Array = Config.value("d27_people", "gauhati")
	var best := {}
	var least := INF
	for p in people.people:
		if p.does not in ["walk", "stand"] or people.pair.has(p.spot) or int(looks[int(p.look) % looks.size()][0]) not in [0, 1, 3]:
			continue      # (women do not fight in this game; the long kurtas stretch when an arm goes up)
		var d := Vector3(p.at) - c.position
		var far := d.length()
		if far < 14.0 or far > n_("wave_far") or absf(d.y) > 1.5 or d.normalized().dot(fwd) < 0.45 or far > least:
			continue
		if city.on_road(p.at) < -n_("from_kerb") or not metors_free(p.at):
			continue
		least = far
		best = p
	if best.is_empty():
		return
	counts.hails += 1
	guest = best
	guest_ = "hail"
	_gt = 0.0
	if people.crowd:
		people.crowd.free_spot(best)
	best.spot = -1
	people._do(best, "hail")
	(best.rig as D4Rig).play("do/hail")
	_say("hail_words")
	_hint("hail_hint")


func metors_free(p: Vector3) -> bool:
	return metors == null or metors._may_fight(p)


func _say(key: String) -> void:
	var words: Array = Config.value("d32_rides", key)
	(guest.word as Label3D).text = str(words[_rng.randi() % words.size()])
	guest.said = 0.0


func accept() -> void:
	if guest_ != "hail":
		return
	guest_ = "yes"
	_gt = 0.0
	AudioCues.play("choice_tick", 1.2)
	map.say(s_("stop_there"))


## To the vehicle that has stopped, and in.
func _comes(c: D24Car, delta: float) -> void:
	var r: D4Rig = guest.rig
	var side := signf(c.to_local(guest.at).x + 0.001)
	var goal_ := c.to_global(Vector3(side * ((c.spec["size"] as Vector3).x / 2 + 0.35), 0, 0.5))
	var d := (goal_ - Vector3(guest.at)) * Vector3(1, 0, 1)
	if d.length() < 0.35 or _gt > 14.0 and _beside(c, guest.at) < 3.0:
		_gets_in(c)
		return
	guest.does = "come"
	if r.current() != "walk":
		r.play("walk", 1.35)
	var go := d.normalized()
	for k: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5]:      # (round what stands there)
		var q := go.rotated(Vector3.UP, k)
		if walk._ray(Vector3(guest.at) + Vector3.UP * 0.6, Vector3(guest.at) + Vector3.UP * 0.6 + q * minf(0.9, d.length())).is_empty():
			go = q
			break
	guest.at = Vector3(guest.at) + go * 2.0 * delta
	var y := walk._floor(Vector3(guest.at) + Vector3.UP * 0.3, 0.3, 0.8)
	if y > -INF:
		guest.at.y = y
	guest.yaw = lerp_angle(guest.yaw, D24People._yaw(go), 1.0 - exp(-8.0 * delta))
	people._put2(guest)


func _gets_in(c: D24Car) -> void:
	to = _somewhere(c.position)
	if to == Vector3.INF:
		_walks_on(guest)
		_no_guest()
		return
	counts.picked += 1
	guest_ = "in"
	guest.does = "guest"
	var r: D4Rig = guest.rig
	guest.scale = r.scale
	r.anim.speed_scale = 1.0
	r.sit("ride")
	r.remove_from_group(D28People.GROUP)
	map.target = to
	map.line_ = D29Plan.way(walk.at, to)
	AudioCues.play("shop_door", 0.9)
	map.say(s_("take_him") % int(n_("earns")))


## Every frame while he sits there (D29Drive._seat_all).
func seat_guest(c: D24Car) -> void:
	if guest_ != "in":
		return
	var r: D4Rig = guest.rig
	var b := (c.global_transform * c._view.transform).basis
	r.global_transform = Transform3D(b.scaled_local(guest.scale), c.seat(1) - b.y * r.seated_hip_height())


## A place on a road near by, not on a flyover.
func _somewhere(p: Vector3) -> Vector3:
	var list: Array = []
	for i in D29Plan.edges_near(p, n_("to_max")):
		var e: Dictionary = D29Plan.edges[i]
		if e["deck"] or float(e["w"]) < 7.0 or float(e["len"]) < 25.0:
			continue
		var pts: PackedVector3Array = e["pts"]
		var q := pts[pts.size() / 2].lerp(pts[pts.size() / 2 - 1], 0.5)
		var d := q.distance_to(p)
		if d > n_("to_min") and d < n_("to_max"):
			list.append(q)
	list.shuffle()
	for q: Vector3 in list.slice(0, 12):
		var w := D29Plan.way(p, q)
		var long := 0.0
		for i in range(1, w.size()):
			long += w[i].distance_to(w[i - 1])
		if long < n_("to_max") * 2.2:
			return q
	return list[0] if not list.is_empty() else Vector3.INF


func _no_guest() -> void:
	guest = {}
	guest_ = ""
	to = Vector3.INF
	_next_hail = _rng.randf_range(n_("hail_min"), n_("hail_max"))


## He stands beside the vehicle again. False: there is no room (then he is just gone).
func _stands_beside(p: Dictionary, c: D24Car) -> void:
	var r: D4Rig = p.rig
	var q := garage._place_beside(c, -1.0 if garage.driving else 1.0)
	p.at = q if q != Vector3.INF else c.to_global(Vector3(1.4, 0, 0))
	p.yaw = c.rotation.y
	r.rotation = Vector3.ZERO
	r.scale = p.scale
	r.add_to_group(D28People.GROUP)
	people._put2(p)


## On along the nearest footpath, as before.
func _walks_on(p: Dictionary) -> void:
	var n := D29Plan.near(p.at, false)
	p.edge = n["edge"]
	p.dir = 1 if _rng.randf() < 0.5 else -1
	var best := PackedVector3Array()
	var least := INF
	for s: float in [1.0, -1.0]:
		if D29Plan.no_path(p.edge, p.dir, s):
			continue
		var line := D29Plan.footpath(p.edge, p.dir, s)
		for i in range(1, line.size()):
			var q := Geometry3D.get_closest_point_to_segment(p.at, line[i - 1], line[i])
			var d := q.distance_to(p.at)
			if d < least:
				least = d
				p.side = s
				best = PackedVector3Array([q])
				best.append_array(line.slice(i))
	if best.is_empty():
		p.run = Vector3.RIGHT.rotated(Vector3.UP, _rng.randf() * TAU)
		people._do(p, "flee")
		return
	p.path = best
	p.wait = 0.0
	p.want = 0.0
	people._do(p, "walk")


func _dropped(c: D24Car) -> void:
	counts.dropped += 1
	var p := guest
	_stands_beside(p, c)
	_say("thanks")
	_walks_on(p)
	map.target = Vector3.INF
	D22Tokens.add(int(n_("earns")))
	AudioCues.play("counter_success", 1.1)
	map.say(s_("earned") % [int(n_("earns")), D22Tokens.total()])
	_no_guest()


## Player 1 has left the vehicle before they were there.
func _leaves_guest() -> void:
	counts.left += 1
	var p := guest
	var c := garage._last_own if garage._last_own else garage.cars[0]
	map.target = Vector3.INF
	map.say(s_("cancelled"))
	_stands_beside(p, c)
	var fights := (_rng.randf() < n_("fights") if luck < 0.0 else luck > 0.5) and not garage.thrown and metors != null and metors.brawl == null and metors._may_fight(walk.at)
	_say("angry" if fights else "grumbles")
	AudioCues.play("driver_yell", _rng.randf_range(1.0, 1.15))
	if not fights:
		_walks_on(p)
		p.said = 0.0
		_no_guest()
		return
	var looks: Array = Config.value("d27_people", "gauhati")
	var me := _fighter(looks[int(p.look) % looks.size()])
	var m := metors.foreign(me, p.at, p.yaw, null, "guest")
	m.word.text = (p.word as Label3D).text
	m.said = 0.0
	m.far = n_("chases")
	m.patience = 25.0
	people._do(p, "off")      # (his body of the street is free for somebody else)
	metors._go(m, D29Metors.S.ANGRY)
	_no_guest()
