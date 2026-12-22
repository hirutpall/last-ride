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


static func wear(rig: D4Rig) -> void:
	if rig.has_meta("suit"):
		return
	rig.set_meta("suit", true)
	var navy := D18Shapes.material(_c("navy"), 0.65)
	var trousers := D18Shapes.material((_c("navy") as Color).darkened(0.18), 0.7)
	var shoes := D18Shapes.material(_c("shoes"), 0.25)
	var white := D18Shapes.material(_c("shirt"), 0.8)
	var tie := D18Shapes.material(_c("tie"), 0.45)
	var lapel := D18Shapes.material((_c("navy") as Color).darkened(0.45), 0.4)
	var old_shirt: Color = Config.value("humanoid", "player_shirt_color")
	var old_trousers: Color = Config.value("humanoid", "player_trouser_color")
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
