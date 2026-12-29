class_name D29Scene
extends Node3D
## Draft 29: Gauhati (scenes/gauhati.tscn), from the city menu: a small replica of Guwahati during Rongali Bihu. No story and no
## fights yet: Player 1 walks, climbs and drives. Builds the town (D29City), Player 1 (D22Walk), vehicles and traffic (D29Drive),
## people (D29People), the Bihu (D29Bihu), the map (D29Map); saves where he stands (D29Save). Numbers: [d29_city] ff.

var city: D29City
var walk: D22Walk
var watch: D29Watch
var garage: D29Drive
var people: D29People
var bihu: D29Bihu
var moves: D24Moves
var map: D29Map
var roofs: D29Roofs
var treasure: D29Treasure
var jet: D24Jet
var robotics: D24Robotics
var mall: D29Mall
var metors: D29Metors
var rides: D29Rides
var campus: D33Campus
var cafe: D29Cafe
var sunflower: D29Sunflower
var ads: D41Ads
var ready_ := false
var saves := 0             # tests
var _t := 0.0
var _safe_t := 0.0


static func on() -> bool:
	return Config.has_value("d29_city", "enabled") and bool(Config.value("d29_city", "enabled"))


static func go(tree: SceneTree) -> void:
	D17GameSpeed.reset()
	AudioCues.stop_all()
	D22Swap.to(tree, str(Config.value("d29_city", "scene")))


func _ready() -> void:
	D18Story.suit = true
	D27Real.charcoal = bool(Config.value("d29_city", "charcoal"))
	var cover := _loading()
	await get_tree().process_frame
	await get_tree().process_frame
	var t := Time.get_ticks_msec()
	city = D29City.new()
	add_child(city)
	await city.build()
	_bar(cover, 0.6)
	await get_tree().process_frame
	var start := city.places.spots["latasil"] as Vector3
	var yaw := (city.places.stage.basis.z).signed_angle_to(Vector3.BACK, Vector3.DOWN)
	var at: Vector3 = D29Save.value("at4", Vector3.INF)
	if at != Vector3.INF:
		start = at
		yaw = float(D29Save.value("yaw", 0.0))
	walk = D22Walk.new()
	add_child(walk)
	await walk.begin(city, start + Vector3.UP * 0.05, yaw)
	watch = D29Watch.new()
	add_child(watch)
	watch.begin(walk)
	watch.safe = {"at": start, "yaw": yaw}
	_bar(cover, 0.75)
	garage = D29Drive.new()
	add_child(garage)
	garage.begin(watch)
	people = D29People.new()
	add_child(people)
	await people.begin(watch)
	_bar(cover, 0.88)
	await garage.make_town(people)
	if D24Moves.allowed():
		moves = D24Moves.new()
		add_child(moves)
		moves.begin(walk)
	if city.store != Transform3D() and D24Jet.allowed():      # Draft 29.1: the store, the jetpacks, the katana (bought here or on the island)
		jet = D24Jet.new()
		add_child(jet)
		jet.begin(watch)
		if moves:
			moves.pushed.connect(jet.pushed_off)
		robotics = D24Robotics.new()
		add_child(robotics)
		await robotics.begin(watch, jet, city.store)
		if D28Katana.allowed():
			watch.katana = D28Katana.new()
			watch.add_child(watch.katana)
			watch.katana.begin(watch)
			var slash := D29Slash.new()
			watch.add_child(slash)
			slash.begin(watch)
		if D35Sprint.allowed():      # Draft 35: SUPER SPRINT
			var fast := D35Sprint.new()
			watch.add_child(fast)
			fast.begin(watch)
		if D35Car.allowed():      # ... and the SUPER CAR
			var own_car := D35Car.new()
			watch.add_child(own_car)
			own_car.begin(watch)
	if D29Metors.on():      # Draft 29.5
		metors = D29Metors.new()
		add_child(metors)
		await metors.begin(watch, garage, people)
	if D29Mall.on() and city.places.mall != Transform3D():
		mall = D29Mall.new()
		add_child(mall)
		mall.begin(walk, city.places.mall)
	if D29Cafe.on() and city.places.cafe != Transform3D():      # Draft 29.7
		cafe = D29Cafe.new()
		add_child(cafe)
		cafe.begin(walk, people, city, city.places.cafe)
	if D29Sunflower.on() and city.places.sunflower != Transform3D():      # Draft 30
		sunflower = D29Sunflower.new()
		add_child(sunflower)
		sunflower.begin(walk, people, city, city.places.sunflower)
	if bool(Config.value("d29_bihu", "enabled")):
		bihu = D29Bihu.new()
		add_child(bihu)
		await bihu.begin(city, people)
	if D29Roofs.on():      # Draft 30
		roofs = D29Roofs.new()
		add_child(roofs)
		roofs.begin(city, walk, jet)
		treasure = D29Treasure.new()
		add_child(treasure)
		await treasure.begin(watch)
	if D41Ads.on():      # Draft 41
		ads = D41Ads.new()
		ads.begin(watch, city)
	map = D29Map.new()
	add_child(map)
	map.begin(walk, garage)
	map.jet = jet
	map.treasure = treasure
	(watch.sniper as D24Nurse).said = map.say
	if D29Rides.on():      # Draft 32
		rides = D29Rides.new()
		add_child(rides)
		rides.begin(self)
	if D33Campus.on():      # Draft 33
		campus = D33Campus.new()
		add_child(campus)
		campus.begin(self)
	if D33Door.on():
		var door := D33Door.new()
		add_child(door)
		door.begin(self)
	await city.near_now(walk.at)
	print("[D29Scene] ready after %d ms (d29_scene.gd)" % (Time.get_ticks_msec() - t))
	ready_ = true
	_bar(cover, 1.0)
	await get_tree().create_timer(0.3).timeout
	cover.queue_free()
	for s: String in Config.value("d29_city", "hints"):
		map.say(s)
		await get_tree().create_timer(6.5, false).timeout


func _loading() -> CanvasLayer:
	var c := CanvasLayer.new()
	c.layer = 120
	add_child(c)
	var back := ColorRect.new()
	back.color = Color(0.02, 0.025, 0.03)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.add_child(back)
	for k in 3:
		var l := Label.new()
		l.text = str(Config.value("d29_city", ["title", "title_small", "credit"][k]))
		l.set_anchors_preset(Control.PRESET_FULL_RECT)
		l.offset_top = [0, 150, 0][k]
		l.offset_bottom = [0, 0, -34][k]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM if k == 2 else VERTICAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", [84, 30, 22][k])
		l.add_theme_color_override("font_color", [Color(0.95, 0.9, 0.8), Color(0.78, 0.36, 0.28), Color(0.62, 0.62, 0.62)][k])
		c.add_child(l)
	var bar := ColorRect.new()
	bar.name = "Bar"
	bar.color = Color(0.78, 0.2, 0.14)
	bar.set_anchors_preset(Control.PRESET_CENTER)
	bar.position = Vector2(-300, 170)
	bar.size = Vector2(6, 6)
	c.add_child(bar)
	return c


func _bar(c: CanvasLayer, k: float) -> void:
	(c.get_node("Bar") as ColorRect).size.x = 600.0 * k


func quiet() -> bool:
	return watch.arena == null and not (jet and jet.on()) and walk.ui != null and not walk.busy and not walk.filmed and not walk.flying and walk.body.is_on_floor() and not walk.on_ladder and not watch.sniper._down and walk.at.y > -2.6 and walk._fits(walk.at)


func _process(delta: float) -> void:
	if not ready_:
		return
	_safe_t += delta
	_t += delta
	if _safe_t > 0.6:
		_safe_t = 0.0
		if quiet() and walk.at.y < 8.0:
			watch.safe = {"at": walk.at, "yaw": walk.yaw}
		# Under the ground or in the river: back to the last good place.
		var p := garage.driving.position if garage.driving else walk.at
		if p.y < -6.0 and not (jet and jet.on()) and not watch.sniper._down:
			watch.sniper._fall()
	if _t > float(Config.value("d29_city", "save_every")) and quiet():
		save()


func save() -> void:
	_t = 0.0
	if watch == null or not watch.safe.has("at"):
		return
	D29Save.put({"at4": watch.safe["at"], "yaw": watch.safe["yaw"]})
	saves += 1


## The pause menu or the game leaves the city.
static func leaving(tree: SceneTree) -> void:
	var s := tree.current_scene as D29Scene
	if s and s.ready_:
		s.save()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_GO_BACK_REQUEST] and ready_:
		save()


func _exit_tree() -> void:
	D27Real.charcoal = false
	for cue: String in ["sc_eng_low", "sc_skid", "engine_rev"]:
		AudioCues.stop(cue)
