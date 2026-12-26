extends Node3D
## Draft 22, steps 1 to 4: the whole palace with its guards and the sniper. Open scenes/test/palace_walk.tscn, press F6.
##   W A S D sneak   Shift sprint   drag the mouse on the right half: look
##   Q cover (again: to the next one)   H hit what is before him, as a bullet would (8 break wood, 1 a pot)
##   F take down (behind a guard, out of cover, from above), the sniper's rifle   Tab Survival Instinct
##   G the guards see and hear nothing (to look at them in peace), again: they do   T to the foot of the tower with both friends, again: its roof
##   P gives the pistol; then right mouse button aim, left (or F) shoot; keep F pressed in a take down: human shield   O every fight a shoot-out
##   M the gun moves to look at (D22Showcase)
##   Space climb, jump, over, down (the blue button says which)   1 .. 9, 0, - , = go to a house   R again

const KEYS := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0, KEY_MINUS, KEY_EQUAL]

var palace: D22Palace
var walk: D22Walk
var guide: D22Guide
var map: D22Map
var watch: D22Watch
var story: D22Story
var ready_ := false
var plain := false  # Draft 23 (D23PalaceScene): a part of the game, no keys and buttons for testing
var show_: D22Showcase  # the gun moves to look at


func _ready() -> void:
	D18Story.suit = true
	var cover := _loading()
	var t := Time.get_ticks_msec()
	palace = D22Palace.new()
	add_child(palace)
	await palace.build()
	walk = D22Walk.new()
	add_child(walk)
	await walk.begin(palace, D22Plan.START, 0.0)
	guide = D22Guide.new()
	add_child(guide)
	guide.begin(walk)
	guide.reached.connect(_reached)
	map = D22Map.new()
	walk.ui.add_child(map)
	map.begin(walk, guide)
	if D22Watch.on():
		watch = D22Watch.new()
		add_child(watch)
		await watch.begin(walk)
		watch.moves_along = [guide]
		if D22Story.allowed():
			story = D22Story.new()
			add_child(story)
			await story.begin(watch, guide)
			watch.moves_along.append(story)
		map.watch = watch
	print("[D22Palace] ready after %d ms" % (Time.get_ticks_msec() - t))
	cover.queue_free()
	if plain:
		ready_ = true
		return
	_say(str(Config.value("d22_walk", "hint")))
	if Config.has_value("d22_test", "bar") and bool(Config.value("d22_test", "bar")):
		_make_bar()
	ready_ = true
	_begin_show()
	var l := Label.new()
	l.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	l.offset_top = -40
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 20)
	walk.ui.add_child(l)
	while true:
		await get_tree().create_timer(0.5).timeout
		l.text = "%d fps   %s   Q cover   Space climb   F take down   Tab instinct   G guards blind%s   T tower   P pistol   M moves   1 to = house   R again" % [Engine.get_frames_per_second(), _where(), " ON" if watch and watch.blind and watch.arena == null else ""]


func _begin_show() -> void:
	if watch and watch.pistol:
		show_ = D22Showcase.new()
		add_child(show_)
		show_.begin(walk)


func _show_moves() -> void:
	if show_:
		show_.toggle()


static func _w(key: String) -> String:
	return str(Config.value("d22_test", key))


func _loading() -> CanvasLayer:
	var c := CanvasLayer.new()
	c.layer = 60
	add_child(c)
	var back := ColorRect.new()
	back.color = Color(0.02, 0.03, 0.05)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.add_child(back)
	var l := Label.new()
	l.text = _w("loading")
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 44)
	c.add_child(l)
	return c


## The keys T, G and R as buttons, for the phone.
func _make_bar() -> void:
	var row := HBoxContainer.new()
	row.name = "TestBar"
	row.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	row.offset_top = -112
	row.offset_bottom = -48
	row.add_theme_constant_override("separation", 14)
	walk.ui.add_child(row)
	var bs: Array[Button] = []
	for what: Callable in [_to_tower, _blind, _again, _to_pistol, _shoot_out, _show_moves]:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(170, 64)
		b.add_theme_font_size_override("font_size", 22)
		b.modulate.a = 0.75
		b.pressed.connect(what)
		row.add_child(b)
		bs.append(b)
	bs[2].text = _w("again")
	bs[5].text = _w("moves")
	while is_instance_valid(row):
		bs[0].text = _w("roof" if _by_tower() else "tower")
		bs[3].text = _w("pistol")
		bs[3].visible = watch != null and watch.pistol != null and not watch.pistol.has
		bs[4].text = _w("shoot_always" if D22Shootout.always else "shoot_some")
		bs[4].visible = watch != null and watch.pistol != null and watch.pistol.has and not D22Shootout.open()
		bs[1].text = _w("guards_off" if watch and watch.blind and watch.arena == null else "guards_on")
		await get_tree().create_timer(0.2).timeout


func _by_tower() -> bool:
	return walk.at.y < 5.0 and walk.at.distance_to(D22Tower.AT) < 14.0 and (story == null or story.at_tower())


func _to_tower() -> void:
	if walk.busy or watch and watch.arena:
		return
	if story:
		story.free_all()
	if _by_tower():
		walk.put(D22Tower.spot(D22Tower.ROOF_SIDE, D22Tower.PIPE, D22Tower.OUT - 1.0, D22Tower.top()), -PI / 2)
	else:
		walk.put(D22Climb.start(0) - Vector3(1.6, 0, 0), -PI / 2)


## A few steps from the pistol in the library.
func _to_pistol() -> void:
	if walk.busy or watch and (watch.arena or watch.shootout):
		return
	if not D22Pistol.in_library():
		if watch and watch.pistol and not walk.busy:
			watch.pistol.take()
		return
	var p := D22Guide.place(0)
	for i in 16:
		var q := p + Vector3(2.6, 0, 0).rotated(Vector3.UP, TAU * i / 16.0)
		if watch.watch_free(1, q) and watch.clear_line(1, q, p):
			walk.put(q, atan2(q.x - p.x, q.z - p.z))
			return


func _shoot_out() -> void:
	D22Shootout.always = not D22Shootout.always


func _blind() -> void:
	if watch and watch.arena == null:
		watch.blind = not watch.blind


func _again() -> void:
	D17GameSpeed.reset()
	AudioCues.stop_all()
	D22Swap.again(get_tree())


func _where() -> String:
	for i in D22Plan.HOUSES.size():
		if D22Plan.rect(i).has_point(Vector2(walk.at.x, walk.at.z)):
			return str(D22Plan.HOUSES[i][0])
	return "OUTSIDE"


func _reached(i: int) -> void:
	if D22Plan.GOALS[i][3] in ["pistol", "key"]:
		_say(str(Config.value("d22_walk", "found")) % str(D22Plan.GOALS[i][0]))


func _say(s: String) -> void:
	walk.hint.text = s
	await get_tree().create_timer(6.0).timeout
	if walk.hint.text == s:
		walk.hint.text = ""


func _unhandled_key_input(event: InputEvent) -> void:
	if plain or not ready_ or not event.pressed or event.echo:
		return
	if event.keycode == KEY_R:
		_again()
	if event.keycode == KEY_M:
		_show_moves()
	if show_ and show_.on:
		return
	if event.keycode == KEY_G:
		_blind()
	if event.keycode == KEY_T:
		_to_tower()
	if event.keycode == KEY_P:
		_to_pistol()
	if event.keycode == KEY_O:
		_shoot_out()
	if event.keycode == KEY_H:
		var from := walk.at + Vector3.UP * 0.6
		var d := -walk.cover.normal if walk.cover.on else walk.facing
		var h := walk._ray(from, from + d * 3.0)
		if not h.is_empty():
			palace.shot_at(h["position"])
	var i := KEYS.find((event as InputEventKey).physical_keycode)
	if i >= 0 and not walk.busy:
		var e := D22Plan.on_side(i, "N" if i in [7, 8, 9, 10, 11] else "S", D22Plan.rect(i).get_center().x)
		var r := palace.routes
		walk.put(r.place(0, r.cell(0, e[0] + e[1] * 2.5, 12)), 0.0 if e[1].z > 0 else PI)


## SKIP AREA in the pause menu (Draft 28: all steps of the palace).
func skip_area() -> void:
	D28PalaceSteps.skip(self)
