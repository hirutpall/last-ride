extends SceneTree
## Draft 27, step 7: everything written or painted on the vehicles of the street, on one picture:
## number plates (district 00 does not exist, so they belong to nobody), the bus boards, the
## painted panels of the lorry.
##   Godot --path . --script res://scripts/tools/make_traffic_signs.gd      (needs a window)
## Out: ../blender_real/export/traffic_signs.png + .json (where each one is: x, y, w, h in 0..1).
## Then: blender_real/traffic_make.py, then make_real_models.gd -- the vehicles

const SIDE := 1024.0
const WHITE := Color(0.86, 0.86, 0.83)
const YELLOW := Color(0.92, 0.68, 0.08)
const INK := Color(0.04, 0.04, 0.045)
## name -> [x, y, w, h, back, ink, lines ([words, "kn" or "en", size]), border]
const CELLS := {
	"plate_hatch": [0, 0, 512, 116, WHITE, INK, [["KA 00 MR 2741", "en", 62]], 4],
	"plate_sedan": [512, 0, 512, 116, WHITE, INK, [["KA 00 LN 6038", "en", 62]], 4],
	"plate_suv": [0, 116, 512, 116, WHITE, INK, [["KA 00 TH 1195", "en", 62]], 4],
	"plate_auto": [512, 116, 512, 116, YELLOW, INK, [["KA 00 AR 4417", "en", 62]], 4],
	"plate_bus": [0, 232, 512, 116, YELLOW, INK, [["KA 00 FB 0357", "en", 62]], 4],
	"plate_lorry": [512, 232, 512, 116, YELLOW, INK, [["KA 00 GV 8826", "en", 62]], 4],
	"bus_front": [0, 348, 1024, 136, Color(0.025, 0.022, 0.02), Color(1.0, 0.62, 0.12), [["27K  ಚಂದ್ರನಗರ", "kn", 92]], 0],
	"bus_side": [0, 484, 640, 120, Color(0.80, 0.76, 0.66), Color(0.36, 0.05, 0.05), [["ನಗರ ಸಾರಿಗೆ", "kn", 76]], 0],
	"auto_back": [640, 484, 384, 120, Color(0.80, 0.52, 0.04), INK, [["ನಿಧಾನವಾಗಿ ಚಲಿಸಿ", "kn", 42]], 0],
	"horn": [0, 604, 640, 110, Color(0.86, 0.60, 0.06), Color(0.55, 0.03, 0.03), [["HORN  OK  PLEASE", "en", 58]], 6],
	"stop": [640, 604, 384, 110, Color(0.5, 0.04, 0.03), Color(0.92, 0.86, 0.7), [["STOP   ಶುಭ ಪ್ರಯಾಣ", "kn", 40]], 5],
	"crown": [0, 714, 1024, 130, Color(0.45, 0.05, 0.04), Color(0.95, 0.78, 0.22), [["ಬೆಳ್ಳಿಮೋಡ ಸಾಗಣೆ", "kn", 72], ["GOODS CARRIER", "en", 28]], 6],
	"panel_a": [0, 844, 512, 180, Color(0.07, 0.26, 0.30), Color(0.92, 0.70, 0.16), [], 8],
	"panel_b": [512, 844, 512, 180, Color(0.42, 0.06, 0.05), Color(0.92, 0.78, 0.45), [], 8],
}


func _initialize() -> void:
	var out := ProjectSettings.globalize_path("res://").path_join("../blender_real/export").simplify_path() + "/"
	await process_frame
	var config: Node = root.get_node("Config")
	var fonts := {}
	for key: Array in [["kn", "kannada_fonts"], ["en", "latin_fonts"]]:
		var f := SystemFont.new()
		f.font_names = config.value("env_shops", key[1])
		f.font_weight = 700
		fonts[key[0]] = f
	var v := SubViewport.new()
	v.size = Vector2i(int(SIDE), int(SIDE))
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	v.msaa_2d = Viewport.MSAA_4X
	root.add_child(v)
	var places := {}
	for n: String in CELLS:
		var c: Array = CELLS[n]
		places[n] = [(c[0] + 2.0) / SIDE, (c[1] + 2.0) / SIDE, (c[2] - 4.0) / SIDE, (c[3] - 4.0) / SIDE]
		var cell := ColorRect.new()
		cell.color = c[4]
		cell.position = Vector2(c[0], c[1])
		cell.size = Vector2(c[2], c[3])
		cell.clip_contents = true
		v.add_child(cell)
		if n.begins_with("panel"):
			_panel(cell, c[5], n == "panel_b")
		if c[7] > 0:
			var frame := ReferenceRect.new()
			frame.editor_only = false
			frame.border_color = c[5]
			frame.border_width = c[7]
			frame.position = Vector2(8, 8)
			frame.size = cell.size - Vector2(16, 16)
			cell.add_child(frame)
		var lines: Array = c[6]
		var y := 0.0
		for i in lines.size():
			var l := Label.new()
			var f: Font = fonts[lines[i][1]]
			var big: int = lines[i][2]
			while f.get_string_size(lines[i][0], 0, -1, big).x > c[2] - 40.0:
				big -= 2
			l.text = lines[i][0]
			l.add_theme_font_override("font", f)
			l.add_theme_font_size_override("font_size", big)
			l.add_theme_color_override("font_color", c[5])
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			var high: float = c[3] if lines.size() == 1 else (c[3] * 0.66 if i == 0 else c[3] * 0.2)
			l.position = Vector2(0, y)
			l.size = Vector2(c[2], high)
			y += high
			cell.add_child(l)
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	print("OUT ", error_string(v.get_texture().get_image().save_png(out + "traffic_signs.png")))
	FileAccess.open(out + "traffic_signs.json", FileAccess.WRITE).store_string(JSON.stringify(places))
	quit()


## A flower between diamonds, as painted on lorries.
func _panel(cell: Control, ink: Color, second: bool) -> void:
	cell.draw.connect(func() -> void:
		var m := cell.size / 2.0
		for ring: Array in [[66.0, 8, ink], [44.0, 8, ink.lerp(Color(0.6, 0.1, 0.08), 0.75)], [22.0, 8, ink]]:
			for k: int in ring[1]:
				var a: float = TAU * k / ring[1] + (0.39 if ring[0] == 44.0 else 0.0)
				var d := Vector2.from_angle(a)
				var s: Vector2 = d.orthogonal() * ring[0] * 0.27
				cell.draw_colored_polygon(PackedVector2Array([m, m + d * ring[0] * 0.55 + s, m + d * ring[0], m + d * ring[0] * 0.55 - s]), ring[2])
		cell.draw_circle(m, 9.0, Color(0.9, 0.88, 0.8))
		for s: float in [-1.0, 1.0]:
			for k in 2:
				var at := m + Vector2(s * (118.0 + 74.0 * k), 0)
				var h := (54.0 if k == 0 else 34.0)
				for r: Array in [[1.0, ink], [0.66, Color(0.12, 0.3, 0.14) if second else Color(0.55, 0.1, 0.06)], [0.3, Color(0.88, 0.85, 0.75)]]:
					cell.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -h) * r[0], at + Vector2(h * 0.62, 0) * r[0], at + Vector2(0, h) * r[0], at + Vector2(-h * 0.62, 0) * r[0]]), r[1]))
