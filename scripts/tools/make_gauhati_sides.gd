extends "res://scripts/tools/make_gauhati_pictures.gd"
## Draft 29.7: the small boards of the road sides and the pictures of the cafe, photographed in Godot like those of
## make_gauhati_pictures.gd (all words and drawings our own; a native speaker has to read the Assamese before the release):
##   assets/textures/gauhati/side_signs.res   2 x 6 small boards; below: strips of packets, two banners, a poster
##   assets/textures/gauhati/cafe.res         the letters, chalk boards, frames, shelves of bottles of the cafe (D29Cafe)
##   Godot --path . --script res://scripts/tools/make_gauhati_sides.gd      (needs a window)

const SIDE := [["মামা পাণ ঘৰ", "MAMA PAN GHAR", "a31a16", "f6e3a0"], ["ভাইটি পাণ দোকান", "BHAITI PAN SHOP", "14508c", "f4f0e0"],
	["ৰাতুল চাহ দোকান", "RATUL TEA STALL", "1f5a34", "f3e9c8"], ["জেৰক্স আৰু প্ৰিণ্ট", "XEROX AND PRINT", "e6c21e", "16161c"],
	["মোবাইল ৰিচাৰ্জ", "MOBILE RECHARGE", "e9e9e6", "b0161c"], ["টিউচন ক্লাছ", "TUITION CLASSES", "f0ead8", "1b3a78"],
	["কোঠা ভাড়া", "ROOM FOR RENT", "f2efe4", "161616"], ["গাড়ী নাৰাখিব", "NO PARKING", "c4201c", "f6f2ea"],
	["লাহে চলাওক", "GO SLOW", "e8b41a", "17140e"], ["কুঁহিয়াৰৰ ৰস", "SUGARCANE JUICE", "3c7a26", "f7f0b8"],
	["ডাব নাৰিকল", "GREEN COCONUT", "d9d2b4", "1d5a2a"], ["চাইকেল মেৰামতি", "CYCLE REPAIR", "2b3138", "e8e0cc"]]


func _initialize() -> void:
	await process_frame
	_bn = SystemFont.new()
	_bn.font_names = PackedStringArray(["Noto Sans Bengali", "Nirmala UI"])
	_bn.font_weight = 700
	_en = SystemFont.new()
	_en.font_names = PackedStringArray(["Noto Sans", "Segoe UI", "Arial"])
	_en.font_weight = 700
	var v := _view(1024, 1024)
	for i in 12:
		var s: Array = SIDE[i]
		_board(v, Rect2(i % 2 * 512, i / 2 * 128, 512, 128), Color(s[2]), Color(s[3]), s[0], s[1], 5)
	_draw(v, Rect2(0, 768, 256, 256), _packets)
	_board(v, Rect2(256, 768, 256, 256), Color("d8a51c"), Color("7a1010"), "বিহু মেলা", "BIHU FAIR", 6)
	_board(v, Rect2(512, 768, 256, 256), Color("16406e"), Color("f3ead0"), "কিতাপ মেলা", "BOOK FAIR", 6)
	_draw(v, Rect2(768, 768, 256, 256), _poster)
	_dirt(v)
	await _save(v, "side_signs", 1024)
	v = _view(1024, 1024)
	_words(v, Rect2(0, 0, 1024, 160), Color("0c0b0a"), Color("f4ecd4"), "APONG CAFE", 12)
	_words(v, Rect2(0, 160, 1024, 128), Color("15120f"), Color("e6bd62"), "CITY SQUARE", 16)
	_draw(v, Rect2(0, 288, 256, 256), _badge)
	_chalk(v, Rect2(256, 288, 256, 256), "TODAY", ["Momo", "Fish fry", "Tenga curry", "Chilli paneer", "Lemon tea"])
	_chalk(v, Rect2(512, 288, 256, 256), "LIVE TONIGHT", ["dhol and guitar", "8 o'clock", "bring your friends"])
	_draw(v, Rect2(768, 288, 256, 256), _mug)
	_draw(v, Rect2(0, 544, 512, 256), _bottles)
	_draw(v, Rect2(512, 544, 256, 256), _guitar)
	_words(v, Rect2(768, 544, 256, 256), Color("d9a514"), Color("14110d"), "GOOD FOOD\nGOOD SONGS\nGOOD PEOPLE", 0)
	_draw(v, Rect2(0, 800, 512, 224), _hoarding)
	_words(v, Rect2(512, 800, 512, 112), Color("6e1512"), Color("f2cf74"), "SEUJI SWEETS", 6)
	_words(v, Rect2(512, 912, 512, 112), Color("141420"), Color("e4c670"), "JUNAK JEWELS", 6)
	await _save(v, "cafe", 1024)
	quit()


func _draw(v: Node, r: Rect2, how: Callable) -> Control:
	var c := Control.new()
	c.position = r.position
	c.size = r.size
	c.clip_contents = true
	v.add_child(c)
	c.draw.connect(func() -> void: how.call(c, r.size))
	return c


## Words in capital letters over the whole field, `gap` points apart.
func _words(v: Node, r: Rect2, back: Color, ink: Color, s: String, gap: int) -> void:
	_draw(v, r, func(c: Control, z: Vector2) -> void:
		c.draw_rect(Rect2(Vector2.ZERO, z), back)
		var lines := s.split("\n")
		var f := FontVariation.new()
		f.base_font = _en
		f.spacing_glyph = gap
		var big := int(z.y / lines.size() * 0.8)
		for l in lines:
			while f.get_string_size(l, 0, -1, big).x > z.x - 26.0:
				big -= 1
		var h := f.get_height(big) * 0.92
		for i in lines.size():
			var w := f.get_string_size(lines[i], 0, -1, big).x
			c.draw_string(f, Vector2((z.x - w + gap) / 2, z.y / 2 + (i - (lines.size() - 1) / 2.0) * h + big * 0.36), lines[i], 0, -1, big, ink))


func _packets(c: Control, z: Vector2) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, z), Color("1b1713"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var cols := ["c62a1c", "e6b01e", "2c7a3a", "1f58a0", "d8d2c4", "7a2b86", "e4701c"]
	for x in 8:
		var a := Color(cols[rng.randi() % 7])
		var b := Color(cols[rng.randi() % 7])
		for y in 8:
			var o := Vector2(x * 32 + 2 + sin(y * 1.7 + x) * 1.5, y * 32 + 1)
			c.draw_rect(Rect2(o, Vector2(27, 29)), a)
			c.draw_rect(Rect2(o + Vector2(4, 8), Vector2(19, 11)), b)
			c.draw_line(o + Vector2(3, 2), o + Vector2(24, 2), Color(1, 1, 1, 0.45), 1.5)


func _poster(c: Control, z: Vector2) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, z), Color("5b1440"))
	for i in 9:
		c.draw_colored_polygon(PackedVector2Array([Vector2(128, 150), Vector2(128 + cos(i * 0.7) * 260, 150 + sin(i * 0.7) * 260), Vector2(128 + cos(i * 0.7 + 0.34) * 260, 150 + sin(i * 0.7 + 0.34) * 260)]), Color("7d2456"))
	c.draw_circle(Vector2(128, 140), 62, Color("e9b13a"))
	c.draw_circle(Vector2(128, 140), 46, Color("8a3a16"))
	c.draw_rect(Rect2(0, 206, 256, 50), Color("efe6d0"))
	c.draw_string(_en, Vector2(24, 243), "THEATRE NIGHT", 0, -1, 27, Color("5b1440"))
	c.draw_string(_bn, Vector2(70, 52), "নাট", 0, -1, 46, Color("f6e3a0"))


## Our own badge: a round copper lid with a rim of teeth (not like the sign of any real place).
func _badge(c: Control, z: Vector2) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, z), Color("12100e"))
	var m := z / 2
	for i in 24:
		c.draw_circle(m + Vector2.from_angle(TAU * i / 24) * 110, 13, Color("a8622c"))
	c.draw_circle(m, 112, Color("a8622c"))
	c.draw_circle(m, 94, Color("14342c"))
	c.draw_arc(m, 86, 0, TAU, 48, Color("e8d8b0"), 3.0, true)
	for k in 2:
		var word: String = ["APONG", "CAFE"][k]
		var w := _en.get_string_size(word, 0, -1, 40).x
		c.draw_string(_en, m + Vector2(-w / 2, -8 + k * 46), word, 0, -1, 40, Color("e8d8b0"))


func _chalk(v: Node, r: Rect2, head: String, lines: Array) -> void:
	_draw(v, r, func(c: Control, z: Vector2) -> void:
		c.draw_rect(Rect2(Vector2.ZERO, z), Color("241a12"))
		c.draw_rect(Rect2(10, 10, z.x - 20, z.y - 20), Color("191b1b"))
		var w := _en.get_string_size(head, 0, -1, 28).x
		c.draw_string(_en, Vector2((z.x - w) / 2, 54), head, 0, -1, 28, Color("e8c25a"))
		c.draw_line(Vector2(34, 66), Vector2(z.x - 34, 68), Color(0.9, 0.9, 0.86, 0.7), 2.0)
		for i in lines.size():
			c.draw_string(_en, Vector2(34, 100 + i * 32), lines[i], 0, -1, 21, Color(0.88, 0.88, 0.84, 0.9)))


func _mug(c: Control, z: Vector2) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, z), Color("23201d"))
	c.draw_rect(Rect2(8, 8, 240, 240), Color("3a332c"), false, 8.0)
	var ink := Color("e3d9bf")
	c.draw_rect(Rect2(78, 88, 84, 110), Color("d79a1c"))
	c.draw_rect(Rect2(78, 88, 84, 110), ink, false, 5.0)
	c.draw_arc(Vector2(164, 142), 30, -PI / 2, PI / 2, 20, ink, 8.0)
	for x: float in [100, 120, 140]:
		c.draw_line(Vector2(x, 106), Vector2(x, 184), ink, 3.0)
	for q: Vector2 in [Vector2(84, 84), Vector2(104, 74), Vector2(126, 78), Vector2(148, 74), Vector2(160, 86)]:
		c.draw_circle(q, 15, Color("f3eede"))


func _guitar(c: Control, z: Vector2) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, z), Color("ddd3bd"))
	c.draw_rect(Rect2(8, 8, 240, 240), Color("2a211a"), false, 8.0)
	var ink := Color("2a211a")
	c.draw_set_transform(Vector2(116, 150), 0.62, Vector2.ONE)
	c.draw_circle(Vector2(0, 30), 46, ink)
	c.draw_circle(Vector2(0, -18), 34, ink)
	c.draw_rect(Rect2(-7, -128, 14, 110), ink)
	c.draw_rect(Rect2(-12, -146, 24, 22), ink)
	c.draw_circle(Vector2(0, 0), 13, Color("ddd3bd"))
	c.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)


## Lit shelves behind glass, green and brown bottles, no labels one could read.
func _bottles(c: Control, z: Vector2) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, z), Color("0d0f10"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for door in 4:
		c.draw_rect(Rect2(door * 128 + 7, 8, 114, 240), Color("cfe0d6"))
		for y in 4:
			var kind := rng.randi() % 4
			for x in 9:
				var o := Vector2(door * 128 + 11 + x * 12.2, 14 + y * 59)
				var a := Color(["1f5a2c", "6b3410", "a86a14", "2b6a4a"][kind]).darkened(rng.randf() * 0.25)
				c.draw_rect(Rect2(o + Vector2(0, 17), Vector2(10, 35)), a)
				c.draw_rect(Rect2(o + Vector2(3, 2), Vector2(4, 16)), a)
				c.draw_rect(Rect2(o + Vector2(0, 28), Vector2(10, 12)), Color(["e2d8b4", "c8381c", "f0e8d8", "e0b020"][kind]))
			c.draw_rect(Rect2(door * 128 + 7, 14 + y * 59 + 52, 114, 4), Color("5d6664"))
		c.draw_rect(Rect2(door * 128 + 3, 4, 122, 248), Color("17191a"), false, 6.0)


func _hoarding(c: Control, z: Vector2) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, z), Color("b7a78f"))
	for i in 7:
		c.draw_colored_polygon(PackedVector2Array([Vector2(i * 80 - 60, 224), Vector2(i * 80 + 20, 0), Vector2(i * 80 + 58, 0), Vector2(i * 80 - 22, 224)]), Color(["8c1a20", "d8c6a2", "a5421e", "e9dfc9"][i % 4]))
	c.draw_rect(Rect2(0, 128, 512, 70), Color("f3ecdc"))
	c.draw_string(_en, Vector2(26, 177), "NEW BIHU COLLECTION", 0, -1, 38, Color("8c1a20"))
