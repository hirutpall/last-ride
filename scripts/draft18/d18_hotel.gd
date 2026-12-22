class_name D18Hotel
extends RefCounted
## Draft 18: the luxury hotel of the opening ([d18_hotel] in data/draft4.cfg),
## facing the road on its left side: a tall cream tower with gold fins, lit
## windows and balconies, a glass lobby, a big canopy on columns, a red
## carpet with rope posts, palms in pots and the hotel's sign. One mesh.


static func _c(key: String) -> Variant:
	return Config.value("d18_hotel", key)


## `d`: metres along the road of the door; `front`: metres left of the road.
static func build(d: float, front: float) -> Node3D:
	var o := Node3D.new()
	o.name = "Hotel"
	o.position = Track.point(d, front)
	# Inside `o`: +x is towards the road, z along it, the front wall at x = 0.
	var s := D18Shapes.new()
	var w := float(_c("width"))
	var deep := float(_c("depth"))
	var floors := int(_c("floors"))
	var fh := float(_c("floor_height"))
	var lobby := float(_c("lobby_height"))
	var door := float(_c("door_width"))
	var h := lobby + fh * floors
	var rng := RandomNumberGenerator.new()
	rng.seed = 18
	s.box("stone", Vector3(deep, h - lobby, w), Vector3(-deep / 2.0, lobby + (h - lobby) / 2.0, 0))
	s.box("stone", Vector3(deep - 3.0, lobby, w), Vector3(-3.0 - (deep - 3.0) / 2.0, lobby / 2.0, 0))
	s.box("gold", Vector3(0.3, 0.35, w + 0.2), Vector3(0.1, lobby, 0))
	s.box("gold", Vector3(0.4, 0.5, w + 0.4), Vector3(0.1, h, 0))
	s.box("stone", Vector3(deep * 0.6, 3.0, w * 0.5), Vector3(-deep / 2.0, h + 1.5, 0))
	# Rooms: windows, some lit, with glass balconies; gold fins between bays.
	var bays := int(_c("bays"))
	var bw := w / bays
	for b in bays:
		var z := -w / 2.0 + bw * (b + 0.5)
		for f in floors:
			var y := lobby + fh * f
			var lit := rng.randf() < float(_c("lit_share"))
			s.box("lit" if lit else "window", Vector3(0.08, fh * 0.66, bw * 0.68), Vector3(0.02, y + fh * 0.52, z))
			s.box("stone", Vector3(0.75, 0.1, bw * 0.8), Vector3(0.36, y + 0.2, z))
			s.box("rail", Vector3(0.04, 0.75, bw * 0.8), Vector3(0.72, y + 0.62, z))
			s.box("gold", Vector3(0.07, 0.05, bw * 0.82), Vector3(0.72, y + 1.0, z))
	for b in bays + 1:
		s.box("gold", Vector3(0.45, h - lobby, 0.16), Vector3(0.2, lobby + (h - lobby) / 2.0, -w / 2.0 + bw * b))
	# The lobby: a lit back wall and floor behind tall glass, gold frames.
	s.box("lobby", Vector3(0.1, lobby, w), Vector3(-0.42, lobby / 2.0, 0))  # (in front of the street's own shopfronts)
	s.box("doorway", Vector3(0.12, lobby - 1.4, door - 0.5), Vector3(-0.40, (lobby - 1.4) / 2.0, 0))
	for i in 14:  # wood panels and lamps on the back wall
		var pz := -w / 2.0 + w / 14.0 * (i + 0.5)
		if absf(pz) > door / 2.0 + 0.6:
			s.box("wood", Vector3(0.06, lobby - 1.2, w / 14.0 * 0.62), Vector3(-0.36, lobby / 2.0 - 0.1, pz))
			s.box("lit", Vector3(0.1, 0.5, 0.14), Vector3(-0.32, 2.6, pz))
	s.box("marble", Vector3(0.9, 0.06, w), Vector3(-0.45, 0.03, 0))
	var panes := int(w / 3.0)
	for i in panes:
		var z := -w / 2.0 + w / panes * (i + 0.5)
		if absf(z) > door / 2.0 + w / panes / 2.0 - 0.1:
			s.box("rail", Vector3(0.05, lobby - 0.4, w / panes), Vector3(-0.1, lobby / 2.0, z))
		s.box("gold", Vector3(0.14, lobby, 0.1), Vector3(-0.1, lobby / 2.0, z + w / panes / 2.0))
	for k: float in [-1.0, 1.0]:
		s.box("gold", Vector3(0.3, lobby - 0.6, 0.3), Vector3(0.0, (lobby - 0.6) / 2.0, k * door / 2.0))
	# The canopy over the footpath, with lights under it.
	var out := float(_c("canopy_out"))
	var cw := float(_c("canopy_width"))
	s.box("stone", Vector3(out, 0.35, cw), Vector3(out / 2.0, lobby - 0.5, 0))
	s.box("gold", Vector3(out + 0.12, 0.12, cw + 0.12), Vector3(out / 2.0, lobby - 0.62, 0))
	for i in 6:
		s.cyl("lit", 0.12, 0.04, Vector3(out * 0.55, lobby - 0.7, cw * (-0.42 + 0.168 * i)), "y", 14)
	for k: float in [-1.0, 1.0]:
		s.cyl("marble", 0.2, lobby - 0.6, Vector3(out - 0.4, (lobby - 0.6) / 2.0, k * (cw / 2.0 - 0.5)), "y", 20)
		s.cyl("gold", 0.28, 0.25, Vector3(out - 0.4, 0.12, k * (cw / 2.0 - 0.5)), "y", 20)
		s.cyl("gold", 0.28, 0.2, Vector3(out - 0.4, lobby - 0.75, k * (cw / 2.0 - 0.5)), "y", 20)
	# Red carpet and rope posts.
	s.box("carpet", Vector3(out + 0.8, 0.025, door - 0.4), Vector3(out / 2.0 - 0.4, 0.075, 0))
	for k: float in [-1.0, 1.0]:
		for i in 3:
			var x := 0.3 + (out - 0.7) * i / 2.0
			s.cyl("gold", 0.035, 0.95, Vector3(x, 0.48, k * door / 2.0), "y", 10)
			s.ball("gold", 0.06, Vector3(x, 0.98, k * door / 2.0))
			if i < 2:
				for j in 5:  # a hanging rope
					var t := (j + 0.5) / 5.0
					var span := (out - 0.7) / 2.0
					s.box("carpet", Vector3(span / 5.0 + 0.02, 0.045, 0.045), Vector3(x + span * t, 0.86 - 0.16 * (1.0 - pow(t * 2.0 - 1.0, 2.0)), k * door / 2.0))
	# Palms in pots along the front.
	for k: float in [-1.0, 1.0]:
		for i in 3:
			var at := Vector3(0.95, 0.0, k * (cw / 2.0 + 1.6 + 4.2 * i))
			s.cyl("marble", 0.26, 0.6, at + Vector3(0, 0.3, 0), "y", 14, 0.36)
			s.cyl("trunk", 0.09, 1.7, at + Vector3(0, 1.4, 0), "y", 8, 0.06)
			for j in 9:
				var turn := Basis(Vector3.UP, TAU * j / 9.0)
				s.box("leaf", Vector3(0.17, 0.025, 0.62), at + Vector3(0, 2.33, 0) + turn * Vector3(0, 0, -0.3), turn * Basis(Vector3.RIGHT, 0.45))
				s.box("leaf", Vector3(0.11, 0.02, 0.55), at + Vector3(0, 2.36, 0) + turn * Vector3(0, 0, -0.82), turn * Basis(Vector3.RIGHT, -0.5))
	var mats := {"stone": D18Shapes.material(_c("stone"), 0.7), "gold": D18Shapes.material(_c("gold"), 0.25, 0.75),
		"window": D18Shapes.material(_c("window"), 0.08, 0.4), "lit": D18Shapes.material(_c("lit"), 0.5, 0.0, float(_c("lit_glow"))),
		"lobby": D18Shapes.material(_c("lobby"), 0.6, 0.0, 0.25), "marble": D18Shapes.material(_c("marble"), 0.15), "wood": D18Shapes.material(_c("wood"), 0.5), "doorway": D18Shapes.material(_c("doorway"), 0.9),
		"carpet": D18Shapes.material(_c("carpet"), 0.95), "leaf": D18Shapes.material(_c("leaf"), 0.7), "trunk": D18Shapes.material(_c("trunk"), 0.9)}
	var rail := D18Shapes.material(_c("rail"), 0.05, 0.2)
	rail.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mats["rail"] = rail
	var mi := MeshInstance3D.new()
	mi.mesh = s.mesh(mats)
	o.add_child(mi)
	for item: Array in [[Vector3(out + 0.08, lobby - 0.05, 0), 0.0055, 110], [Vector3(0.6, h + 1.4, 0), 0.016, 128]]:
		var sign := Label3D.new()
		sign.text = str(_c("name"))
		sign.font_size = item[2]
		sign.pixel_size = item[1]
		sign.modulate = _c("sign_color")
		sign.outline_modulate = _c("sign_edge")
		sign.outline_size = 14
		sign.position = item[0]
		sign.rotation.y = PI / 2.0
		o.add_child(sign)
	return o
