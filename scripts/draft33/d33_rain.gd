class_name D33Rain
extends Node3D
## Draft 33: it rains in every fist fight and clears up when the fight is over ([d33_rain] in data/draft4.cfg).
##   D33Rain.fight(f)      D4Fight._ready: every fight of the game goes through there (city, island, palace, rooftop, yard)
## The yard has its own rain (scripts/world/env_rain.gd): that one is only told to stop. Elsewhere this node, a child of the scene
## (it stays a little longer than the fight), has the same streaks and sound, a grey sky, less sun and a wet road.
## Everything is put back exactly as it was. Under a roof there is none.

var fights: Array = []
var ramp := 0.0
var wet := false          # does it rain (more and more) now?
var roofed := false
var _time := 0.0
var _gone := 0.0
var _look := 0.0
var _streaks: GPUParticles3D
var _env: Environment
var _sky: ShaderMaterial
var _sun: DirectionalLight3D
var _dry := {}
var _sky_step := -1


static func n(key: String) -> float:
	return float(Config.value("d33_rain", key))


static func on() -> bool:
	return Config.has_value("d33_rain", "enabled") and bool(Config.value("d33_rain", "enabled"))


static func fight(f: D4Fight) -> void:
	if not on() or not is_instance_valid(f) or not f.is_inside_tree():
		return
	var scene := f.get_tree().current_scene
	if scene == null:
		return
	var yard := scene.get_node_or_null("EnvRain")
	if D42Dry.rooftop(f):      # Draft 42: dry up there
		if yard:
			yard.call("stop")
		return
	if yard:
		yard.call("start")
		f.fight_over.connect(yard.stop)
		return
	if not bool(Config.value("d33_rain", "indoors")) and _roof(f):
		return
	var r := scene.get_node_or_null("FightRain") as D33Rain
	if r == null:
		r = D33Rain.new()
		r.name = "FightRain"
		scene.add_child(r)
	r.fights.append(f)


## Is there a ceiling over Player 1? (In the city a fight is always in the open; a flyover only keeps the drops off.)
static func _roof(f: D4Fight) -> bool:
	if f.player == null or f.get_tree().current_scene is D29Scene:
		return false
	return _covered(f, f.player.global_position + Vector3.UP * 2.1)


static func _covered(from: Node3D, p: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(p, p + Vector3.UP * (float(Config.value("d42_rain", "look_up")) if D42Dry.on() else 14.0))
	q.hit_back_faces = true
	return not from.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _ready() -> void:
	process_priority = 100
	_streaks = load("res://scripts/world/env_rain.gd").streaks()
	_streaks.amount = int((Config.value("d33_rain", "drops") as Array)[0 if OS.has_feature("mobile") or D19Detail.low() else 1])
	add_child(_streaks)


func _begin(cam: Camera3D) -> void:
	_env = cam.environment if cam.environment else get_world_3d().environment
	if _env:
		_dry = {"fog": _env.fog_density, "fog_color": _env.fog_light_color, "sat": _env.adjustment_saturation, "adjust": _env.adjustment_enabled,
				"ambient": _env.ambient_light_energy, "exposure": _env.tonemap_exposure}
		_sky = _env.sky.sky_material as ShaderMaterial if _env.sky else null
		if _sky and _sky.get_shader_parameter("top") != null and _sky.get_shader_parameter("haze") != null:
			_dry["top"] = _as_color(_sky.get_shader_parameter("top"))
			_dry["haze"] = _as_color(_sky.get_shader_parameter("haze"))
		else:
			_sky = null      # (a night sky stays as it is)
	for l: DirectionalLight3D in get_tree().current_scene.find_children("*", "DirectionalLight3D", true, false):
		if l.visible and l.is_visible_in_tree():
			_sun = l
			_dry["sun"] = l.light_energy
			_dry["shadow"] = l.shadow_opacity
			break
	_streaks.emitting = true
	if AudioCues.has_cue("rain_loop"):
		AudioCues.set_volume_db("rain_loop", -80.0)
		AudioCues.play("rain_loop")
	print("[D33Rain] it rains (d33_rain.gd _begin; [d33_rain])")


static func _as_color(v: Variant) -> Color:
	return v if v is Color else Color(v.x, v.y, v.z)


func _fighting() -> bool:
	fights = fights.filter(func(f: Variant) -> bool: return is_instance_valid(f) and f.is_inside_tree() and not f.is_queued_for_deletion() and not f.over)
	return not fights.is_empty()


func _process(delta: float) -> void:
	delta = minf(delta / maxf(Engine.time_scale, 0.05), 0.1)
	var cam := get_viewport().get_camera_3d()
	if cam:
		_streaks.global_position = cam.global_position
	_gone = 0.0 if _fighting() else _gone + delta
	var was := wet
	wet = _gone <= n("hold") if was else _gone == 0.0
	if wet and ramp <= 0.0 and cam and _dry.is_empty():
		_begin(cam)
	_look -= delta
	if _look <= 0.0 and cam and ramp > 0.0:      # under a flyover no drops fall
		_look = 0.4
		roofed = _covered(self, cam.global_position)
	var to := 1.0 if wet else 0.0
	if _time != to:
		_time = move_toward(_time, to, delta / maxf(n("fade_in" if wet else "fade_out"), 0.1))
		_show(smoothstep(0.0, 1.0, _time))
		if _time <= 0.0:
			_end()
	_streaks.amount_ratio = 0.0 if roofed else ramp
	_streaks.visible = not (roofed and D42Dry.on())      # (at once, also the drops in the air)


func _show(t: float) -> void:
	ramp = t
	if D27Road.on():
		D27Road.rain(t)
	var soil: ShaderMaterial = D29Look._made.get("ground")
	if soil:
		soil.set_shader_parameter("rain_wet", t)
	if _env and _dry.has("fog"):
		_env.fog_density = _dry["fog"] * lerpf(1.0, n("fog"), t)
		_env.ambient_light_energy = _dry["ambient"] * lerpf(1.0, n("ambient"), t)
		_env.tonemap_exposure = _dry["exposure"] * lerpf(1.0, n("exposure"), t)
		_env.adjustment_enabled = _dry["adjust"] if t <= 0.0 else true
		_env.adjustment_saturation = _dry["sat"] * lerpf(1.0, n("saturation"), t)
	if _sun and is_instance_valid(_sun):
		_sun.light_energy = _dry["sun"] * lerpf(1.0, n("sun"), t)
		_sun.shadow_opacity = _dry["shadow"] * lerpf(1.0, n("shadow"), t)
	var step := int(round(t * 24.0))      # (a sky is drawn anew when it changes: only in steps)
	if _sky and step != _sky_step:
		_sky_step = step
		var k := step / 24.0
		var top: Color = (_dry["top"] as Color).lerp(Config.value("d33_rain", "sky"), k)
		var haze: Color = (_dry["haze"] as Color).lerp(Config.value("d33_rain", "haze"), k)
		_sky.set_shader_parameter("top", top)
		_sky.set_shader_parameter("haze", haze)
		_sky.set_shader_parameter("cloud", lerpf(1.0, n("clouds"), k))
		_env.fog_light_color = (_dry["fog_color"] as Color).lerp(Config.value("d33_rain", "haze"), k)
	AudioCues.set_volume_db("rain_loop", linear_to_db(maxf(db_to_linear(n("volume_db")) * t, 0.0001)))


func _end() -> void:
	AudioCues.stop("rain_loop")
	_streaks.emitting = false
	_dry = {}
	print("[D33Rain] it has cleared up (d33_rain.gd _end; [d33_rain])")


func _exit_tree() -> void:      # (the sky and the road outlive the scene)
	if not _dry.is_empty():
		_show(0.0)
		_end()
