class_name D36Test
extends CanvasLayer
## Draft 36, only while the port is being built ([d36_test] enabled): NEXT PLACE brings him from part to part; 50 MEN TEST looks down on
## the open place as RAGE will do, shows the crowd in its three makes (D36Crowd), measures each one and shows a table to read out.
## The numbers also go into the log (T36), where /phone-test finds them.

var scene: D36Scene
var crowd: D36Crowd
var running := false
var results: Array = []          # {name, fps, slow, ms, tris}
var _place := 0
var _text: Label
var _cam: Camera3D
var _box: VBoxContainer


static func t_(key: String) -> Variant:
	return Config.value("d36_test", key)


static func on() -> bool:
	return Config.has_value("d36_test", "enabled") and bool(t_("enabled"))


func begin(s: D36Scene) -> void:
	scene = s
	layer = 40
	crowd = D36Crowd.new()
	s.add_child(crowd)
	crowd.begin()
	_box = VBoxContainer.new()
	_box.position = t_("at")
	_box.add_theme_constant_override("separation", 10)
	add_child(_box)
	for e: Array in [["next", next_place], ["crowd", run]]:
		var b := Button.new()
		b.text = str(t_(e[0]))
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(300, 74)
		b.add_theme_font_size_override("font_size", 26)
		b.pressed.connect(e[1])
		_box.add_child(b)
	_text = Label.new()
	_text.add_theme_font_size_override("font_size", 28)
	_text.add_theme_color_override("font_outline_color", Color.BLACK)
	_text.add_theme_constant_override("outline_size", 8)
	_text.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_text.position = Vector2(-620, 90)
	_text.size = Vector2(1240, 300)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_text)
	_cam = Camera3D.new()
	add_child(_cam)
	_cam.fov = float(t_("fov"))
	_cam.far = 500.0
	var back := deg_to_rad(float(t_("tilt")))
	_cam.position = D36Plan.APRON + Vector3(0, sin(back), cos(back)) * float(t_("away"))
	_cam.look_at(D36Plan.APRON + Vector3(0, 0, float(t_("aim"))))


func next_place() -> void:
	if running or scene.walk.busy:
		return
	_place = (_place + 1) % D36Plan.places().size()
	var p: Array = D36Plan.places()[_place]
	scene.go_to(p[1], p[2])
	scene.say(p[0])


func run() -> void:
	if running:
		return
	running = true
	results.clear()
	var walk := scene.walk
	var ui := walk.ui.visible
	walk.filmed = true
	walk.ui.visible = false
	_box.visible = false
	_cam.environment = walk.cam.environment
	_cam.make_current()
	var rid := get_tree().root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	for n: int in [1, 2, 3]:
		var name_ := str((t_("names") as Array)[n - 1])
		if n == 2:
			name_ = name_ % D36Crowd.two("real")
		_text.text = name_ + "\n..."
		await crowd.show_(n)
		await get_tree().create_timer(float(t_("settle")), true, false, true).timeout
		var times: Array[float] = []
		var gpu := 0.0
		var from := Time.get_ticks_usec()
		var last := from
		while last - from < float(t_("seconds")) * 1e6:
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			times.append((now - last) / 1000.0)
			last = now
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
		times.sort()
		results.append({"name": name_, "fps": times.size() * 1e6 / (last - from), "slow": times[int(times.size() * 0.98)], "gpu": gpu / times.size(), "cpu": Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			"tris": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), "draws": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)})
		print("T36 %s: %.1f fps, slow frames %.1f ms, gpu %.1f ms, scripts %.1f ms, %d triangles, %d draw calls, %s" % [name_, results[-1].fps, results[-1].slow, results[-1].gpu, results[-1].cpu, results[-1].tris, results[-1].draws, "LOW" if D19Detail.low() else "HIGH or MEDIUM"])
	var s := str(t_("done")) + "\n"
	for r: Dictionary in results:
		s += "%s:  %d FPS  (slow moments %d ms,  %d 000 triangles)\n" % [r.name, roundi(r.fps), roundi(r.slow), roundi(r.tris / 1000.0)]
	_text.text = s
	RenderingServer.viewport_set_measure_render_time(rid, false)
	crowd.show_(0)
	walk.cam.make_current()
	walk.filmed = false
	walk.ui.visible = ui
	_box.visible = true
	running = false


## How close the heads of two men come on the screen at the least, in pixels (the signs of RAGE want 80).
func nearest_heads() -> float:
	var at: Array[Vector2] = []
	for e: Array in crowd.spots:
		at.append(_cam.unproject_position((e[0] as Vector3) + Vector3.UP * 1.9))
	var best := INF
	for i in at.size():
		for k in i:
			best = minf(best, at[i].distance_to(at[k]))
	return best


## Are all of them on the picture?
func all_in_view() -> bool:
	var r := get_viewport().get_visible_rect().grow(-40.0)
	return crowd.spots.all(func(e: Array) -> bool: return r.has_point(_cam.unproject_position((e[0] as Vector3) + Vector3.UP * 1.9)) and not _cam.is_position_behind(e[0]))
