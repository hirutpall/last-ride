class_name D28Downed
extends Node
## Draft 28: now and then in a shoot-out (palace, roofs, island) a friend is hit and goes down on his knee; HELP over his head
## (D28Help). Player 1 runs to him and presses REVIVE (the blue button, SPACE). Nobody dies: when the fight is over he gets up by
## himself after a moment, so the story never waits for it. Made by D22Story.begin and D24Crew.town. Numbers, words: [d28_downed].
## The friends of the rooftop fight with bare hands: D28RoofHelp.

const LIB := "d28"

static var _lib: AnimationLibrary

var story: D22Story
var watch: D22Watch
var walk: D22Walk
var who: D22Mate          # who is down (one at a time)
var help: D28Help
var counts := {"down": 0, "revived": 0, "alone": 0}   # tests
var _script := 0
var _next := 0.0
var _in_fight := 0
var _was_fight: Node
var _calm := 0.0
var _busy := false


static func f(key: String) -> float:
	return float(Config.value("d28_downed", key))


static func s(key: String) -> String:
	return str(Config.value("d28_downed", key))


static func allowed() -> bool:
	return Config.has_value("d28_downed", "enabled") and bool(Config.value("d28_downed", "enabled"))


## The clip "d28/down": on one knee, a hand on the wound, breathing, as long as it takes.
static func give(rig: D4Rig) -> void:
	D20Friend.give(rig)
	if _lib == null:
		_lib = AnimationLibrary.new()
		_lib.add_animation("down", D19Moves._clip(rig, [[0.0, "fd_knee", [6, 8, 0]], [0.75, "fd_breath", [2, 4, 0]], [1.5, "fd_knee", [6, 8, 0]]], true))
	D4Animations.more[LIB] = _lib
	if not rig.anim.has_animation_library(LIB):
		rig.anim.add_animation_library(LIB, _lib)


static func start(st: D22Story) -> void:
	if not allowed():
		return
	var d := D28Downed.new()
	d.name = "Downed"
	d.story = st
	d.watch = st.watch
	d.walk = st.walk
	st.add_child(d)
	var before := d.walk.extra
	d.walk.extra = func() -> Dictionary:
		var a := d.offer()
		return a if not a.is_empty() else before.call() if before.is_valid() else {}


func offer() -> Dictionary:
	if near() and not _busy:
		return {"kind": "do", "text": s("text"), "do": revive}
	return {}


func near() -> bool:
	return who != null and is_instance_valid(who) and who.position.distance_to(walk.at) < f("reach") and not _busy


func _process(delta: float) -> void:
	if walk == null or walk.ui == null or delta == 0.0:
		return
	if help == null:
		help = D28Help.make(walk.ui)
	if who and (not is_instance_valid(who) or not who.scripted or who._script != _script):   # (something else has taken him along)
		_forget()
	help.at = {str(who.name): watch.to_global(who.position + Vector3.UP * 1.75)} if who else {}
	if who:
		if who.rig.current() != LIB + "/down":
			who.rig.play(LIB + "/down", 1.0, 0.25)
		_calm = _calm + delta if watch.shootout == null else 0.0
		if _calm > f("alone") and not _busy:
			counts["alone"] += 1
			_up("up_alone")
		return
	if watch.shootout == null:
		_was_fight = null
		return
	if watch.shootout != _was_fight:
		_was_fight = watch.shootout
		_in_fight = 0
		_next = randf_range(f("first_min"), f("first_max"))
	_next -= delta
	if _next <= 0.0:
		_next = randf_range(f("again_min"), f("again_max"))
		if _in_fight < int(f("most")) and randf() < f("chance"):
			_hit_one()


## Somebody who sees him shoots at him.
func _hit_one() -> void:
	var list := story.mates.filter(func(m: D22Mate) -> bool: return m.follows and not m.scripted and not m._copying and m._path.is_empty() and absf(m.position.y - walk.at.y) < 1.5 and m.position.distance_to(walk.at) < 14.0)
	list.shuffle()
	for m: D22Mate in list:
		for e: D22Shootout.Man in watch.shootout.men:
			if is_instance_valid(e.g) and e.g.alive() and not e.g.held and e.g.armed and watch.ray(e.g.position + Vector3.UP * 1.45, m.position + Vector3.UP * 1.2).is_empty():
				down(m, e.g)
				return


func down(m: D22Mate, by: D22Sentry = null) -> void:
	who = m
	_calm = 0.0
	_in_fight += 1
	counts["down"] += 1
	m.begin_script()
	_script = m._script
	give(m.rig)
	var chest := m.position + Vector3.UP * 1.15
	if by:
		var from := by.position + Vector3.UP * 1.4
		m.look(((from - m.position) * Vector3(1, 0, 1)).normalized())
		watch.pistol.trace(from, chest, Color(1.0, 0.8, 0.45, 0.8), 1.0)
		watch.pistol._blood(chest)
		D22Wounds.hit(m.rig, "chest", watch.to_global(chest), from.direction_to(chest))
	AudioCues.play("npc_hit", 0.85)
	AudioCues.play("heavy_warning", 1.3)
	m.rig.anim.speed_scale = 1.0
	m.rig.play(LIB + "/down", 1.0, 0.18)
	watch.sniper.say(s("hit") % m.name)
	print("[D28Downed] %s is down, %.1f m away (d28_downed.gd down; [d28_downed])" % [m.name, m.position.distance_to(walk.at)])


## The blue button beside him.
func revive() -> void:
	if who == null or _busy:
		return
	_busy = true
	if watch.first:
		watch.first.done("revive")
	var m := who
	var solo := story.solo
	story.solo = true
	var to := (m.position - walk.at) * Vector3(1, 0, 1)
	if to.length() > 0.1:
		walk._face(to.normalized())
	var long := f("seconds")
	walk.rig.play("hg/use", walk.rig.length_of("hg/use") / long)
	AudioCues.play("cloth_change", 1.2)
	var t := 0.0
	while t < long and who == m and is_instance_valid(m):
		await get_tree().process_frame
		if not is_inside_tree():
			return
		t += get_process_delta_time()
		help.done = clampf(t / long, 0.0, 1.0)
	help.done = 0.0
	story.solo = solo
	_busy = false
	if who == m and is_instance_valid(m):
		counts["revived"] += 1
		AudioCues.play("counter_success", 1.1)
		_up("up")


func _up(word: String) -> void:
	var m := who
	who = null
	_calm = 0.0
	if _next < f("again_min"):
		_next = randf_range(f("again_min"), f("again_max"))
	D22Wounds.clear(m.rig)
	watch.sniper.say(s(word) % m.name)
	print("[D28Downed] %s is up again: %s (d28_downed.gd _up)" % [m.name, word])
	m.end_script()


func _forget() -> void:
	if is_instance_valid(who):
		D22Wounds.clear(who.rig)
	who = null
