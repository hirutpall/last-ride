class_name D22First
extends Node
## Draft 22: the first time a new fighting move is possible: the game goes into slow motion, a hint stands at the top
## of the screen and its button (or icon) glows until he presses it. Every move once; which ones he knows is kept in
## `file`. If the chance is gone before he has pressed, it comes again next time.
## Does it go wrong (the chance is gone, the move fails, he is shot down or seen meanwhile), then everything goes back
## to the moment the hint began (_remember, put_back) and it is shown again, at most `tries` times. What he has got
## before stays: the dead stay dead, no bullet is lost. A move counts as known only once it has worked (_judge).
## A new move: a line in OFFERS here (when it is possible, which button), `<id>_big`, `<id>_small` in [d22_first],
## and `watch.first.done("<id>")` where it begins. Moves that only look different now get none.

## In this order, if several are possible at once. Text and switches: [d22_first].
const OFFERS := ["revive", "katana", "cover", "prone", "wall", "pillar", "vault", "power", "drop", "chain", "whistle", "behind", "pull", "shield", "throw", "taunt", "disarm", "fist", "reload"]

static var file := "user://techniques.cfg"  # (tests: another one)
static var known := {}
static var _read := ""

var watch: D22Watch
var walk: D22Walk
var pistol: D22Pistol
var now := ""             # the move he is being shown
var _t := 0.0
var _rest := 0.0
var _seen := {}           # id -> seconds it has been possible
var _gone := 0.0
var _slow := false
var trial := ""           # he has pressed: does it work?
var snap := {}            # the moment the hint began
var _tried := {}          # id -> how often it went back
var _trial_t := 0.0
var _calm := 0.0          # seconds the move has been over without success
var _off := 0.0
var _going := false       # it is going back just now
var _view: Control
var _big: Label
var _small: Label


static func _f(key: String) -> float:
	return float(Config.value("d22_first", key))


static func allowed() -> bool:
	return Config.has_value("d22_first", "enabled") and bool(Config.value("d22_first", "enabled"))


static func knows(id: String) -> bool:
	if _read != file:
		_read = file
		known = {}
		var c := ConfigFile.new()
		if c.load(file) == OK:
			for k in c.get_section_keys("known") if c.has_section("known") else PackedStringArray():
				known[k] = bool(c.get_value("known", k))
	return known.get(id, false)


static func learn(id: String) -> void:
	if knows(id):
		return
	known[id] = true
	var c := ConfigFile.new()
	for k: String in known:
		c.set_value("known", k, known[k])
	c.save(file)


func begin(w: D22Watch) -> void:
	watch = w
	walk = w.walk
	pistol = w.pistol
	_view = Control.new()
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.visible = false
	walk.ui.add_child(_view)
	_view.draw.connect(_draw)
	for k in 2:
		var l := Label.new()
		l.set_anchors_preset(Control.PRESET_TOP_WIDE)
		l.offset_top = 26 + k * 74
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 58 if k == 0 else 30)
		l.add_theme_color_override("font_color", Color(1.0, 0.82, 0.3) if k == 0 else Color.WHITE)
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		l.add_theme_constant_override("outline_size", 14)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_view.add_child(l)
		if k == 0:
			_big = l
			AudioCues.hints(l)
		else:
			_small = l
			D42Hint.attach(_big, [_small])


func _exit_tree() -> void:
	D17GameSpeed.clear("d22_first")


## Is that move possible just now?
func _can(id: String) -> bool:
	var take := watch.take
	var armed := pistol.has and not pistol.thrown
	match id:
		"revive":
			var d := watch.story.get_node_or_null("Downed") as D28Downed if watch.story else null
			return d != null and d.near() and walk.action.get("kind", "") == "do"
		"katana":
			return watch.katana != null and watch.katana.target != null
		"cover":
			return watch.shootout != null and not walk.cover.on and not pistol.aiming and not walk.cover._near().is_empty()
		"prone", "wall", "pillar", "vault":
			return pistol.env != null and pistol.env.ready() and pistol.env.first_one(id) != null
		"power":
			return take.how == "power" and take.victim != null
		"drop":
			return take.how == "drop" and take.victim != null
		"chain":
			return take.second != null and take.victim != null or watch.calls != null and watch.calls.pair_spot != Vector2.INF
		"whistle":
			return watch.calls != null and watch.calls.whistle_spot != Vector2.INF
		"behind":
			return take.how == "behind" and take.victim != null
		"pull":
			return take.how == "cover" and take.victim != null and walk.cover.on
		"shield":
			return armed and knows("behind") and pistol.shield != null and take.victim != null and take.how in ["behind", "cover"]
		"disarm", "fist":
			return take.how == id and take.victim != null
		"throw":
			return pistol._can_throw() and pistol._throw_target() != null
		"reload":
			return pistol.mag != null and pistol.mag.spot != Vector2.INF and pistol.loaded > 0
		"taunt":
			return pistol.rush != null and walk.cover.on and pistol.rush.ready() and not pistol.rush._reachable().is_empty()
	return false


## The middle of what glows, and how big it is.
func _ring() -> Vector3:
	if now in ["prone", "wall", "pillar", "vault"]:
		var g := pistol.env.first_one(now)
		if g:
			var s: Vector2 = pistol.env._spots[g]
			return Vector3(s.x, s.y, D22Env._f("icon_px") + 8.0)
		return Vector3.ZERO
	if now in ["chain", "whistle"] and watch.calls:
		var s := watch.calls.pair_spot if now == "chain" else watch.calls.whistle_spot
		if s != Vector2.INF:
			return Vector3(s.x, s.y, D22Calls._f("icon_px") + 8.0)
	if now == "reload":
		var at := pistol.mag.spot if pistol.mag else Vector2.INF
		return Vector3(at.x, at.y, D22Mag._f("icon_px") + 6.0) if at != Vector2.INF else Vector3.ZERO
	var b: TouchButton = {"cover": walk.cover._button, "throw": pistol._shoot, "taunt": pistol.rush._button if pistol.rush else null, "revive": walk._act}.get(now, watch.take._button)
	return Vector3(b.position.x + b.size.x / 2.0, b.position.y + b.size.y / 2.0, b.size.x / 2.0) if b else Vector3.ZERO


## He has done it: known from now on.
func done(id: String) -> void:
	if now == id:
		_end(1.5)
		if _f("tries") > 0.0 and not knows(id) and not snap.is_empty():
			trial = id
			_trial_t = 0.0
			_calm = 0.0
			return
	if trial == id:
		return
	learn(id)


# --- it has gone wrong: back to where the hint began ---------------------------------------------------------------------

## Who it is about.
func _who(id: String) -> D22Sentry:
	match id:
		"prone", "wall", "pillar", "vault":
			return pistol.env.first_one(id)
		"throw":
			return pistol._throw_target()
		"katana":
			return watch.katana.target
		"revive", "cover", "taunt", "reload", "whistle":
			return null
		"chain":
			if watch.take.victim == null and watch.calls and watch.calls.pair.size() == 2:
				return watch.calls.pair[0]
	return watch.take.victim


func _remember(id: String) -> Dictionary:
	var s := {"id": id, "who": _who(id), "other": watch.take.second if id == "chain" else null, "at": walk.at, "yaw": walk.yaw, "health": walk.health, "cover": walk.cover.on,
			"loaded": pistol.loaded, "spare": pistol.spare, "thrown": pistol.thrown, "power": watch.take.power, "men": [], "guards": []}
	for g in watch.guards:
		if g.alive() and not g.held and g.position.distance_to(walk.at) < 45.0:
			s["guards"].append({"g": g, "p": g.position, "y": g.rotation.y, "level": g.level, "mode": g.mode, "at": g._at, "round": g._round.duplicate(), "way": g._way.duplicate(), "t": g._t, "base": g._base,
					"hunt": g._hunt, "spot": g._spot, "spot_level": g._spot_level, "careful": g.careful, "roused": g.roused, "hits": g.hits, "surprised": g.surprised, "armed": g.armed})
	if watch.shootout:
		for m: D22Shootout.Man in watch.shootout.men:
			s["men"].append({"g": m.g, "spot": m.spot.duplicate()})
	return s


func goes_back() -> bool:
	var id := now if now != "" else trial
	if id == "revive":     # (nothing goes back for that)
		return false
	return id != "" and not _going and not snap.is_empty() and snap["id"] == id and int(_tried.get(id, 0)) < int(_f("tries"))


## D22Watch.spotted: seen while he should have taken him down quietly.
func spoils(g: D22Sentry) -> bool:
	if not goes_back() or not (snap["men"] as Array).is_empty() or walk.busy or pistol.shield and pistol.shield.guard:
		return false
	g.mode = D22Sentry.Mode.ROUND
	g.notice = 0.0
	_again()
	return true


func _again() -> void:
	if not goes_back():
		return
	_going = true
	_clear_view()
	walk.busy = true
	var blind := watch.blind
	watch.blind = true
	var dark := ColorRect.new()
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dark.color = Color(0, 0, 0, 0)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	walk.ui.add_child(dark)
	var tw := create_tween().set_ignore_time_scale()
	tw.tween_property(dark, "color:a", 1.0, 0.2)
	await tw.finished
	_going = false
	watch.blind = blind
	if not watch.sniper._down:  # (then D22Sniper._fall does it)
		put_back()
	tw = create_tween().set_ignore_time_scale()
	tw.tween_property(dark, "color:a", 0.0, 0.3)
	tw.tween_callback(dark.queue_free)


func put_back() -> void:
	var id := str(snap["id"])
	_tried[id] = int(_tried.get(id, 0)) + 1
	print("[D22First] %s went wrong: back to where the hint began, time %d (d22_first.gd put_back; [d22_first] tries)" % [id, _tried[id]])
	_clear_view()
	trial = ""
	pistol.drop_all()
	pistol._unlock()
	var fight := watch.shootout
	if fight and (snap["men"] as Array).is_empty():
		for m in fight.men:
			if is_instance_valid(m.g) and m.g.alive():
				m.g.mode = D22Sentry.Mode.ROUND
		fight.drop()
		watch.blind = false
	for e: Dictionary in snap["guards"]:
		var g: D22Sentry = e["g"]
		if not is_instance_valid(g) or not g.alive() and g != snap["who"] and g != snap["other"] or g.held and g.alive() and g != snap["who"]:
			continue  # (dead stays dead: only the one it is about gets up again)
		if not g.alive():
			g.reset()
		g.held = false
		g.position = e["p"]
		g.rotation = Vector3(0, e["y"], 0)
		g.level = e["level"]
		g._round = (e["round"] as Array).duplicate()
		g._at = e["at"]
		g._way = (e["way"] as Array).duplicate()
		g._t = e["t"]
		g._base = e["base"]
		g._hunt = e["hunt"]
		g._spot = e["spot"]
		g._spot_level = e["spot_level"]
		g.careful = e["careful"]
		g.roused = e["roused"]
		g.hits = e["hits"]
		g.surprised = e["surprised"]
		g.notice = 0.0
		g.stun = 0.0
		if e["mode"] != D22Sentry.Mode.SHOOT or fight == null:
			g.mode = e["mode"] if e["mode"] not in [D22Sentry.Mode.SEEN, D22Sentry.Mode.SHOOT] else D22Sentry.Mode.ROUND
		g.arm(e["armed"])
		pistol._hurt.erase(g)
		var gun := pistol.gun_of(g)
		if g.armed and not gun.is_empty():
			pistol.lying.erase(gun)
			(gun["node"] as Node3D).queue_free()
		if g.rig:
			g.rig.anim.speed_scale = 1.0
			g.rig.position = Vector3.ZERO
			g.rig.play("hg/alert")
	pistol.loaded = maxi(pistol.loaded, snap["loaded"])
	pistol.spare = maxi(pistol.spare, snap["spare"])
	if id == "throw":  # (with an empty gun, or there is nothing to throw)
		pistol.loaded = 0
		pistol.spare = 0
	if pistol.thrown and not snap["thrown"]:
		pistol.thrown = false
		D22Hands.pose(walk.rig, 1, "grip")
		for e: Dictionary in pistol.lying.duplicate():
			if e.has("gun") and e["of"] == null and int(e["n"]) == 0:
				pistol.lying.erase(e)
				(e["node"] as Node3D).queue_free()
	watch.take.power = watch.take.power or snap["power"]
	walk.health = maxf(snap["health"], _f("health"))
	walk.put(snap["at"], snap["yaw"])
	walk.rig.anim.speed_scale = 1.0
	if not (snap["men"] as Array).is_empty():
		var men: Array = (snap["men"] as Array).filter(func(e: Dictionary) -> bool: return is_instance_valid(e["g"]) and (e["g"] as D22Sentry).alive())
		if fight:  # who has come in since stays in
			for m in fight.men:
				if m.g.alive() and not men.any(func(e: Dictionary) -> bool: return e["g"] == m.g):
					men.append({"g": m.g, "spot": m.spot})
			fight.drop()
		watch.shootout = D22Shootout.new()
		watch.add_child(watch.shootout)
		watch.shootout.resume(watch, men)
	if snap["cover"]:
		walk.cover.press()
	_rest = 0.3


func _judge(real: float) -> void:
	var who: Variant = snap["who"]
	var dead: bool = who != null and (not is_instance_valid(who) or not (who as D22Sentry).alive())
	var good := dead
	match trial:
		"cover":
			good = walk.cover.on
		"shield":
			good = dead or pistol.shield.guard != null
		"throw":
			good = dead or who != null and pistol.thrown and ((who as D22Sentry).stun > 0.0 or not (who as D22Sentry).armed)
		"disarm":
			good = dead or not pistol.bare()
		"fist":
			good = dead or (who as D22Sentry).stun > 0.0
		"reload", "whistle", "revive":
			good = true
		"taunt":
			good = pistol.rush.kills > 0 or watch.shootout == null
	_trial_t += real
	if good or _trial_t > 25.0:
		learn(trial)
		trial = ""
		return
	var on := walk.busy or pistol.disarm != null and pistol.disarm.on or pistol.env != null and pistol.env.on or pistol.rush != null and pistol.rush.on or pistol.shield != null and pistol.shield.guard != null or who != null and (who as D22Sentry).held or watch.arena != null
	_calm = 0.0 if on else _calm + real
	if _calm > 1.3:
		if goes_back():
			_again()
		else:
			trial = ""  # (often enough: it comes again next time)


## Something quite different has been started: that is his own wish.
func _other() -> bool:
	return pistol.disarm != null and pistol.disarm.on or watch.arena != null or walk.scoped or walk.flying or pistol.picking or pistol.env != null and pistol.env.on or pistol.rush != null and pistol.rush.on or pistol.shield != null and pistol.shield.guard != null


func _quiet() -> bool:
	return pistol == null or pistol.lesson != null or watch.arena != null or walk.scoped or walk.flying or not walk.ui.visible or watch.sniper._down or pistol.picking or walk.busy and not pistol.aiming or pistol.env != null and pistol.env.on or pistol.rush != null and pistol.rush.on or pistol.shield != null and pistol.shield.guard != null


func _process(delta: float) -> void:
	if walk == null or walk.ui == null or not allowed():
		return
	var real := delta / maxf(Engine.time_scale, 0.05)
	_rest = maxf(_rest - real, 0.0)
	if _going:
		return
	if watch.sniper._down:
		if _slow:
			_slow = false
			D17GameSpeed.clear("d22_first")
		return
	if trial != "":
		_judge(real)
		return
	if now != "":
		_t += real
		if _other():
			_end(0.5)
			return
		if _quiet():  # (a jump, a step: when it is over one sees whether the chance is still there)
			_off += real
			if _slow:
				_slow = false
				D17GameSpeed.clear("d22_first")
			if _off > 4.0:
				_end(0.5)
			return
		_off = 0.0
		_gone = 0.0 if _can(now) else _gone + real
		if _gone > _f("grace"):  # the chance is gone
			if goes_back():
				_again()
			else:
				_end(2.0)
			return
		if _slow and _t > _f("patience"):  # he does not want it: the game goes on, the button glows on
			_slow = false
			D17GameSpeed.clear("d22_first")
		_view.queue_redraw()
		return
	if _rest > 0.0 or _quiet():
		_seen.clear()
		return
	for id: String in OFFERS:
		if knows(id) or id in (Config.value("d22_first", "without") as Array):
			continue
		_seen[id] = float(_seen.get(id, 0.0)) + real if _can(id) else 0.0
		if float(_seen[id]) >= _f("after"):
			_show(id)
			return


func _show(id: String) -> void:
	if snap.get("id", "") != id:
		_tried.erase(id)
	now = id
	snap = _remember(id)
	_off = 0.0
	_t = 0.0
	_gone = 0.0
	_seen.clear()
	_slow = true
	_big.text = str(Config.value("d22_first", id + "_big"))
	_small.text = str(Config.value("d22_first", id + "_small"))
	_view.visible = true
	walk.hint.visible = false
	D17GameSpeed.slow("d22_first", _f("slow"))
	AudioCues.play("fight_slowmo_in")
	print("[D22First] shows %s (d22_first.gd _show; [d22_first])" % id)


func _end(rest: float) -> void:
	_rest = rest
	_clear_view()


func _clear_view() -> void:
	now = ""
	_view.visible = false
	walk.hint.visible = true
	if _slow:
		AudioCues.play("fight_slowmo_out")
	_slow = false
	D17GameSpeed.clear("d22_first")


func _draw() -> void:
	var r := _ring()
	if now == "" or r == Vector3.ZERO:
		return
	var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.007)
	var c := Vector2(r.x, r.y)
	for i in 4:  # a soft glow, then the ring
		_view.draw_arc(c, r.z + 8.0 + i * 7.0 + beat * 8.0, 0, TAU, 48, Color(1.0, 0.82, 0.3, (0.34 - i * 0.075) * (0.5 + 0.5 * beat)), 9.0, true)
	_view.draw_arc(c, r.z + 7.0 + beat * 8.0, 0, TAU, 48, Color(1.0, 0.9, 0.5, 1.0 - beat * 0.35), 6.0, true)
