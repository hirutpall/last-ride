class_name D5Rig
extends D4Rig
## The Draft 5 humanoid: the Draft 4 body (same Mixamo skeleton and
## animations) plus the NPC look (Draft 5 GDD "NPCs and bystanders"):
## ordinary clothes, realistic proportions (the Normal shape), no moustache,
## sandals. Hostile NPCs, allies and bystanders all use it.
##
##   var npc := D5Rig.new()
##   npc.setup_npc(2)        # look number 2 from [d5_npc_look]
##   npc.play("npc_scared")
##
## Player 1 and the drivers still use D4Rig (unchanged).

## The Draft 5 clips (imported with the Draft 4 ones): [name, what, who].
const CLIPS := [
	["taunt", "Player 1's taunt (plays once)", "Player 1"],
	["npc_taunt", "jeering, idle", "NPCs / bystanders"],
	["npc_scared", "scared, idle", "NPCs / bystanders"],
	["drag", "pulling a downed driver away (walking back)", "NPCs / bystanders"],
	["dragged", "lying, being pulled away", "Drivers"],
]

var npc := false
## Bends on top of the animation (D5Reach): leaning and reaching hands.
var reach: D5Reach
var _npc_skin := Color.WHITE
var _npc_feet := Color.WHITE


## Every clip, Draft 4's and Draft 5's, for showcases and checks.
static func all_clips() -> Array:
	return D4Animations.LIST + CLIPS


## Sets up an NPC in look number `look` (wraps round the lists in
## [d5_npc_look]: shirt, trousers and skin each cycle at their own pace, so
## neighbouring looks differ).
func setup_npc(look: int) -> void:
	var shirts: Array = Config.value("d5_npc_look", "shirt_colors")
	var trousers: Array = Config.value("d5_npc_look", "trouser_colors")
	var skins: Array = Config.value("d5_npc_look", "skin_colors")
	npc = true
	_npc_skin = skins[look % skins.size()]
	_npc_feet = Config.value("d5_npc_look", "sandal_color")
	setup(Look.PLAYER, shirts[look % shirts.size()], false, trousers[(look * 2 + 1) % trousers.size()])
	D27Cast.one(self, "npcs", look)  # Draft 27: a real body


func _build_body(look: Look, s: Dictionary, skin: Color, shirt: Color, trousers: Color, feet: Color, towel: bool) -> void:
	if npc:
		skin = _npc_skin
		feet = _npc_feet
	super._build_body(look, s, skin, shirt, trousers, feet, towel)


func setup(look: Look, shirt: Color, towel := false, trouser_color := Color(0, 0, 0, 0)) -> void:
	retime_clips()
	super.setup(look, shirt, towel, trouser_color)
	reach = D5Reach.new()
	reach.name = "Reach"
	skeleton.add_child(reach)  # after D4Pose, so it bends the final pose


func _process(delta: float) -> void:
	super._process(delta)
	# Clips keyed off the ground (the Mixamo "dragged" lies about 1 m up):
	# lower the body until its lowest box touches the floor.
	if anim and (Config.value("d5_drag", "floor_clips") as Array).has(anim.current_animation):
		_posture.position.y -= _lowest_point()


## Designer change: some Draft 5 clips play faster than Mixamo made them
## ([d5_retime]: clip -> [[from second, speed], ...], each speed holding until
## the next "from"). The taunt: faster overall, its get-up faster still.
## Done once, in memory, on the shared library (the file is unchanged).
static func retime_clips() -> void:
	var lib := D4Animations.library()
	var plan: Dictionary = Config.value("d5_retime", "clips")
	for clip: String in plan:
		var anim := lib.get_animation(clip)
		if anim == null or anim.has_meta("retimed"):
			continue
		var parts: Array = plan[clip]
		for t in anim.get_track_count():
			for k in anim.track_get_key_count(t):
				anim.track_set_key_time(t, k, _warp(anim.track_get_key_time(t, k), parts))
		anim.set_meta("retimed", anim.length)
		anim.length = _warp(anim.length, parts)
	fix_clips()


## Where clip second `t` lands after the speed-ups in `parts`.
static func _warp(t: float, parts: Array) -> float:
	var out := 0.0
	for i in parts.size():
		var from: float = parts[i][0]
		var speed: float = parts[i][1]
		var to: float = parts[i + 1][0] if i + 1 < parts.size() else INF
		if t <= from:
			break
		out += (minf(t, to) - from) / speed
	return out


## Draft 6: fixes to the three Draft 6 Mixamo clips ([d6_clips]), done once,
## in memory, on the shared library (the file is unchanged). Per clip, all
## in the clip's own (downloaded) seconds:
##  - lift: the hips' rise above the starting height is scaled (the shoulder
##    charge's 1 m leap becomes a low lunge);
##  - trim [start, end]: only that part is kept;
##  - speed [[from, speed], ...]: as [d5_retime];
##  - hit: when it lands (the stomp's foot down, the shoulder at the chest,
##    the hands on the chest), replacing the import tool's guess.
static func fix_clips() -> void:
	var lib := D4Animations.library()
	var lifts: Dictionary = Config.value("d6_clips", "lift")
	var trims: Dictionary = Config.value("d6_clips", "trim")
	var speeds: Dictionary = Config.value("d6_clips", "speed")
	var hits: Dictionary = Config.value("d6_clips", "hit")
	for clip: String in hits:
		var anim := lib.get_animation(clip)
		if anim == null or anim.has_meta("fixed"):
			continue
		anim.set_meta("fixed", anim.length)
		var parts: Array = speeds.get(clip, [[0.0, 1.0]])
		var span: Array = trims.get(clip, [0.0, anim.length])
		var start: float = span[0]
		var end: float = minf(span[1], anim.length)
		var lift: float = lifts.get(clip, 1.0)
		for t in anim.get_track_count():
			var hips := str(anim.track_get_path(t)).ends_with("mixamorig_Hips") \
					and anim.track_get_type(t) == Animation.TYPE_POSITION_3D
			var base := 0.0
			if hips and anim.track_get_key_count(t) > 0:
				base = (anim.track_get_key_value(t, 0) as Vector3).y
			# drop keys outside [start, end] (back to front, so indices hold)
			for k in range(anim.track_get_key_count(t) - 1, -1, -1):
				var at := anim.track_get_key_time(t, k)
				if at < start - 0.001 or at > end + 0.001:
					anim.track_remove_key(t, k)
			for k in anim.track_get_key_count(t):
				var at := anim.track_get_key_time(t, k)
				anim.track_set_key_time(t, k, _warp(at, parts) - _warp(start, parts))
				if hips and lift != 1.0:
					var v: Vector3 = anim.track_get_key_value(t, k)
					if v.y > base:
						v.y = base + (v.y - base) * lift
						anim.track_set_key_value(t, k, v)
		anim.length = _warp(end, parts) - _warp(start, parts)
		anim.set_meta("hit_time", _warp(float(hits[clip]), parts) - _warp(start, parts))
