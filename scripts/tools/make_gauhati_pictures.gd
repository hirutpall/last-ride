extends SceneTree
## Draft 29: everything written in the Gauhati stage, photographed in Godot itself (Assamese and English, invented names):
##   assets/textures/gauhati/shop_signs.res     2 x 8 painted shop signs
##   assets/textures/gauhati/vehicle_signs.res  the sheet of the vehicles (places as in make_traffic_signs.gd): Assam instead of Karnataka
##   assets/textures/gauhati/cloth.res          left: a gamosa (white, red weaving), right: the big boards (stage, mall, ghat, market)
##   Godot --path . --script res://scripts/tools/make_gauhati_pictures.gd      (needs a window)
## The font must know ৰ and ৱ. A native speaker has to read all of it before the release.

const OUT := "res://assets/textures/gauhati/"
const SIGNS := [
	["জোনাকী ষ্ট'ৰ", "JONAKI STORE", "7a1712", "f2dfae"], ["লুইত চাহ ঘৰ", "LUIT TEA HOUSE", "1f4a33", "efe6cf"],
	["ৰংমন বস্ত্ৰালয়", "RONGMON CLOTHS", "e4ddca", "7c1420"], ["কপৌ ফুল", "KOPOU FLOWERS", "5a2050", "f1cfe2"],
	["শেৱালি মিঠাই", "SEWALI SWEETS", "c98a1c", "4a0f0a"], ["সোণালী অলংকাৰ", "SONALI JEWELS", "1c1c22", "dcb650"],
	["মইনা কিতাপ ঘৰ", "MOINA BOOKS", "1b3560", "f0ead6"], ["পোহৰ ইলেক্ট্ৰিক", "POHAR ELECTRIC", "d8b52a", "1a2036"],
	["ৰূপালী দৰ্জী", "RUPALI TAILORS", "dcd8cc", "20386a"], ["ধনশিৰি ভাত ঘৰ", "DHANSIRI RICE HOTEL", "8c2a14", "f6ead0"],
	["বিহুৱান গামোচা", "BIHUWAN GAMOSA", "efe9dc", "a8141c"], ["জেতুকা বিউটি", "JETUKA BEAUTY", "3c1330", "f3c9a0"],
	["পখিলা পুতলা", "POKHILA TOYS", "146070", "f6e27a"], ["বগীতৰা মোবাইল", "BOGITORA MOBILE", "e8e8e4", "0f5a86"],
	["দাপোণ চেলুন", "DAPON SALON", "2b2f36", "e7e2d6"], ["মাছ বজাৰ", "FISH MARKET", "0f4558", "f2ead4"]]
const V := {
	"a": [0, 0, 512, 116, "dbdbd3", "0a0a0b", "AS 00 LT 2741", "", 4], "b": [512, 0, 512, 116, "dbdbd3", "0a0a0b", "AS 00 KP 6038", "", 4],
	"c": [0, 116, 512, 116, "dbdbd3", "0a0a0b", "AS 00 JN 1195", "", 4], "d": [512, 116, 512, 116, "ebad14", "0a0a0b", "AS 00 RT 4417", "", 4],
	"e": [0, 232, 512, 116, "ebad14", "0a0a0b", "AS 00 BR 0357", "", 4], "f": [512, 232, 512, 116, "ebad14", "0a0a0b", "AS 00 GD 8826", "", 4],
	"g": [0, 348, 1024, 136, "060605", "ff9e1f", "7  গণেশগুৰি", "", 0], "h": [0, 484, 640, 120, "ccc2a8", "5c0d0d", "নগৰ বাছ", "", 0],
	"i": [640, 484, 384, 120, "cc850a", "0a0a0b", "লাহে লাহে যাওক", "", 0], "j": [0, 604, 640, 110, "db990f", "8c0808", "HORN  OK  PLEASE", "", 6],
	"k": [640, 604, 384, 110, "800a08", "ebdbb3", "STOP   শুভ যাত্ৰা", "", 5], "l": [0, 714, 1024, 130, "730d0a", "f2c738", "ৰঙালী পৰিবহণ", "GOODS CARRIER", 6],
	"m": [0, 844, 512, 180, "12424d", "ebb329", "", "", 8], "n": [512, 844, 512, 180, "6b0f0d", "ebc773", "", "", 8]}
const BOARDS := [["ৰঙালী বিহু", "RONGALI BIHU", "9c1018", "f8efdc"], ["ছেহেৰ চেণ্টাৰ", "SHEHER CENTRE", "14181f", "e9e4d8"],
	["উজান বজাৰ ঘাট", "UZAN BAZAR GHAT", "14505c", "f3ead2"], ["গণেশগুৰি বজাৰ", "GANESHGURI MARKET", "2c5a2e", "f6ecc9"], ["লতাশিল খেলপথাৰ", "LATASIL FIELD", "e9dfc8", "8a1a16"]]

var _bn: SystemFont
var _en: SystemFont


func _initialize() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_bn = SystemFont.new()
	_bn.font_names = PackedStringArray(["Noto Sans Bengali", "Nirmala UI"])
	_bn.font_weight = 700
	_en = SystemFont.new()
	_en.font_names = PackedStringArray(["Noto Sans", "Segoe UI", "Arial"])
	_en.font_weight = 700
	for c in "ৰৱ":
		print("font knows ", c, ": ", _bn.has_char(c.unicode_at(0)))
	var v := _view(1024, 1024)
	for i in 16:
		var s: Array = SIGNS[i]
		_board(v, Rect2(i % 2 * 512, i / 2 * 128, 512, 128), Color(s[2]), Color(s[3]), s[0], s[1], 5)
	_dirt(v)
	await _save(v, "shop_signs", 1024)
	v = _view(1024, 1024)
	for k: String in V:
		var c: Array = V[k]
		var r := Rect2(c[0], c[1], c[2], c[3])
		_board(v, r, Color(c[4]), Color(c[5]), c[6], c[7], c[8])
		if c[6] == "":
			_weave(v, r.grow(-22), Color(c[5]), 7)
	await _save(v, "vehicle_signs", 1024)
	v = _view(1024, 1024)
	var white := ColorRect.new()
	white.size = Vector2(1024, 1024)
	white.color = Color("ebe5d8")
	v.add_child(white)
	var red := Color("a5121b")
	for e: Array in [[Rect2(0, 0, 26, 1024), 0], [Rect2(486, 0, 26, 1024), 0], [Rect2(0, 40, 512, 16), 0], [Rect2(26, 74, 460, 150), 9], [Rect2(0, 242, 512, 16), 0], [Rect2(26, 800, 460, 150), 9], [Rect2(0, 770, 512, 14), 0], [Rect2(0, 968, 512, 16), 0]]:
		if e[1] == 0:
			var b := ColorRect.new()
			b.position = e[0].position
			b.size = e[0].size
			b.color = red
			v.add_child(b)
		else:
			_weave(v, e[0], red, e[1])
	for i in 5:
		var s: Array = BOARDS[i]
		_board(v, Rect2(512, i * 205, 512, 200), Color(s[2]), Color(s[3]), s[0], s[1], 6)
	await _save(v, "cloth", 1024)
	quit()


func _view(w: int, h: int) -> SubViewport:
	var v := SubViewport.new()
	v.size = Vector2i(w, h)
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	v.msaa_2d = Viewport.MSAA_4X
	root.add_child(v)
	return v


func _board(v: Node, r: Rect2, back: Color, ink: Color, one: String, two: String, rim: int) -> void:
	var cell := ColorRect.new()
	cell.color = back
	cell.position = r.position
	cell.size = r.size
	v.add_child(cell)
	if rim > 0:
		var f := ReferenceRect.new()
		f.editor_only = false
		f.border_color = ink
		f.border_width = rim
		f.position = Vector2(7, 7)
		f.size = r.size - Vector2(14, 14)
		cell.add_child(f)
	for k in 2:
		var t := one if k == 0 else two
		if t == "":
			continue
		var latin := t.unicode_at(t.length() - 1) < 256
		var font := _en if latin else _bn
		var high := r.size.y * (1.0 if two == "" else 0.6 if k == 0 else 0.3)
		var big := int(high * (0.62 if k == 0 else 0.8))
		while font.get_string_size(t, 0, -1, big).x > r.size.x - 44.0:
			big -= 2
		var l := Label.new()
		l.text = t
		l.add_theme_font_override("font", font)
		l.add_theme_font_size_override("font_size", big)
		l.add_theme_color_override("font_color", ink)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.position = Vector2(0, 0 if k == 0 else r.size.y * 0.58)
		l.size = Vector2(r.size.x, high)
		cell.add_child(l)


## A woven band of our own design: stepped diamonds between small flowers.
func _weave(v: Node, r: Rect2, ink: Color, n: int) -> void:
	var c := Control.new()
	c.position = r.position
	c.size = r.size
	v.add_child(c)
	c.draw.connect(func() -> void:
		var s := r.size.y / 15.0
		var step := r.size.x / n
		for i in n:
			var m := Vector2((i + 0.5) * step, r.size.y / 2)
			for a in range(-7, 8):
				for b in range(-7, 8):
					var d := absi(a) + absi(b)
					var on: bool = d in [6, 7, 3] or d == 0 or (d == 1 and i % 2 == 0)
					if i % 2 == 1:
						on = (a == 0 or b == 0 or absi(a) == absi(b)) and d < 9 and d != 2 or d == 7 and absi(a) != absi(b)
					if on:
						c.draw_rect(Rect2(m + Vector2(a, b) * s * Vector2(minf(step / 15.0 / s, 1.0), 1.0) - Vector2.ONE * s / 2, Vector2.ONE * s), ink))


func _dirt(v: Node) -> void:
	var t := TextureRect.new()
	var n := FastNoiseLite.new()
	n.frequency = 0.006
	n.fractal_octaves = 5
	var im := Image.create_empty(256, 256, false, Image.FORMAT_RGB8)
	for y in 256:
		for x in 256:
			var g := 0.86 + 0.22 * n.get_noise_2d(x * 4, y * 1.5) + 0.05 * sin(x * 91.7 + y * 47.3)
			im.set_pixel(x, y, Color(g, g * 0.985, g * 0.95))
	t.texture = ImageTexture.create_from_image(im)
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.size = Vector2(1024, 1024)
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	t.material = m
	v.add_child(t)


func _save(v: SubViewport, n: String, side: int) -> void:
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	var im := v.get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	if OS.get_cmdline_user_args().size() > 0:
		im.save_png(OS.get_cmdline_user_args()[0].path_join(n + ".png"))
	im.generate_mipmaps()
	var t := PortableCompressedTexture2D.new()
	t.keep_compressed_buffer = true
	t.create_from_image(im, PortableCompressedTexture2D.COMPRESSION_MODE_BASIS_UNIVERSAL)
	print(n, " ", side, " ", error_string(ResourceSaver.save(t, OUT + n + ".res")))
	v.queue_free()
