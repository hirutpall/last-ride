class_name D27Supercar
extends D18Supercar
## Draft 27: one of the four realistic supercars of the opening (made in Blender,
## C:/game DeV/LAST RIDE/blender_real/hotel_real.py), with the engine sounds, smoke and
## burnout of D18Supercar. The alley, the night drive and the race take the same models as plain meshes
## (night, night_meshes; [d27_real] night_cars), so that dents, doors and wreckage can be cut out of them too.
##   var car := D27Supercar.create("red", hotel); car.route = <points on the ground>
##   car.start_engine(); car.burnout(0.9)   # then it follows the route by itself
## Speeds: [d27_hotel] car_accel, car_grip, car_brake; after the route [d18_cars] launch_accel.

const EVERY := 0.3  # metres between the points of the route

var route := PackedVector3Array()
var hold := 0.0  # s which burnout() still waits
var _name := ""
var _hotel: D27Hotel
var _way: Array[Vector3] = []
var _most := PackedFloat32Array()  # the highest speed at every point: slower in the bends
var _turn := PackedFloat32Array()  # how much the way bends there (1 / m, + = to the left)


## Which of the models stands for a car of [d18_cars] at night; "" = the old one.
static func night(of: Dictionary) -> String:
	if not D27Real.on("night_cars"):
		return ""
	if of == Config.value("d18_cars", "red_car"):
		return "red"
	return "yellow" if of == (Config.value("d18_cars", "cars") as Array)[0] else ""


## [body, wheel] as D18Supercar keeps them: one mesh each, nose towards -z. The materials carry their kind as name.
static func night_meshes(which: String) -> Array:
	var kit := D27Hotel.new()
	var out := []
	for parts: Array in [["body", "body_clear"], ["wheel"]]:
		var mesh := ArrayMesh.new()
		var turn := Basis(Vector3.UP, PI / 2.0 if parts.size() > 1 else -PI / 2.0)
		for part: String in parts:
			var from := D27Hotel._mesh("car_" + which, part) as ArrayMesh
			for i in from.get_surface_count():
				var a := from.surface_get_arrays(i)
				for what: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL]:
					var list: PackedVector3Array = a[what]
					for k in list.size():
						list[k] = turn * list[k]
					a[what] = list
				if a[Mesh.ARRAY_TANGENT] != null:
					var t: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
					for k in range(0, t.size(), 4):
						var d := turn * Vector3(t[k], t[k + 1], t[k + 2])
						t[k] = d.x
						t[k + 1] = d.y
						t[k + 2] = d.z
					a[Mesh.ARRAY_TANGENT] = t
				mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
				var kind := from.surface_get_name(i)
				var m: Material
				if kind in ["paint", "cglass"]:  # (the paint of the old cars: it catches the lamps of the street at night)
					m = _gloss(Color.WHITE if kind == "paint" else Color(0.012, 0.016, 0.022), 0.45 if kind == "paint" else 0.1, 0.2 if kind == "paint" else 0.05, float(_c("gloss")), 0.22 if kind == "paint" else 0.0)
					m.set_shader_parameter("painted", 1.0 if kind == "paint" else 0.0)
				else:
					m = kit.look(kind, false)
				m.resource_name = from.surface_get_name(i)
				mesh.surface_set_material(mesh.get_surface_count() - 1, m)
		out.append(mesh)
	kit.free()
	return out


static func create(which: String, hotel: D27Hotel) -> D27Supercar:
	var c := D27Supercar.new()
	c._name = which
	c._hotel = hotel
	c._look = {"pitch": float((D27Hotel.v("car_pitch") as Dictionary).get(which, 1.0))}
	c._build()
	return c


func _build() -> void:
	_body = Node3D.new()
	add_child(_body)
	for part: String in ["body", "body_clear"]:
		var mi := _hotel.piece("car_" + _name, part)
		mi.rotation.y = PI / 2.0  # (made with the nose towards +x)
		_body.add_child(mi)
	_body.add_child(_hotel.car_shade())
	for z: float in [FRONT_Z, REAR_Z]:
		for x: float in [-TRACK, TRACK]:
			var hub := Node3D.new()
			hub.position = Vector3(x, WHEEL_R, z)
			hub.rotation.y = PI if x < 0.0 else 0.0
			add_child(hub)
			var w := Node3D.new()
			hub.add_child(w)
			var mi := _hotel.piece("car_" + _name, "wheel")
			mi.rotation.y = -PI / 2.0
			w.add_child(mi)
			_wheels.append(w)


func _paint_night(_to: float) -> void:
	pass  # (its lamps are always lit)


func burnout(seconds: float) -> void:
	if hold > 0.0:
		var wait := hold
		hold = 0.0
		after(wait, burnout.bind(seconds))
		return
	super.burnout(seconds)
	_plan()


## Points every EVERY metres along the route, and how fast each may be passed.
func _plan() -> void:
	var c := Curve3D.new()
	c.bake_interval = 0.1
	for p in route:
		c.add_point(p)
	var n := int(c.get_baked_length() / EVERY)
	for i in n + 1:
		_way.append(c.sample_baked(i * EVERY))
	for i in n + 1:
		var a := _way[maxi(i - 2, 0)]
		var b := _way[i]
		var d := _way[mini(i + 2, n)]
		var u := Vector2(b.x - a.x, b.z - a.z)
		var w := Vector2(d.x - b.x, d.z - b.z)
		_turn.append(0.0 if u.is_zero_approx() or w.is_zero_approx() else -u.angle_to(w) / (u.length() + w.length()) * 2.0)
	for i in n + 1:
		_most.append(minf(sqrt(float(D27Hotel.v("car_grip")) / maxf(absf(_turn[i]), 0.0001)), 60.0))
	for i in range(n - 1, -1, -1):
		_most[i] = minf(_most[i], sqrt(_most[i + 1] * _most[i + 1] + 2.0 * float(D27Hotel.v("car_brake")) * EVERY))


func _process(delta: float) -> void:
	if state != "launch" or _way.size() < 3:
		super._process(delta)
		return
	_t += delta
	var last := _way.size() - 1
	var at := travelled / EVERY
	if at < last:
		speed = minf(speed + float(D27Hotel.v("car_accel")) * delta, _most[int(at)])
	else:
		speed = minf(speed + float(_c("launch_accel")) * delta, float(_c("launch_top")))
	travelled += speed * delta
	at = travelled / EVERY
	var i := mini(int(at), last - 1)
	var ahead := (_way[i + 1] - _way[i]).normalized()
	var bend := lerpf(_turn[i], _turn[i + 1], clampf(at - i, 0.0, 1.0)) if at < last else 0.0
	if at < last:
		global_position = _way[i].lerp(_way[i + 1], at - i)
		ahead = ahead.slerp((_way[mini(i + 2, last)] - _way[i + 1]).normalized(), clampf(at - i, 0.0, 1.0) * 0.5) if i + 2 <= last else ahead
	else:
		global_position = _way[last] + ahead * (at - last) * EVERY
	ahead.y = 0.0
	# In the bends the tail hangs out a little, the front wheels steer against it.
	var slide := clampf(bend * speed * speed / float(D27Hotel.v("car_grip")), -1.0, 1.0) * deg_to_rad(float(D27Hotel.v("car_slide")))
	lean = lerpf(lean, slide, 1.0 - exp(-7.0 * delta))
	global_rotation.y = lerp_angle(global_rotation.y, atan2(-ahead.x, -ahead.z) + lean, 1.0 - exp(-16.0 * delta))
	_body.position = Vector3.ZERO
	_body.rotation.x = lerpf(_body.rotation.x, deg_to_rad(float(_c("squat"))) * 0.6, 1.0 - exp(-6.0 * delta))
	_body.rotation.z = -lean * 0.12
	steer = lerpf(steer, clampf(bend * 2.7 - lean, -0.5, 0.5), 1.0 - exp(-10.0 * delta))
	var rear := maxf(float(_c("burn_spin")) * (1.0 - travelled / 30.0), 0.0)
	if travelled > float(_c("smoke_until")):
		for p in _smoke:
			p.emitting = false
		if _tyres:
			_tyres.volume_db -= 40.0 * delta
	for k in 4:
		_wheels[k].rotation.x += (speed / WHEEL_R + (rear if k >= 2 else 0.0)) * delta * (-1.0 if k % 2 else 1.0)
		if k < 2:
			(_wheels[k].get_parent() as Node3D).rotation.y = steer + (PI if k == 0 else 0.0)
	if travelled < 4.5:
		_lay_marks()  # (straight lines, so only before the bend)


## billboard_keep_scale: without it Godot draws the puffs which have not started yet full size
## and black behind the wheels. With it they grow from small to large, so they may be larger.
func _make_smoke(at: Vector3) -> CPUParticles3D:
	var p := super._make_smoke(at)
	((p.mesh as QuadMesh).material as StandardMaterial3D).billboard_keep_scale = true
	p.scale_amount_min = float(D27Hotel.v("smoke_min"))
	p.scale_amount_max = float(D27Hotel.v("smoke_max"))
	return p
