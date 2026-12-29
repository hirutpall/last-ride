class_name D18Night
extends Node
## Draft 18: night falls between the fight and the drive ([d18_night] in
## data/draft4.cfg). `night` goes 0 (the rainy day of the fight) .. 1 (night):
## the scene's sky, clouds, sun (it becomes the moon), haze and rain change
## with it.
##   go(0.4, 20.0)   to 0.4 within 20 s        jump(1.0)   at once
## D18Escape: dusk. D18Alley: darker with each line, night when the friends
## come. D18Drive: night. A restart sets the day again (EnvAtmosphere).

const STEP := 0.02  # the sky is redrawn in small steps, not every frame

var night := 0.0
var _to := 0.0
var _rate := 1.0
var _shown := 0.0
var _env: Environment
var _sky: ProceduralSkyMaterial
var _sun: DirectionalLight3D
var _rain: StandardMaterial3D
var _day := {}
static var running := false      # (Draft 33: env_rain.gd leaves the sky to the night)


static func on() -> bool:
	return Config.has_value("d18_night", "enabled") and bool(Config.value("d18_night", "enabled"))


static func _c(key: String) -> Variant:
	return Config.value("d18_night", key)


func begin(scene: Node) -> void:
	running = true
	var world := scene.get_node_or_null("WorldEnvironment") as WorldEnvironment
	_env = world.environment if world else null
	_sky = _env.sky.sky_material as ProceduralSkyMaterial if _env and _env.sky else null
	_sun = scene.get_node_or_null("Sun") as DirectionalLight3D
	var streaks := scene.find_child("RainStreaks", true, false) as GPUParticles3D
	_rain = (streaks.draw_pass_1 as QuadMesh).material as StandardMaterial3D if streaks else null
	if _env:
		_day.merge({"fog": _env.fog_light_color, "ambient": _env.ambient_light_energy, "tint": _env.ambient_light_color, "exposure": _env.tonemap_exposure})
	if _sky:
		_day.merge({"top": _sky.sky_top_color, "horizon": _sky.sky_horizon_color, "ground": _sky.ground_bottom_color, "clouds": _sky.sky_cover_modulate})
	if _sun:
		_day.merge({"sun": _sun.light_color, "energy": _sun.light_energy})
	if _rain:
		_day["rain"] = _rain.albedo_color


func go(to: float, seconds: float) -> void:
	_to = to
	_rate = absf(to - night) / maxf(seconds, 0.01)


func jump(to: float) -> void:
	_to = to
	night = to
	_show(night)


func _process(delta: float) -> void:
	if night == _to:
		return
	night = move_toward(night, _to, _rate * delta)
	if absf(night - _shown) >= STEP or night == _to:
		_show(night)


func _show(t: float) -> void:
	_shown = t
	if _env:
		D39Grade.street(_env, t)
		_env.fog_light_color = (_day.fog as Color).lerp(_c("haze"), t)
		# Draft 27: the film tone swallows the dark parts, so night gets a little more light.
		var more: Array = D27Real.v("light_night") if D27Real.on("light") else [1.0, 1.0]
		_env.ambient_light_energy = lerpf(_day.ambient, float(_c("ambient_energy")) * float(more[1]), t)
		_env.ambient_light_color = (_day.tint as Color).lerp(_c("ambient_tint"), t)
		_env.tonemap_exposure = lerpf(_day.exposure, float(_c("exposure")) * float(more[0]), t)
	if _sky:
		_sky.sky_top_color = (_day.top as Color).lerp(_c("sky_top"), t)
		_sky.sky_horizon_color = (_day.horizon as Color).lerp(_c("sky_horizon"), t)
		_sky.ground_horizon_color = _sky.sky_horizon_color
		_sky.ground_bottom_color = (_day.ground as Color).lerp(_c("sky_top"), t)
		_sky.sky_cover_modulate = (_day.clouds as Color).lerp(_c("clouds"), t)
	if _sun:
		_sun.light_color = (_day.sun as Color).lerp(_c("moon_color"), t)
		_sun.light_energy = lerpf(_day.energy, float(_c("moon_energy")), t)
	if _rain:
		_rain.albedo_color = (_day.rain as Color).lerp(_c("rain"), t)


func _exit_tree() -> void:
	running = false
	if not _day.is_empty():
		_show(0.0)  # (the environment outlives a restart)
