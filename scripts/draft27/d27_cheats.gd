class_name D27Cheats
extends Node
## Draft 27: codes for testing, typed in the pause menu (SETTINGS, CHEATS). The list with the words: [d27_cheats] codes
## (code -> what it does). `enabled = false` takes the page out (for the release). Nothing of it is saved except what the
## game itself saves (tokens, jetpacks, medkits). NOHURT, ENDLESS and RAGE go on until typed again or the game is closed.

static var going := {}       # "nohurt", "endless" -> true
static var me: D27Cheats


static func on() -> bool:
	return Config.has_value("d27_cheats", "enabled") and bool(Config.value("d27_cheats", "enabled"))


static func c(key: String) -> Variant:
	return Config.value("d27_cheats", key)


func _ready() -> void:
	me = self
	process_mode = Node.PROCESS_MODE_PAUSABLE


func _walk() -> D22Walk:
	var s := get_tree().current_scene
	return s.get("walk") as D22Walk if s and "walk" in s else null


func _player() -> D4Player:
	var s := get_tree().current_scene
	if s == null:
		return null
	for n in s.find_children("*", "", true, false):
		if n is D4Player:
			return n
	return null


## What to tell him.
func type(word: String) -> String:
	var code := word.strip_edges().to_upper().replace(" ", "")
	var what := str((c("codes") as Dictionary).get(code, [""])[0])
	if what == "":
		AudioCues.play("reply_timeout", 1.0)
		return str(c("wrong"))
	var said := _do(what)
	AudioCues.play("counter_success" if said == "" else "reply_timeout", 1.0)
	print("[D27Cheats] %s: %s %s (d27_cheats.gd type; [d27_cheats] codes)" % [code, what, said])
	return str((c("codes") as Dictionary)[code][1]) + (str(c("off") if what in ["nohurt", "endless"] and not going.has(what) else c("done"))) if said == "" else said


## "" = done, else why not.
func _do(what: String) -> String:
	var walk := _walk()
	var gun: D22Pistol = walk.gun if walk else null
	match what:
		"gun", "ammo":
			if gun == null:
				return str(c("no_gun_here"))
			if gun.bare():
				gun.gets(int(D22Pistol._f("magazine")))
			if what == "ammo":
				gun.loaded = int(D22Pistol._f("magazine"))
				gun.spare = int(c("ammo"))
		"empty":
			if gun == null or gun.bare():
				return str(c("no_gun_here"))
			gun.loaded = 0
			gun.spare = 0
		"nohurt", "endless":
			if not going.erase(what):
				going[what] = true
		"tokens":
			D22Tokens.add(int(c("tokens")))
			Meters.tokens.add(int(c("tokens")))
		"pack", "advanced":
			var has: Array = D24Jet.owned().duplicate()
			if not what in has:
				has.append(what)
				D24Save.put("jets", has)
			D24Save.put("jet", what)
			D24Jet.owned()
			var s := get_tree().current_scene
			var jet: D24Jet = s.get("jet") as D24Jet if s and "jet" in s else null
			if jet:
				jet.wear(what)
		"medkits":
			D24Save.put("medkits", int(D24Save.value("medkits", 0)) + int(c("medkits")))
			var here := get_tree().current_scene
			if here and "watch" in here and here.watch is D24Watch:
				(here.watch.sniper as D24Nurse).medkits = int(D24Save.value("medkits", 0))
		"heal":
			if walk:
				walk.health = 1.0
			var p := _player()
			if p:
				p.set_health(p.max_health)
		"rage":
			Meters.finish_first_shop()
			Meters.rage.set_value(100.0)
		"rebels":      # Draft 36: all four at once, and him to the ring of the finale
			var island := get_tree().current_scene as D24Scene
			if island == null or not island.ready_ or island.finale == null or walk.busy or walk.filmed or walk.flying or island.garage.driving or island.watch.shootout:
				return str(c("only_island"))
			island.quests.stop()
			var names: Array = []
			for r in island.quests.rebels:
				names.append(str(r.name))
				if not r in island.crew.mates:
					island.crew.join(r)
			D24Save.put("rebels", names)
			walk.put(island.finale.at, 0.0)
			island.crew.place_mates()
		"moves":
			D22First.knows("")
			for k: String in D22First.OFFERS:
				D22First.known.erase(k)
	return ""


var _who: D4Player
var _look := 0.0

func _process(delta: float) -> void:
	if going.is_empty():
		return
	var walk := _walk()
	if going.has("nohurt"):
		if walk:
			walk.health = 1.0
		_look -= delta
		if _look <= 0.0 and not is_instance_valid(_who):
			_look = 1.0
			_who = _player()
		if is_instance_valid(_who) and not _who.is_defeated():
			_who.set_health(_who.max_health)
	if going.has("endless") and walk and walk.gun and not walk.gun.bare():
		walk.gun.loaded = maxi(walk.gun.loaded, 2)
