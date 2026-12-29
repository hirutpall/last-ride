class_name D28Checkpoint
extends Node
## Draft 28: CHECKPOINTS for the whole game. One of these hangs in every scene of the story (main, palace, island), sees where
## the player is (`_now`) and saves it by itself (user://checkpoint.cfg): "CHECKPOINT" at the top.
##   restart(tree, false)   RESTART FROM CHECKPOINT (pause menu): on from the last one
##   restart(tree, true)    RESTART SCENE: from the last cinematic before it (STAGES with true)
##   resume(tree)           CONTINUE when the game starts (D24Auto.card)
## In the main scene the way back is the way of SKIP AREA, fast and behind a black picture (`_restore_main`); where a stage has its
## own RETRY, that is used (`_retry_here`). The palace: D28PalaceSteps. The island: D24Auto keeps the place. Numbers: [d28_checkpoint].

const MAIN := "res://scenes/main.tscn"
## [name, scene, a cinematic begins here]; in the order of the story. Words for the player: [d28_checkpoint] names.
const STAGES := [["opening", "main", true], ["ride", "main", false], ["snap", "main", true], ["fight", "main", false], ["escape", "main", false],
	["alley", "main", true], ["race", "main", false], ["crash", "main", true], ["look", "main", true], ["run", "main", false], ["last", "main", true],
	["rooffight", "main", false], ["duel", "main", true], ["cell", "palace", true], ["palace", "palace", false], ["jailer", "palace", true],
	["flight", "palace", true], ["roofs", "palace", false], ["arrival", "island", true], ["island", "island", false],
	["port", "port", true]]      # Draft 36

static var file := "user://checkpoint.cfg"   # (tests: another one)
static var going := {}                       # {id, data}: what the scene that is loading begins with

var scene: Node
var kind := ""
var saves := 0       # tests
var restoring := false
var _key := ""
var _t := 0.0
var _word: Label
var _cover: CanvasLayer


static func _f(key: String) -> float:
	return float(Config.value("d28_checkpoint", key))


static func _s(key: String) -> String:
	return str(Config.value("d28_checkpoint", key))


static func on() -> bool:
	return Config.has_value("d28_checkpoint", "enabled") and bool(Config.value("d28_checkpoint", "enabled"))


## In every scene of the story, once it is ready.
static func watch_(s: Node, what: String) -> D28Checkpoint:
	if not on():
		return null
	var c := D28Checkpoint.new()
	c.name = "Checkpoint"
	c.scene = s
	c.kind = what
	s.add_child(c)
	return c


static func index(id: String) -> int:
	for i in STAGES.size():
		if STAGES[i][0] == id:
			return i
	return -1


# --- the file -------------------------------------------------------------------------------------------------------------------------

static func last() -> Dictionary:
	var c := ConfigFile.new()
	if c.load(file) != OK:
		return {}
	var id := str(c.get_value("checkpoint", "id", ""))
	return {"id": id, "data": c.get_value("checkpoint", "data", {})} if index(id) >= 0 else {}


static func write(id: String, data: Dictionary) -> void:
	var c := ConfigFile.new()
	c.set_value("checkpoint", "id", id)
	c.set_value("checkpoint", "data", data)
	c.save(file)


## Its name for the player.
static func title(id: String) -> String:
	return str((Config.value("d28_checkpoint", "names") as Dictionary).get(id, id))


# --- the buttons -----------------------------------------------------------------------------------------------------------------------

static func here(tree: SceneTree) -> D28Checkpoint:
	return tree.current_scene.get_node_or_null("Checkpoint") as D28Checkpoint if tree and tree.current_scene else null


static func restart(tree: SceneTree, film: bool) -> void:
	var c := here(tree)
	if c == null:       # a test scene
		_leave(tree, tree.current_scene.scene_file_path)
		return
	if c.restoring:
		return
	var p := last()
	var now: String = c._now().get("id", "")
	if p.is_empty() or index(p.id) > index(now) and now != "" or STAGES[index(p.id)][1] != c.kind:
		p = {"id": now if now != "" else _first(c.kind), "data": c._data(now)}     # (another part of the game was saved last)
	if film:
		var i := index(p.id)
		while i > 0 and not STAGES[i][2]:
			i -= 1
		p.id = STAGES[i][0]
	elif c._retry_here(p.id):
		print("[D28Checkpoint] again from '%s', in place (d28_checkpoint.gd _retry_here)" % p.id)
		return
	resume(tree, p)


static func _first(what: String) -> String:
	for e: Array in STAGES:
		if e[1] == what:
			return e[0]
	return "opening"


static func resume(tree: SceneTree, p := last()) -> void:
	if p.is_empty():
		return
	going = p
	if p.id != "opening":
		write(p.id, p.data)
	print("[D28Checkpoint] back to '%s' (d28_checkpoint.gd resume)" % p.id)
	match str(STAGES[index(p.id)][1]):
		"main":
			D16LocationMenu.shown = true
			D16Intro.played = p.id != "opening"
			_leave(tree, MAIN)
		"palace":
			D23Wake.hang(tree)
			_leave(tree, D23Wake._s("scene"))
		"island":
			if p.id == "arrival":
				D24Save.put("story", false)
				D24Save.put("auto", {})
			_leave(tree, str(Config.value("d24_island", "scene")))
		"port":
			if D36Scene.on():
				D36Scene.go(tree)
			else:
				_leave(tree, str(Config.value("d24_island", "scene")))


static func _leave(tree: SceneTree, path: String) -> void:
	D17GameSpeed.reset()
	AudioCues.stop_all()
	D22Swap.to(tree, path)


## Does the scene that begins now have to go to a checkpoint? Gives it once.
static func take(what: String) -> Dictionary:
	var p := going
	going = {}
	return p if not p.is_empty() and STAGES[index(p.id)][1] == what else {}


# --- where he is ------------------------------------------------------------------------------------------------------------------------

func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 41
	add_child(layer)
	_word = Label.new()
	_word.text = _s("word")
	_word.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_word.offset_left = -620
	_word.offset_right = -330
	_word.offset_top = 40
	_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_word.add_theme_font_size_override("font_size", 24)
	_word.add_theme_color_override("font_color", Color(0.75, 0.95, 1.0))
	_word.add_theme_color_override("font_outline_color", Color.BLACK)
	_word.add_theme_constant_override("outline_size", 7)
	_word.modulate.a = 0.0
	layer.add_child(_word)


func _process(delta: float) -> void:
	_t -= delta / maxf(Engine.time_scale, 0.05)
	if _t > 0.0 or restoring:
		return
	_t = 0.3
	var n := _now()
	if n.is_empty() or n.id == "opening" or n.key == _key:
		return
	_key = n.key
	save(n.id)


## {id, key}: another key = a new checkpoint. {} = nothing to save now.
func _now() -> Dictionary:
	match kind:
		"main":
			return _now_main()
		"palace":
			return D28PalaceSteps.now(scene)
		"island":
			var id := "arrival" if scene.story and scene.story.running else "island"
			return {"id": id, "key": id} if scene.ready_ else {}
	return {}


func _now_main() -> Dictionary:
	var m := scene
	var id := ""
	var key := ""
	if m.tutorial:
		return {}
	if m.alley:
		id = "alley"
	elif m.drive:
		var b: D19Blockade = m.drive.race.blockade if m.drive.race else null
		if not m.drive.running or b and b.stage in ["palace", "hangar", "end"]:
			return {}
		if b == null or b.stage in ["", "drive"]:
			id = "race"
		elif b.stage != "run" or b.highrise == null or b.highrise.parkour == null or not b.highrise.parkour.active():
			id = "crash"
		else:
			var k: D19Parkour = b.highrise.parkour
			id = {"look": "look", "last": "last", "fight": "rooffight"}.get(k.state, "run")
			if id == "rooffight":
				if k.roof == null or k.roof.session == null or k.roof.state not in ["fight", "lost"]:
					return {}
				if k.roof.duel:
					id = "duel"
	elif m.escape:
		id = "escape"
	elif m.d4:
		id = "fight"
	elif m.confrontation.step != ConfrontationSequence.Step.IDLE:
		id = "snap"
	elif is_instance_valid(m.intro) and m.auto.distance < 60.0:
		id = "opening"
	else:
		var n := stops_done(m)
		id = "ride"
		key = "ride%d" % n
		if m.ride.state != RideController.State.DRIVING or m.auto.current_speed < 1.0:
			return {"id": "ride", "key": _key}      # (at a shop: saved when he rides on)
	return {"id": id, "key": key if key != "" else id}


## How many shops lie behind him.
static func stops_done(m: Node) -> int:
	return (Config.value("road", "shop_positions") as Array).filter(func(at: Variant) -> bool: return m.auto.distance > float(at) + 6.0).size()


func _data(id: String) -> Dictionary:
	if kind == "palace":
		return D28PalaceSteps.data(scene)
	if kind != "main":
		return {}
	var out := {"story": [D18Story.suit, D18Story.flowers, D18Story.drinks], "personality": Personality.value}
	if id == "ride":
		out.merge({"stops": stops_done(scene), "count": scene.ride.stop_count, "rage": Meters.rage.value, "tokens": Meters.tokens.value})
	return out


func save(id: String) -> void:
	write(id, _data(id))
	saves += 1
	print("[D28Checkpoint] saved '%s' (d28_checkpoint.gd save; %s)" % [id, file])
	if STAGES[index(id)][2] or kind == "island":
		return      # (no words over a cinematic; the island has its own)
	_word.modulate.a = 1.0
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_interval(1.4)
	tw.tween_property(_word, "modulate:a", 0.0, 0.7)


# --- back again -------------------------------------------------------------------------------------------------------------------------

## Without loading, where the stage itself can begin again.
func _retry_here(id: String) -> bool:
	if kind != "main" or _now().get("id", "") != id:
		return false
	var m := scene
	match id:
		"fight":
			if m.wedding == null or m._fight_from.is_empty():
				return false
			m._retry_fight()
			return true
		"escape":
			if m.escape.state not in ["run", "caught"]:
				return false
			m.escape.retry()
			return true
		"race":
			return m.drive.race.retry()
		"run":
			return m.drive.race.blockade.highrise.parkour.retry()
		"rooffight":
			var r: D20Roof = m.drive.race.blockade.highrise.parkour.roof
			if r.duel or r.state not in ["fight", "lost"]:
				return false
			r.retry()
			return true
	return false


func _hide(yes: bool) -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index(AudioCues.BUS), yes)
	if not yes:
		if _cover:
			_cover.queue_free()
			_cover = null
		return
	if _cover:
		return
	_cover = CanvasLayer.new()
	_cover.layer = 126
	add_child(_cover)
	var back := ColorRect.new()
	back.color = Color.BLACK
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cover.add_child(back)
	var l := Label.new()
	l.text = _s("loading")
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 40)
	_cover.add_child(l)


## main.gd _begin_game: `p` = what `take` gave.
func restore_main(p: Dictionary) -> void:
	restoring = true
	var m := scene
	var id: String = p.id
	var d: Dictionary = p.data
	var st: Array = d.get("story", [false, false, false])
	_hide(true)
	if id == "ride":
		m._add_rain()
		m._add_street()
		_story(st)
		_ride(d)
		await get_tree().create_timer(0.6, true, false, true).timeout
	elif id == "snap":      # the snap and the way into the yard, to be seen
		m._add_rain()
		m._add_street()
		_story(st)
		if st[0]:
			D18Suit.dress_ride(m)
		m.ride.start_ride()
		await get_tree().create_timer(0.6, true, false, true).timeout
		m.ride.force_snap()
	else:
		m._skip_story = st
		await m._begin_at_fight()
		AudioServer.set_bus_mute(AudioServer.get_bus_index(AudioCues.BUS), true)
		if id != "fight":
			await _forward(index(id))
	Personality.value = int(d.get("personality", Personality.value))
	if not m._fight_from.is_empty():
		m._fight_from[2] = Personality.value
	D17GameSpeed.reset()
	_hide(false)
	restoring = false
	_key = _now().get("key", "")
	print("[D28Checkpoint] at '%s' again after %d s (d28_checkpoint.gd restore_main)" % [_now().get("id", "?"), Time.get_ticks_msec() / 1000])


func _story(st: Array) -> void:
	D18Story.suit = st[0]
	D18Story.flowers = st[1]
	D18Story.drinks = st[2]


## The ride, past the shops where he has been.
func _ride(d: Dictionary) -> void:
	var m := scene
	var n := int(d.get("stops", 0))
	if n > 0:
		m.auto.distance = float(Config.value("road", "shop_positions")[n - 1]) + 7.0
		m.auto._place()
		m.chase_camera.snap_to_target()
		for i in n:
			m.ride._used_zones[i] = true
		m.ride.stop_count = int(d.get("count", 0))
		for k: int in m.conversation.pending.keys():
			if float(m.conversation.pending[k]) < m.auto.distance:
				m.conversation.pending.erase(k)
		if D18Story.suit:
			D18Suit.dress_ride(m)
		for what: Array in [[D18Story.flowers, false], [D18Story.drinks, true]]:
			if what[0] and m.stops:
				var thing := D18Props.bag() if what[1] else D18Props.bouquet()
				m.stops.add_child(thing)
				m.stops._held = thing
				m.stops.seated()
	Meters.rage.set_value(float(d.get("rage", Meters.rage.value)))
	Meters.tokens.set_value(float(d.get("tokens", Meters.tokens.value)))
	m.ride.start_ride()


## From the yard on, stage by stage, until number `to` of STAGES has begun.
func _forward(to: int) -> void:
	var m := scene
	var was := ""
	var began := Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < _f("most_seconds") * 1000.0:
		var id: String = _now().get("id", "")
		if index(id) >= to:
			return
		if id != was and id != "":
			was = id
			await _on_from(id, to)
		await get_tree().process_frame
	push_warning("[D28Checkpoint] stuck at '%s' on the way to '%s'" % [was, STAGES[to][0]])


func _on_from(id: String, to: int) -> void:
	var m := scene
	match id:
		"fight":
			if STAGES[to][0] == "escape":
				m.wedding._go(D18Fight.Stage.DONE)
				m.d4.player.locked = false
				m.d4.fight.incoming = 0
				for e: D4Driver in m.d4.fight.drivers:
					if not e.out:
						e.put_out()
				if m.escape == null:
					m._start_escape()
			else:
				await m.skip_area()
		"alley":
			await get_tree().process_frame
			m.alley.skip()
		"race":
			var race: D19Race = m.drive.race
			while m.drive.intro or m.drive.time <= 0.0:
				Engine.time_scale = _f("speed")
				await get_tree().process_frame
			race.skip_to_scene()
			while race.blockade.stage == "drive":      # the last metres to the row of autos
				Engine.time_scale = _f("speed")
				m.drive.speed = maxf(m.drive.speed, D19Blockade._f("approach_speed"))
				await get_tree().process_frame
			D17GameSpeed.reset()
		"crash":
			var h: D19Highrise = m.drive.race.blockade.highrise
			if h == null or h.parkour == null:
				return
			await get_tree().process_frame
			if m.drive.race.blockade.stage != "run":
				m.drive.race.blockade.skip()
			await get_tree().process_frame
			h._cut("gang")
			h.parkour.begin()
		"look", "run", "last":
			m.drive.race.blockade.highrise.parkour.skip()
		"rooffight":
			var r: D20Roof = m.drive.race.blockade.highrise.parkour.roof
			await get_tree().process_frame
			r._join_left = -1.0
			r._join(true)
			for e: D20Enemy in r.enemies:
				if not e.out:
					e.put_out()
			if r.duel == null and r.state == "fight":
				r.start_duel()


func _exit_tree() -> void:
	if restoring:
		AudioServer.set_bus_mute(AudioServer.get_bus_index(AudioCues.BUS), false)
