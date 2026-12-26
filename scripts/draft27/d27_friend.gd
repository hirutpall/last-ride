class_name D27Friend
extends D25Hero
## Draft 27: the four friends with real faces, hair and cloth, on the old skeleton like Player 1
## ([d27_real] friends = false: the figures from before). 0 Arjun, 1 Vikram, 2 Sameer, 3 Kiran.
##   D27Friend.dress(rig, 1)            # D18Suit.friend, in every scene where they are
##   D27Friend.says("Vikram", 2.0)      # D25Hero.speak: his mouth moves
## Meshes: assets/models/friend_<i>_head, friend_<i>_suit (scripts/tools/make_hero_meshes.gd), pictures
## friend_<i>_* (make_real_models.gd), both from blender_real/friend_head.py, friend_suit.py,
## friend_export.py. Folds, roughness and weave of the suits are those of Player 1's suit.

static var _until: Array[float] = [0.0, 0.0, 0.0, 0.0]  # who talks, up to when (real seconds)
static var _stuff := {}

var who := 0


static func ready_to(i: int) -> bool:
	return D27Real.on("friends") and D27Real.on("hero") and D27Real.on("outfit") and D25Hero.on() and ResourceLoader.exists(DIR + "friend_%d_head.res" % i)


static func dress(r: D4Rig, i: int) -> void:
	var c := D27Friend.new()
	c.who = i
	r.set_meta("suit", true)
	c._wear(r, "friend_%d_suit" % i, "suit")


static func says(name_: String, seconds: float) -> void:
	var names: Array = D27Real.v("friend_names")
	for i in names.size():
		_until[i] = Time.get_ticks_msec() / 1000.0 + seconds if names[i] == name_ else 0.0


func head_name() -> String:
	return "friend_%d_head" % who


func _talking() -> bool:
	return Time.get_ticks_msec() / 1000.0 < _until[who]


func _look(what: String, cloth: bool) -> Material:
	var key := "%d %s %s" % [who, what, D19Detail.low()]
	if _stuff.has(key):
		return _stuff[key]
	var m: StandardMaterial3D
	if cloth:
		m = D27Real.cloth(what, "suit").duplicate()
		m.albedo_texture = D27Real.picture("friend_%d_suit_color" % who)
		var light := float((D27Real.v("friend_cloth") as Array)[who]) if what in ["wool", "satin"] else 1.0
		m.albedo_color = Color(light, light, light)
	else:
		m = D25Hero._material(what).duplicate()
		if what == "skin":
			m.albedo_texture = D27Real.picture("friend_%d_skin" % who)
			m.normal_texture = D27Real.picture("friend_%d_skin_normal" % who)
			m.roughness_texture = D27Real.picture("friend_%d_skin_rough" % who)
			m.albedo_color = (D27Real.v("friend_tints") as Array)[who]
		elif what == "hair":
			m.albedo_color = (D27Real.v("friend_hair") as Array)[who]
	_stuff[key] = D28Jacket.sew(m, what) if cloth else m
	return _stuff[key]
