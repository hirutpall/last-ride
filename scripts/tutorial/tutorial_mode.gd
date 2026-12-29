class_name TutorialMode
extends Node
## Draft 14 U4-U6: the combat tutorial ([tutorial] in data/draft4.cfg).
## A practice round in the fight yard at the very start of the game, before
## the ride. Driver A (the ride's driver, standing to the side) talks; five
## practice drivers (the real D4Driver rig and builds) attack only when a
## lesson says so. When the last lesson ends: a line, a fade, and the scene
## reloads exactly like a restart, with the "done" flag saved, so the ride
## starts as it always has.
##
## It runs the REAL fight (D5Session) and changes nothing in it for the real
## game. Everything below is set on this tutorial's own fight objects only
## (none of it is a config value, and the scene reload throws it all away):
##  - D4Ending.counting kept false: no countdown and no police;
##  - the countdown label hidden (shown frozen in lesson 12 only);
##  - Player 1's health back to full below refill_below and between lessons
##    (D4Player.set_health): he can't die;
##  - D4Reinforcements.builds set to practice_builds, then arrive_now(): the
##    five practice drivers and their autos are there from the start (no
##    phone call), and D5Crowd.arrive_from_autos gives the bystanders;
##  - Driver A of the fight is taken out (D4Fight.drivers.erase; hidden, still): the
##    ride's Driver node stands at the side instead and faces Player 1;
##  - D5Brain: its own slot filling is held off (_fill_wait) and this script
##    hands the attacker slots to the drivers a lesson picks, and picks the
##    next wave's kind (force_next); lesson 4 makes every member of a heavy
##    wave heavy (_w.heavy_member_chance); lessons 11 and 12 give the brain
##    back its normal control;
##  - D6Attacks.force: "none" (no charges or grabs) except in lesson 5;
##  - D5Joins off (process) until lesson 11, which makes one bystander join
##    against Player 1 and call for backup, then one join his side;
##  - from lesson 8 the practice drivers go down after knockdown_strikes
##    strikes and then need the finisher (D4Driver._needed).
## No rain: the rain only starts with the snap, and EnvRain isn't made.

signal finished(skipped: bool)

const SAVE_PATH := "user://tutorial.cfg"
const LESSONS := 12
## Draft 15: the order the lessons run in. 13 (the power-up kick) and 14 (the
## Level 2 FINISHER button) come after the execution lesson; they are left
## out when Level 2 has no button ([power_taunt_l2] enabled / finisher_button).
const ORDER := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 13, 14, 11, 12]

## Set by the pause menu's "Replay tutorial": the next scene load runs it.
static var replay_next := false

## For tests and the debug text.
var lesson := 0
var passed: Array = []
var skipped_lessons: Array = []
var tries := 0
var ended := false
var session: D5Session

var main: Node
var ui: TutorialUI
var fight: D4Fight
var _yard: Node3D
var _centre := Vector3.ZERO
var _fwd := Vector3.FORWARD
var _speaker: Node3D
var _marker: MeshInstance3D
## The lesson's counters (reset at each lesson) and its state.
var _n := {}
var _try_clock := 0.0
var _skip_lesson := false
var _pass_now := false
## Attack control: "" (nobody attacks), "light" or "heavy"; how many drivers
## hold a slot; the drivers allowed to (empty: any practice driver).
var _attack := ""
var _holders := 0
var _pool: Array = []
var _brain_free := false
var _charge_watch := {}  # driver -> {t, dashed, hit}
var _last_combo := 0
var _calling := false
var _call_wait := 0.0
## Draft 17: the practice drivers off the field, and the phase count.
var _bench: Array = []
var phase := 0
var phases_total := 0
## Draft 17: the finishers shown so far in the Power-up Level 2 phase.
var shown_finishers: Array = []


## The tutorial should run now: on, and not done yet (or replay asked).
static func wanted() -> bool:
	if not (Config.has_value("tutorial", "enabled") and bool(Config.value("tutorial", "enabled"))):
		return false
	return replay_next or not is_done()


static func is_done() -> bool:
	var f := ConfigFile.new()
	if f.load(SAVE_PATH) != OK:
		return false
	return bool(f.get_value("tutorial", "done", false))


static func save_done() -> void:
	var f := ConfigFile.new()
	f.load(SAVE_PATH)
	f.set_value("tutorial", "done", true)
	f.save(SAVE_PATH)


func _f(key: String) -> float:
	return float(Config.value("tutorial", key))


func _s(key: String) -> String:
	return str(Config.value("tutorial", key)) if Config.has_value("tutorial", key) else ""


# --- Start -----------------------------------------------------------------------

func begin(m: Node) -> void:
	replay_next = false
	main = m
	for i in 5:  # the yard is added a frame after the road is built
		_yard = main.find_child("FightYard", true, false) as Node3D
		if _yard:
			break
		await get_tree().process_frame
	var road := main.get_node_or_null("Road") as Node3D
	if road:
		road.visible = false
		road.process_mode = Node.PROCESS_MODE_DISABLED
	if _d17():
		# Draft 17: a plain practice arena away from the road and the yard.
		if _yard:
			_yard.visible = false
		_centre = Config.value("d17_tutorial", "arena_at")
		_fwd = Vector3.FORWARD
		add_child(_build_arena(_centre))
	else:
		if _yard:
			_yard.visible = true
		var yd := _f("yard_distance")
		_centre = _yard.to_global(Track.point(yd)) if _yard else Track.point(yd)
		_fwd = (_yard.global_transform.basis * (Track.point(1.0) - Track.point(0.0))).normalized() if _yard \
				else (Track.point(1.0) - Track.point(0.0)).normalized()
	var side := _fwd.cross(Vector3.UP).normalized()  # right of the yard road
	# The ride's pieces step aside (as main._start_draft4_fight does).
	for who: Node3D in [main.player, main.auto]:
		who.visible = false
		who.process_mode = Node.PROCESS_MODE_DISABLED
		who.global_position += Vector3.DOWN * 100.0
	main.hud.visible = false
	main.debug_label.visible = false
	# The fight: Player 1 on the centre line, "Driver A" out of the way.
	session = D5Session.new()
	session.name = "Draft4Fight"
	main.d4 = session
	main.add_child(session)
	session.start(_centre - _fwd * 2.0, _centre + _fwd * 40.0, _centre, _fwd)
	if session.power_l2:
		session.power_l2.by_combo = false      # Draft 42: here the lessons give the power moves, not the hits
	session.restart_requested.connect(main._restart)
	fight = session.fight
	var a: Node3D = fight.drivers[0]
	fight.drivers.erase(a)  # (kept, hidden and still: nothing that remembers him breaks)
	a.visible = false
	a.process_mode = Node.PROCESS_MODE_DISABLED
	a.global_position += Vector3.DOWN * 100.0
	var builds: Array = []
	for b: String in Config.value("tutorial", "practice_builds"):
		builds.append(D4Builds.Build.get(b.to_upper(), D4Builds.Build.NORMAL))
	session.reinforcements.builds = builds
	session.reinforcements.arrive_now()
	if _d17():
		_autos_to_edge()  # Draft 17: parked round the arena edge, out of the camera's way
	session.crowd.arrive_from_autos(session.reinforcements.npc_autos())
	session.joins.process_mode = Node.PROCESS_MODE_DISABLED
	session.attacks.force = "none"
	session.attacks.opening_done = true
	session.ending.no_police = true  # Draft 17: no police, no countdown
	session.ending.counting = false
	session.hud.countdown_label.visible = false
	if _d17():
		for d: D4Driver in fight.drivers.duplicate():
			if not d.is_npc:
				_bench_driver(d)  # Draft 17: they come in lesson by lesson
	# Driver A: the ride's driver, at the side, facing Player 1.
	_speaker = main.driver
	_speaker.set_active(true)
	_speaker.place(_centre + side * -_f("speaker_side") - _fwd * _f("speaker_back"), 0.0)
	_speaker.look_target = fight.player
	ui = TutorialUI.new()
	ui.name = "TutorialUI"
	add_child(ui)
	ui.setup(self, session)
	ui.skip_tutorial_confirmed.connect(func() -> void: _finish(true))
	ui.skip_lesson_pressed.connect(func() -> void: _skip_lesson = true)
	_connect_signals()
	_run()


func _connect_signals() -> void:
	fight.counter_landed.connect(func(_d: Node3D, place: int) -> void:
		_add("counters")
		if place >= 1:
			_add("chain_counters"))
	fight.counter_started.connect(func(d: Node3D) -> void:
		if d is D4Driver and d.heavy:
			_add("heavy_counters"))
	# The practice fight never ends: the last driver standing can no longer
	# be knocked down (so no finisher, no "fight over", no police).
	fight.driver_out.connect(func(_d: Node3D) -> void: _keep_one())
	fight.player_hit.connect(func(_d: Node3D) -> void:
		_add("hits")
		if lesson in [3, 4, 6, 9]:
			_fail())
	fight.strike_landed.connect(func(d: Node3D, _heavy: bool) -> void:
		var who: Array = _n.get("struck", [])
		if not who.has(d):
			who.append(d)
		_n.struck = who)
	fight.driver_knocked_down.connect(func(_d: Node3D, _k: int) -> void: _add("knockdowns"))
	fight.finisher_landed.connect(func(_d: Node3D) -> void: _add("finishers"))
	fight.dashed.connect(_on_dashed)
	var at := session.attacks
	at.charge_started.connect(func(d: Node3D) -> void: _charge_watch[d] = {"t": 0.0, "dashed": false, "hit": false, "kind": "charge"})
	at.grab_started.connect(func(d: Node3D) -> void: _charge_watch[d] = {"t": 0.0, "dashed": false, "hit": false, "kind": "grab"})
	at.charge_hit.connect(func(d: Node3D) -> void: _special_hit(d))
	at.grab_hit.connect(func(d: Node3D) -> void: _special_hit(d))
	at.grab_countered.connect(func(d: Node3D) -> void:
		if _charge_watch.has(d):
			_charge_watch[d]["dashed"] = true)
	session.taunt.taunted.connect(func() -> void: _add("taunts"))
	session.taunt.power_strike.connect(func() -> void: _add("power_kicks"))
	if session.taunt.has_signal("registered"):
		session.taunt.registered.connect(func(_d: Node3D) -> void: _add("taunt_counters"))
	session.execution.executed.connect(func(_d: Node3D) -> void: _add("executions"))
	session.execution.window_closed.connect(func(_d: Node3D) -> void:
		if lesson == 10 and _n.get("executions", 0) == 0:
			_fail())
	session.joins.backup_call_ended.connect(func(_e: Node3D, success: bool) -> void:
		if lesson != 11:
			return
		_calling = false
		_call_wait = 2.5  # a moment before the next one tries
		if success:
			_fail()
		else:
			_add("calls_stopped"))
	session.joins.npc_joined.connect(func(_who: Node3D, side_: String) -> void:
		if side_ == "ally":
			_add("allies"))


func _add(key: String, by := 1) -> void:
	_n[key] = int(_n.get(key, 0)) + by


func _special_hit(d: Node3D) -> void:
	if _charge_watch.has(d):
		_charge_watch[d]["hit"] = true
	if lesson == 5:
		_fail()


# --- Each frame ------------------------------------------------------------------

func _process(delta: float) -> void:
	if session == null or fight == null or ended:
		return
	session.ending.counting = false  # no countdown, no police
	if _d17() and lesson >= 1:
		ui.set_goal(_goal_text())
	if lesson != 12:
		session.hud.countdown_label.visible = false
	var p := fight.player
	if p and not p.is_defeated() and p.health < p.max_health * _f("refill_below"):
		p.set_health(p.max_health)
	_drive_brain()
	for d in _charge_watch.keys():
		var w: Dictionary = _charge_watch[d]
		w.t += delta
		if w.t > 3.0:  # the charge or grab is over
			if w.dashed and not w.hit:
				_add("dodged_" + str(w.kind))
			_charge_watch.erase(d)
	if lesson == 2 and p:
		if _last_combo > 0 and p.combo == 0 and int(_n.get("best_combo", 0)) < 8:
			_fail()
		_last_combo = p.combo
		_n.best_combo = maxi(int(_n.get("best_combo", 0)), p.combo)
	if lesson >= 1 and lesson != 12:
		_try_clock += delta
		if _try_clock >= _f("try_seconds"):
			_fail()


## The practice drivers attack only as the lesson says.
func _drive_brain() -> void:
	var b := fight.brain as D5Brain
	if b == null or _brain_free:
		return
	b._fill_wait = 1.0e9  # the brain hands out no slots: this script does
	var holding: Array = []
	for d: D4Driver in fight.drivers:
		if d.has_slot:
			if _attack == "" or (not _pool.is_empty() and not _pool.has(d)) or d.is_npc:
				d.has_slot = false
			else:
				holding.append(d)
	if _attack == "":
		return
	while holding.size() > _holders:
		(holding.pop_back() as D4Driver).has_slot = false
	if holding.size() < _holders:
		var free := fight.drivers.filter(func(d: D4Driver) -> bool:
			return not d.has_slot and not d.is_npc and d.can_fight() and (_pool.is_empty() or _pool.has(d)))
		free.sort_custom(func(x: D4Driver, y: D4Driver) -> bool:
			return x.global_position.distance_to(fight.player.global_position) < y.global_position.distance_to(fight.player.global_position))
		for d: D4Driver in free:
			if holding.size() >= _holders:
				break
			d.take_slot()
			holding.append(d)
	if b.kind == D5Brain.Kind.NONE:
		b.force_next = _attack


func _set_attack(kind: String, holders: int, pool: Array = []) -> void:
	_attack = kind
	_holders = holders
	_pool = pool


# --- Lessons ---------------------------------------------------------------------

func _frame() -> void:
	await get_tree().process_frame
	while get_tree().paused and lesson != 12 and not ended:
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	var t := 0.0
	while t < seconds and not ended:
		await _frame()
		t += get_process_delta_time()


func _say(key: String) -> void:
	var text := _s(key)
	if text == "":
		return
	var parts := text.split("|")
	for i in parts.size():
		AudioCues.play(_s("line_cue"))
		ui.show_line(_s("speaker"), ui.fill(parts[i]))
		if i < parts.size() - 1:
			await _wait(_f("line_time") + _f("line_time_per_char") * parts[i].length())


func _run() -> void:
	await _wait(0.6)
	await _say("intro")
	await _wait(_f("line_time") * 1.5)
	phases_total = ORDER.filter(func(i: int) -> bool: return (i < 13 or _power_lessons()) and not (i == 12 and D18Fight.on())).size()
	for i: int in ORDER:
		if ended:
			return
		if i >= 13 and not _power_lessons():
			continue
		if i == 12 and D18Fight.on():
			continue  # Draft 18: no countdown in the fight any more
		await _lesson(i)
	if ended:
		return
	await _say("outro")
	await _wait(_f("line_time") * 1.2)
	_finish(false)


func _lesson(i: int) -> void:
	lesson = i
	_n = {}
	tries = 0
	_try_clock = 0.0
	_skip_lesson = false
	_pass_now = false
	_last_combo = 0
	ui.set_skip_lesson(false)
	ui.highlight("")
	var p := fight.player
	if p:
		p.set_health(p.max_health)  # health back between lessons
	if _d17():
		phase += 1
		ui.set_phase(phase, phases_total, _title(i))
		await _cast_for(i)
	match i:
		1:
			_set_attack("", 0)
			_make_marker()
			ui.highlight("move")
			await _say("l1")
			while not ended and not _skip_lesson and not _pass_now:
				if _on_marker():
					break
				await _frame()
			_clear_marker()
			if not _skip_lesson and not _pass_now:
				await _say("l1b")
				ui.highlight("move")
				while not ended and not _skip_lesson and not _pass_now and session.glow.target == null:
					await _frame()
		2:
			_set_attack("", 0)
			ui.highlight("attack")
			await _say("l2")
			await _until(func() -> bool: return int(_n.get("best_combo", 0)) >= 8)
			await _done_line("l2_done")
		3:
			_set_attack("light", 1)
			ui.highlight("counter")
			await _say("l3")
			await _until(func() -> bool: return int(_n.get("counters", 0)) >= 3)
		4:
			(fight.brain as D5Brain)._w.heavy_member_chance = 1.0
			_set_attack("heavy", 2)
			ui.highlight("counter")
			await _say("l4")
			await _until(func() -> bool: return int(_n.get("chain_counters", 0)) >= 2)
			(fight.brain as D5Brain)._w.heavy_member_chance = float(Config.value("d5_waves", "heavy_member_chance"))
		5:
			var fat := fight.drivers.filter(func(d: D4Driver) -> bool: return d.build == D4Builds.Build.FAT and d.can_fight())
			session.attacks.force = "charge"
			_set_attack("heavy", 1, fat)
			ui.highlight("dash")
			await _say("l5")
			await _until(func() -> bool: return int(_n.get("dodged_charge", 0)) >= 2)
			if not _skip_lesson:
				session.attacks.force = "grab"
				_set_attack("light", 1)
				await _say("l5b")
				await _until(func() -> bool: return int(_n.get("dodged_grab", 0)) >= 1)
			session.attacks.force = "none"
		6:
			_set_attack("heavy", 1)
			ui.highlight("counter")
			await _say("l6")
			await _until(func() -> bool: return int(_n.get("heavy_counters", 0)) >= 2)
		7:
			_set_attack("light", 3)
			ui.highlight("move")
			await _say("l7")
			await _until(func() -> bool: return (_n.get("struck", []) as Array).size() >= 3)
		8:
			_set_attack("", 0)
			_short_knockdowns()
			ui.highlight("attack")
			await _say("l8")
			await _until(func() -> bool: return int(_n.get("knockdowns", 0)) >= 1 and int(_n.get("finishers", 0)) >= 1)
			await _done_line("l8_done")
		9:
			session.taunt.cooldown_left = 0.0
			_set_attack("light", 3)
			ui.highlight("taunt")
			await _say("l9")
			await _until(func() -> bool: return int(_n.get("taunts", 0)) >= 1 and int(_n.get("taunt_counters", 0)) >= 1)
			await _done_line("l9_done")
		10:
			_set_attack("", 0)
			_short_knockdowns()
			ui.highlight("attack")
			await _say("l10")
			while not ended and not _skip_lesson and not _pass_now and int(_n.get("executions", 0)) == 0:
				ui.highlight("execute" if session.execution.can_execute() else "attack")
				await _frame()
				_check_tries()
			await _done_line("l10_done")
		13:
			# Draft 15: the power-up taunt (the kick). The execution charged it.
			_set_attack("", 0)
			await _taunt_free()
			session.taunt.cooldown_left = 0.0
			session.taunt.charged = true
			session.power_l2.executions = 0
			ui.highlight("taunt")
			await _say("l13")
			await _until(func() -> bool: return int(_n.get("power_kicks", 0)) >= 1)
			await _done_line("l13_done")
		14:
			if _showcase():
				await _finisher_showcase()
			else:
				await _finisher_once()
		11:
			_brain_free = true  # the full fight from here
			(fight.brain as D5Brain)._fill_wait = 0.0
			session.joins.process_mode = Node.PROCESS_MODE_INHERIT
			ui.highlight("")
			await _say("l11")
			_start_call()
			while not ended and not _skip_lesson and not _pass_now and int(_n.get("calls_stopped", 0)) == 0:
				await _frame()
				_check_tries()
				_call_wait -= get_process_delta_time()
				if not _calling and _call_wait <= 0.0 and int(_n.get("calls_stopped", 0)) == 0:
					_start_call()  # the call got through: another one tries
			if not _skip_lesson and not _pass_now:
				var pool: Array = session.joins.candidates()
				if not pool.is_empty() and session.joins.allies_fighting().is_empty():
					session.joins.join_ally(pool.pick_random())
				await _say("l11b")
				await _wait(3.0)
		12:
			_set_attack("", 0)
			_brain_free = false
			session.hud.set_countdown(_f("clock_seconds"))
			session.hud.countdown_label.visible = true
			ui.highlight("clock")
			get_tree().paused = true
			await _say("l12")
			await ui.ask_ok()
			get_tree().paused = false
			session.hud.countdown_label.visible = false
	ui.highlight("")
	if _skip_lesson:
		skipped_lessons.append(i)
	else:
		passed.append(i)
		AudioCues.play(_s("pass_cue"))


## Waits until `done` is true (or the lesson is skipped), counting tries.
func _until(done: Callable) -> void:
	while not ended and not _skip_lesson and not _pass_now and not done.call():
		await _frame()
		_check_tries()


func _check_tries() -> void:
	pass  # (tries are counted by _fail from the signals and the try clock)


func _done_line(key: String) -> void:
	if _skip_lesson or _s(key) == "":
		return
	await _say(key)
	await _wait(_f("line_time") + _f("line_time_per_char") * _s(key).length())


## A failed try: the hint after hint_after, "Skip this lesson" after skip_after.
func _fail() -> void:
	if lesson < 1 or lesson == 12:
		return
	tries += 1
	_try_clock = 0.0
	if tries == int(_f("hint_after")):
		ui.show_hint(ui.fill(_s("l%d_hint" % lesson)))
	if tries >= int(_f("skip_after")):
		ui.set_skip_lesson(true)


## Tests: pass the lesson now.
func force_pass() -> void:
	_pass_now = true


func _short_knockdowns() -> void:
	var k := int(_f("knockdown_strikes"))
	for d: D4Driver in fight.drivers:
		if not d.is_npc and not d.out and d.knockdowns == 0:
			d._needed = [k]
	_keep_one()


## Lesson 11: a bystander joins against Player 1 and calls for backup.
func _start_call() -> void:
	var pool: Array = session.joins.candidates()  # (not one dragging a body)
	if pool.is_empty():
		_call_wait = 1.0  # nobody free just now: look again shortly
		return
	var e: D5Enemy = session.joins.join_hostile(pool.pick_random())
	if e == null:
		_call_wait = 1.0
		return
	if not e.calling_backup:
		session.joins.start_backup_call(e)
	_calling = e.calling_backup
	if not _calling:
		_call_wait = 1.0


# --- Lesson 1 marker -------------------------------------------------------------

func _make_marker() -> void:
	var p := fight.player
	var cam := get_viewport().get_camera_3d()
	var ahead := -cam.global_transform.basis.z if cam else _fwd
	ahead.y = 0.0
	ahead = ahead.normalized() if ahead.length() > 0.01 else _fwd
	_marker = MeshInstance3D.new()
	_marker.name = "TutorialMarker"
	var m := CylinderMesh.new()
	m.top_radius = _f("marker_radius")
	m.bottom_radius = _f("marker_radius")
	m.height = 0.04
	m.radial_segments = 32
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Config.value("tutorial", "marker_color")
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material = mat
	_marker.mesh = m
	_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_marker)
	# Ahead of the camera, so it is on screen.
	_marker.global_position = p.global_position + ahead * _f("marker_distance") + Vector3.UP * 0.03


func _on_marker() -> bool:
	if _marker == null:
		return true
	var d := fight.player.global_position - _marker.global_position
	d.y = 0.0
	return d.length() <= _f("marker_radius") + 0.2


func _clear_marker() -> void:
	if _marker:
		_marker.queue_free()
		_marker = null


# --- The end ---------------------------------------------------------------------

func _finish(skipped: bool) -> void:
	if ended:
		return
	ended = true
	save_done()
	get_tree().paused = false
	finished.emit(skipped)
	await ui.fade_out(_f("fade_time"))
	main._restart()  # the ride starts exactly as on a restart


func _keep_one() -> void:
	var standing := fight.drivers.filter(func(d: D4Driver) -> bool: return not d.is_npc and not d.out)
	if standing.size() <= 1:
		for d: D4Driver in standing:
			d._needed = []
			for i in d.knockdowns + 1:  # (more knockdowns than he has had: no finisher)
				d._needed.append(1000000)
			d.count = 0


func _on_dashed() -> void:
	for d in _charge_watch:
		_charge_watch[d]["dashed"] = true


## Draft 15: lessons 13 and 14 run when Level 2 is on with its own button.
func _power_lessons() -> bool:
	var l2: Variant = session.get("power_l2")
	return l2 != null and l2.button_mode() and bool(Config.value("power_taunt_l2", "unlocked"))


## Waits until the taunt is back to READY (its effect over).
func _taunt_free() -> void:
	while not ended and session.taunt.phase != D5Taunt.Phase.READY:
		await _frame()


## Practice drivers still standing (not out, not NPCs).
func _standing() -> int:
	return fight.drivers.filter(func(d: D4Driver) -> bool: return not d.is_npc and not d.out).size()


# --- Draft 17: the arena and the phases ------------------------------------------

## [d17_tutorial] on: the arena, one phase per lesson with only the drivers it
## needs, the phase banner and goal line, bigger text.
static func _d17() -> bool:
	return Config.has_value("d17_tutorial", "enabled") and bool(Config.value("d17_tutorial", "enabled"))


func _d(key: String) -> Variant:
	return Config.value("d17_tutorial", key)


## A plain practice ground: a concrete square, a painted ring, a grid of
## marks and a low ring of barrier blocks. Flat at y = 0 (the fighters keep
## y = 0 and the fight's navigation is a flat square, so nothing else needs
## a collision floor).
func _build_arena(c: Vector3) -> Node3D:
	var a := Node3D.new()
	a.name = "TutorialArena"
	a.position = c
	var size := float(_d("arena_size"))
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(size, size)
	ground.mesh = plane
	ground.material_override = _flat(_d("arena_floor"))
	a.add_child(ground)
	var mark_m := _flat(_d("arena_marks"))
	var step := 4.0
	var n := int(size / step / 2.0) - 1
	for x in range(-n, n + 1):
		for z in range(-n, n + 1):
			var mark := MeshInstance3D.new()
			var m := PlaneMesh.new()
			m.size = Vector2(0.25, 0.25)
			mark.mesh = m
			mark.material_override = mark_m
			mark.position = Vector3(x * step, 0.006, z * step)
			a.add_child(mark)
	# The painted ring (a thin torus lying flat).
	var ring := MeshInstance3D.new()
	var t := TorusMesh.new()
	var r := float(_d("ring_radius"))
	t.inner_radius = r - 0.12
	t.outer_radius = r + 0.12
	t.rings = 64
	ring.mesh = t
	ring.scale = Vector3(1, 0.05, 1)
	ring.position.y = 0.01
	ring.material_override = _flat(_d("ring_color"))
	a.add_child(ring)
	# Barrier blocks round the edge, alternating colours.
	var wall_r := float(_d("barrier_radius"))
	var count := int(_d("barriers"))
	var colors: Array = _d("barrier_colors")
	for i in count:
		var ang := TAU * i / count
		var b := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.6, 0.8, 0.5)
		b.mesh = bm
		b.material_override = _flat(colors[i % colors.size()])
		b.position = Vector3(cos(ang) * wall_r, 0.4, sin(ang) * wall_r)
		b.rotation.y = -ang + PI / 2.0
		a.add_child(b)
	return a


func _flat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	return m


## Takes a practice driver off the field: out of the fight's list, hidden,
## still (as Driver A at the start). He can come back with _cast_for.
func _bench_driver(d: D4Driver) -> void:
	if not fight.drivers.has(d):
		return
	fight.drivers.erase(d)
	d.has_slot = false
	var b := fight.brain as D5Brain
	if b:
		b.members.erase(d)
	if session.glow.target == d:
		session.glow.target = null
	d.visible = false
	d.process_mode = Node.PROCESS_MODE_DISABLED
	d.global_position = _centre + Vector3.DOWN * 100.0
	_bench.append(d)


## Puts exactly the lesson's number of practice drivers on the field
## ([d17_tutorial] cast: index = lesson number). New ones walk in from the
## arena edge; extras (the farthest) go to the bench. Lesson 5 wants a fat
## one (only a brute charges).
func _cast_for(i: int) -> void:
	var counts: Array = _d("cast")
	var n: int = int(counts[i]) if i < counts.size() else 2
	var want := D4Builds.Build.FAT if i == 5 else -1
	var standing: Array = fight.drivers.filter(func(d: D4Driver) -> bool: return not d.is_npc and not d.out)
	if want >= 0 and not standing.any(func(d: D4Driver) -> bool: return d.build == want):
		var fat: Array = _bench.filter(func(d: D4Driver) -> bool: return d.build == want)
		if not fat.is_empty():
			_bring_in(fat[0])
			standing.append(fat[0])
	while standing.size() < n and not _bench.is_empty():
		var d: D4Driver = _bench[0]
		_bring_in(d)
		standing.append(d)
	var p := fight.player.global_position
	standing.sort_custom(func(x: D4Driver, y: D4Driver) -> bool:
		if (x.build == want) != (y.build == want):
			return x.build == want
		return x.global_position.distance_to(p) < y.global_position.distance_to(p))
	while standing.size() > n:
		_bench_driver(standing.pop_back())
	_short_needs_reset()
	await _wait(0.4)


func _bring_in(d: D4Driver) -> void:
	_bench.erase(d)
	var p := fight.player.global_position
	var away := p - _centre
	away.y = 0.0
	var ang := randf_range(-0.9, 0.9)
	var dir := (-away.normalized() if away.length() > 1.0 else _fwd).rotated(Vector3.UP, ang)
	d.global_position = p + dir * float(_d("enter_distance"))
	d.global_position.y = 0.0
	d.visible = true
	d.process_mode = Node.PROCESS_MODE_INHERIT
	fight.drivers.append(d)


## A driver kept standing by _keep_one may be back with friends: give him
## his normal knockdowns again when he is not the last one.
func _short_needs_reset() -> void:
	var standing := fight.drivers.filter(func(d: D4Driver) -> bool: return not d.is_npc and not d.out)
	if standing.size() < 2:
		_keep_one()
		return
	for d: D4Driver in standing:
		if not d._needed.is_empty() and int(d._needed[0]) >= 1000000:
			d._needed = [int(_f("knockdown_strikes"))]


func _title(i: int) -> String:
	if i == 14 and _showcase():
		return str(Config.value("d17_finisher_phase", "title"))
	var titles: Dictionary = _d("titles")
	return str(titles.get(str(i), ""))


## The goal line under the phase banner, with the lesson's progress.
func _goal_text() -> String:
	var g := func(k: String) -> int: return int(_n.get(k, 0))
	match lesson:
		1:
			return "Walk into the yellow circle" if _marker else "Point the stick at the driver"
		2:
			return "Combo  %d / 8" % mini(g.call("best_combo"), 8)
		3:
			return "Counters  %d / 3" % mini(g.call("counters"), 3)
		4:
			return "Chain counters  %d / 2" % mini(g.call("chain_counters"), 2)
		5:
			if session.attacks.force == "grab":
				return "Grabs dodged  %d / 1" % mini(g.call("dodged_grab"), 1)
			return "Charges dodged  %d / 2" % mini(g.call("dodged_charge"), 2)
		6:
			return "Heavy attacks countered  %d / 2" % mini(g.call("heavy_counters"), 2)
		7:
			return "Different drivers hit  %d / 3" % mini((_n.get("struck", []) as Array).size(), 3)
		8:
			return "Knockdown  %d / 1      Finisher  %d / 1" % [mini(g.call("knockdowns"), 1), mini(g.call("finishers"), 1)]
		9:
			return "Taunt  %d / 1      Counter during it  %d / 1" % [mini(g.call("taunts"), 1), mini(g.call("taunt_counters"), 1)]
		10:
			return "Executions  %d / 1" % mini(g.call("executions"), 1)
		13:
			return "Power kicks  %d / 1" % mini(g.call("power_kicks"), 1)
		14:
			if _showcase():
				return _showcase_goal
			return "Finisher button  %d / 1" % (1 if session.power_l2.button_finishers > 0 else 0)
		11:
			return "Backup calls stopped  %d / 1" % mini(g.call("calls_stopped"), 1)
		12:
			return "Read, then press OK"
	return ""


## Draft 17: the practice drivers' autos park on a circle at park_radius
## round the arena centre, facing it, and the navigation is baked again.
func _autos_to_edge() -> void:
	var autos: Array = session.reinforcements.autos
	var r := float(_d("park_radius"))
	for k in autos.size():
		var a: Node3D = autos[k]
		var ang := PI * 0.75 + PI * 0.5 * float(k) / maxf(autos.size() - 1, 1)  # spread behind Driver A's side
		var at := _centre + Vector3(cos(ang), 0.0, sin(ang)) * r
		a.global_position = at
		var to := _centre - at
		a.rotation.y = atan2(-to.x, -to.z) + PI / 2.0
	if fight.nav:
		fight.nav.bake(_centre, autos)


## Draft 15: the Level 2 FINISHER button, one random finisher. The two
## executions are given (the count is shown on the Taunt button first).
func _finisher_once() -> void:
	_set_attack("", 0)
	var l2: D15PowerL2 = session.power_l2
	if _standing() < 2:
		_skip_lesson = true  # (the last practice driver must stay)
	else:
		await _taunt_free()
		ui.highlight("taunt")
		for k in int(Config.value("power_taunt_l2", "level2_executions_needed")):
			l2.executions = k
			await _wait(0.6)
		await _say("l14")
		while not ended and not _skip_lesson and not _pass_now and l2.button_finishers == 0:
			# Charged again if he used the kick instead.
			if l2.running == "" and session.taunt.phase == D5Taunt.Phase.READY and not l2.finisher_shown():
				session.taunt.cooldown_left = 0.0
				l2.executions = maxi(l2.executions, int(Config.value("power_taunt_l2", "level2_executions_needed")))
			ui.highlight("finisher" if l2.finisher_shown() else "taunt")
			await _frame()
		while not ended and l2.running != "":
			await _frame()
		await _done_line("l14_done")


# --- Draft 17: the Power-up Level 2 phase ([d17_finisher_phase]) --------------------
# Like the finisher arena: every Level 2 finisher once, in the order of
# [power_taunt_l2] finishers. Before each one the charge is given, the line
# names the move, and the player presses FINISHER; a fresh driver walks in for
# every man who dies (D4Session.add_driver), so there is always a target and
# someone for the pulse and the thrown arms to hit.

var _showcase_goal := ""


func _showcase() -> bool:
	return _d17() and Config.has_value("d17_finisher_phase", "enabled") and bool(Config.value("d17_finisher_phase", "enabled"))


func _finisher_showcase() -> void:
	var c := func(k: String) -> Variant: return Config.value("d17_finisher_phase", k)
	var l2: D15PowerL2 = session.power_l2
	var needed := int(Config.value("power_taunt_l2", "level2_executions_needed"))
	var moves: Array = l2.available()
	var names: Dictionary = c.call("names")
	var lines: Dictionary = c.call("lines")
	shown_finishers.clear()
	_showcase_goal = "Finishers  0 / %d" % moves.size()
	_set_attack("", 0)
	_top_up(int(c.call("drivers")))
	await _taunt_free()
	ui.highlight("taunt")
	for k in needed:
		l2.executions = k
		await _wait(0.6)
	await _say("l14")
	await _wait(float(c.call("read_time")))
	for i in moves.size():
		if ended or _skip_lesson or _pass_now:
			break
		var move: String = moves[i]
		_top_up(int(c.call("drivers")))
		l2.next_finisher = move
		_showcase_goal = "%d / %d   %s" % [i + 1, moves.size(), str(names.get(move, move))]
		if str(lines.get(move, "")) != "":
			AudioCues.play(_s("line_cue"))
			ui.show_line(_s("speaker"), ui.fill(str(lines[move])))
		var before := l2.button_finishers
		while not ended and not _skip_lesson and not _pass_now and l2.button_finishers == before:
			if l2.running == "" and session.taunt.phase == D5Taunt.Phase.READY and not l2.finisher_shown():
				session.taunt.cooldown_left = 0.0  # charged for the next one (or he used the kick)
				l2.executions = maxi(l2.executions, needed)
			if _standing() < 2:
				_top_up(int(c.call("drivers")))
			ui.highlight("finisher" if l2.finisher_shown() else "taunt")
			await _frame()
		ui.highlight("")
		while not ended and l2.running != "":
			await _frame()
		if l2.button_finishers > before:
			shown_finishers.append(move)
			tries = 0
			_try_clock = 0.0
			ui.set_skip_lesson(true)  # seen one: he may move on
			await _wait(float(c.call("pause_after")))
	l2.next_finisher = ""
	_top_up(2)  # (the backup-call lesson needs men standing)
	if not _pass_now:
		await _done_line("l14_done")


## Brings practice drivers in until `n` stand: from the bench, else new ones.
func _top_up(n: int) -> void:
	while _standing() < n:
		if not _bench.is_empty():
			_bring_in(_bench[0])
			continue
		var letters := ["B", "C", "D", "E", "F"]
		var builds := [D4Builds.Build.NORMAL, D4Builds.Build.THIN, D4Builds.Build.FAT]
		_fresh += 1
		var d: D4Driver = session.add_driver(letters[_fresh % letters.size()], builds[_fresh % builds.size()], _centre)
		fight.drivers.erase(d)
		_bring_in(d)
	_short_needs_reset()


var _fresh := 0
