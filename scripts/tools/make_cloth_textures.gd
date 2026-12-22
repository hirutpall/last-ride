extends "res://scripts/tools/make_look_textures.gd"
## Draft 19: makes the cloth of the wedding suits (D19Clothes), inside the project;
## nothing is downloaded. Wool: twill, pinstripe, check, herringbone; cotton for the
## shirt; silk with dots for the tie. A picture is 0.4 m of wool (silk: 0.12 m).
##   Godot --headless --path . --script res://scripts/tools/make_cloth_textures.gd


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	rng.seed = 21
	var s := 512
	var crease := _noise(s, 0.007, 2)  # soft folds, as a worn suit has them
	var fine := _noise(s, 0.03, 3)
	var fleck := _noise(s, 0.35, 2)
	for kind: String in ["wool_twill", "wool_stripe", "wool_check", "wool_herring"]:
		var h := PackedFloat32Array(); h.resize(s * s)
		var a := PackedFloat32Array(); a.resize(s * s)
		for y in s:
			for x in s:
				var i := y * s + x
				var way := 1
				if kind == "wool_herring" and (x / 32) % 2 == 1:
					way = -1
				var rib := 0.5 + 0.5 * sin(TAU * (x * way + y) / 8.0)
				var thread := 0.5 + 0.5 * sin(TAU * y / 4.0)
				var tone := 0.45 + 0.1 * rib + 0.03 * thread + (fleck[i] - 0.5) * 0.16 + (fine[i] - 0.5) * 0.08
				match kind:
					"wool_stripe":  # chalk stripes, 2.5 cm apart
						tone += 0.5 * smoothstep(2.2, 0.8, absf(float(x % 32) - 16.0)) * (0.75 + 0.25 * thread)
					"wool_check":
						var cx := x % 128
						var cy := y % 128
						tone += 0.13 * float(cx < 44 and (x / 4) % 2 == 0) + 0.13 * float(cy < 44 and (y / 4) % 2 == 0)
						tone += 0.24 * float(absi(cx - 86) < 2) + 0.24 * float(absi(cy - 86) < 2)
					"wool_herring":
						tone += 0.16 * rib - 0.07 - 0.1 * float(x % 32 < 2)
				h[i] = crease[i] * 4.2 + fine[i] * 0.5 + rib * 0.1
				a[i] = tone + (crease[i] - 0.5) * 0.06
		_save(kind, s, h, a, 1.5)
	s = 256
	var soft := _noise(s, 0.012, 2)
	for kind: String in ["cotton", "silk"]:
		var h := PackedFloat32Array(); h.resize(s * s)
		var a := PackedFloat32Array(); a.resize(s * s)
		for y in s:
			for x in s:
				var i := y * s + x
				var u := sin(TAU * x / 4.0)
				var v := sin(TAU * y / 4.0)
				if kind == "cotton":
					h[i] = soft[i] * 4.0 + (u * v) * 0.12
					a[i] = 0.9 + 0.05 * u * v + (soft[i] - 0.5) * 0.12
				else:
					var row := (y / 32) % 2
					var d := Vector2(fposmod(x + row * 16.0, 32.0) - 16.0, fposmod(y, 32.0) - 16.0).length()
					h[i] = soft[i] * 3.0 + 0.1 * sin(TAU * (x + y) / 6.0)
					a[i] = 0.6 + 0.05 * sin(TAU * (x + y) / 6.0) + 0.38 * smoothstep(6.5, 5.0, d)
		_save(kind, s, h, a, 1.4)
	quit()
