extends Node3D
## Draft 12: rain. Visual and sound only; nothing in the fight, the ride, the
## camera or the controls changes. Added by main.gd (_ready), numbers in
## [env_rain] in data/draft4.cfg; enabled = false = the Draft 11 look.
##
## It starts at the snap scream, the moment the snap run begins: on the
## ride's confrontation_triggered (unless the snap is pending, the player on
## foot) or on the confrontation's pending_seated (the player is back in).
## Both are existing signals; this script only listens. From then on one
## ramp (0 -> 1 over fade_in s, smoothstep) drives everything:
##  - streaks: one GPUParticles3D that sits on the active camera every frame
##    (chase camera, fight camera, any other) and moves with it, so the rain
##    is never left behind at the burst's speed or by the swap into the yard;
##  - wet look: the shared road materials (asphalt, shoulder, footpaths,
##    kerbs and paint, found by colour key) of the main road and the yard get
##    darker and shinier. No new nodes;
##  - puddles: a few flat glossy patches beside the yard fight spot (one
##    mesh, no collision), fading in;
##  - sky, haze and sun: env_atmosphere.gd's set_rain();
##  - sound: the rain_loop cue through AudioCues, faded in.
## It never stops before a restart. A restart reloads the scene: the road
## materials are rebuilt dry, the atmosphere puts its dry values back, and
## the sound is stopped here (and by main._restart's AudioCues.stop_all).

const GROUPS := ["asphalt", "shoulder", "footpath", "paint"]

var started := false
var ramp := 0.0  # 0 = dry, 1 = full rain

var _time := 0.0
var _ends := false
var _fade_in := 4.0
var _rain: GPUParticles3D
var _wet: Array = []  # [material, dry albedo, dry roughness, colour mult, wet roughness]
var _puddles: MeshInstance3D
var _puddle_mat: StandardMaterial3D
var _atmosphere: Node
var _sound := false
var _volume_db := -6.0


func _ready() -> void:
	process_priority = 100  # after the cameras have moved this frame
	AudioCues.stop("rain_loop")  # a scene reloaded some other way starts dry too
	_fade_in = maxf(0.01, _f("fade_in"))
	_make_streaks()
	var main := get_parent()
	main.ride.confrontation_triggered.connect(_on_confrontation_triggered)
	main.confrontation.pending_seated.connect(start)


func _f(key: String) -> float:
	return float(Config.value("env_rain", key))


func _on_confrontation_triggered(_reason: String) -> void:
	# main.gd's handler ran first (it connected first): a pending snap waits dry.
	if get_parent().confrontation.step != ConfrontationSequence.Step.SNAP_PENDING:
		start()


## Starts the rain (once per ride).
func start() -> void:
	if started:
		return
	started = true
	_time = 0.0
	var main := get_parent()
	for builder: Node in [main.get_node_or_null("Road"), _find_yard()]:
		if builder:
			_collect_wet(builder)
	var yard := _find_yard()
	if yard and int(Config.value("env_rain", "puddles")) > 0:
		_make_puddles(yard)
	var road := main.get_node_or_null("Road")
	_atmosphere = road.get_node_or_null("EnvAtmosphere") if road else null
	_sound = bool(Config.value("env_rain", "sound")) and AudioCues.has_cue("rain_loop")
	_volume_db = _f("volume_db")
	if _sound:
		AudioCues.set_volume_db("rain_loop", -80.0)
		AudioCues.play("rain_loop")
	_rain.emitting = true
	_set_ramp(0.0)


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam:
		_rain.global_position = cam.global_position
		if started:
			_rain.visible = not D42Dry.indoors(get_parent(), cam)      # Draft 42
	if started and not _ends and ramp < 1.0:
		_time += delta
		_set_ramp(smoothstep(0.0, 1.0, _time / _fade_in))
	elif _ends and ramp > 0.0:
		_time -= delta * _fade_in / maxf(float(Config.value("d33_rain", "fade_out")), 0.1)
		_set_ramp(smoothstep(0.0, 1.0, _time / _fade_in))
		if ramp <= 0.0:
			AudioCues.stop("rain_loop")
			_rain.emitting = false


## Draft 33 (D33Rain): the fight is over, it clears up.
func stop() -> void:
	if started and not _ends:
		_ends = true
		_time = minf(_time, _fade_in)


func _exit_tree() -> void:
	if started:
		AudioCues.stop("rain_loop")
		_ends = false
		_set_ramp(0.0)  # the materials go with the scene, but never leave them wet


func _find_yard() -> Node:
	var main := get_parent()
	var yard := main.get_node_or_null("FightYard")
	if yard == null:
		yard = main.find_child("FightYard", true, false)
	return yard


func _set_ramp(t: float) -> void:
	ramp = t
	_rain.amount_ratio = t
	if D27Road.on():
		D27Road.rain(t)  # Draft 27: the photo street
	for w: Array in _wet:
		var mat: StandardMaterial3D = w[0]
		var dry: Color = w[1]
		var wet := Color(dry.r * w[3], dry.g * w[3], dry.b * w[3], dry.a)
		mat.albedo_color = dry.lerp(wet, t)
		mat.roughness = lerpf(w[2], w[4], t)
	if _puddle_mat:
		var c := _puddle_mat.albedo_color
		c.a = t
		_puddle_mat.albedo_color = c
	if _atmosphere and _atmosphere.has_method("set_rain") and not (_ends and D18Night.running):      # (at night the sky is the night's)
		_atmosphere.set_rain(t)
	if _sound:
		var lin := lerpf(0.0, db_to_linear(_volume_db), t)
		AudioCues.set_volume_db("rain_loop", linear_to_db(maxf(lin, 0.0001)))


# --- Streaks -------------------------------------------------------------------

func _make_streaks() -> void:
	_rain = streaks()
	add_child(_rain)


static func _n(key: String) -> float:
	return float(Config.value("env_rain", key))


## The streaks alone, dry (D33Rain has them too).
static func streaks() -> GPUParticles3D:
	var phone := OS.has_feature("mobile")
	var box := _n("box_xz")
	var height := _n("box_height")
	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(box / 2.0, height / 2.0, box / 2.0)
	proc.direction = Vector3(_n("wind"), -1.0, 0.0).normalized()
	proc.spread = 0.0
	proc.initial_velocity_min = _n("speed")
	proc.initial_velocity_max = _n("speed")
	proc.gravity = Vector3.ZERO
	proc.particle_flag_align_y = true  # the streak's long side along its fall

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var col: Color = Config.value("env_rain", "color")
	col.a = _n("alpha_phone") if phone else _n("alpha")
	mat.albedo_color = col
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	mat.billboard_keep_scale = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_receive_shadows = true
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA  # thin and faint at the lens
	mat.distance_fade_min_distance = _n("near_fade_min")
	mat.distance_fade_max_distance = _n("near_fade")

	var quad := QuadMesh.new()
	quad.size = Vector2(_n("streak_width"), _n("streak_len"))
	quad.material = mat

	var _rain := GPUParticles3D.new()
	_rain.name = "RainStreaks"
	_rain.top_level = true  # follows the camera's position, never its turn
	_rain.amount = int(Config.value("env_rain", "particles_phone" if phone else "particles"))
	_rain.amount_ratio = 0.0
	_rain.lifetime = _n("lifetime")
	_rain.fixed_fps = 30
	_rain.interpolate = true
	_rain.local_coords = true  # the streaks move with the camera (no gap at speed or at the swap)
	_rain.process_material = proc
	_rain.draw_pass_1 = quad
	_rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rain.visibility_aabb = AABB(Vector3(-box, -height, -box), Vector3(box * 2.0, height * 2.0, box * 2.0))
	_rain.emitting = false
	D35Drops.under(_rain)      # Draft 35: drops one sees through, near the camera, only on HIGH
	return _rain


# --- Wet look ------------------------------------------------------------------

## Finds the builder's shared material for each wet colour key (materials are
## shared per colour, so one change wets every surface of that colour).
func _collect_wet(builder: Node) -> void:
	var cache = builder.get("_materials")
	if not cache is Dictionary:
		return
	var seen := {}
	for w: Array in _wet:
		seen[w[0]] = true
	var names := {"asphalt": ["wet_asphalt", "wet_rough"], "shoulder": ["wet_shoulder", "wet_shoulder_rough"],
			"footpath": ["wet_footpath", "wet_footpath_rough"], "paint": ["wet_paint", "wet_paint_rough"]}
	for group: String in GROUPS:
		for key: String in Config.value("env_rain", "wet_%s_keys" % group):
			var col = _key_color(builder, key)
			if col == null or not (cache as Dictionary).has(col):
				continue
			var mat: StandardMaterial3D = cache[col]
			if seen.has(mat):
				continue
			seen[mat] = true
			_wet.append([mat, mat.albedo_color, mat.roughness, _f(names[group][0]), _f(names[group][1])])


func _key_color(builder: Node, key: String) -> Variant:
	var reg = builder.get("_rs_colors")
	if reg is Dictionary and (reg as Dictionary).has(key):
		return reg[key]
	for section: String in ["env_road", "env_roadside", "env_yard", "env_traffic", "env_props", "env_end_turn"]:
		if Config.has_value(section, key):
			var v = Config.value(section, key)
			if v is Color:
				return v
	return null


# --- Yard puddles --------------------------------------------------------------

## Flat glossy patches on the footpath side near the fight spot (yard
## distance puddle_near, sides puddle_side_min..max), never on the kerb and
## kept puddle_keep_clear m along the road from the fight spot. One mesh, no
## collision: Player 1's footing is the yard's collision floor, unchanged.
func _make_puddles(yard: Node) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(Config.value("env_rain", "puddle_seed"))
	var near := _f("puddle_near")
	var spread := _f("puddle_spread")
	var clear := _f("puddle_keep_clear")
	var kerb_out := float(Config.value("road", "width")) / 2.0 + float(Config.value("road", "shoulder_width")) \
			+ float(Config.value("env_roadside", "kerb_width")) + 0.2
	var lift := _f("puddle_lift")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var made := 0
	var tries := 0
	while made < int(Config.value("env_rain", "puddles")) and tries < 200:
		tries += 1
		var w := rng.randf_range(_f("puddle_size_min"), _f("puddle_size_max"))
		var l := rng.randf_range(_f("puddle_size_min"), _f("puddle_size_max"))
		var d := near + rng.randf_range(-spread, spread)
		if absf(d - near) < clear + l / 2.0:
			continue
		var s0 := maxf(_f("puddle_side_min"), kerb_out) + w / 2.0
		var s1 := _f("puddle_side_max") - w / 2.0
		if _on_road():
			# Draft 16: on the road itself (puddle_road_side_min..max, the
			# carriageway), not the footpath.
			s0 = _f("puddle_road_side_min") + w / 2.0
			s1 = _f("puddle_road_side_max") - w / 2.0
		if s1 < s0:
			s1 = s0
		var s := rng.randf_range(s0, s1)
		# A rough oval: an 8-sided fan, a little uneven.
		var centre := Track.point(d, s, lift)
		var ring: Array[Vector3] = []
		for i in 8:
			var a := TAU * i / 8.0
			var k := rng.randf_range(0.8, 1.0)
			ring.append(centre + Vector3(cos(a) * w / 2.0 * k, 0.0, sin(a) * l / 2.0 * k))
		for i in 8:
			st.add_vertex(centre)
			st.add_vertex(ring[(i + 1) % 8])
			st.add_vertex(ring[i])
		made += 1
	_puddle_mat = StandardMaterial3D.new()
	var c: Color = Config.value("env_rain", "puddle_color")
	c.a = 0.0
	_puddle_mat.albedo_color = c
	_puddle_mat.roughness = _f("puddle_rough")
	_puddle_mat.metallic_specular = 1.0
	_puddle_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_puddle_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_puddles = MeshInstance3D.new()
	_puddles.name = "RainPuddles"
	_puddles.mesh = st.commit()
	_puddles.material_override = _puddle_mat
	_puddles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	yard.add_child(_puddles)  # in the yard's own coordinates


## Draft 16 ([env_rain] puddles_on_road): the yard puddles lie on the road.
func _on_road() -> bool:
	return Config.has_value("env_rain", "puddles_on_road") and bool(Config.value("env_rain", "puddles_on_road"))
