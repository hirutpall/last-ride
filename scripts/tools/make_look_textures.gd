extends SceneTree
## Draft 19 M7: makes the surface textures of [d19_look] (scripts/draft19/
## d19_look.gd) inside the project; nothing is downloaded. For each kind a
## grey picture (_a: light and dark spots, multiplied with the colour) and a
## bump map (_n), both seamless. Run again only to change them:
##   Godot --headless --path . --script res://scripts/tools/make_look_textures.gd

const OUT := "res://assets/textures/look/"
var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	rng.seed = 7
	_asphalt()
	_plaster()
	_paving()
	_brick()
	_metal()
	_cloth()
	_leaf()
	_dirt()
	quit()


func _noise(size: int, freq: float, octaves := 4, type := FastNoiseLite.TYPE_SIMPLEX_SMOOTH) -> PackedFloat32Array:
	var n := FastNoiseLite.new()
	n.seed = rng.randi() % 9999
	n.noise_type = type
	n.frequency = freq
	n.fractal_octaves = octaves
	if type == FastNoiseLite.TYPE_CELLULAR:
		n.fractal_type = FastNoiseLite.FRACTAL_NONE
		n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
	var im := n.get_seamless_image(size, size, false, false, 0.15, true)
	im.convert(Image.FORMAT_L8)
	var out := PackedFloat32Array()
	out.resize(size * size)
	var d := im.get_data()
	for i in d.size():
		out[i] = d[i] / 255.0
	return out


## `h`: heights (0..1); `a`: brightness (0..1); `depth`: how strong the bumps are.
func _save(kind: String, size: int, h: PackedFloat32Array, a: PackedFloat32Array, depth: float) -> void:
	var nd := PackedByteArray()
	nd.resize(size * size * 2)
	var ad := PackedByteArray()
	ad.resize(size * size)
	for y in size:
		for x in size:
			var i := y * size + x
			var dx := h[y * size + (x + 1) % size] - h[y * size + (x + size - 1) % size]
			var dy := h[((y + 1) % size) * size + x] - h[((y + size - 1) % size) * size + x]
			var n := Vector3(-dx * depth, dy * depth, 1.0).normalized()
			nd[i * 2] = int(clampf(n.x * 0.5 + 0.5, 0, 1) * 255.0)
			nd[i * 2 + 1] = int(clampf(n.y * 0.5 + 0.5, 0, 1) * 255.0)
			ad[i] = int(clampf(a[i], 0, 1) * 255.0)
	for part: Array in [["_n", Image.create_from_data(size, size, false, Image.FORMAT_RG8, nd)], ["_a", Image.create_from_data(size, size, false, Image.FORMAT_L8, ad)]]:
		var im: Image = part[1]
		im.generate_mipmaps()
		ResourceSaver.save(ImageTexture.create_from_image(im), OUT + kind + str(part[0]) + ".res", ResourceSaver.FLAG_COMPRESS)
	print("look texture: ", kind)


func _asphalt() -> void:
	var s := 512
	var stones := _noise(s, 0.11, 1, FastNoiseLite.TYPE_CELLULAR)
	var fine := _noise(s, 0.2, 2)
	var broad := _noise(s, 0.008, 3)
	var h := PackedFloat32Array(); h.resize(s * s)
	var a := PackedFloat32Array(); a.resize(s * s)
	for i in s * s:
		var crack := smoothstep(0.014, 0.004, absf(broad[i] - 0.5)) * smoothstep(0.45, 0.6, fine[i] * 0.5 + stones[i] * 0.5 + 0.12)
		h[i] = (1.0 - stones[i]) * 0.6 + fine[i] * 0.4 - crack * 0.45
		a[i] = 0.9 + (0.5 - stones[i]) * 0.16 + (fine[i] - 0.5) * 0.16 + (broad[i] - 0.5) * 0.22 - crack * 0.16
	_save("asphalt", s, h, a, 2.2)


func _plaster() -> void:
	var s := 512
	var fine := _noise(s, 0.09, 3)
	var mid := _noise(s, 0.022, 3)
	var broad := _noise(s, 0.006, 4)
	var h := PackedFloat32Array(); h.resize(s * s)
	var a := PackedFloat32Array(); a.resize(s * s)
	for i in s * s:
		var peeled := smoothstep(0.7, 0.73, mid[i] * 0.55 + broad[i] * 0.45)
		h[i] = fine[i] * 0.3 + mid[i] * 0.9 - peeled * 0.35
		a[i] = 0.93 + (broad[i] - 0.5) * 0.24 + (fine[i] - 0.5) * 0.08 - peeled * 0.13
	_save("plaster", s, h, a, 3.2)


## Joints: `cols` x `rows` stones, every second row moved by half (bricks).
func _blocks(kind: String, cols: int, rows: int, joint: float, shifted: bool, depth: float) -> void:
	var s := 512
	var fine := _noise(s, 0.12, 3)
	var broad := _noise(s, 0.008, 3)
	var tone := []
	for k in cols * rows:
		tone.append(rng.randf_range(-0.09, 0.05))
	var h := PackedFloat32Array(); h.resize(s * s)
	var a := PackedFloat32Array(); a.resize(s * s)
	for y in s:
		var row := y * rows / s
		var fy := fposmod(float(y) * rows / s, 1.0)
		for x in s:
			var fx0 := float(x) * cols / s + (0.5 if shifted and row % 2 else 0.0)
			var col := int(fx0) % cols
			var fx := fposmod(fx0, 1.0)
			var edge := minf(minf(fx, 1.0 - fx) * s / cols, minf(fy, 1.0 - fy) * s / rows)
			var top := smoothstep(joint * 0.4, joint * 1.4, edge)
			var i := y * s + x
			h[i] = top * 0.8 + fine[i] * 0.2
			a[i] = lerpf(0.66, 0.95 + float(tone[row * cols + col]), top) + (fine[i] - 0.5) * 0.12 + (broad[i] - 0.5) * 0.18
	_save(kind, s, h, a, depth)


func _paving() -> void:
	_blocks("paving", 4, 4, 4.0, false, 2.4)


func _brick() -> void:
	_blocks("brick", 8, 16, 3.0, true, 2.6)


func _metal() -> void:
	var s := 256
	var dents := _noise(s, 0.012, 2)
	var fine := _noise(s, 0.15, 2)
	var broad := _noise(s, 0.01, 4)
	var h := PackedFloat32Array(); h.resize(s * s)
	var a := PackedFloat32Array(); a.resize(s * s)
	for i in s * s:
		h[i] = dents[i] * 1.0 + fine[i] * 0.05
		a[i] = 0.95 + (broad[i] - 0.5) * 0.18 + (fine[i] - 0.5) * 0.05
	_save("metal", s, h, a, 3.0)


func _cloth() -> void:
	var s := 256
	var fold := _noise(s, 0.012, 2)
	var h := PackedFloat32Array(); h.resize(s * s)
	var a := PackedFloat32Array(); a.resize(s * s)
	for y in s:
		for x in s:
			var u := float(x) / 8.0
			var v := float(y) / 8.0
			var over := (int(u) + int(v)) % 2 == 0
			var t := sin(fposmod(u, 1.0) * PI) if over else sin(fposmod(v, 1.0) * PI)
			var i := y * s + x
			h[i] = t * 0.35 + fold[i] * 2.0
			a[i] = 0.86 + 0.1 * t + (fold[i] - 0.5) * 0.16
	_save("cloth", s, h, a, 1.6)


func _leaf() -> void:
	var s := 256
	var cells := _noise(s, 0.06, 1, FastNoiseLite.TYPE_CELLULAR)
	var broad := _noise(s, 0.02, 3)
	var h := PackedFloat32Array(); h.resize(s * s)
	var a := PackedFloat32Array(); a.resize(s * s)
	for i in s * s:
		h[i] = 1.0 - cells[i]
		a[i] = clampf(1.05 - cells[i] * 0.6 + (broad[i] - 0.5) * 0.3, 0.4, 1.0)
	_save("leaf", s, h, a, 4.0)


func _dirt() -> void:
	var s := 256
	var fine := _noise(s, 0.12, 3)
	var broad := _noise(s, 0.015, 4)
	var h := PackedFloat32Array(); h.resize(s * s)
	var a := PackedFloat32Array(); a.resize(s * s)
	for i in s * s:
		h[i] = fine[i] * 0.4 + broad[i]
		a[i] = 0.9 + (broad[i] - 0.5) * 0.36 + (fine[i] - 0.5) * 0.2
	_save("dirt", s, h, a, 3.0)
