class_name D33Scene
extends Node3D
## Draft 33: the inside of the school (scenes/school.tscn), loaded by D33Door at the main gate, left through the same gate.
## No weapon, no enemy, no vehicle, no jetpack exists here: nobody can attack anybody. Player 1 walks (D22Walk.tame: he climbs
## nowhere), talks to Maleeka Ma'am (D33Talk), plays basketball (D33Hoops), listens at the prayer.

var school: D33School
var walk: D22Walk
var watch: D29Watch
var talk: D33Talk
var hoops: D33Hoops
var ready_ := false
var _where := ""
var _gone := false


func _ready() -> void:
	D18Story.suit = true
	D27Real.charcoal = bool(Config.value("d29_city", "charcoal"))
	var cover := _loading()
	await get_tree().process_frame
	await get_tree().process_frame
	var t := Time.get_ticks_msec()
	school = D33School.new()
	add_child(school)
	await school.build()
	_bar(cover, 0.7)
	await get_tree().process_frame
	walk = D22Walk.new()
	walk.tame = true
	add_child(walk)
	var start := Vector3(0, 0.05, 11.0)
	await walk.begin(school, start, 0.0)
	walk.body.collision_mask |= D33School.FENCE
	watch = D29Watch.new()
	add_child(watch)
	watch.begin(walk)
	watch.safe = {"at": start, "yaw": 0.0}
	_bar(cover, 0.9)
	walk._act_text.text = ""
	(walk.cover._button as TouchButton).queue_free()      # (no cover here)
	walk.cover._button = null
	school.crowd.begin(walk)
	talk = D33Talk.new()
	add_child(talk)
	talk.begin(self)
	hoops = D33Hoops.new()
	add_child(hoops)
	hoops.begin(self)
	walk.extra = func() -> Dictionary:
		var a := talk.offer()
		return a if not a.is_empty() else hoops.offer()
	print("[D33Scene] ready after %d ms (d33_scene.gd)" % (Time.get_ticks_msec() - t))
	ready_ = true
	_bar(cover, 1.0)
	await get_tree().create_timer(0.3).timeout
	cover.queue_free()
	for s: String in Config.value("d33_school", "hints"):
		say(s)
		await get_tree().create_timer(6.5, false).timeout


func say(s: String) -> void:
	watch.sniper.say(s)


func _loading() -> CanvasLayer:
	var c := CanvasLayer.new()
	c.layer = 120
	add_child(c)
	var back := ColorRect.new()
	back.color = Color(0.02, 0.025, 0.03)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.add_child(back)
	for k in 2:
		var l := Label.new()
		l.text = str(Config.value("d29_school", "sign") if k == 0 else Config.value("d33_school", "title_small"))
		l.set_anchors_preset(Control.PRESET_FULL_RECT)
		l.offset_top = [0, 150][k]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", [84, 30][k])
		l.add_theme_color_override("font_color", [Color(0.95, 0.9, 0.8), Color(0.55, 0.7, 0.62)][k])
		c.add_child(l)
	var bar := ColorRect.new()
	bar.name = "Bar"
	bar.color = Color(0.3, 0.55, 0.42)
	bar.set_anchors_preset(Control.PRESET_CENTER)
	bar.position = Vector2(-300, 170)
	bar.size = Vector2(6, 6)
	c.add_child(bar)
	return c


func _bar(c: CanvasLayer, k: float) -> void:
	(c.get_node("Bar") as ColorRect).size.x = 600.0 * k


func _process(_delta: float) -> void:
	if not ready_ or _gone or walk.ui == null:
		return
	var p := walk.at
	if p.y < -4.0:
		walk.put(watch.safe["at"], 0.0)
	if p.z > D33School.GATE and p.y < 2.0:
		_gone = true
		leave()
		return
	var now := _name_at(p)
	if now != _where:
		_where = now
		if now != "" and not walk.busy:
			AudioCues.quiet_text = now      # (only the name of a room)
			say(now)


func _name_at(p: Vector3) -> String:
	for r in school.building.rooms:
		if absf(p.y - float(r["y"])) < 1.5 and p.x > r["x0"] and p.x < r["x1"] and p.z > r["z0"] and p.z < r["z1"]:
			return r["name"]
	if p.x < -19.5 and p.x > -55.0 and p.z < -66.0 and p.z > -84.0:
		return str(Config.value("d33_school", "prayer"))
	return ""


## Back to the city: D33Door has saved the place before the gate.
func leave() -> void:
	AudioCues.stop_all()
	D22Swap.to(get_tree(), str(Config.value("d29_city", "scene")))


func _exit_tree() -> void:
	D27Real.charcoal = false
