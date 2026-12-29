extends "check.gd"
## Each kind of save is written and read back the same (in this test's own save folder).


func _go() -> void:
	var island: Script = load("res://scripts/draft24/d24_save.gd")
	var city: Script = load("res://scripts/draft29/d29_save.gd")
	var tokens: Script = load("res://scripts/draft22/d22_tokens.gd")
	var check: Script = load("res://scripts/draft28/d28_checkpoint.gd")
	var bad: PackedStringArray = []
	var yards := [2, 5]
	island.put("yards", yards)
	island.put("jet", "advanced")
	if island.value("yards", []) != yards or island.value("jet", "") != "advanced":
		bad.append("island")
	var place := Vector3(12.5, 0.25, -80.0)
	city.put({"at4": place, "yaw": 1.5})
	if city.value("at4", Vector3.ZERO) != place or city.value("yaw", 0.0) != 1.5:
		bad.append("Gauhati")
	tokens.add(700)
	if not tokens.spend(200) or tokens.total() != 500:
		bad.append("tokens")
	check.write("palace", {"step": 3, "at": place})
	if check.last() != {"id": "palace", "data": {"step": 3, "at": place}}:
		bad.append("checkpoint")
	done(bad.is_empty(), "island, Gauhati, tokens and checkpoint come back the same" if bad.is_empty() else "not the same again: " + ", ".join(bad))
