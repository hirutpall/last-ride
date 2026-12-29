class_name D24Rebel
extends D22Mate
## Draft 24: a rebel. Stands somewhere in the town until his side quest is done (D24Quests), then follows Player 1 as the
## friends did in the palace (D22Mate) with a pistol (D24Squad). Who: [d24_quests] rebels. Black, red and flames: D24Blaze.

var data := {}
var number_ := 0
var runner: D36Runner      # Draft 36: over the roofs


func step(delta: float) -> void:
	if follows and not scripted and D36Runner.on() and story.watch is D24Watch:
		if runner == null:
			runner = D36Runner.new(self)
		if runner.step(delta):
			return
	super(delta)


func dress(s: D22Story, i: int, d: Dictionary) -> void:
	story = s
	who = i % 4
	number_ = i
	data = d
	name = str(d["name"])
	var plain := d
	if D24Blaze.allowed():       # (the scarf and the mask come with it)
		plain = d.duplicate()
		plain["scarf"] = false
	rig = clothes(plain)
	add_child(rig)
	if D24Blaze.allowed():
		D24Blaze.wear(rig, i)
	give(rig)
	s.watch.palace.shape_light(rig)


static func give(r: D4Rig) -> void:
	D21Moves.give(r)
	D22Moves.give(r)
	D22Doings.give(r)
	D19Moves.give(r)
	D23Poses.give(r)


static func clothes(d: Dictionary) -> D4Rig:
	var r := D4Rig.new()
	r.setup(HumanoidRig.Look.PLAYER, d["shirt"], false, d["trousers"])
	D19Clothes.outfit(r, str(d.get("wears", "shirt")), {"shirt": d["shirt"], "trousers": d["trousers"], "belt": Color(0.12, 0.08, 0.05)})
	var skin := D18Shapes.material(d.get("skin", Color(0.4, 0.26, 0.17)), 0.8)
	var old: Color = Config.value("humanoid", "skin_color")
	for p: MeshInstance3D in r._pieces:
		var m := p.material_override as StandardMaterial3D
		if m and m.albedo_color.is_equal_approx(old):
			p.material_override = skin
	# The red scarf of the rebels, so that one knows them in the dark.
	if d.get("scarf", true):
		var red := D18Shapes.material(Color(0.62, 0.07, 0.05), 0.85, 0.0, 0.25)
		r._box(r.joints["head"], Vector3(0.24, 0.055, 0.26), r._rest("Head") + Vector3(0, 0.185, 0.0), red)
		r._box(r.joints["chest"], Vector3(0.27, 0.09, 0.25), r._rest("Neck") + Vector3(0, -0.02, 0.01), red)
	return r


## The town is open: where no way leads (over a gap he did not see) he comes after, out of sight.
func _cross(i: int) -> void:
	super(i)
	if _path.size() == 1 and position.distance_to(_path[0][1]) > 1.5 and not story.free_from(position, _path[0][1]):
		position = _path[0][1]
		_path = []
