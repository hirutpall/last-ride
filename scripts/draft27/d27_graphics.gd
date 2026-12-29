class_name D27Graphics
extends Node
## Draft 27: the graphics settings of the pause menu (SETTINGS, D27Settings), for phones for which the game is too
## heavy. Saved in user://graphics.cfg next to the street lights. Personality._ready makes one. Works on whatever scene is
## open: twice a second it takes away what is switched off (the scenes' own values come back when it is switched on).
## Numbers and words: [d27_graphics]. What only counts from the next scene on: `detail` (D19Detail LOW / HIGH).

const KEYS := ["scale", "shadows", "edges", "glow", "far", "fps", "counters", "detail", "cool"]

static var me: D27Graphics
static var _now := {}
var _lights: Array[Light3D] = []
var _was := {}           # Object -> what the scene itself wanted
var _t := 0.0
var _scene: Node
var _paused := false


static func on() -> bool:
	return Config.has_value("d27_graphics", "enabled") and bool(Config.value("d27_graphics", "enabled"))


static func c(key: String) -> Variant:
	return Config.value("d27_graphics", key)


static func value(key: String) -> int:
	if _now.is_empty():
		var cf := ConfigFile.new()
		var any := cf.load(D18StreetLights.file) == OK
		var first: Array = (c("presets") as Dictionary)[c("first_phone" if OS.has_feature("mobile") else "first_pc")]
		for i in KEYS.size():
			var k: String = KEYS[i]
			_now[k] = clampi(int(cf.get_value("graphics", k, first[i]) if any else first[i]), 0, (c(k) as Array).size() - 1)
	return int(_now[key])


## What the number of a step means: scale 0.7, fps 60 ...
static func real(key: String) -> float:
	return float((c(key) as Array)[value(key)][1])


static func put(key: String, v: int) -> void:
	value(key)
	_now[key] = v
	var cf := ConfigFile.new()
	cf.load(D18StreetLights.file)
	for k: String in KEYS:
		cf.set_value("graphics", k, _now[k])
	cf.save(D18StreetLights.file)
	if key == "detail":
		D18StreetLights.set_level(["low", "mid", "high"][clampi(v, 0, 2)])
	if me:
		me.apply()


static func preset(named: String) -> void:
	var p: Array = (c("presets") as Dictionary)[named]
	for i in KEYS.size():
		if not KEYS[i] in ["counters", "cool"]:
			put(KEYS[i], int(p[i]))
	print("[D27Graphics] %s: %s (d27_graphics.gd preset; [d27_graphics] presets)" % [named, str(_now)])


## Its name if all values are those of one, else "".
static func preset_now() -> String:
	for named: String in c("presets"):
		var p: Array = (c("presets") as Dictionary)[named]
		var same := true
		for i in KEYS.size():
			same = same and (KEYS[i] in ["counters", "cool"] or value(KEYS[i]) == int(p[i]))
		if same:
			return named
	return ""


func _ready() -> void:
	me = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(func(n: Node) -> void:
		if n is Light3D:
			_lights.append(n))
	# (the level of the street lights is the older setting: it wins when somebody has only that)
	_now.clear()
	value("scale")
	_now["detail"] = D18StreetLights.LEVELS.find(D18StreetLights.level())
	add_child(D29Cool.new())
	apply.call_deferred()


func _process(delta: float) -> void:
	_t -= delta / maxf(Engine.time_scale, 0.01)
	if _t <= 0.0 or get_tree().current_scene != _scene or get_tree().paused != _paused:
		_paused = get_tree().paused
		_t = 0.5
		apply()


func apply() -> void:
	_scene = get_tree().current_scene
	var v := get_tree().root
	v.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	v.scaling_3d_scale = D29Cool.scale(real("scale")) * D42Scope.outside()      # (Draft 42: fewer round a scope)
	v.mesh_lod_threshold = real("far")
	Engine.max_fps = D29Cool.fps(int(real("fps")), get_tree().paused)
	_cap(v, "msaa_3d", Viewport.MSAA_DISABLED, value("edges") == 0)
	if value("edges") == 1 and v.msaa_3d == Viewport.MSAA_DISABLED:  # (palace and island set none of their own)
		v.msaa_3d = Viewport.MSAA_2X
	var env := v.find_world_3d().environment if v.find_world_3d() else null
	if env:
		_cap(env, "glow_enabled", false, value("glow") == 0)
	var sh := value("shadows") if D29Cool.shadows() else 0
	for i in range(_lights.size() - 1, -1, -1):
		if not is_instance_valid(_lights[i]):
			_lights.remove_at(i)
			continue
		var l := _lights[i]
		_cap(l, "shadow_enabled", false, sh == 0 or sh == 1 and not l is DirectionalLight3D)


## `off`: the thing has `least` instead of its own value, which is kept.
func _cap(o: Object, what: String, least: Variant, off: bool) -> void:
	var id := "%d/%s" % [o.get_instance_id(), what]
	if off:
		if o.get(what) != least:
			_was[id] = o.get(what)
			o.set(what, least)
	elif _was.has(id):
		o.set(what, _was[id])
		_was.erase(id)
