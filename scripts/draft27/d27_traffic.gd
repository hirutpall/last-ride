class_name D27Traffic
extends MeshInstance3D
## Draft 27, step 7: realistic vehicles ([d27_real] traffic, numbers in [d27_traffic]; false = the
## box vehicles from before). Ten of our own design: auto, hatch, sedan, suv, bus, lorry, truck (an
## open lorry: the hangar) and, for the island, motorbike, scooter, jeep; every
## one is ONE mesh with ONE material. Who drives where, how fast and with what gaps stays where it
## was: BackgroundTraffic, TrafficJam, AutoRickshaw, D14Arrivals, D19Reckless, RoadBuilder.
##   add_child(D27Traffic.make("hatch", Color.WHITE))            # its wheels turn when it moves
##   add_child(D27Traffic.make("sedan", colour, "whole", true))  # parked: no script work at all
##   D27Traffic.of(1)              # "car" number 1 -> "sedan"
##   D27Traffic.dress_auto(auto)   # an auto_rickshaw.tscn gets its body, wheels and windscreen
##   D27Traffic.rain(t) / night(t) # wet paint; the lamps go on
## Meshes and pictures: blender_real/traffic_make.py, traffic_signs, scripts/tools/make_real_models.gd
## (parts: body, wheel, whole, and far for the jam), sitting people: scripts/tools/make_riders.gd.
## Shaders: d27_vehicle(_low), d27_jam.

const CARS := ["hatch", "sedan", "suv"]
const AXLES := [Vector3(0, 0, -1.1), Vector3(-0.65, 0, 0.8), Vector3(0.65, 0, 0.8)]  # of the auto

static var _looks := {}
static var _jam: Array[ShaderMaterial] = []
static var _wet := 0.0
static var _dark := 0.0

var _last := Vector3.INF
var _way := 0.0


static func on() -> bool:
	return D27Real.on("traffic") and ResourceLoader.exists(D27Real.PARTS + "traffic_auto_whole.res")


static func v(key: String) -> Variant:
	return Config.value("d27_traffic", key)


static func of(i: int) -> String:
	return CARS[absi(i) % CARS.size()]


static func paint(i: int) -> Color:
	var list: Array = v("car_colors")
	return list[absi(i) % list.size()]


static func model(kind: String, part := "whole") -> ArrayMesh:
	return load(D27Real.PARTS + "traffic_%s%s_%s.res" % [kind, "_low" if D19Detail.low() or part == "far" else "", part])


static func make(kind: String, dye := Color.WHITE, part := "whole", parked := false) -> D27Traffic:
	var mi := D27Traffic.new()
	mi.name = kind.capitalize()
	mi.mesh = model(kind, part)
	mi.material_override = look(kind, dye)
	mi.set_process(not parked)
	if parked:
		mi.add_to_group("d27_kit")  # (D19Look._thin leaves its distance alone)
		mi.visibility_range_end = float((v("parked_far") as Array)[0 if D19Detail.low() else 1])
	return mi


## The vehicles of the island and the hangar ([d24_car] kinds; D24Car, D24Story).
static func town(kind: String, colour: Color, i := 0) -> D27Traffic:
	match kind:
		"driver":
			return _driver()
		"auto":
			var a := make("auto", Color.WHITE, "whole", true)
			if not D19Detail.low():
				a.add_child(windscreen())
			return a
		"car":
			return make("hatch" if i % 2 else "sedan", paint(i * 5 + 3), "whole", true)
		"black":
			return make("sedan", colour, "whole", true)
		"motorbike", "scooter", "jeep":
			return make(kind, (v("town_colors") as Dictionary)[kind][i % ((v("town_colors") as Dictionary)[kind] as Array).size()], "whole", true)
	return make(kind, colour, "whole", true)


## The hands of who drives it lie on the bar (or the steering wheel): [d27_traffic] hands, kind -> right hand; `r` sits there.
## Draft 30.2: D29Bar does it ([d30_bar] enabled = false: as before).
static func hold_bar(r: D4Rig, view: Node3D, kind: String) -> void:
	if on() and D29Bar.knows(kind):
		D29Bar.hold(r, view, kind)
		return
	var places: Dictionary = v("hands")
	if not on() or not places.has(kind) or not D27Grip.on():
		return
	var mid := (v("hands_mid") as Dictionary).get(kind, 0.0) as float
	for side: String in ["Left", "Right"]:
		var p: Vector3 = places[kind]
		p.x = mid + (p.x if side == "Right" else -p.x)
		D27Grip.of(r).hold(side, func() -> Vector3: return view.global_transform * p, 0.15, 0.07)


static func let_bar(r: D4Rig) -> void:
	D29Bar.let(r)
	var g := r.skeleton.get_node_or_null("HandGrip") as D27Grip
	if g:
		g.all_off()


## The auto of the mysterious driver: midnight blue, thin blue light under its roof. One knows it at once.
static func _driver() -> D27Traffic:
	var a := make("auto", Color.WHITE, "whole", true)
	if not _looks.has("driver"):
		var m := look("auto").duplicate() as ShaderMaterial
		m.set_shader_parameter("light", v("driver_light"))
		_looks["driver"] = m
	a.material_override = _looks["driver"]
	a.add_child(windscreen())
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = v("driver_glow")
	for e: Array in [[Vector3(0.012, 0.018, 1.6), Vector3(0.712, 1.765, -0.42)], [Vector3(0.012, 0.018, 1.6), Vector3(-0.712, 1.765, -0.42)]]:
		var b := BoxMesh.new()
		b.size = e[0]
		var mi := MeshInstance3D.new()
		mi.mesh = b
		mi.position = e[1]
		mi.material_override = glow
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 90.0
		a.add_child(mi)
	return a


static func look(kind: String, dye := Color.WHITE) -> ShaderMaterial:
	if kind in ["auto", "bus", "lorry", "truck"]:
		dye = Color.WHITE  # (their colours are in the picture)
	var low := D19Detail.low()
	var key := "%s %s %s" % [kind, dye.to_html(), low]
	if _looks.has(key):
		return _looks[key]
	var m := ShaderMaterial.new()
	_looks[key] = m
	m.shader = load("res://shaders/d27_vehicle%s.gdshader" % ("_low" if low else ""))
	m.set_shader_parameter("picture", D27Real.picture("traffic_%s_color" % kind))
	m.set_shader_parameter("orm", D27Real.picture("traffic_%s_orm" % kind))
	m.set_shader_parameter("signs", D27Real.picture("traffic_signs"))
	if not low:
		m.set_shader_parameter("relief", D27Real.picture("traffic_%s_normal" % kind))
	m.set_shader_parameter("dye", dye)
	m.set_shader_parameter("light", Vector3.ONE * float(v("light")))
	m.set_shader_parameter("corners", float(v("corners")))
	m.set_shader_parameter("smooth_paint", float(v("smooth")))
	m.set_shader_parameter("head_power", float(v("head_power")))
	m.set_shader_parameter("tail_power", float(v("tail_power")))
	m.set_shader_parameter("wet", _wet)
	m.set_shader_parameter("lamps", _lamps())
	return m


# --- Weather and light ---

static func rain(t: float) -> void:
	_wet = t
	_tell()


static func night(t: float) -> void:
	_dark = t
	_tell()


## The lamps go on in the rain (lamps_rain of full) and at night.
static func _lamps() -> float:
	return maxf(_wet * float(v("lamps_rain")), _dark)


static func _tell() -> void:
	if not Config.has_value("d27_traffic", "light"):
		return
	for m: ShaderMaterial in _looks.values() + _jam:
		m.set_shader_parameter("wet", _wet)
		m.set_shader_parameter("lamps", _lamps())


# --- Its wheels turn as far as it drives ---

func _process(_delta: float) -> void:
	var at := global_position
	if _last != Vector3.INF:
		var step := (at - _last).dot(-global_basis.z)
		if absf(step) < 3.0:  # (not when it starts again at the end of the road)
			_way = fposmod(_way + step, 1000.0)
			set_instance_shader_parameter("travel", _way)
	_last = at


# --- The auto with seats (AutoLook, D19Reckless) ---

## Body, wheels and windscreen of the ride's auto and of the reinforcements'. The seats, the
## floor and the handlebar are where they were.
static func dress_auto(auto: Node3D, to: Node3D) -> void:
	var body := make("auto", Color.WHITE, "body", true)
	body.name = "Body"
	body.visibility_range_end = 0.0
	to.add_child(body)
	to.add_child(windscreen())
	var r := radius()
	var wheels := auto.get_node_or_null("Wheels")
	if wheels == null:
		return
	for w: Node3D in wheels.get_children():
		if w is MeshInstance3D:
			(w as MeshInstance3D).mesh = null
		w.position.y = r
		w.add_child(auto_wheel(w.position.x > 0.1, w.basis.inverse()))
	if "wheel_radius" in auto:
		auto.set("wheel_radius", r)


static func radius() -> float:
	return model("auto", "wheel").get_aabb().size.y / 2.0


## One wheel round its own middle; `right`: on the right side of the auto (its outer face is there).
static func auto_wheel(right: bool, basis_ := Basis.IDENTITY, size := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Tyre"
	mi.mesh = model("auto", "wheel")
	mi.material_override = look("auto")
	mi.basis = basis_ * (Basis(Vector3.UP, PI) if right else Basis.IDENTITY) * Basis.from_scale(Vector3.ONE * size)
	return mi


static func windscreen() -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 6
	for i in n:
		for k: Array in [[i, 0], [i + 1, 1], [i + 1, 0], [i, 0], [i, 1], [i + 1, 1]]:
			var x := lerpf(-0.58, 0.58, float(k[0]) / n)
			st.add_vertex(Vector3(x, 1.305 + 0.525 * k[1], -1.265 - 0.085 * (1.0 - pow(x / 0.6, 2.0)) + 0.085 * k[1]))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Windscreen"
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = v("windscreen")
	m.roughness = 0.08
	mi.material_override = m
	return mi


# --- People who sit in them (one still mesh each, no skeleton) ---

## `what`: "drive" or "ride", `i` picks one of [d27_traffic] drivers / riders.
static func sitter(what: String, i: int) -> MeshInstance3D:
	var list: Array = v("drivers" if what == "drive" else "riders")
	var one: Array = list[absi(i) % list.size()]
	var file := D27Real.PARTS + "sitter_%s_%d.res" % [what, one[0]]
	if not D27People.on() or not ResourceLoader.exists(file):
		return null
	var mi := MeshInstance3D.new()
	mi.name = "Driver" if what == "drive" else "Rider"
	mi.mesh = load(file)
	mi.material_override = D27People._body(one, "_low")
	mi.visibility_range_end = float((v("people_far") as Array)[0 if D19Detail.low() else 1])
	mi.add_to_group("d27_kit")
	return mi


# --- The jam behind the wall ---

## The kinds the jam draws in place of `kind`, with their surfaces' materials ready.
static func jam_kind(kind: String, i: int) -> String:
	return of(i) if kind == "car" else kind


static func jam_mesh(kind: String) -> ArrayMesh:
	return load(D27Real.PARTS + "jam_scooter.res") if kind == "scooter" else model(kind, "far")


## `like`: the jam's own material, its numbers (movement, palette) are taken over.
static func jam_look(kind: String, surface: int, like: ShaderMaterial) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/d27_jam.gdshader")
	for p in ["wave", "wave_k", "d_min", "palette"]:
		m.set_shader_parameter(p, like.get_shader_parameter(p))
	var picture: Texture2D
	if kind != "scooter":
		picture = D27Real.picture("traffic_%s_color" % kind, true)
	elif surface == 0:
		picture = D27Real.picture("bike_black_color", true)
		m.set_shader_parameter("kind", 1)
	else:
		picture = load("res://assets/textures/people/person_0_color_low.res")
		m.set_shader_parameter("kind", 2)
	m.set_shader_parameter("picture", picture)
	m.set_shader_parameter("light", Vector3.ONE * float(v("light")))
	m.set_shader_parameter("wet", _wet)
	m.set_shader_parameter("lamps", _lamps())
	_jam.append(m)
	return m


## A new jam: the materials of the old one are gone.
static func new_jam() -> void:
	_jam.clear()
