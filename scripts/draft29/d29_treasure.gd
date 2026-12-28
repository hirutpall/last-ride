class_name D29Treasure
extends D24Treasure
## Draft 30: golden token boxes on the roofs of Gauhati ([d30_roofs] boxes): all over the town, the first near Latasil. Opened once,
## open for good (D22Tokens.once "gauhati_roof_<n>"). The boxes themselves, their sound and glitter: D24Treasure.


func begin(w: D24Watch) -> void:
	watch = w
	walk = w.walk
	var city := w.island as D29City
	var worth: Array = Config.value("d30_roofs", "boxes")
	var all: Array = []      # [middle, square, number]
	var n := 0
	var kinds: Array = D29Plan.d["kinds"]
	for name_: String in D29Plan.d["houses"]:
		var hs: Array = D29Plan.d["houses"][name_]
		for i in hs.size():
			n += 1
			var h: Array = hs[i]
			if n % 9 != 0 or kinds[int(h[1])] in ["assam", "college"] or int(h[0]) < 2 or int(h[0]) > 8 or not city.may_stand(h[3], h[4]) or not city.may_stand(h[7], h[8]):
				continue
			var lo := Vector2(minf(h[3], minf(h[5], h[7])), minf(h[4], minf(h[6], h[8])))
			var hi := Vector2(maxf(h[3], maxf(h[5], h[7])), maxf(h[4], maxf(h[6], h[8])))
			if hi.x - lo.x > 7.5 and hi.y - lo.y > 7.5:
				var k := name_.split("_")
				all.append([(lo + hi) / 2, Vector2i(int(k[0]), int(k[1])), i])
	_shapes()
	var start: Vector3 = city.places.spots["latasil"]
	var far := PackedFloat32Array()      # to the nearest box so far; for the first: how near Latasil
	for e: Array in all:
		far.append(100000.0 - (e[0] as Vector2).distance_to(Vector2(start.x, start.z)))
	var first := true
	var laid := 0
	for tries in worth.size() * 4:
		var best := -1
		for i in far.size():
			if far[i] > 0.0 and (best < 0 or far[i] > far[best]):
				best = i
		if best < 0 or laid >= worth.size():
			break
		var e: Array = all[best]
		far[best] = -1.0
		var h: Dictionary = city.cell(e[1])["houses"][e[2]]
		var at := D29Roofs.box_at(h)
		if at == Vector3.INF:
			continue
		_lay(laid, at, int(worth[laid]), "gauhati_roof_%d" % laid)
		laid += 1
		for i in all.size():
			if far[i] >= 0.0:
				var d: float = (all[i][0] as Vector2).distance_to(e[0])
				far[i] = d if first else minf(far[i], d)
		first = false
		if laid % 6 == 0:
			await get_tree().process_frame
	for m: Node in find_children("*", "GeometryInstance3D", true, false):
		(m as GeometryInstance3D).visibility_range_end = float(Config.value("d30_roofs", "seen"))
	var before := walk.extra
	walk.extra = func() -> Dictionary:
		var a := _offer()
		return a if not a.is_empty() else before.call() if before.is_valid() else {}
	print("[D29Treasure] %d boxes on the roofs, %d tokens, %d still to find (d29_treasure.gd begin; [d30_roofs] boxes)" % [boxes.size(), total(), left()])
