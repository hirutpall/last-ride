class_name D29Cool
extends Node
## Draft 29.8: keeps the phone cool ([d29_cool] in data/draft4.cfg; SETTINGS, COOL PHONE). Child of D27Graphics.
##   always      not more pictures a second than `fps`[0]; in the pause menu `pause_fps`
##   warm phone  every `look` seconds it reads the battery's temperature and Android's own word; from `from`[k] degrees (or word) on it goes
##               one step further: fewer pictures, a softer 3D picture, no shadows, fewer people in Gauhati. Cooler by `back` degrees: a step back.
## It never raises what the player has chosen in SETTINGS; it only lowers it for now.

static var step := 0              # 0 = cool .. 3
static var degrees := -1.0        # tests may set it (`told`)
static var word := 0
static var told := false
var _t := 0.0
var _since := 0.0
var _java: Object


static func on() -> bool:
	return Config.has_value("d29_cool", "enabled") and bool(Config.value("d29_cool", "enabled")) and D27Graphics.value("cool") == 1 and (OS.has_feature("mobile") or told)


static func _of(key: String) -> float:
	return float((Config.value("d29_cool", key) as Array)[step])


## The most pictures a second: `chosen` = that of SETTINGS (0 = no limit).
static func fps(chosen: int, paused: bool) -> int:
	if not on():
		return chosen
	var most := int(_of("fps"))
	if paused:
		most = mini(most, int(Config.value("d29_cool", "pause_fps")))
	return most if chosen == 0 else mini(chosen, most)


static func scale(chosen: float) -> float:
	return minf(chosen, _of("scale")) if on() else chosen


static func shadows() -> bool:
	return not on() or _of("shadows") > 0.0


## Part of the people and vehicles of Gauhati that are there (D29Crowd).
static func people() -> float:
	return _of("people") if on() else 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_feature("android") and Engine.has_singleton("AndroidRuntime"):
		_java = Engine.get_singleton("AndroidRuntime").getApplicationContext()


func _process(delta: float) -> void:
	delta /= maxf(Engine.time_scale, 0.01)
	_t -= delta
	_since += delta
	if _t > 0.0:
		return
	_t = float(Config.value("d29_cool", "look"))
	if not on():
		step = 0
		return
	if not told:
		_ask()
	var from: Array = Config.value("d29_cool", "from")
	var words: Array = Config.value("d29_cool", "words")
	var want := 0
	for k in from.size():
		if degrees >= float(from[k]) or word >= int(words[k]):
			want = k + 1
	if want > step and _since > float(Config.value("d29_cool", "wait")):
		_go(step + 1)
	elif want < step and degrees < float(from[step - 1]) - float(Config.value("d29_cool", "back")) and word < int(words[step - 1]) and _since > float(Config.value("d29_cool", "wait")) * 2.0:
		_go(step - 1)


func _go(to: int) -> void:
	step = to
	_since = 0.0
	print("[D29Cool] %.1f degrees, word %d: step %d (d29_cool.gd; [d29_cool])" % [degrees, word, step])
	if D27Graphics.me:
		D27Graphics.me.apply()


func _ask() -> void:
	if _java == null:
		return
	var filter: Object = JavaClassWrapper.wrap("android.content.IntentFilter").IntentFilter("android.intent.action.BATTERY_CHANGED")
	var news: Object = _java.registerReceiver(null, filter) if filter else null
	if news:
		degrees = float(news.getIntExtra("temperature", 0)) / 10.0
	var power: Object = _java.getSystemService("power")
	if power and int(JavaClassWrapper.wrap("android.os.Build$VERSION").SDK_INT) >= 29:
		word = int(power.getCurrentThermalStatus())
