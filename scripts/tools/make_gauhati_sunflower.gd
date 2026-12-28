extends "res://scripts/tools/make_gauhati_sides.gd"
## Draft 30: the signs and pictures of the restaurant SUNFLOWER in Panbazar (D29Sunflower), drawn by ourselves after photos that were
## only looked at. The name is used with permission (the designer, 2026-12-28).   -> assets/textures/gauhati/sunflower.res
##   Godot --path . --script res://scripts/tools/make_gauhati_sunflower.gd      (needs a window)

var _serif: SystemFont


func _initialize() -> void:
	await process_frame
	_bn = SystemFont.new()
	_bn.font_names = PackedStringArray(["Noto Sans Bengali", "Nirmala UI"])
	_bn.font_weight = 600
	_en = SystemFont.new()
	_en.font_names = PackedStringArray(["Noto Sans", "Segoe UI", "Arial"])
	_en.font_weight = 700
	_serif = SystemFont.new()
	_serif.font_names = PackedStringArray(["Noto Serif", "Georgia"])
	var v := _view(1024, 1024)
	_draw(v, Rect2(0, 0, 1024, 288), _name)
	_draw(v, Rect2(0, 300, 512, 200), _window)
	_words(v, Rect2(512, 300, 512, 96), Color("efe9dc"), Color("b01c1c"), "WELCOME", 9)
	_words(v, Rect2(512, 400, 512, 96), Color("efe9dc"), Color("b01c1c"), "THANK YOU", 6)
	_draw(v, Rect2(0, 512, 192, 128), func(c: Control, z: Vector2) -> void:
		c.draw_rect(Rect2(Vector2.ZERO, z), Color("17171a"))
		c.draw_rect(Rect2(6, 6, z.x - 12, z.y - 12), Color("e9e6dc"), false, 3.0)
		_mid(c, _en, "OPEN", 96, 58, 44, Color("f1eee4"))
		_mid(c, _bn, "খোলা", 96, 106, 40, Color("f1eee4")))
	_words(v, Rect2(192, 512, 256, 128), Color("e2a814"), Color("7c1512"), "NO\nPARKING", 2)
	_draw(v, Rect2(512, 512, 256, 256), func(c: Control, z: Vector2) -> void:
		c.draw_rect(Rect2(Vector2.ZERO, z), Color("2d5f7c"))
		c.draw_rect(Rect2(0, 180, 256, 76), Color("3f6b2a"))
		c.draw_line(Vector2(128, 150), Vector2(122, 256), Color("2f5a1e"), 12.0)
		_flower(c, Vector2(128, 116), 92)
		c.draw_rect(Rect2(5, 5, 246, 246), Color("3a2415"), false, 12.0))
	_draw(v, Rect2(768, 512, 256, 256), func(c: Control, z: Vector2) -> void:
		c.draw_rect(Rect2(Vector2.ZERO, z), Color("e2b069"))
		c.draw_circle(Vector2(180, 70), 26, Color("f6dc9a"))
		c.draw_rect(Rect2(0, 110, 256, 146), Color("5c7d2c"))
		for y in 5:
			for x in 9:
				_flower(c, Vector2(x * 34 + (y % 2) * 17 - 6, 122 + y * 28), 8 + y * 4)
		c.draw_rect(Rect2(5, 5, 246, 246), Color("3a2415"), false, 12.0))
	_chalk(v, Rect2(0, 768, 256, 256), "MENU", ["Chowmein", "Fried rice", "Aloo paratha", "Kathi roll", "Chilli chicken"])
	_draw(v, Rect2(256, 768, 256, 256), func(c: Control, z: Vector2) -> void:      # the curtain
		for x in 32:
			c.draw_rect(Rect2(x * 8, 0, 8, 256), Color("d9d6de").darkened(0.16 + 0.14 * sin(x * 1.1)))
		for i in 14:
			var p := Vector2(20 + (i * 67) % 230, 18 + i * 17)
			c.draw_arc(p, 12, 0.4, 4.0, 12, Color("8c879a"), 3.0)
			c.draw_circle(p + Vector2(12, 6), 5, Color("8c879a")))
	await _save(v, "sunflower", 1024)
	quit()


func _mid(c: Control, f: Font, s: String, x: float, y: float, big: int, ink: Color) -> void:
	c.draw_string(f, Vector2(x - f.get_string_size(s, 0, -1, big).x / 2, y), s, 0, -1, big, ink)


func _flower(c: Control, m: Vector2, r: float) -> void:
	for ring in 2:
		for i in 18:
			var d := Vector2.from_angle(TAU * (i + ring * 0.5) / 18)
			var s := d.orthogonal() * r * 0.13
			var tip := r * (1.0 - ring * 0.12)
			c.draw_colored_polygon(PackedVector2Array([m + d * r * 0.4, m + d * tip * 0.72 + s, m + d * tip, m + d * tip * 0.72 - s]), Color("d98f12") if ring == 0 else Color("f3bb2c"))
	c.draw_circle(m, r * 0.46, Color("4a2a12"))
	c.draw_circle(m, r * 0.3, Color("6d431c"))


## The board on the roof: a flower for the O.
func _name(c: Control, z: Vector2) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, z), Color("1b1c20"))
	c.draw_rect(Rect2(4, 4, z.x - 8, z.y - 8), Color("4c4d52"), false, 5.0)
	var ink := Color("dcd8cc")
	var big := 150
	var gap := 6.0
	var parts := ["SUNFL", "WER"]
	var a := _serif.get_string_size(parts[0], 0, -1, big).x
	var b := _serif.get_string_size(parts[1], 0, -1, big).x
	var o := 118.0
	while a + b + o + gap * 2 > z.x - 70.0:
		big -= 2
		a = _serif.get_string_size(parts[0], 0, -1, big).x
		b = _serif.get_string_size(parts[1], 0, -1, big).x
		o = big * 0.8
	var x := (z.x - a - b - o - gap * 2) / 2
	c.draw_string(_serif, Vector2(x, 188), parts[0], 0, -1, big, ink)
	_flower(c, Vector2(x + a + gap + o / 2, 188 - big * 0.36), o * 0.54)
	c.draw_string(_serif, Vector2(x + a + gap * 2 + o, 188), parts[1], 0, -1, big, ink)
	c.draw_string(_bn, Vector2(z.x - 40 - _bn.get_string_size("চান ফ্লাৱাৰ", 0, -1, 38).x, 52), "চান ফ্লাৱাৰ", 0, -1, 38, Color("c9a24a"))
	c.draw_string(_en, Vector2(z.x - 260, 252), "ESTD. 1981", 0, -1, 36, Color("a9a698"))
	c.draw_line(Vector2(48, 238), Vector2(z.x - 300, 238), Color("c9a24a"), 3.0)


## White letters on the black panes.
func _window(c: Control, z: Vector2) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, z), Color("08090b"))
	c.draw_rect(Rect2(146, 14, 220, 74), Color("e8e6de"), false, 5.0)
	_mid(c, _en, "ESTD. : 1981", 256, 63, 34, Color("e8e6de"))
	_mid(c, _en, "SUNFLOWER", 256, 168, 66, Color("e8e6de"))
