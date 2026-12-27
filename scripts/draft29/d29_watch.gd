class_name D29Watch
extends D24Watch
## Draft 29: there is no Mafia in Gauhati. The vehicles and the people (D24Garage, D24People) ask a D24Watch for a few things: this one
## only knows Player 1 and who tells him something (D29Nurse).


func begin(w: D22Walk) -> void:
	walk = w
	palace = w.palace
	island = w.palace as D24Island
	blind = true
	sniper = D29Nurse.new()
	add_child(sniper)
	sniper.begin(self)


func _process(_delta: float) -> void:
	pass


func can_be_seen() -> bool:
	return false


class D29Nurse extends D24Nurse:
	## His health: it comes back by itself. He falls too deep or is hurt too much: dark, and he stands at the last quiet place.
	func _mind_health(delta: float) -> void:
		_since_hit += delta
		if _since_hit > 3.0 and not _down:
			walk.health = minf(walk.health + 0.12 * delta, 1.0)
		_hurt.modulate.a = maxf(move_toward(_hurt.modulate.a, 0.0, delta * 1.2), 0.6 * (1.0 - walk.health) if walk.health < 0.45 else 0.0)
		_bar.visible = false

	func _fall(_text := "") -> void:
		if _down:
			return
		_down = true
		var g: D24Garage = (watch as D24Watch).garage
		if g and g.driving:
			g.throw_out()
			await get_tree().physics_frame
			await get_tree().physics_frame
		walk.busy = true
		AudioCues.play("player_death")
		var l := CanvasLayer.new()
		l.layer = 60
		add_child(l)
		var dark := ColorRect.new()
		dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		dark.color = Color(0, 0, 0, 0)
		l.add_child(dark)
		var tw := create_tween()
		tw.tween_property(dark, "color:a", 1.0, 0.5)
		tw.tween_interval(0.4)
		await tw.finished
		walk.busy = false
		walk.put(watch.safe["at"], watch.safe["yaw"])
		walk.health = 1.0
		_down = false
		tw = create_tween()
		tw.tween_property(dark, "color:a", 0.0, 0.6)
		await tw.finished
		l.queue_free()
