class_name D35Car
extends Node
## Draft 35: the SUPER CAR sold by JETPACK ROBOTICS (D24Robotics, saved in D24Save "super_car"). The round car button under SUPER SPRINT's
## (O) sets it down at the nearest free place at the roadside beside him (`_find`), on the island and in Gauhati. There is only one: called again it
## comes to him. He gets in with the blue button like into every other vehicle (D24Garage); GAS, BRAKE and here also NITRO (SHIFT).
## Not indoors, in fights or scenes, not while he flies. Numbers: [d35_car].

var watch: D24Watch
var walk: D22Walk
var garage: D24Garage
var car: D24Car
var has := false
var said := ""       # (tests)
var fuel := 1.0       # of the nitro, 0 .. 1
var boost := false
var hold_nitro := false      # tests
var _icon: Control
var _nitro: TouchButton
var _loop := false


static func allowed() -> bool:
	return Config.has_value("d35_car", "enabled") and bool(Config.value("d35_car", "enabled"))


static func f(key: String) -> float:
	var x: Variant = Config.value("d35_car", key)
	return float(x[0 if D19Detail.low() else 1]) if x is Array else float(x)


static func s(key: String) -> String:
	return str(Config.value("d35_car", key))


static func owned() -> bool:
	return bool(D24Save.value("super_car", false))


## What D24Car keeps in `spec`.
static func spec() -> Dictionary:
	var k: Dictionary = (Config.value("d35_car", "kind") as Dictionary).duplicate()
	k["top"] = f("top")
	k["pull"] = f("pull")
	return k


func begin(w: D24Watch) -> void:
	watch = w
	walk = w.walk
	garage = w.garage
	garage.super_ = self
	_icon = D35Icon.make(walk, "super_car", _draw_icon, call_it)
	_nitro = garage._button(s("text_nitro"), 150.0, Color(0.1, 0.38, 0.85), Vector2(-500, -430), func() -> void: pass)
	_nitro.visible = false
	garage.entered.connect(func(c: D24Car) -> void: _nitro.visible = c == car)
	garage.left.connect(func(_c: D24Car) -> void: _end_boost())
	look_again()


func look_again() -> void:
	has = owned()
	_icon.visible = has
	_icon.queue_redraw()


var _disc: D42Glass


func _draw_icon() -> void:
	var c := _icon.size / 2
	var col := Color(1.0, 0.32, 0.22)
	if _disc == null:
		_disc = D42Glass.behind(_icon)      # Draft 42: glass
	if _disc:
		_disc.put(c, 94.0, col)
	else:
		_icon.draw_circle(c, 46.0, Color(0, 0, 0, 0.55))
		_icon.draw_arc(c, 46.0, 0, TAU, 40, col, 4.0, true)
	# A flat car from the side.
	_icon.draw_colored_polygon(PackedVector2Array([c + Vector2(-33, 9), c + Vector2(-32, -1), c + Vector2(-17, -5), c + Vector2(-5, -15), c + Vector2(9, -15), c + Vector2(20, -5), c + Vector2(32, 1), c + Vector2(34, 9)]), col)
	_icon.draw_colored_polygon(PackedVector2Array([c + Vector2(-9, -5), c + Vector2(-2, -11), c + Vector2(7, -11), c + Vector2(13, -5)]), Color(0.03, 0.03, 0.04))
	for x: float in [-19.0, 20.0]:
		_icon.draw_circle(c + Vector2(x, 9), 8.0, Color(0.03, 0.03, 0.04))
		_icon.draw_circle(c + Vector2(x, 9), 4.5, Color(0.85, 0.87, 0.9))


func _say(key: String) -> void:
	said = key
	watch.sniper.say(s(key))


func can() -> bool:
	return has and walk.ui != null and walk.ui.visible and not walk.filmed and not walk.flying and not walk.on_ladder and not walk.scoped and not walk.busy and not watch.sniper._down \
		and garage.driving == null and not (watch.jet and watch.jet.on()) and watch.get("arena") == null and watch.shootout == null and not (watch.story != null and watch.story.talking)


## The round button.
func call_it() -> void:
	if not has:
		return
	if not can():
		AudioCues.play("reply_timeout", 1.0)
		_say("not_now")
		return
	if walk.at.y < 60.0 and not walk._ray(walk.at + Vector3.UP * 1.7, walk.at + Vector3.UP * 7.5).is_empty() and not (garage is D29Drive and D29Plan.deck_height(walk.at) > walk.at.y + 1.0):
		AudioCues.play("reply_timeout", 1.0)
		_say("indoors")
		return
	var t := _find()
	if t == Transform3D():
		AudioCues.play("reply_timeout", 1.0)
		_say("no_road")
		return
	if car == null:
		car = D29Car.new() if garage is D29Drive else D24Car.new()
		garage.add_child(car)
		car.make("super", Color.WHITE)
		car.crashed.connect(garage._crash.bind(car))
		garage.cars.append(car)
	car.position = t.origin
	car.basis = t.basis
	car.home = t
	car.take(false)
	car.reset_physics_interpolation()
	AudioCues.play("sc_arrive", 1.0)
	AudioCues.play("fin_car_horn", 1.15)
	_say("here")
	print("[D35Car] set down at %s, %.0f m from him (d35_car.gd call_it; [d35_car])" % [t.origin.snapped(Vector3.ONE * 0.1), t.origin.distance_to(walk.at)])


# --- where it can stand ------------------------------------------------------------------------------------------------------------

## The nearest free place at the left rim of a road; Transform3D() = none.
func _find() -> Transform3D:
	var size: Vector3 = (Config.value("d35_car", "kind") as Dictionary)["size"]
	var list: Array = []      # [distance, place, way]
	if garage is D29Drive:
		for e: int in D29Plan.edges_near(walk.at, f("far")):
			var edge: Dictionary = D29Plan.edges[e]
			if float(edge["w"]) < size.x + 1.6:
				continue
			var pts: PackedVector3Array = edge["pts"]
			for i in range(1, pts.size()):
				var long := pts[i - 1].distance_to(pts[i])
				var n := maxi(int(long / 2.5), 1)
				for k in n:
					var p := pts[i - 1].lerp(pts[i], (k + 0.5) / n)
					if p.distance_to(walk.at) < f("far"):
						var way := pts[i - 1].direction_to(pts[i])
						for q: float in ([1.0] if edge["one"] else [1.0, -1.0]):
							var side := (Vector3.UP.cross(way * q)).normalized()
							var at := p + side * (float(edge["w"]) / 2 - size.x / 2 - 0.35)
							list.append([at.distance_to(walk.at), at, way * q])
	else:
		for along in 2:
			for r: float in (D24Plan.ROADS_X if along == 0 else D24Plan.ROADS_Z):
				for k in range(-16, 17):
					for q: float in [1.0, -1.0]:
						var way := Vector3(0, 0, q) if along == 0 else Vector3(q, 0, 0)
						var side := Vector3.UP.cross(way) * D24Garage._f("kerb")
						var at := (Vector3(r, 0, walk.at.z + k * 2.5) if along == 0 else Vector3(walk.at.x + k * 2.5, 0, r)) + side
						if D24Plan.on_road(at) and at.distance_to(walk.at) < f("far"):
							list.append([at.distance_to(walk.at), at, way])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for e: Array in list:
		if float(e[0]) < f("near"):
			continue
		var t := _free(e[1], e[2], size)
		if t != Transform3D():
			return t
	return Transform3D()


func _free(p: Vector3, way: Vector3, size: Vector3) -> Transform3D:
	for c: D24Car in garage.cars + garage.town:
		if c != car and c.visible and c.position.distance_to(p) < ((c.spec["size"] as Vector3).z + size.z) / 2 + (0.6 if c in garage.cars else 3.0) and absf(c.position.y - p.y) < 3.0:
			return Transform3D()
	var y := walk._floor(p, 0.8, 1.2)
	if y == -INF:
		return Transform3D()
	p.y = y
	var b := Basis.looking_at(way)
	var q := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = size + Vector3(0.2, -0.45, 0.5)
	q.shape = box
	q.transform = Transform3D(b, p + b.y * (size.y / 2 + 0.2))
	q.collision_mask = D22Palace.LAYER | D28Solid.PROPS
	if car:
		q.exclude = [car.get_rid()]
	if not walk.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
		return Transform3D()
	if garage.people:
		for o: Vector3 in garage.people.near(p, size.z / 2 + 0.6):
			return Transform3D()
	return Transform3D(b, p)


# --- driving it ---------------------------------------------------------------------------------------------------------------------

## D24Garage, every frame he drives: the nitro. Gives the gas back.
func step(c: D24Car, gas: float, delta: float) -> float:
	if c != car:
		return gas
	var want := _nitro.held or hold_nitro or walk.keyboard and Input.is_physical_key_pressed(KEY_SHIFT)
	if want and not boost and fuel > 0.25:
		boost = true
		AudioCues.play("sc_nitro_start", 1.0, -3.0)
	if boost and (not want or fuel <= 0.0):
		_end_boost()
		_nitro.visible = true
	fuel = clampf(fuel + (-delta / f("nitro_seconds") if boost else delta / f("nitro_fills")), 0.0, 1.0)
	_nitro.modulate.a = 1.0 if boost or fuel > 0.25 else 0.4
	c.spec["pull"] = f("nitro_pull") if boost else f("pull")
	c.spec["top"] = f("nitro_top") if boost else move_toward(float(c.spec["top"]), f("top"), 9.0 * delta)      # (it slows down softly)
	return 1.0 if boost else gas


func _end_boost() -> void:
	if boost:
		AudioCues.play("sc_nitro_end", 1.0, -4.0)
	boost = false
	_nitro.visible = false


func _unhandled_key_input(event: InputEvent) -> void:
	if walk and walk.ui and walk.keyboard and has and event.pressed and not event.is_echo() and (event as InputEventKey).physical_keycode == KEY_O and garage.driving == null:
		call_it()
