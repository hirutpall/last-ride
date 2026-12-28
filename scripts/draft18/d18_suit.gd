class_name D18Suit
extends RefCounted
## Draft 18: Player 1's navy blue wedding suit ([d18_suit] in data/draft4.cfg),
## put on over any of his D4Rig bodies: on foot, seated in the auto, in the
## fight and in the cinematics.
##
##   D18Suit.dress(rig)   # only if he bought it (D18Story.suit)


static func _c(key: String) -> Variant:
	return Config.value("d18_suit", key)


static func dress(rig: Object) -> void:
	if D18Story.suit and rig is D4Rig:
		wear(rig as D4Rig)


## Draft 19 M6: friend `i` (0 Arjun, 1 Vikram, 2 Sameer, 3 Kiran) in his own suit
## and skin tone ([d19_friends]), in every scene where the friends are.
static func friend(rig: D4Rig, i: int) -> void:
	if not (Config.has_value("d19_friends", "enabled") and bool(Config.value("d19_friends", "enabled"))):
		return
	rig.set_meta("friend", true)  # (not Player 1: no D25Hero)
	D29Upright.of(rig, [0.9, 1.07, 0.96, 1.13][i])  # Draft 30: upright too, each breathes at his own pace
	if D27Friend.ready_to(i):  # Draft 27: his own real face, hair and suit
		if not rig.has_meta("suit"):
			D27Friend.dress(rig, i)
		return
	var skin := D18Shapes.material((Config.value("d19_friends", "skins") as Array)[i], 0.8)
	for piece: MeshInstance3D in rig._pieces:
		var m := piece.material_override as StandardMaterial3D
		if m and m.albedo_color.is_equal_approx(Config.value("humanoid", "skin_color")):
			piece.material_override = skin
	wear(rig, (Config.value("d19_friends", "suits") as Array)[i], (Config.value("d19_friends", "ties") as Array)[i],
			(Config.value("d18_opening", "friend_shirts") as Array)[i], (Config.value("d18_opening", "friend_trousers") as Array)[i],
			str((Config.value("d19_clothes", "patterns") as Array)[i]) if D19Clothes.on() else "")


## `suit` and `tie`: the colours; `from_shirt`, `from_trousers`: what he had on.
static func wear(rig: D4Rig, suit: Color = _c("navy"), tie_color: Color = _c("tie"), from_shirt: Color = Config.value("humanoid", "player_shirt_color"),
		from_trousers: Color = Config.value("humanoid", "player_trouser_color"), pattern := str(Config.value("d19_clothes", "player_pattern")) if Config.has_value("d19_clothes", "player_pattern") else "") -> void:
	if rig.has_meta("suit"):
		return
	rig.set_meta("suit", true)
	if D25Hero.on() and not rig.has_meta("friend"):  # Draft 25: Player 1 made in Blender
		D25Hero.put(rig, "suit")
		return
	var navy := D18Shapes.material(suit, 0.65)
	var trousers := D18Shapes.material(suit.darkened(0.18), 0.7)
	var shoes := D18Shapes.material(_c("shoes"), 0.25)
	var white := D18Shapes.material(_c("shirt"), 0.8)
	var tie := D18Shapes.material(tie_color, 0.45)
	var lapel := D18Shapes.material(suit.darkened(0.45), 0.4)
	if D19Clothes.on():  # Draft 19: real cloth over the body; only the shoes stay boxes
		for piece: MeshInstance3D in rig._pieces:
			var m := piece.material_override as StandardMaterial3D
			if m and m.albedo_color.is_equal_approx(Config.value("humanoid", "player_shoe_color")):
				piece.material_override = shoes
		D19Clothes.wear(rig, suit, _c("shirt"), tie_color, pattern)
		return
	var old_shirt := from_shirt
	var old_trousers := from_trousers
	var old_shoes: Color = Config.value("humanoid", "player_shoe_color")
	for piece: MeshInstance3D in rig._pieces:
		var m := piece.material_override as StandardMaterial3D
		if m == null:
			continue
		if m.albedo_color.is_equal_approx(old_shirt):
			piece.material_override = navy
		elif m.albedo_color.is_equal_approx(old_trousers):
			piece.material_override = trousers
		elif m.albedo_color.is_equal_approx(old_shoes):
			piece.material_override = shoes
		elif piece.get_parent() is BoneAttachment3D and (piece.get_parent() as BoneAttachment3D).bone_name.ends_with("ForeArm"):
			piece.material_override = navy  # long sleeves
	# Shirt front, tie, lapels, buttons, a pocket square; a longer jacket hem.
	var chest: BoneAttachment3D = rig.joints["chest"]
	var belly: BoneAttachment3D = rig.joints["spine"]
	var mid := rig._rest("Spine2").y
	var neck := rig._rest("Neck").y
	var low := rig._rest("Spine").y
	var front := D4Rig.TORSO.z / 2.0
	var h := neck - mid
	rig._box(chest, Vector3(0.12, h + 0.02, 0.012), Vector3(0, (mid + neck) / 2.0, front + 0.004), white)
	rig._box(chest, Vector3(0.045, h, 0.014), Vector3(0, (mid + neck) / 2.0 - 0.01, front + 0.012), tie)
	rig._box(chest, Vector3(0.06, 0.04, 0.02), Vector3(0, neck - 0.015, front + 0.014), tie)
	for s: float in [-1.0, 1.0]:
		rig._box(chest, Vector3(0.05, h * 1.02, 0.016), Vector3(s * 0.085, (mid + neck) / 2.0, front + 0.01), lapel, Basis(Vector3.BACK, s * -0.14))
	rig._box(chest, Vector3(0.05, 0.022, 0.014), Vector3(0.14, neck - 0.13, front + 0.008), white)
	rig._box(belly, Vector3(0.022, 0.022, 0.014), Vector3(0, mid - 0.06, front + 0.006), lapel)
	rig._box(belly, Vector3(0.022, 0.022, 0.014), Vector3(0, low + 0.06, front + 0.006), lapel)
	rig._box(rig.joints["hips"], Vector3(D4Rig.TORSO.x * 1.02, 0.13, D4Rig.TORSO.z * 1.06), Vector3(0, low - 0.03, 0), navy)


## The bodies of Player 1 in the ride: on foot and in the auto.
static func dress_ride(main: Node) -> void:
	for rig in main.player.find_children("Humanoid", "", true, false):
		dress(rig)
	for rig in main.auto.get_node("PassengerSeat/PlayerPlaceholder").find_children("Humanoid", "", true, false):
		dress(rig)
