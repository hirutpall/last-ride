class_name D24Auto
extends CanvasLayer
## Draft 24: from the island on the game saves itself (into D24Save's file, key "auto"): where he stands, his health, bullets, the
## side quest he is at. Medkits, rebels, cleared yards, token boxes, tokens and jetpacks are saved at once where they change.
##   when     every [d24_auto] every seconds while it is quiet; after a quest, a yard, a purchase, a landing; when the game is
##            left, closed or goes to the background
##   load_    at the start of the island: he goes on where he was
##   offer    at the start of the game: CONTINUE or from the beginning (Personality)

signal saved(why: String)

var scene: D24Scene
var watch: D24Watch
var walk: D22Walk
var last := {}
var saves := 0            # tests
var _t := 0.0
var _word: Label
var _soon := ""

static var _asked := false


static func _s(key: String) -> String:
	return str(Config.value("d24_auto", key))


static func allowed() -> bool:
	return Config.has_value("d24_auto", "enabled") and bool(Config.value("d24_auto", "enabled"))


func begin(s: D24Scene) -> void:
	scene = s
	watch = s.watch
	walk = s.walk
	watch.auto = self
	layer = 41
	_word = Label.new()
	_word.text = _s("word")
	_word.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_word.offset_left = -520
	_word.offset_right = -330
	_word.offset_top = 40
	_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_word.add_theme_font_size_override("font_size", 24)
	_word.add_theme_color_override("font_color", Color(0.75, 0.95, 1.0))
	_word.add_theme_color_override("font_outline_color", Color.BLACK)
	_word.add_theme_constant_override("outline_size", 7)
	_word.modulate.a = 0.0
	add_child(_word)
	last = D24Save.value("auto", {})
	if last.is_empty():
		save("begin")
	else:
		load_()
	watch.yard_cleared.connect(func(_y: int) -> void: soon("yard"))
	watch.garage.left.connect(func(_c: D24Car) -> void: soon("vehicle"))
	scene.quests.joined.connect(func(_w: String) -> void: soon("quest"))
	scene.shops.bought.connect(func(_w: String) -> void: soon("shop"))
	if scene.robotics:
		scene.robotics.bought.connect(func(_w: String) -> void: soon("jetpack"))
	if scene.jet:
		scene.jet.landed.connect(func(_h: bool) -> void: soon("landing"))


## At the next quiet moment.
func soon(why: String) -> void:
	_soon = why


## Can he be put here again? On firm ground, nobody after him.
func quiet() -> bool:
	return walk.ui != null and walk.ui.visible and not walk.busy and not walk.filmed and not walk.flying and walk.body.is_on_floor() and watch.shootout == null and not watch.sniper._down and not watch.story.talking and not walk.on_ladder and D24Island.share(walk.at.x, walk.at.z) < 0.94 and walk._fits(walk.at)


func _process(delta: float) -> void:
	if scene == null:
		return
	_t += delta
	if (_soon != "" and _t > 1.0 or _t > float(Config.value("d24_auto", "every"))) and quiet():
		save(_soon if _soon != "" else "time")


## Where he stands now (if it is quiet there; else the place from before stays) and what he has.
func save(why: String) -> void:
	_t = 0.0
	_soon = ""
	if quiet() or last.is_empty():
		last["at"] = walk.at
		last["yaw"] = walk.yaw
		last["health"] = maxf(walk.health, 0.35)
	if watch.pistol:
		last["loaded"] = watch.pistol.loaded
		last["spare"] = watch.pistol.spare
	last["quest"] = scene.quests.active
	D24Save.put("auto", last)
	saves += 1
	saved.emit(why)
	if why != "begin" and why != "exit":
		_word.modulate.a = 1.0
		var tw := create_tween()
		tw.tween_interval(1.0)
		tw.tween_property(_word, "modulate:a", 0.0, 0.7)
	print("[D24Auto] saved: %s (d24_auto.gd save; [d24_auto] every)" % why)


## Where GAME OVER puts him.
func place() -> Dictionary:
	return {"at": last.get("at", watch.safe["at"]), "yaw": last.get("yaw", 0.0)}


func load_() -> void:
	walk.put(last["at"], last["yaw"])
	watch.safe = {"at": last["at"], "yaw": last["yaw"]}
	walk.health = float(last.get("health", 1.0))
	if watch.pistol and last.has("loaded"):
		watch.pistol.loaded = int(last["loaded"])
		watch.pistol.spare = int(last["spare"])
	var q := int(last.get("quest", -1))
	if q >= 0 and q in scene.quests.open_():
		scene.quests._start(q)
	print("[D24Auto] he goes on at %s (d24_auto.gd load_)" % str((last["at"] as Vector3).snapped(Vector3.ONE * 0.1)))


func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_GO_BACK_REQUEST] and scene and scene.ready_ and walk and is_instance_valid(walk) and walk.is_inside_tree():
		save("exit")


## The game leaves the island (pause menu): called before the scene goes.
static func leaving(tree: SceneTree) -> void:
	var s := tree.current_scene as D24Scene
	if s and s.auto and s.ready_:
		s.auto.save("exit")


# --- when the game starts ---------------------------------------------------------------------------------------------------------------------

## Once, before the first scene of the game: go on where he was?
static func offer(tree: SceneTree) -> CanvasLayer:
	if _asked or not allowed() or not D24Scene.on() or tree.current_scene == null:
		return null
	_asked = true
	if not tree.current_scene.scene_file_path in Config.value("d24_auto", "asks_in") or (D24Save.value("auto", {}) as Dictionary).is_empty() and (not D28Checkpoint.on() or D28Checkpoint.last().is_empty()):
		return null
	return card(tree)


static func card(tree: SceneTree) -> CanvasLayer:
	var c := CanvasLayer.new()
	c.name = "ContinueCard"
	c.layer = 125
	c.process_mode = Node.PROCESS_MODE_ALWAYS
	tree.root.add_child(c)
	var was := tree.paused
	tree.paused = true
	var back := ColorRect.new()
	back.color = Color(0.01, 0.015, 0.03)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.add_child(back)
	var mid := CenterContainer.new()
	mid.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.add_child(mid)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 30)
	mid.add_child(v)
	var l := Label.new()
	l.text = _s("title")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 78)
	v.add_child(l)
	# Draft 28: the last checkpoint, wherever it is; the island beside it.
	var point: Dictionary = D28Checkpoint.last() if D28Checkpoint.on() else {}
	var lines: Array = [["anew", ""]]
	if not (D24Save.value("auto", {}) as Dictionary).is_empty():
		lines.push_front(["go_on", "island"])
	if not point.is_empty() and D28Checkpoint.STAGES[D28Checkpoint.index(point.id)][1] != "island":
		lines.push_front(["point", "point"])
	if D29Scene.on():      # Draft 29 (START FROM THE BEGINNING leads to the city menu too)
		lines.append(["gauhati", "gauhati"])
	for e: Array in lines:
		var b := Button.new()
		b.name = e[0]
		b.text = D28Checkpoint._s("go_on") % D28Checkpoint.title(point.id) if e[0] == "point" else _s(e[0])
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(720, 110)
		b.add_theme_font_size_override("font_size", 36)
		b.pressed.connect(func() -> void:
			tree.paused = was
			c.queue_free()
			if e[1] == "island":
				D24Scene.go(tree)
			elif e[1] == "gauhati":
				D29Scene.go(tree)
			elif e[1] == "point":
				D28Checkpoint.resume(tree, point))
		v.add_child(b)
	return c
