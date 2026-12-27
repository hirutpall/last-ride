class_name D16Bubble
extends CanvasLayer
## Draft 16: a comic speech bubble on screen that follows a character's head
## (the 3D point is projected through the current camera every frame).
## Used for the auto driver's line in the intro and Player 1's "Oops" line at
## the first driver's call. Colours and sizes: [d16_bubble] in data/draft4.cfg.
##
##   D16Bubble.say(parent, who, "WHO", "line", seconds)
## `who` is the node to follow (its head joint if it has a D4Rig, else its
## origin + head_height). seconds <= 0 keeps it until free_bubble().
## Real-time: it ignores slow motion (Engine.time_scale).

var target: Node3D
var _panel: PanelContainer
var _tail: Polygon2D
var _left := 0.0
var _lift := 0.0
var _shake_left := 0.0
var _shake_px := 0.0


static func say(parent: Node, who: Node3D, speaker: String, text: String, seconds: float) -> D16Bubble:
	var b := D16Bubble.new()
	b.target = who
	parent.add_child(b)
	b._build(speaker, text)
	b._left = seconds
	D28Gaze.voice = who
	D25Hero.speak(speaker, clampf(text.length() * 0.06, 0.8, seconds if seconds > 0.0 else 4.0))
	return b


static func _c(key: String) -> Variant:
	return Config.value("d16_bubble", key)


func _build(speaker: String, text: String) -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_lift = float(_c("head_lift"))
	var style := StyleBoxFlat.new()
	style.bg_color = _c("fill")
	style.border_color = _c("border")
	style.set_border_width_all(4)
	style.set_corner_radius_all(26)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 12
	style.content_margin_bottom = 14
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", style)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	_panel.add_child(v)
	if speaker != "":
		var who := Label.new()
		who.text = speaker
		who.add_theme_font_size_override("font_size", int(_c("speaker_size")))
		who.add_theme_color_override("font_color", _c("speaker_color"))
		v.add_child(who)
	var line := Label.new()
	line.text = text
	line.add_theme_font_size_override("font_size", int(_c("text_size")))
	line.add_theme_color_override("font_color", _c("text_color"))
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.custom_minimum_size.x = minf(float(_c("max_width")), 22.0 * text.length())
	v.add_child(line)
	_tail = Polygon2D.new()
	_tail.color = _c("border")
	add_child(_tail)
	_panel.pivot_offset = Vector2.ZERO
	_panel.scale = Vector2.ONE * 0.2
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_property(_panel, "scale", Vector2.ONE * 1.08, 0.12).set_trans(Tween.TRANS_BACK)
	tw.tween_property(_panel, "scale", Vector2.ONE, 0.08)
	_place()


func _process(delta: float) -> void:
	_place()
	if _left > 0.0:
		var real := delta / maxf(Engine.time_scale, 0.001)
		_left -= real
		if _left <= 0.0:
			free_bubble()
	_shake_left -= delta / maxf(Engine.time_scale, 0.001)


## Shakes the bubble (the driver's scream), in real time, for `seconds`.
func shake(seconds: float, pixels: float) -> void:
	_shake_left = seconds
	_shake_px = pixels


func free_bubble() -> void:
	if is_queued_for_deletion():
		return
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_property(_panel, "modulate:a", 0.0, 0.2)
	tw.parallel().tween_property(_tail, "modulate:a", 0.0, 0.2)
	tw.tween_callback(queue_free)


func _place() -> void:
	var cam := get_viewport().get_camera_3d() if get_viewport() else null
	if cam == null or not is_instance_valid(target) or _panel == null:
		return
	var head := target.global_position + Vector3.UP * float(_c("head_height"))
	var rig: Object = target.get("rig") if "rig" in target else (target if "joints" in target else null)
	if rig != null and "joints" in rig and (rig.joints as Dictionary).has("head"):
		head = (rig.joints["head"] as Node3D).global_position + Vector3.UP * 0.15
	var on_screen := not cam.is_position_behind(head)
	_panel.visible = on_screen
	_tail.visible = on_screen
	if not on_screen:
		return
	var p := cam.unproject_position(head)
	var size := _panel.get_combined_minimum_size()
	var at := p + Vector2(-size.x * 0.25, -size.y - _lift)
	var vp := get_viewport().get_visible_rect().size
	at.x = clampf(at.x, 10.0, vp.x - size.x - 10.0)
	at.y = clampf(at.y, 10.0, vp.y - size.y - 10.0)
	if _shake_left > 0.0:
		at += Vector2(randf_range(-_shake_px, _shake_px), randf_range(-_shake_px, _shake_px))
	_panel.position = at
	var base := Vector2(clampf(p.x, at.x + 30.0, at.x + size.x - 30.0), at.y + size.y - 4.0)
	_tail.polygon = PackedVector2Array([base + Vector2(-16, 0), base + Vector2(16, 0), p + Vector2(0, -_lift * 0.35)])

