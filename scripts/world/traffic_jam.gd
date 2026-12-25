extends Node3D
## Draft 14 U3: the traffic jam on the far carriageway behind the right wall
## ([jam] in data/draft4.cfg; replaces BackgroundTraffic when enabled). It
## never touches the ride road or a fight area, and it is hidden in the yard
## with the rest of the main road.
##
## Cheap on a phone:
##  - one MultiMeshInstance3D per vehicle kind (car, auto, scooter, bus,
##    lorry): 5 draw calls for the whole jam, no shadows, no collision;
##  - each kind's model is baked into ONE surface with its colours in the
##    vertices (body parts are marked and take a colour from a small palette
##    per vehicle), so one kind = one draw call;
##  - a small shader moves every vehicle: a slow crawl with a stop-and-go
##    wave travelling down the queue, wrapping round at the ends. The CPU
##    moves nothing, and there is no script per vehicle.
## The honks: honk_players AudioStreamPlayer3D placed at random along the jam
## near the camera, a random honk cue every honk_every_min..max s, only while
## the main road is showing.

const BODY_MARK := Color(1, 0, 1, 1)  # stands for "the vehicle's own colour" while baking

const SHADER := """
shader_type spatial;
render_mode shadows_disabled, cull_back;

uniform float wave = 0.6;
uniform float wave_k = 0.03;
uniform float d_min = -60.0;
uniform vec4 palette[8];

varying vec3 col;

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

void vertex() {
	// INSTANCE_CUSTOM: x = where it starts (m along the road), y = palette
	// index, z = average speed (m/s, signed: + = the same way as the ride),
	// w = the lane's loop length (m).
	float base = INSTANCE_CUSTOM.x;
	float v = INSTANCE_CUSTOM.z;
	float sp = abs(v);
	float ph = wave_k * base;
	float off = sign(v) * (sp * TIME - (sp / wave) * (sin(wave * TIME + ph) - sin(ph)));
	float d = d_min + mod(base + off - d_min, INSTANCE_CUSTOM.w);
	if (v < 0.0) {
		VERTEX.xz = -VERTEX.xz;  // facing back down the road
	}
	VERTEX.z -= d - base;  // further along the road = further towards -z
	int idx = clamp(int(INSTANCE_CUSTOM.y + 0.5), 0, 7);
	col = to_linear(COLOR.a < 0.5 ? palette[idx].rgb : COLOR.rgb);
}

void fragment() {
	ALBEDO = col;
	ROUGHNESS = 0.85;
}
"""

## For tests and the report: vehicles per kind, and in all.
var counts := {}
var total := 0
var honks := 0

var _honkers: Array[AudioStreamPlayer3D] = []
var _honk_wait := 1.0
var _lanes: Array = []
var _rng := RandomNumberGenerator.new()


func _f(key: String) -> float:
	return float(Config.value("jam", key))


func _ready() -> void:
	_rng.seed = int(Config.value("jam", "seed"))
	var lane_sides: Array = Config.value("env_traffic", "lane_sides")
	var lane_dirs: Array = Config.value("env_traffic", "lane_directions")
	var kinds: Array = Config.value("jam", "kinds")
	var lengths: Dictionary = Config.value("jam", "lengths")
	var palette_size := (Config.value("jam", "body_colors") as Array).size()
	var d_min := _f("from")
	var per_kind := {}  # kind -> Array of [Transform3D, Color custom]
	for lane in lane_sides.size():
		var side := float(lane_sides[lane])
		_lanes.append(side)
		var speed := _rng.randf_range(_f("speed_min"), _f("speed_max")) * float(lane_dirs[lane])
		var placed: Array = []
		var d := d_min
		while d < _f("to"):
			var kind: String = kinds[_rng.randi() % kinds.size()]
			var length := float(lengths.get(kind, 4.0))
			var lateral := _rng.randf_range(-_f("lateral_jitter"), _f("lateral_jitter"))
			if kind == "scooter":
				lateral += _f("scooter_lateral") * (1.0 if _rng.randf() < 0.5 else -1.0)
			placed.append([kind, d + length / 2.0, side + lateral, _rng.randi() % palette_size])
			d += length + _rng.randf_range(_f("gap_min"), _f("gap_max"))
		var loop := d - d_min  # the queue wraps round seamlessly
		for p: Array in placed:
			if not per_kind.has(p[0]):
				per_kind[p[0]] = []
			(per_kind[p[0]] as Array).append([Transform3D(Basis(), Track.point(p[1], p[2])), Color(p[1], float(p[3]), speed, loop)])
	var mat := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = SHADER
	mat.shader = shader
	mat.set_shader_parameter("wave", _f("wave"))
	mat.set_shader_parameter("wave_k", _f("wave_k"))
	mat.set_shader_parameter("d_min", d_min)
	var pal := PackedVector4Array()
	for c: Color in Config.value("jam", "body_colors"):
		pal.append(Vector4(c.r, c.g, c.b, 1.0))
	while pal.size() < 8:
		pal.append(pal[pal.size() % maxi(palette_size, 1)])
	mat.set_shader_parameter("palette", pal)
	var sides := [lane_sides.min(), lane_sides.max()]
	var box := AABB(Vector3(-float(sides[1]) - 3.0, -1.0, -_f("to") - 20.0), Vector3(float(sides[1]) - float(sides[0]) + 6.0, 6.0, _f("to") - d_min + 40.0))
	var real := D27Traffic.on()
	if real:  # Draft 27: the same places and movement; "car" becomes three models
		D27Traffic.new_jam()
		var split := {}
		for kind: String in per_kind:
			for i in (per_kind[kind] as Array).size():
				var to := D27Traffic.jam_kind(kind, i)
				if not split.has(to):
					split[to] = []
				(split[to] as Array).append(per_kind[kind][i])
		per_kind = split
	for kind: String in per_kind:
		var list: Array = per_kind[kind]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = D27Traffic.jam_mesh(kind) if real else _baked(kind)
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i][0])
			mm.set_instance_custom_data(i, list[i][1])
		var mi := MultiMeshInstance3D.new()
		mi.name = "Jam_" + kind
		mi.multimesh = mm
		if not real:
			mi.material_override = mat
		elif mm.mesh.get_surface_count() == 1:
			mi.material_override = D27Traffic.jam_look(kind, 0, mat)
		else:  # (a motorbike and its rider)
			mm.mesh = mm.mesh.duplicate()
			for s in mm.mesh.get_surface_count():
				mm.mesh.surface_set_material(s, D27Traffic.jam_look(kind, s, mat))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = box  # the vehicles move in the shader: cover the whole stretch
		add_child(mi)
		counts[kind] = list.size()
		total += list.size()
	_make_honkers()


## A kind's model as ONE surface, its colours in the vertices; body parts
## are marked (alpha 0) to take the vehicle's palette colour in the shader.
func _baked(kind: String) -> ArrayMesh:
	var src: ArrayMesh
	match kind:
		"bus":
			src = VehicleShapes.to_mesh(VehicleShapes.bus())
		"lorry":
			src = VehicleShapes.to_mesh(VehicleShapes.lorry(BODY_MARK, Color(0.8, 0.55, 0.15)))
		"scooter":
			src = VehicleShapes.to_mesh(VehicleShapes.scooter(BODY_MARK))
		"auto":
			src = VehicleShapes.to_mesh(VehicleShapes.auto_wheels())
			var body: ArrayMesh = load("res://scripts/vehicle/auto_look.gd").prop_mesh()
			for i in body.get_surface_count():
				src.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, body.surface_get_arrays(i))
				src.surface_set_material(src.get_surface_count() - 1, body.surface_get_material(i))
		_:
			src = VehicleShapes.to_mesh(VehicleShapes.car(BODY_MARK))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in src.get_surface_count():
		var c := Color(0.5, 0.5, 0.5)
		var m := src.surface_get_material(s)
		if m is BaseMaterial3D:
			c = (m as BaseMaterial3D).albedo_color
		var mark := c.is_equal_approx(BODY_MARK)
		var tool := SurfaceTool.new()
		tool.create_from(src, s)
		var arrays := tool.commit_to_arrays()
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var order: Array = index if not index.is_empty() else range(verts.size())
		for k: int in order:
			st.set_color(Color(c.r, c.g, c.b, 0.0 if mark else 1.0))
			if not normals.is_empty():
				st.set_normal(normals[k])
			st.add_vertex(verts[k])
	return st.commit()


# --- Honks ------------------------------------------------------------------------

func _make_honkers() -> void:
	var bus := "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
	for i in int(Config.value("jam", "honk_players")):
		var p := AudioStreamPlayer3D.new()
		p.name = "Honk%d" % (i + 1)
		p.bus = bus
		p.unit_size = _f("honk_unit_size")
		add_child(p)
		_honkers.append(p)
	_honk_wait = _rng.randf_range(_f("honk_every_min"), _f("honk_every_max"))


func _process(delta: float) -> void:
	if _honkers.is_empty() or not is_visible_in_tree():
		return  # only while the main road shows (not in the yard)
	_honk_wait -= delta
	if _honk_wait > 0.0:
		return
	_honk_wait = _rng.randf_range(_f("honk_every_min"), _f("honk_every_max"))
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var free: AudioStreamPlayer3D = null
	for p in _honkers:
		if not p.playing:
			free = p
			break
	if free == null:
		return
	var cues: Array = Config.value("jam", "honk_cues")
	var stream := AudioCues.stream_of(cues[_rng.randi() % cues.size()])
	if stream == null:
		return  # a missing file stays silent
	var cam_d := -to_local(cam.global_position).z
	free.position = Track.point(cam_d + _rng.randf_range(-_f("honk_spread"), _f("honk_spread")), _lanes[_rng.randi() % _lanes.size()], 1.2)
	free.stream = stream
	free.pitch_scale = _rng.randf_range(_f("honk_pitch_min"), _f("honk_pitch_max"))
	free.volume_db = _rng.randf_range(_f("honk_volume_min"), _f("honk_volume_max"))
	free.play()
	honks += 1
