class_name D24Nurse
extends D22Sniper
## Draft 24: Player 1's health on the island. D22Sniper without a sniper, a rifle and a parachute (the guards, the fights and
## the pistol ask for it): his wounds close by themselves only a little ([d24_health] heals_to), the rest is the medkits'.

var medkits := 0
signal used
var said := Callable()   # D24Map.say: seen while he drives too


func begin(w: D22Watch) -> void:
	watch = w
	walk = w.walk
	walk.fell.connect(_fall.bind("shot_text"))
	_make_screen()


static func _h(key: String) -> float:
	return float(Config.value("d24_health", key))


func on_top(_p: Vector3) -> bool:
	return false


func shine(_p: Vector3) -> float:
	return 0.0


func say(s: String) -> void:
	if said.is_valid():
		said.call(s)
	else:
		super(s)


func offer() -> String:
	return ""


func press() -> bool:
	return false


func _process(delta: float) -> void:
	if walk and walk.ui:
		_mind_health(delta)


func _mind_health(delta: float) -> void:
	_since_hit += delta
	if _since_hit > _h("after") and not _down and walk.health < _h("heals_to"):
		walk.health = minf(walk.health + _h("heal") * delta, _h("heals_to"))
	_hurt.modulate.a = maxf(move_toward(_hurt.modulate.a, 0.0, delta * 1.2), 0.75 * (1.0 - walk.health / _h("red")) if walk.health < _h("red") else 0.0)
	_bar.visible = false


## A medkit out of his pocket. false: he has none, or needs none.
func medkit() -> bool:
	if _down or walk.health >= 1.0:
		say(str(Config.value("d24_health", "well")))
		return false
	if medkits <= 0:
		say(str(Config.value("d24_health", "none")))
		return false
	medkits -= 1
	AudioCues.play("cloth_change", 1.1)
	AudioCues.play("counter_success", 1.4)
	var tw := create_tween()
	tw.tween_property(walk, "health", minf(walk.health + _h("medkit"), 1.0), 0.6)
	say(str(Config.value("d24_health", "used")) % medkits)
	used.emit()
	return true


func _fall(text := "lost_text") -> void:
	if _down:
		return
	var g: D24Garage = (watch as D24Watch).garage
	if g and g.driving:
		g.throw_out()
		await get_tree().physics_frame
		await get_tree().physics_frame   # (D22Walk comes to an end with the ride first)
		if _down:
			return
	var j: D24Jet = (watch as D24Watch).jet
	if j and j.on():
		j.throw_out()
		await get_tree().physics_frame
		await get_tree().physics_frame
		if _down:
			return
	super(text)
