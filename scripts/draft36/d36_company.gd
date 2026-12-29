class_name D36Company
extends D24Crew
## Draft 36: Arjun, Vikram, Sameer, Kiran and Ramanna come along through the port: they go on Player 1's trail and copy his moves a
## little later (D22Story, D22Mate), also the wire and the ladders. They take over the figures of the high-rise (D36Man).

func begin_here(w: D24Watch, who: Array) -> void:
	watch = w
	walk = w.walk
	w.story = self
	_was = walk.at
	for i in who.size():
		var man: D36Man = who[i]
		D19Street.sleep(man.rig, false)
		var m := D22Mate.new()
		m.story = self
		m.who = i
		m.name = man.name
		m.add_to_group(D28People.GROUP)
		add_child(m)
		m.position = man.position
		m.rig = man.rig
		man.rig.reparent(m, false)
		m.rig.transform = Transform3D(Basis(Vector3.UP, man.rotation.y), Vector3.ZERO)
		m.rig.play("idle")
		man.visible = false
		_join(m)
	new_trail()


func late(i: int) -> float:
	return float(Config.value("d36_sneak", "late")) * (i + 1)
