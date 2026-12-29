class_name D24Scene
extends Node3D
## Draft 24: the island as a part of the game (scenes/island.tscn): builds the town (D24Island), Player 1 (D22Walk), the
## Mafia (D24Watch), vehicles (D24Garage), people, shops, token boxes, side quests, the maps, then the story (D24Story).
## Comes after the rooftops of the palace (D23Roofs._title). SKIP AREA in the pause menu skips the scenes.

var island: D24Island
var walk: D22Walk
var watch: D24Watch
var garage: D24Garage
var people: D24People
var shops: D24Shops
var robotics: D24Robotics
var cosmetics: D27Cosmetics
var jet: D24Jet
var auto: D24Auto
var treasure: D24Treasure
var crew: D24Crew
var quests: D24Quests
var moves: D24Moves
var map: D24Map
var story: D24Story
var finale: D36Finale           # (Draft 36; null = off)
var ready_ := false
var with_story := true      # tests
var _saved := Vector3.INF


static func on() -> bool:
	return Config.has_value("d24_island", "enabled") and bool(Config.value("d24_island", "enabled"))


static func go(tree: SceneTree) -> void:
	D17GameSpeed.reset()
	AudioCues.stop_all()
	D22Swap.to(tree, str(Config.value("d24_island", "scene")))


func _ready() -> void:
	D18Story.suit = true
	var cover := _loading()
	await get_tree().process_frame
	await get_tree().process_frame
	var t := Time.get_ticks_msec()
	island = D24Island.new()
	add_child(island)
	await island.build()
	island.parking.append_array(Config.value("d24_car", "extra"))
	walk = D22Walk.new()
	add_child(walk)
	await walk.begin(island, island.safe_roof + Vector3(-0.4, 0, 1.6), PI)
	watch = D24Watch.new()
	add_child(watch)
	await watch.begin(walk)
	watch.blind = true
	garage = D24Garage.new()
	add_child(garage)
	garage.begin(watch)
	people = D24People.new()
	add_child(people)
	await people.begin(watch)
	await garage.make_town(people)
	shops = D24Shops.new()
	add_child(shops)
	await shops.begin(watch, people)
	treasure = D24Treasure.new()
	add_child(treasure)
	await treasure.begin(watch)
	crew = D24Crew.new()
	add_child(crew)
	crew.town(watch)
	garage.crew = crew
	quests = D24Quests.new()
	add_child(quests)
	await quests.begin(watch, crew, garage)
	if D24Moves.allowed():
		moves = D24Moves.new()
		add_child(moves)
		moves.begin(walk)
	if D24Jet.allowed():
		jet = D24Jet.new()
		add_child(jet)
		jet.begin(watch)
		if moves:
			moves.pushed.connect(jet.pushed_off)
	if D24Robotics.allowed() and jet:
		robotics = D24Robotics.new()
		add_child(robotics)
		await robotics.begin(watch, jet)
	if D28Katana.allowed():
		watch.katana = D28Katana.new()
		watch.add_child(watch.katana)
		watch.katana.begin(watch)
	if D35Sprint.allowed():      # Draft 35: SUPER SPRINT
		var fast := D35Sprint.new()
		watch.add_child(fast)
		fast.begin(watch)
	if D35Car.allowed():      # ... and the SUPER CAR
		var own_car := D35Car.new()
		watch.add_child(own_car)
		own_car.begin(watch)
	if D27Cosmetics.allowed():
		cosmetics = D27Cosmetics.new()
		add_child(cosmetics)
		await cosmetics.begin(watch)
	map = D24Map.new()
	add_child(map)
	map.robotics = robotics
	map.cosmetics = cosmetics
	map.begin(watch, garage, quests, shops, treasure)
	(watch.sniper as D24Nurse).medkits = int(D24Save.value("medkits", int(Config.value("d24_health", "first"))))
	for y: int in D24Save.value("yards", []):
		watch.empty(y)
	watch.yard_cleared.connect(func(y: int) -> void:
		var got: Array = D24Save.value("yards", [])
		if not y in got:
			got.append(y)
			D24Save.put("yards", got)
			D22Tokens.add(int(D24Watch._g("pay")))
		watch.sniper.say(str(Config.value("d24_mafia", "cleared")) % int(D24Watch._g("pay"))))
	if D24Story.allowed():
		story = D24Story.new()
		add_child(story)
		await story.make(watch)
	print("[D24Scene] ready after %d ms (d24_scene.gd)" % (Time.get_ticks_msec() - t))
	ready_ = true
	if story and D36Finale.allowed():      # Draft 36: the beginning of the finale
		finale = D36Finale.new()
		add_child(finale)
		finale.begin(self)
		map.finale = finale
	D28Checkpoint.take("island")
	D28Checkpoint.watch_(self, "island")  # Draft 28
	if story and with_story and not bool(D24Save.value("story", false)):
		map.hidden = true
		people.hide_all(true)
		story.play_all()
		cover.queue_free()
		while walk.filmed:
			await get_tree().process_frame
		people.hide_all(false)
		map.hidden = false
		D24Save.put("story", true)
	else:
		if story:
			story.settle()
		cover.queue_free()
	if D24Auto.allowed():
		auto = D24Auto.new()
		add_child(auto)
		auto.begin(self)
	watch.blind = false
	_hints()


func _hints() -> void:
	for s: String in Config.value("d24_island", "hints"):
		watch.sniper.say(s)
		await get_tree().create_timer(6.5, false).timeout


func _loading() -> CanvasLayer:
	var c := CanvasLayer.new()
	c.layer = 120
	add_child(c)
	var back := ColorRect.new()
	back.color = Color.BLACK
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.add_child(back)
	for k in 2:
		var l := Label.new()
		l.text = str(Config.value("d24_island", "title" if k == 0 else "title_small"))
		l.set_anchors_preset(Control.PRESET_FULL_RECT)
		l.offset_top = k * 150
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 64 if k == 0 else 28)
		l.add_theme_color_override("font_color", Color(0.92, 0.9, 0.84) if k == 0 else Color(0.6, 0.6, 0.62))
		c.add_child(l)
	return c


func skip_area() -> void:
	if story and story.running:
		story.stop()


func _exit_tree() -> void:
	D22Shootout.more = {}
	for cue: String in ["sc_eng_low", "sc_skid", "engine_rev"]:
		AudioCues.stop(cue)
