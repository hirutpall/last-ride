class_name D27Counters
extends CanvasLayer
## Draft 27: the little lines at the top: frames per second, the phone's temperature, CPU, GPU and memory. On / off in
## the pause menu (SETTINGS, COUNTERS). Numbers: [d27_counters].
##   CPU   how much of all its cores the game uses (Android: /proc/self/stat)
##   GPU   milliseconds it draws one frame, and how much of the time of a frame that is
##   RAM   what the game has (Android: /proc/self/status), VRAM = pictures and models of the graphics chip
##   TEMP  the battery's (every phone tells it) and Android's own word for how hot the phone is
## A phone that does not tell something shows "-".

var _text: Label
var _t := 0.0
var _slow := 0.0
var _ticks := -1.0
var _at := 0
var _cpu := -1.0
var _temp := "-"
var _ram := 0.0
var _worst := 0.0
var _java: Object       # the activity
var _measured := false


static func _c(key: String) -> Variant:
	return Config.value("d27_counters", key)


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_text = Label.new()
	_text.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_text.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_text.offset_top = float(_c("top"))
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.add_theme_font_size_override("font_size", int(_c("font")))
	_text.add_theme_color_override("font_outline_color", Color.BLACK)
	_text.add_theme_constant_override("outline_size", 7)
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dark := StyleBoxFlat.new()
	dark.bg_color = Color(0, 0, 0, 0.45)
	_text.add_theme_stylebox_override("normal", dark)
	add_child(_text)
	if OS.has_feature("android") and Engine.has_singleton("AndroidRuntime"):
		_java = Engine.get_singleton("AndroidRuntime").getApplicationContext()


func _process(delta: float) -> void:
	var yes := D27Graphics.value("counters") == 1
	visible = yes
	if yes != _measured:
		_measured = yes
		RenderingServer.viewport_set_measure_render_time(get_tree().root.get_viewport_rid(), yes)
	if not yes:
		return
	var real := delta / maxf(Engine.time_scale, 0.01)
	_worst = maxf(_worst, real)
	_t -= real
	_slow -= real
	if _slow <= 0.0:
		_slow = float(_c("slow_every"))
		_temperature()
		_memory()
		_processor()
	if _t > 0.0:
		return
	_t = float(_c("every"))
	var rid := get_tree().root.get_viewport_rid()
	var fps := Engine.get_frames_per_second()
	var gpu := RenderingServer.viewport_get_measured_render_time_gpu(rid)
	var most := 1000.0 / maxf(fps, 1.0)
	_text.text = "%d FPS (slowest %d ms)   CPU %s   GPU %s   RAM %d MB   VRAM %d MB   TEMP %s" % [fps, roundi(_worst * 1000.0), "%d%%" % roundi(_cpu) if _cpu >= 0.0 else "-",
		"%d%% %.1f ms" % [mini(roundi(gpu / most * 100.0), 100), gpu] if gpu > 0.0 else "-", roundi(_ram), roundi(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0), _temp]
	_text.modulate = Color(0.55, 1.0, 0.6) if fps >= float(_c("good")) else Color(1.0, 0.85, 0.3) if fps >= float(_c("poor")) else Color(1.0, 0.4, 0.3)
	_worst = 0.0


## The lines of a file of /proc (it has no length, so it is read line by line). On Android Godot's FileAccess may not
## open it: there Java reads it.
static func _lines(path: String, most: int) -> PackedStringArray:
	var out := PackedStringArray()
	if OS.has_feature("android"):
		var cls: Object = JavaClassWrapper.wrap("java.io.RandomAccessFile")
		var r: Object = cls.RandomAccessFile(path, "r") if cls else null
		while r and out.size() < most:
			var line: Variant = r.readLine()
			if line == null:
				break
			out.append(str(line))
			if str(line).begins_with("VmRSS:"):  # (nothing after it is wanted)
				break
		if r:
			r.close()
		return out
	var f := FileAccess.open(path, FileAccess.READ)
	while f and out.size() < most:
		var s := f.get_line()
		if s == "":
			break
		out.append(s)
	return out


func _processor() -> void:
	var l := _lines("/proc/self/stat", 1)
	if l.is_empty():
		return
	var a := l[0].substr(l[0].rfind(")") + 2).split(" ")   # (utime and stime: 14th and 15th of all)
	if a.size() < 13:
		return
	var ticks := float(a[11]) + float(a[12])
	var now := Time.get_ticks_msec()
	if _ticks >= 0.0 and now > _at:
		_cpu = clampf((ticks - _ticks) / 100.0 / ((now - _at) / 1000.0) / OS.get_processor_count() * 100.0, 0.0, 100.0)
	_ticks = ticks
	_at = now


func _memory() -> void:
	_ram = OS.get_static_memory_usage() / 1048576.0
	for s in _lines("/proc/self/status", 60):
		if s.begins_with("VmRSS:"):
			_ram = float(s.substr(6).strip_edges().split(" ")[0]) / 1024.0


func _temperature() -> void:
	if _java == null:
		return
	var filter: Object = JavaClassWrapper.wrap("android.content.IntentFilter").IntentFilter("android.intent.action.BATTERY_CHANGED")
	var told: Object = _java.registerReceiver(null, filter) if filter else null
	if told:
		_temp = "%.1f°C" % (float(told.getIntExtra("temperature", 0)) / 10.0)
	var power: Object = _java.getSystemService("power")
	if power and int(JavaClassWrapper.wrap("android.os.Build$VERSION").SDK_INT) >= 29:
		_temp += " " + str((_c("heat_words") as Array)[clampi(int(power.getCurrentThermalStatus()), 0, 6)])
