class_name D22Env
extends Node
## Draft 22: environmental finishers. A guard with two bullets in his body gets a pink icon over his head; which one
## depends on where he is just then (`plan`):
##   "prone"   he lies behind something low: a leap, one foot on his head, crushed (`_stomp`)
##   "wall"    he is at a wall: the left hand smashes his head on it, a shot from under the chin (`_smash`);
##             in a passage with another wall across from him: one foot on that one, off it at him, a shot in the
##             head as he comes down (`_kick`, plan "leap")
##   "pillar"  the same on a pillar, sideways, the temple on the stone (`_smash`)
##   "vault"   he crouches behind something: over it, down behind him, a shot in the eye (`_vault`)
## Tap the icon (or KEY): Player 1 leaves his cover and runs there at full parkour speed, over crates and low walls near his way
## with a hand on them (`_run_up`, `_by_way`). So long the world, the guard too, is slowed (D17GameSpeed "d22_env"), he is not;
## at the guard that one alone goes on at `enemy_speed`. Then into that cover, or the nearest.
## Used by D22Pistol (`env`). Hints of the first time: D22First. Numbers: [d22_env].

signal over(kind: String)

const KEY := KEY_B
const PINK := Color(1.0, 0.24, 0.66)
const LEGS := {
	"fly": {"thigh": [Vector3(0.16, -0.75, -0.62), Vector3(0.16, 0.25, 0.95)], "shin": [Vector3(0.02, -0.5, -0.88), Vector3(0.0, -0.95, -0.3)]},
	"tuck": {"thigh": [Vector3(0.24, 0.05, 1.0), Vector3(0.18, 0.4, 0.9)], "shin": [Vector3(0.02, -0.8, -0.6), Vector3(0.0, -1, -0.1)]},
	"drive": {"thigh": [Vector3(0.26, 0.1, 0.95), Vector3(0.1, -0.85, 0.5)], "shin": [Vector3(0.02, -0.6, -0.8), Vector3(0.0, -1, 0.05)]},
	"stamp": {"thigh": [Vector3(0.24, -0.85, -0.4), Vector3(0.14, -0.6, 0.8)], "shin": [Vector3(0.04, -0.75, -0.65), Vector3(0.0, -1, -0.32)]},
}
const TUCKED := {"hip": 1.0, "thigh": [Vector3(0.3, -0.1, 1), Vector3(0.3, -0.3, 0.95)], "shin": [Vector3(0, -0.9, -0.5), Vector3(0, -0.95, -0.4)]}
const TOPS := {
	"wings": {"spine": Vector3(0, 1, 0.22), "chest": Vector3(0, 1, 0.3), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.75, 0.35, 0.55), Vector3(0.8, -0.1, -0.5)], "fore": [Vector3(0.3, 0.6, 0.7), Vector3(0.4, 0.5, 0.4)]},
	"high": {"spine": Vector3(0, 1, 0.1), "chest": Vector3(0, 1, 0.15), "neck": Vector3(0, 0.9, 0.45), "arm": [Vector3(0.9, 0.5, 0.1), Vector3(0.9, 0.4, -0.1)], "fore": [Vector3(0.4, 0.9, 0.3), Vector3(0.4, 0.9, 0.3)]},
	"press": {"spine": Vector3(0, 1, 0.4), "chest": Vector3(0, 1, 0.55), "neck": Vector3(0, 0.75, 0.7), "arm": [Vector3(0.8, -0.35, 0.35), Vector3(0.75, -0.4, -0.35)], "fore": [Vector3(0.4, -0.3, 0.85), Vector3(0.35, -0.5, 0.75)]},
	"look": {"spine": Vector3(0, 1, 0.28), "chest": Vector3(0, 1, 0.4), "neck": Vector3(0, 0.75, 0.7), "arm": [Vector3(0.45, -0.85, 0.25), Vector3(0.4, -0.9, 0.05)], "fore": [Vector3(0.05, -0.85, 0.5), Vector3(-0.05, -0.4, 0.9)]},
	"draw": {"spine": Vector3(0, 1, 0.0), "chest": Vector3(0, 1, -0.05), "neck": Vector3(0, 1, 0.2), "arm": [Vector3(0.2, -0.1, 0.9), Vector3(0.35, -0.85, -0.25)], "fore": [Vector3(0.0, 0.2, 1), Vector3(-0.1, 0.1, 1)]},
	"slam": {"spine": Vector3(0, 1, 0.38), "chest": Vector3(0, 1, 0.5), "neck": Vector3(0, 1, 0.0), "arm": [Vector3(0.05, 0.1, 1), Vector3(0.4, -0.85, -0.2)], "fore": [Vector3(0.0, 0.1, 1), Vector3(-0.1, 0.0, 1)]},
	"under": {"spine": Vector3(0, 1, 0.16), "chest": Vector3(0, 1, 0.22), "neck": Vector3(0, 1, 0.05), "arm": [Vector3(0.1, 0.0, 1), Vector3(0.2, -0.75, 0.6)], "fore": [Vector3(0.0, 0.15, 1), Vector3(-0.15, 0.7, 0.8)]},
	# The guard.
	"v_held": {"spine": Vector3(0, 1, 0.1), "chest": Vector3(0, 1, 0.15), "neck": Vector3(0, 1, -0.1), "arm": [Vector3(0.75, -0.2, 0.55), Vector3(0.7, -0.3, 0.55)], "fore": [Vector3(-0.1, 0.75, 0.65), Vector3(0.0, 0.7, 0.7)]},
	"v_pin": {"spine": Vector3(0, 1, -0.12), "chest": Vector3(0, 1, -0.16), "neck": Vector3(0, 1, -0.12), "arm": [Vector3(0.9, -0.35, 0.05), Vector3(0.9, -0.45, 0.05)], "fore": [Vector3(0.5, 0.7, 0.35), Vector3(0.6, 0.45, 0.4)]},
	"v_pop": {"spine": Vector3(0, 1, -0.14), "chest": Vector3(0, 1, -0.2), "neck": Vector3(0, 1, -0.6), "arm": [Vector3(0.8, -0.6, 0.0), Vector3(0.8, -0.65, 0.0)], "fore": [Vector3(0.5, -0.5, 0.3), Vector3(0.5, -0.6, 0.2)]},
	"v_side": {"spine": Vector3(0.26, 1, 0.02), "chest": Vector3(0.5, 1, 0.02), "neck": Vector3(1.05, 1, 0.0), "arm": [Vector3(0.3, -0.95, 0.3), Vector3(0.95, -0.3, 0.2)], "fore": [Vector3(0.1, 0.1, 0.95), Vector3(0.5, 0.6, 0.5)]},
	"v_side_pop": {"spine": Vector3(0.18, 1, -0.04), "chest": Vector3(0.3, 1, -0.08), "neck": Vector3(0.7, 1, -0.45), "arm": [Vector3(0.3, -1, 0.1), Vector3(0.8, -0.65, 0.0)], "fore": [Vector3(0.1, -0.7, 0.5), Vector3(0.5, -0.6, 0.2)]},
	"v_limp": {"spine": Vector3(0, 1, -0.02), "chest": Vector3(0, 1, 0.1), "neck": Vector3(0.15, 0.9, 0.6), "arm": [Vector3(0.4, -1, 0.1), Vector3(0.45, -1, 0.05)], "fore": [Vector3(0.1, -1, 0.2), Vector3(0.15, -1, 0.2)]},
	"v_sit": {"spine": Vector3(0, 1, -0.3), "chest": Vector3(0, 1, -0.15), "neck": Vector3(0.45, 0.8, 0.6), "arm": [Vector3(0.5, -1, 0.1), Vector3(0.55, -1, 0.0)], "fore": [Vector3(0.25, -0.75, 0.6), Vector3(0.35, -0.8, 0.45)]},
	"v_up": {"spine": Vector3(0, 1, -0.22), "chest": Vector3(0, 1, -0.1), "neck": Vector3(0, 1, 0.0), "arm": [Vector3(0.6, -0.55, 0.6), Vector3(0.7, -0.6, 0.45)], "fore": [Vector3(0.1, 0.9, 0.5), Vector3(0.2, 0.7, 0.7)]},
	"v_up_shot": {"spine": Vector3(0, 1, -0.32), "chest": Vector3(0, 1, -0.3), "neck": Vector3(-0.2, 1, -0.8), "arm": [Vector3(0.8, -0.5, 0.3), Vector3(0.85, -0.5, 0.2)], "fore": [Vector3(0.4, 0.4, 0.6), Vector3(0.5, 0.2, 0.6)]},
	"v_prone": {"spine": Vector3(0, 1, -0.22), "chest": Vector3(0, 1, -0.5), "neck": Vector3(0, 1, -0.62), "arm": [Vector3(0.12, 0.72, 0.7), Vector3(0.05, 0.75, 0.66)], "fore": [Vector3(-0.42, 1, -0.05), Vector3(-0.04, 1, 0.0)]},
	"v_flat": {"spine": Vector3(0, 1, 0.0), "chest": Vector3(0, 1, 0.05), "neck": Vector3(0, 1, 0.2), "arm": [Vector3(1, 0.5, 0.0), Vector3(1, 0.3, 0.0)], "fore": [Vector3(0.3, 1, 0.0), Vector3(0.5, 1, 0.0)]},
	"v_jerk": {"spine": Vector3(0, 1, -0.12), "chest": Vector3(0, 1, -0.02), "neck": Vector3(0, 1, 0.22), "arm": [Vector3(1, 0.6, -0.15), Vector3(1, 0.4, -0.15)], "fore": [Vector3(0.2, 1, -0.3), Vector3(0.4, 1, -0.3)]},
}
const PRONE_JERK := {"hip": 0.18, "toes": true, "thigh": [Vector3(0.3, -1, -0.2), Vector3(0.36, -1, -0.12)], "shin": [Vector3(0.1, -0.7, -0.7), Vector3(0.1, -0.85, -0.45)]}
const CLIPS := {
	"stomp": [[0.0, "wings", "deep", [10, 0, 0]], [0.12, "wings", "fly", [10, -8, 0]], [0.34, "high", "tuck", [-2, 0, 0]], [0.54, "press", "drive", [4, 6, 0]], [0.64, "press", "stamp", [6, 6, 0]], [0.76, "press", "stamp", [12, 6, 0]], [1.05, "look", "stamp", [6, 0, 0]], [1.35, "look", "stamp", [4, 0, 0]]],
	"smash": [[0.0, "draw", "step", [6, -14, 0]], [0.18, "draw", "wide", [0, -18, 0]], [0.32, "slam", "deep", [12, 16, 0]], [0.42, "slam", "deep", [12, 16, 0]], [0.66, "under", "step", [4, 2, 0]], [0.92, "under", "step", [4, 0, 0]], [0.98, "under", "step", [-1, -2, 0]], [1.3, "under", "step", [2, 0, 0]], [1.6, "look", "soft", [2, 0, 0]]],
	"whirl": [[0.0, "look", "duck", [8, 0, 0]], [0.16, "look", "duck", [6, 0, 0]], [0.34, "face", "deep", [8, -8, 0]], [0.62, "face", "step", [8, -6, 0]], [0.68, "face", "step", [2, -6, 0]], [0.95, "face", "step", [6, -6, 0]], [1.2, "look", "soft", [2, 0, 0]]],
	# Off the other wall: the knees up, both arms at the gun, down low.
	"kick": [[0.0, "face", "tucked", [4, 0, 0]], [0.12, "face", "drive", [6, 0, 0]], [0.24, "face", "duck", [10, 0, 0]], [0.4, "face", "duck", [8, 0, 0]], [0.62, "face", "deep", [6, 0, 0]], [1.05, "look", "soft", [2, 0, 0]]],
	"v_held": [[0.0, "v_held", "wide", [4, 0, 0]], [0.12, "v_held", "wide", [10, 0, 0]], [0.6, "v_held", "wide", [8, 0, 0]]],
	"v_pin": [[0.0, "v_held", "wide", [6, 0, 0]], [0.07, "v_pin", "soft", [-4, 0, 0]], [0.16, "v_pin", "soft", [2, 0, 0]], [0.3, "v_pin", "soft", [-2, 0, 0]], [1.4, "v_pin", "soft", [-2, 2, 0]]],
	"v_side": [[0.0, "v_held", "wide", [6, 0, 0]], [0.07, "v_side", "soft", [0, 0, -4]], [0.16, "v_side", "soft", [2, 0, 0]], [0.3, "v_side", "soft", [0, 0, -3]], [1.4, "v_side", "soft", [0, 2, -3]]],
	# Down along the wall until he sits at it.
	"v_slide": [[0.0, "v_pin", "soft", [-2, 0, 0]], [0.06, "v_pop", "soft", [-3, 0, 0]], [0.2, "v_limp", "weak", [-6, 0, 0]], [0.5, "v_sit", "floor", [-4, 0, 2]], [0.6, "v_sit", "floor", [0, 0, 4]], [0.75, "v_sit", "floor", [-3, 0, 5]], [1.1, "v_sit", "floor", [-3, 0, 5]]],
	"v_side_die": [[0.0, "v_side", "soft", [0, 0, -3]], [0.06, "v_side_pop", "soft", [-6, 0, -3]], [0.3, "v_land", "weak", [-50, 6, 2]], [0.5, "v_land", "flat", [-86, 8, 0]], [0.6, "asleep", "flat", [-84, 8, 0]], [0.72, "asleep", "flat", [-90, 8, 0]], [1.0, "asleep", "flat", [-90, 8, 0]]],
	"v_up": [[0.0, "v_up", "floor", [0, 0, 0]], [0.5, "v_up", "floor", [-3, 3, 0]], [1.0, "v_up", "floor", [0, 0, 0]]],
	"v_eye": [[0.0, "v_up", "floor", [0, 0, 0]], [0.06, "v_up_shot", "floor", [-8, 0, 0]], [0.3, "v_up_shot", "floor", [-4, 0, 3]], [0.55, "v_sit", "floor", [0, 0, 5]], [0.7, "v_sit", "floor", [-3, 0, 7]], [1.1, "v_sit", "floor", [-3, 0, 7]]],
	"v_crush": [[0.0, "v_prone", "prone", [90, 0, 0]], [0.05, "v_flat", "prone", [92, 0, 0]], [0.16, "v_jerk", "jerk", [90, 0, 0]], [0.36, "v_flat", "prone", [90, 3, 0]], [0.5, "v_flat", "prone", [90, 3, 0]], [1.0, "v_flat", "prone", [90, 3, 0]]],
}
const LONG := {"stomp": 1.3, "smash": 1.75, "vault": 1.95, "kick": 1.85}   # seconds of the move itself
const LEAP := 0.64          # seconds in the air before the foot is on the head
const HEAD_MID := Vector3(0, 0.1, 0)  # places on the head bone (y up, z ahead)
const EYE := Vector3(0.05, 0.13, 0.108)

static var _lib: AnimationLibrary

var pistol: D22Pistol
var watch: D22Watch
var walk: D22Walk
var on := false
var plans := {}           # D22Sentry -> what could be done with him just now ({} = nothing)
var kills := 0
var scooping := {}        # the bullets he bursts to (fetch)
var last_reach := -1.0   # tests: his hand from them when he takes them (m)
var near := false         # he is at the man
var _view: Control
var _turn := 0
var _wait := 0.0
var _spots := {}          # D22Sentry -> where his icon is on the screen


static func _f(key: String) -> float:
	return float(Config.value("d22_env", key))


static func allowed() -> bool:
	return Config.has_value("d22_env", "enabled") and bool(Config.value("d22_env", "enabled"))


static func give(rig: D4Rig) -> void:
	if _lib == null:
		_lib = AnimationLibrary.new()
		for k: String in CLIPS:
			var keys := []
			for e: Array in CLIPS[k]:
				var pose := ((TOPS[e[1]] if TOPS.has(e[1]) else D22Rush.TOPS[e[1]]) as Dictionary).duplicate()
				var l: String = e[2]
				pose.merge(LEGS[l] if LEGS.has(l) else PRONE_JERK if l == "jerk" else TUCKED if l == "tucked" else D22Moves.LEGS[l] if l in ["floor", "prone"] else D22Rush.LEGS[l] if D22Rush.LEGS.has(l) else D20Capture.LEGS[l])
				var named := "env_%s_%s" % [e[1], l]
				D19Moves.extra[named] = pose
				keys.append([e[0], named, e[3]])
			_lib.add_animation(k, D19Moves._clip(rig, keys, k == "v_up"))
	D4Animations.more["env"] = _lib
	if not rig.anim.has_animation_library("env"):
		rig.anim.add_animation_library("env", _lib)


## His head as it was (he starts anew).
static func whole(rig: D4Rig) -> void:
	if rig and rig.has_meta("crushed"):
		rig.remove_meta("crushed")
		rig.skeleton.set_bone_pose_scale(rig.skeleton.find_bone(D4Rig.B + "Head"), Vector3.ONE)


func begin(p: D22Pistol) -> void:
	pistol = p
	watch = p.watch
	walk = p.walk
	D22Rush.give(walk.rig)
	give(walk.rig)
	_view = Control.new()
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.draw.connect(_draw)
	walk.ui.add_child(_view)


func _exit_tree() -> void:
	D17GameSpeed.clear("d22_env")


# --- who, and how -------------------------------------------------------------------------------------------------------

func ready() -> bool:
	return allowed() and not on and scooping.is_empty() and pistol.has and not pistol.thrown and pistol.lesson == null and not (pistol.rush and (pistol.rush.on or pistol.rush.solo)) and not (walk.busy and not pistol.aiming) and not walk.scoped and not walk.flying and walk.ui.visible and watch.arena == null and not (pistol.shield and pistol.shield.guard) and (walk.cover.on or walk.body.is_on_floor())


func _tagged(g: D22Sentry) -> bool:
	return is_instance_valid(g) and g.alive() and not g.held and g.rig != null and g.shown and g.hits >= int(_f("after_hits_soon")) and g.hits < 90 and not g is D22SniperMan


func _process(delta: float) -> void:
	if walk == null or walk.ui == null:
		return
	_wait -= delta / maxf(Engine.time_scale, 0.05)
	if _wait <= 0.0 and not on:
		_wait = 0.1
		var list := watch.guards.filter(_tagged)
		for g: Variant in plans.keys():
			if not g in list:
				plans.erase(g)
		if not list.is_empty() and ready():  # (one of them each time: a plan costs some rays and a way)
			_turn += 1
			var g: D22Sentry = list[_turn % list.size()]
			var p := plan(g)
			# (while its hint is up the icon does not blink away)
			if not p.is_empty() or not (watch.first and watch.first.now != "" and (plans.get(g, {}) as Dictionary).get("kind", "-") == watch.first.now and (plans[g]["base"] as Vector3).distance_to(g.position) < 1.2):
				plans[g] = p
	_spots.clear()
	if ready() and walk.cam.current:
		for g: Variant in plans:
			if is_instance_valid(g) and not (plans[g] as Dictionary).is_empty() and _tagged(g):
				var p := D22Pistol.head(g) + Vector3.UP * _f("over_head")
				if not walk.cam.is_position_behind(p):
					var s := walk.cam.unproject_position(watch.to_global(p))
					var edge := _f("icon_px") * 1.4
					_spots[g] = Vector2(clampf(s.x, edge, _view.size.x - edge), clampf(s.y, edge + 60.0, _view.size.y - edge))
	_view.queue_redraw()


## {kind, base (his feet at the thing), n (from it to him), ...} or {}.
func plan(g: D22Sentry) -> Dictionary:
	var to := g.position - walk.at
	if to.length() > _f("far"):
		return {}
	var out := {}
	if g.lying():
		out = _plan_prone(g)
	else:
		var c := _thing_at(g)
		if c.is_empty():
			return {}
		if c["high"] < 1.38:
			out = _plan_vault(g, c)
		else:
			out = _plan_pillar(g, c)
			if out.is_empty():
				out = _plan_wall(g, c)
	if out.is_empty() or g.hits < int(_f("after_hits")) and out["kind"] not in ["wall", "prone"]:
		return {}
	var w := watch.way(walk.level(), walk.at, g.level, out["from"])
	var long := walk.at.distance_to(out["from"])
	if w.is_empty() and long > 1.5 or not w.is_empty() and maxf(D22Routes.length(w), long) > _f("far") * 1.6:
		return {}
	return out


## What he is at: his cover, else the nearest thing within reach.
func _thing_at(g: D22Sentry) -> Dictionary:
	if watch.shootout:
		for m: D22Shootout.Man in watch.shootout.men:
			if m.g == g and m.spot.has("normal") and g.position.distance_to(m.spot["at"]) < 1.3:
				return {"base": m.spot["at"], "n": m.spot["normal"], "high": m.spot["high"]}
	var best := {}
	var least := _f("thing_near")
	for i in 16:
		var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 16.0)
		var h := watch.ray(g.position + Vector3.UP * 0.6, g.position + Vector3.UP * 0.6 + d * least)
		if h.is_empty() or absf(h["normal"].y) > 0.2:
			continue
		var n: Vector3 = (h["normal"] * Vector3(1, 0, 1)).normalized()
		if n.dot(-d) < 0.8:
			continue
		least = Vector2(h["position"].x - g.position.x, h["position"].z - g.position.z).length()
		var base: Vector3 = h["position"] + n * 0.3
		base.y = g.position.y
		best = {"base": base, "n": n}
	if best.is_empty():
		return {}
	best["high"] = 1.7
	for i in 9:
		if _free(best["base"], best["base"] - best["n"] * 0.8, 0.7 + i * 0.1):
			best["high"] = 0.66 + i * 0.1
			break
	return best


func _free(a: Vector3, b: Vector3, y: float) -> bool:
	return watch.ray(a + Vector3.UP * y, b + Vector3.UP * y).is_empty()


## Somebody can stand there and get there from `near_` in a straight line.
func _stands(p: Vector3, near_: Vector3) -> bool:
	return walk._fits(p) and walk._floor(p, 0.3, 0.3) > -INF and _free(near_, p, 0.4) and _free(near_, p, 1.3)


func _plan_wall(g: D22Sentry, c: Dictionary) -> Dictionary:
	var n: Vector3 = c["n"]
	var base: Vector3 = c["base"]
	var r := n.cross(Vector3.UP)
	for y: float in [0.5, 1.3, 1.62]:  # there must be wall behind his head
		if _free(base, base - n * 0.6, y):
			for s: float in [0.35, -0.35, 0.6, -0.6]:
				if [0.5, 1.3, 1.62].all(func(h: float) -> bool: return not _free(base + r * s, base + r * s - n * 0.6, h)) and _free(base, base + r * s, 0.9):
					base += r * s
					break
			break
	if _free(base, base - n * 0.6, 1.62) or _free(base, base - n * 0.6, 1.0):
		return {}
	var k := _across(base, n)
	if not k.is_empty():
		return k
	for a: float in [0.0, 30.0, -30.0, 55.0, -55.0]:
		var p := base + n.rotated(Vector3.UP, deg_to_rad(a)) * maxf(1.5, (g.position - base).dot(n) + 0.7)
		if _stands(p, base + n * 0.05):
			return {"kind": "wall", "base": base, "n": n, "way": -n, "from": p}
	return {}


## A wall across from him: from where he runs along the passage, his foot on that wall, where he lands.
func _across(base: Vector3, n: Vector3) -> Dictionary:
	if _f("hall_wide") <= 0.0:
		return {}
	var h := watch.ray(base + Vector3.UP * 1.3, base + Vector3.UP * 1.3 + n * _f("hall_wide"))
	if h.is_empty() or (h["normal"] as Vector3).dot(-n) < 0.95:
		return {}
	var wide := (h["position"] as Vector3 - base).dot(n)   # from him to that wall
	if wide < 1.5:
		return {}
	var r := n.cross(Vector3.UP)
	var first := 1.0 if (walk.at - base).dot(r) > 0.0 else -1.0
	for s: float in [first, -first]:
		for along: float in [1.6, 1.2]:
			var foot := base + r * s * along + n * (wide - 0.36) + Vector3.UP
			var ok := true
			for y: float in [-0.5, 0.1, 0.5]:
				ok = ok and not watch.ray(foot + Vector3.UP * y, foot + Vector3.UP * y + n * 0.6).is_empty()
			if not ok:
				continue
			var to := base + r * s * 0.45 + n * minf(1.05, wide - 0.45)
			if not _stands(to, base + n * 0.05) or not watch.ray(foot + Vector3.UP * 0.4, to + Vector3.UP * 1.2).is_empty() or not watch.ray(foot - Vector3.UP * 0.5, to + Vector3.UP * 0.5).is_empty():
				continue
			for far: float in [2.4, 1.7]:
				var from := base + r * s * (along + far) + n * clampf(wide * 0.5, 0.2, wide - 0.4)
				if _stands(from, to) and watch.ray(from + Vector3.UP * 1.0, foot).is_empty():
					return {"kind": "wall", "leap": true, "base": base, "n": n, "way": -n, "from": from, "foot": foot, "to": to, "along": -r * s}
	return {}


## Narrow and tall, both ends near. He may be taken to any side of it: he stands with his left shoulder at it.
func _plan_pillar(g: D22Sentry, c: Dictionary) -> Dictionary:
	var n: Vector3 = c["n"]
	var base: Vector3 = c["base"]
	var r := n.cross(Vector3.UP)
	var ends: Array[float] = []
	for s: float in [1.0, -1.0]:
		for i in range(0, 14):
			if _free(base + r * s * i * 0.1, base + r * s * i * 0.1 - n * 0.55, 1.5):
				ends.append(i * 0.1 * s)
				break
	if ends.size() < 2 or ends[0] - ends[1] > _f("pillar_wide"):
		return {}
	var wide: float = ends[0] - ends[1]
	var mid := base + r * (ends[0] + ends[1]) / 2.0
	for turn: int in [0, 1, 3]:
		var m := n.rotated(Vector3.UP, turn * PI / 2.0)
		var at := mid
		if turn != 0:  # round to its side
			var h := watch.ray(mid - n * (0.3 + wide * 0.5) + m * 1.6 + Vector3.UP * 1.5, mid - n * (0.3 + wide * 0.5) + Vector3.UP * 1.5)
			if h.is_empty():
				continue
			at = h["position"] + m * 0.3
			at.y = base.y
			if not _free(g.position, at, 0.9):
				continue
		var way := m.cross(Vector3.UP)  # (then the pillar is at Player 1's right hand)
		var p := at - way * 1.5 + m * 0.12
		if _stands(p, at + m * 0.1) and walk._fits(at + m * 0.06) and not _free(at, at - m * 0.6, 1.62):
			return {"kind": "pillar", "base": at, "n": m, "way": way, "from": p}
	return {}


## Over the thing from its other side.
func _plan_vault(g: D22Sentry, c: Dictionary) -> Dictionary:
	var n: Vector3 = c["n"]
	var base: Vector3 = c["base"]
	var high: float = c["high"]
	var r := n.cross(Vector3.UP)
	for side: float in ([0.65, -0.65, 0.4, -0.4] if (walk.at - base).dot(r) > 0.0 else [-0.65, 0.65, -0.4, 0.4]):
		var b := base + r * side
		if _free(b, b - n * 0.7, high - 0.25) or not _free(base, b, 0.4) or not _free(b, b - n * 0.7, high + 0.12):
			continue  # (nothing to go over there)
		var thick := 0.0
		for i in range(4, 26):
			var y := walk._floor(b - n * i * 0.1, high + 0.3, 0.4)
			if y > -INF and y < base.y + 0.2:
				thick = i * 0.1 - 0.3
				break
		if thick <= 0.0 or thick > _f("vault_thick"):
			continue
		var from := b - n * (0.3 + thick + 1.2)
		var y0 := walk._floor(from, 0.5, 0.5)
		if y0 == -INF or not walk._fits(Vector3(from.x, y0, from.z)):
			continue
		from.y = y0
		if watch.ray(from + Vector3.UP * (high + 0.25), b + n * 0.5 + Vector3.UP * (high + 0.25)).is_empty() and watch.ray(from + Vector3.UP * (high + 0.9), b + n * 0.5 + Vector3.UP * (high + 0.9)).is_empty():
			for far: float in [1.2, 1.05, 0.9]:
				var to := base + n * far + r * side * 0.95
				if _stands(to, b + n * 0.05):
					return {"kind": "vault", "base": base, "n": n, "way": n, "from": from, "to": to, "high": high, "thick": thick, "side": side}
	return {}


## A leap at his head, from where Player 1 comes, else from another side.
func _plan_prone(g: D22Sentry) -> Dictionary:
	var h := D22Pistol.head(g)
	var foot := Vector3(h.x, g.position.y, h.z)
	var to := (foot - walk.at) * Vector3(1, 0, 1)
	to = to.normalized() if to.length() > 0.1 else -g.ahead()
	for far: float in [3.4, 2.7]:
		for a: float in [0.0, 25.0, -25.0, 50.0, -50.0, 80.0, -80.0, 110.0, -110.0]:
			var d := to.rotated(Vector3.UP, deg_to_rad(a))
			if d.dot(g.ahead()) > 0.75:  # (not along over his back)
				continue
			var from := foot - d * far
			var y := walk._floor(from, 0.4, 0.4)
			if y == -INF:
				continue
			from.y = y
			if not walk._fits(from):
				continue
			var clear := true
			var was := from + Vector3.UP * 0.45
			for i in range(1, 8):
				var q := _bow(from, foot + Vector3.UP * 0.2, i / 8.0) + Vector3.UP * 0.45
				if not watch.ray(was, q).is_empty() or not watch.ray(was + Vector3.UP * 0.9, q + Vector3.UP * 0.9).is_empty():
					clear = false
					break
				was = q
			if clear:
				return {"kind": "prone", "base": foot, "n": -d, "way": d, "from": from}
	return {}


static func _bow(a: Vector3, b: Vector3, k: float) -> Vector3:
	return a.lerp(b, k) + Vector3.UP * _f("leap_high") * 4.0 * k * (1.0 - k)


## Draft 27: the bullet takes his legs away: he lies on his belly for a while (D22Pistol.strike).
func falls_flat(g: D22Sentry) -> bool:
	if not allowed() or on or g.lying() or g is D22SniperMan or g.hits < int(_f("flat_after")) or D22Shootout.covered(g) or watch.first and watch.first.now != "" or randf() >= _f("flat_chance"):
		return false
	for i in 4:  # (room for all of him)
		if not watch.ray(g.position + Vector3.UP * 0.4, g.position + Vector3.UP * 0.4 + g.ahead().rotated(Vector3.UP, i * PI / 2.0) * (1.1 if i % 2 == 0 else 0.4)).is_empty():
			return false
	g._way.clear()
	g.stun = _f("flat_seconds")
	g.rig.play("pal/prone_low", 1.0, 0.0)
	AudioCues.play("knockdown", 0.8)
	print("[D22Env] %s falls on his belly (d22_env.gd falls_flat; [d22_env] flat_*)" % g.name)
	return true


# --- the icons ---------------------------------------------------------------------------------------------------------------

## The guard whose icon was tapped there (null = none).
func under(p: Vector2) -> D22Sentry:
	var best: D22Sentry = null
	var least := _f("icon_px") * _f("icon_finger")
	for g: Variant in _spots:
		var d: float = (_spots[g] as Vector2).distance_to(p)
		if d < least and is_instance_valid(g):
			least = d
			best = g
	return best


## A finger or a click on an icon: it was for us.
func tapped(p: Vector2) -> bool:
	var g := under(p)
	if g == null or not ready():
		return false
	start(g)
	return true


## The icon nearest to the middle of the picture.
func first_one(kind := "") -> D22Sentry:
	var best: D22Sentry = null
	var least := INF
	for g: Variant in _spots:
		if is_instance_valid(g) and (kind == "" or plans[g]["kind"] == kind):
			var d: float = (_spots[g] as Vector2).distance_to(_view.size / 2.0)
			if d < least:
				least = d
				best = g
	return best


func _unhandled_key_input(event: InputEvent) -> void:
	if walk and walk.keyboard and event.pressed and not event.echo and (event as InputEventKey).physical_keycode == KEY:
		var g := first_one()
		if g and ready():
			start(g)
			get_viewport().set_input_as_handled()


func _draw() -> void:
	var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.001 * TAU * _f("flashes"))
	var mine := first_one()
	for g: Variant in _spots:
		var s: Vector2 = _spots[g]
		var r := _f("icon_px") * (0.94 + 0.1 * beat)
		_view.draw_circle(s, r + 9.0 + 7.0 * beat, Color(PINK, 0.12 + 0.2 * beat))
		_view.draw_circle(s, r + 3.0, Color(0.1, 0.0, 0.05, 0.75))
		_view.draw_circle(s, r, PINK.lerp(Color(1.0, 0.62, 0.86), beat * 0.6))
		_view.draw_arc(s, r + 1.5, 0, TAU, 40, Color.WHITE, 3.0, true)
		_picture(str(plans[g]["kind"]), s, r * 0.62)
		if g == mine and walk.keyboard and not DisplayServer.is_touchscreen_available():
			var k := s + Vector2(r * 0.8, -r * 0.8)
			_view.draw_circle(k, 14.0, Color(0.08, 0.0, 0.05, 0.95))
			_view.draw_string(ThemeDB.fallback_font, k + Vector2(-6.5, 7.0), OS.get_keycode_string(KEY), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)


## Small white drawings, u = half their size.
func _picture(kind: String, s: Vector2, u: float) -> void:
	var w := Color.WHITE
	var v := _view
	var line := maxf(u * 0.16, 2.0)
	var hit := func(p: Vector2, turn: float) -> void:
		for a: float in [-0.7, 0.0, 0.7]:
			var d := Vector2.RIGHT.rotated(turn + a)
			v.draw_line(p + d * u * 0.42, p + d * u * 0.72, w, line, true)
	match kind:
		"prone":  # a boot over a head on the floor
			v.draw_line(s + Vector2(-1.0, 0.95) * u, s + Vector2(1.0, 0.95) * u, w, line, true)
			v.draw_circle(s + Vector2(0.1, 0.58) * u, u * 0.3, w)
			v.draw_colored_polygon(PackedVector2Array([s + Vector2(-0.5, -1.0) * u, s + Vector2(0.0, -1.0) * u, s + Vector2(0.05, -0.35) * u, s + Vector2(0.7, -0.12) * u, s + Vector2(0.7, 0.12) * u, s + Vector2(-0.5, 0.12) * u]), w)
		"wall":  # a head on a wall
			v.draw_rect(Rect2(s + Vector2(0.55, -1.0) * u, Vector2(0.35, 2.0) * u), w)
			v.draw_circle(s + Vector2(0.12, -0.3) * u, u * 0.36, w)
			v.draw_line(s + Vector2(0.05, 0.1) * u, s + Vector2(-0.1, 0.95) * u, w, line * 2.0, true)
			hit.call(s + Vector2(0.1, -0.35) * u, PI)
		"pillar":  # a head at a column
			v.draw_rect(Rect2(s + Vector2(0.05, -0.75) * u, Vector2(0.5, 1.5) * u), w)
			v.draw_rect(Rect2(s + Vector2(-0.12, -1.0) * u, Vector2(0.84, 0.2) * u), w)
			v.draw_rect(Rect2(s + Vector2(-0.12, 0.8) * u, Vector2(0.84, 0.2) * u), w)
			v.draw_circle(s + Vector2(-0.38, -0.2) * u, u * 0.33, w)
			hit.call(s + Vector2(-0.4, -0.2) * u, PI)
		_:  # over a box
			v.draw_rect(Rect2(s + Vector2(-0.35, 0.1) * u, Vector2(0.7, 0.85) * u), w)
			v.draw_arc(s + Vector2(0, 0.3) * u, u * 0.95, PI * 1.05, PI * 1.85, 20, w, line * 1.2, true)
			var e := s + Vector2(0, 0.3) * u + Vector2.RIGHT.rotated(PI * 1.88) * u * 0.95
			v.draw_colored_polygon(PackedVector2Array([e + Vector2(-0.34, -0.12) * u, e + Vector2(0.24, -0.22) * u, e + Vector2(0.12, 0.38) * u]), w)


# --- the whole thing ------------------------------------------------------------------------------------------------------

func _stopped() -> bool:
	return not is_inside_tree() or watch.sniper._down


## Seconds as Player 1 feels them: he is not slowed.
func _real() -> float:
	return minf(get_process_delta_time() / maxf(Engine.time_scale, 0.02), 0.05)


func _quick() -> float:
	return 1.0 / maxf(Engine.time_scale, 0.02)


func _me(clip: String, speed := 1.0, from := -1.0) -> void:
	walk.rig.anim.speed_scale = _quick()
	walk.rig.play(clip, speed, from)


func _he(g: D22Sentry, clip: String, speed := 1.0, from := 0.0) -> void:
	g.rig.anim.speed_scale = _quick() * _f("enemy_speed")
	g.rig.play(clip, speed, from)


func start(g: D22Sentry) -> void:
	var p := plan(g)
	if p.is_empty() and plans.has(g) and not (plans[g] as Dictionary).is_empty() and (plans[g]["base"] as Vector3).distance_to(g.position) < 1.2:
		p = plans[g]
	if p.is_empty() or not ready():
		return
	on = true
	near = false
	var kind: String = p["kind"]
	print("[D22Env] %s at %s from %.1f m (d22_env.gd start; [d22_env])" % [kind, g.name, walk.at.distance_to(g.position)])
	if watch.first:
		watch.first.done(kind)
	pistol._unlock()
	if pistol.aiming:
		pistol._stop()
	pistol._home = Vector3.INF
	pistol._soon = -1.0
	pistol._held_mouse = false
	D22Reload.of(walk.rig).stop()
	D22Reload.of(g.rig).stop()
	D22Rush.give(g.rig)
	give(g.rig)
	var home := walk.at
	walk.cover.leave()
	walk.running = false
	walk.busy = true
	g.held = true
	g.stun = 0.0
	g._icon.visible = false
	var rush := pistol.rush
	rush.solo = true
	rush.dashing = true
	rush.men = [g]
	rush._now = g
	D17GameSpeed.slow("d22_env", _f("slow"))
	pistol.pace = _quick() * _f("enemy_speed")
	D22Wounds.pace = pistol.pace
	walk.parkour.quick = _quick()
	AudioCues.play("fight_slowmo_in", 1.2)
	walk.far_view = _f("camera_run")
	var there := await _run_up(p["from"])
	if there and not _stopped() and is_instance_valid(g) and g.alive():
		near = true
		walk.far_view = _f("camera_far")
		pistol._gun.visible = true
		match kind:
			"prone":
				await _stomp(g, p)
			"vault":
				await _vault(g, p)
			_:
				if p.has("leap"):
					await _kick(g, p)
				else:
					await _smash(g, p)
	D17GameSpeed.clear("d22_env")
	AudioCues.play("fight_slowmo_out", 1.2)
	walk.parkour.quick = 1.0
	pistol.pace = 1.0
	D22Wounds.pace = 1.0
	walk.rig.anim.speed_scale = 1.0
	D22Reload.of(walk.rig).let_go()
	D22Hands.pose(walk.rig, 0, "rest")
	if is_instance_valid(g) and g.rig:
		D22Reload.of(g.rig).let_go()
		g.rig.anim.speed_scale = 1.0
		if g.alive():
			g.held = false
	if not _stopped() and there and kind in (Config.value("d22_env", "stay_after") as Array):
		rush.stay()
	elif not _stopped():
		await rush._hide(home, {}, _his_cover(p))
	rush._now = null
	rush.solo = false
	rush.dashing = false
	walk.far_view = 0.0
	walk.rig.anim.speed_scale = 1.0
	near = false
	on = false
	plans.clear()
	if not _stopped():
		walk._after()
	over.emit(kind)


# --- bullets that were tapped in a fight ------------------------------------------------------------------------------------------

## Can he burst there now? (Same floor, a way that is not too long; else he walks there as always.)
func fetches(e: Dictionary) -> bool:
	if not allowed() or not bool(Config.value("d22_env", "fetch")) or on or pistol.rush == null or pistol.rush.on or pistol.rush.solo or pistol.disarm != null and pistol.disarm.on or walk.busy or not walk.body.is_on_floor():
		return false
	if absf((e["at"] as Vector3).y - walk.at.y) > 0.5:
		return false
	var way := watch.way(walk.level(), walk.at, walk.level(), e["at"])
	return not way.is_empty() and D22Routes.length(way) < _f("fetch_far") or walk.at.distance_to(e["at"]) < 1.5


## The world slowed he sprints there, over what is on the way, sweeps the bullets up without stopping and dives behind
## the nearest cover. A gun (he has none): there he picks it up as always (its reload in slow motion), then cover.
func fetch(e: Dictionary) -> void:
	on = true
	near = false
	scooping = e
	var p: Vector3 = e["at"]
	print("[D22Env] fetches bullets from %.1f m (d22_env.gd fetch; [d22_env] fetch_*)" % walk.at.distance_to(p))
	AudioCues.play("choice_tick", 1.6)
	pistol._unlock()
	pistol._home = Vector3.INF
	pistol._soon = -1.0
	pistol._held_mouse = false
	pistol.fetch = {}
	D22Reload.of(walk.rig).stop()
	walk.cover.leave()
	walk.running = false
	walk.busy = true
	var rush := pistol.rush
	rush.solo = true
	rush.dashing = true
	rush.men = []
	rush._now = null
	D17GameSpeed.slow("d22_env", _f("slow"))
	pistol.pace = _quick() * _f("enemy_speed")
	D22Wounds.pace = pistol.pace
	walk.parkour.quick = _quick()
	AudioCues.play("fight_slowmo_in", 1.2)
	walk.far_view = _f("camera_run")
	var gun := e.has("gun")
	var way := watch.way(walk.level(), walk.at, walk.level(), p)
	var from: Vector3 = way[-2][1] if way.size() > 1 else walk.at
	var d := ((p - from) * Vector3(1, 0, 1)).normalized() if ((p - from) * Vector3(1, 0, 1)).length() > 0.3 else walk.facing
	var before := p - d * 0.8 + d.cross(Vector3.UP) * 0.2   # (past them: they are at his left hand)
	before.y = walk.at.y
	if not walk._fits(before) or walk._floor(before, 0.5, 0.5) == -INF:
		before = Vector3(p.x, walk.at.y, p.z)
	var there := walk.at.distance_to(p) < 1.0 or await _run_up(before)
	if there and not _stopped() and pistol.lying.has(e):
		if not gun:
			await _scoop(e, p, d)
	scooping = {}
	D17GameSpeed.clear("d22_env")
	AudioCues.play("fight_slowmo_out", 1.2)
	walk.parkour.quick = 1.0
	pistol.pace = 1.0
	D22Wounds.pace = 1.0
	walk.rig.anim.speed_scale = 1.0
	D22Reload.of(walk.rig).let_go()
	D22Hands.pose(walk.rig, 0, "rest")
	if gun and there and not _stopped() and pistol.lying.has(e):
		on = false
		rush.solo = false
		walk.busy = false
		pistol._take_gun(e)
		while pistol.picking and not _stopped():
			await get_tree().process_frame
		on = true
		rush.solo = true
		walk.busy = true
	if not _stopped():
		await rush._hide(walk.at, {})
	rush.solo = false
	rush.dashing = false
	walk.far_view = 0.0
	walk.rig.anim.speed_scale = 1.0
	on = false
	if not _stopped():
		walk._after()
		if pistol.loaded == 0 and pistol.spare > 0 and not pistol.bare():
			pistol.reload()


## Low past them, the left hand sweeps them up; he himself is slower too for this moment ([d22_env] fetch_slow).
func _scoop(e: Dictionary, p: Vector3, d: Vector3) -> void:
	near = true
	walk.far_view = _f("camera_far")
	var slow := clampf(_f("fetch_slow"), 0.1, 1.0)
	var a := walk.at
	var b := p + d.cross(Vector3.UP) * 0.2
	b += d * minf(walk._room(Vector3(b.x, a.y, b.z), d, 0.9), 0.9)
	var y := walk._floor(b, 0.5, 0.5)
	b = a if y == -INF else Vector3(b.x, y, b.z)
	var t := 0.0
	var got := false
	var hand := D22Reload.of(walk.rig)
	_me("rush/scoop", slow)
	while t < 0.7 and not _stopped():
		t += _real() * slow
		var k := t / 0.7
		walk.at = a.lerp(b, k)
		walk.rig.position = walk.at
		_turn_him(d, 1.0 - exp(-14.0 * _real()))
		pistol.rush._yaw = lerp_angle(pistol.rush._yaw, atan2(-d.x, -d.z), 1.0 - exp(-7.0 * _real()))
		var much := smoothstep(0.1, 0.4, k) * (1.0 - smoothstep(0.55, 0.85, k))
		var at := p + Vector3.UP * 0.07
		if got:  # (up with them)
			at = walk.at + d * 0.25 + Vector3.UP * lerpf(0.1, 0.9, smoothstep(0.5, 0.85, k))
		hand.hold_on(watch.to_global(at), much, watch.global_basis * (d + Vector3.DOWN * 0.6).normalized(), Vector3.DOWN)
		if not got and k >= 0.5:
			got = true
			last_reach = watch.to_local((walk.rig.joints["l_wrist"] as Node3D).global_position).distance_to(p) if walk.rig.joints.has("l_wrist") else -1.0
			pistol.collect(e)
		await get_tree().process_frame
	hand.let_go()


## The place behind which he was, beside the body; {} = the nearest cover will do.
func _his_cover(p: Dictionary) -> Dictionary:
	var kind: String = p["kind"]
	if kind not in ["prone", "vault"]:
		return {}
	var c: Array = [[p["base"], p["n"]]]
	if kind == "prone":
		c = []
		for i in 12:
			var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 12.0)
			var h := watch.ray(p["base"] + Vector3.UP * 0.6, p["base"] + Vector3.UP * 0.6 + d * 1.7)
			if not h.is_empty() and absf(h["normal"].y) < 0.2:
				c.append([h["position"], (h["normal"] * Vector3(1, 0, 1)).normalized()])
	var they := pistol.rush._others()
	var best := {}
	var most := -INF
	for e: Array in c:
		var n: Vector3 = e[1]
		var r := n.cross(Vector3.UP)
		for s: float in ([0.8, -0.8, 1.05, -1.05] if kind == "vault" else [0.0, 0.4, -0.4]):
			var at: Vector3 = e[0] + r * s
			var q := Vector3(at.x, (p["base"] as Vector3).y, at.z)
			var h := watch.ray(q + n * 0.3 + Vector3.UP * 0.6, q - n * 0.7 + Vector3.UP * 0.6)
			if h.is_empty():
				continue
			var c2 := walk.cover._stand(h["position"], n)
			if c2.is_empty():
				continue
			var worth := -absf(s) - walk.at.distance_to(c2["at"]) * 0.3
			if they != Vector3.INF:
				worth -= 2.0 * n.dot((they - (c2["at"] as Vector3)).normalized())
			if worth > most:
				most = worth
				best = c2
	return best


# --- the way there -------------------------------------------------------------------------------------------------------------

## Nothing tall on the straight line, floor all along (low things he goes over).
func _straight(goal: Vector3, a := walk.at) -> bool:
	var to := (goal - a) * Vector3(1, 0, 1)
	var far := to.length()
	var d := to.normalized()
	if absf(goal.y - a.y) > 0.25:
		return false
	for side: float in [-0.25, 0.25]:
		var o := a + d.cross(Vector3.UP) * side + Vector3.UP * 1.5
		if not watch.ray(o, o + d * far).is_empty():
			return false
	var i := 0.4
	while i < far:
		var y := walk._floor(a + d * i, 1.4, 0.4)
		if y == -INF or y > a.y + 0.25 and (far - i < 1.9 or i < 1.2):  # (no room to go over it)
			return false
		i += 0.4
	return true


## A crate, bench or low wall near his way: over it instead of past it; where he lands behind it, or INF.
func _by_way(goal: Vector3) -> Vector3:
	var to := (goal - walk.at) * Vector3(1, 0, 1)
	var far := to.length()
	if far < 5.5 or absf(goal.y - walk.at.y) > 0.25:
		return Vector3.INF
	var was := walk.facing
	var best := Vector3.INF
	var least := _f("detour")
	for a: float in [0.0, 8.0, -8.0, 16.0, -16.0, 25.0, -25.0]:
		walk.facing = to.normalized().rotated(Vector3.UP, deg_to_rad(a))
		var o := walk.parkour.over(minf(far - 3.0, 9.0))
		if o.is_empty() or o["how"] == "on" or float(o["s0"]) < 1.8:
			continue
		var on: Vector3 = o["to"]
		var more := walk.at.distance_to(on) + on.distance_to(goal) - far
		if more < least and on.distance_to(goal) > 1.0 and _straight(goal, on):
			least = more
			best = on
	walk.facing = was
	return best


## He runs there; on the way over what is there, a hand on it (D22Parkour.go_over), nothing else.
func _run_up(goal: Vector3) -> bool:
	var speed := D22Parkour.speed() * _f("run")
	var pk := walk.parkour
	var pts: Array = []
	var think := 0.0
	var steps := 0.0
	var via := Vector3.INF   # behind the thing he goes over
	var went := 0.0
	var direct := false
	walk._speed = speed
	_me("pk/sprint", speed / 5.6)
	AudioCues.play("dash_whoosh", 1.0)
	while not _stopped():
		var to := (goal - walk.at) * Vector3(1, 0, 1)
		if to.length() < 0.06 and absf(goal.y - walk.at.y) < 0.4:
			return true
		if went > 60.0:
			return false
		think -= _real()
		if think <= 0.0:
			think = 0.25
			if via == Vector3.INF and bool(Config.value("d22_env", "tricks")):
				via = _by_way(goal)
			direct = via == Vector3.INF and _straight(goal)
			if via != Vector3.INF:
				pts = [via, goal]
			elif direct:
				pts = [goal]
			elif pts.size() <= 1:
				pts = []
				for e: Array in watch.way(walk.level(), walk.at, walk.level_of(goal), goal):
					pts.append(e[1])
				pts.append(goal)
				while pts.size() > 1 and ((pts[0] - walk.at) as Vector3).length() < 0.3:
					pts.pop_front()
		var step: Vector3 = pts[0] - walk.at
		var flat := step * Vector3(1, 0, 1)
		if via != Vector3.INF and pk.over(1.0).is_empty() and not walk._ray(walk.at + Vector3.UP * 0.35, walk.at + Vector3.UP * 0.35 + flat.normalized() * 0.8).is_empty():
			via = Vector3.INF   # it cannot be done from here after all
			pts = []
			think = 0.0
			await get_tree().process_frame
			continue
		if flat.length() < 0.08 and pts.size() > 1:
			via = Vector3.INF
			pts.pop_front()
			continue
		var d := flat.normalized() if flat.length() > 0.01 else walk.facing
		walk.facing = d
		walk.rig.rotation.y = lerp_angle(walk.rig.rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-16.0 * _real()))
		pistol.rush._yaw = lerp_angle(pistol.rush._yaw, atan2(-d.x, -d.z), 1.0 - exp(-7.0 * _real()))
		if flat.length() > 1.6:
			var o := pk.over(2.4)
			if not o.is_empty() and D22Parkour.ripe(o) and ((o["to"] as Vector3) - walk.at).dot(d) < flat.length() + 0.1 and o["how"] != "on":
				await pk.go_over(o)
				went += 3.0
				via = Vector3.INF
				think = 0.0
				_me("pk/sprint", speed / 5.6)
				continue
		var go := minf(speed * _real(), step.length())
		walk.at += step.normalized() * go
		walk.rig.position = walk.at
		went += maxf(go, 0.001)
		steps -= go
		if steps < 0.0:
			steps = 1.9
			D22Walk.step_sound(1.12)
		await get_tree().process_frame
	return false


# --- the finishers --------------------------------------------------------------------------------------------------------------

func _on_head(g: D22Sentry, p: Vector3) -> Vector3:
	if D28Head.real(g.rig):   # Draft 28: a smaller head, a little lower
		p += Config.value("d28_head", "env") as Vector3
	return (g.rig.joints["head"] as Node3D).global_transform.orthonormalized() * p


func _turn_him(way: Vector3, k: float) -> void:
	walk.rig.rotation.y = lerp_angle(walk.rig.rotation.y, atan2(-way.x, -way.z), k)
	walk.facing = way


## His gun there (world), pointing `way`: `tip` = the end of the barrel.
func _gun_at(tip: Vector3, way: Vector3, up: Vector3, much: float) -> void:
	var b := Basis.looking_at(way, up)
	D22Reload.of(walk.rig).point(pistol._gun, Transform3D(b, tip - b * Vector3(0, 0.045, -0.335)), much)


## The shot itself, from `a` through the head to `b`; `out` = where the blood comes out, `spray` = that way.
func _shot(g: D22Sentry, a: Vector3, b: Vector3, out: Vector3, spray: Vector3) -> void:
	pistol.flash = D22Pistol._f("flash_seconds")
	pistol.recoil.kick()
	AudioCues.play("sc_blowoff_1", 2.1)
	AudioCues.play("hit_cloth", 0.7)
	AudioCues.play("fin_bone_crack", 1.4)
	pistol.trace(watch.to_local(a), watch.to_local(b), Color(1.0, 0.85, 0.5, 0.35), 0.35)
	walk.jolt(0.14, 2.5)
	D22Wounds.jet(g.rig, out, spray)
	watch.hear(walk.at, D22Pistol._f("heard"))


func _dies(g: D22Sentry, clip: String) -> void:
	kills += 1
	pistol._hurt.erase(g)
	if watch.story and watch.shootout:
		watch.story.he_shot(g)
	print("[D22Env] %s dead (d22_env.gd _dies)" % g.name)
	D22Reload.of(g.rig).let_go()
	g.put_down()
	_he(g, clip)
	pistol.leave_ammo(g)
	D22Wounds.pool(g, 0.35)


## So far he can still go to the stone behind him until head or body touches it (- = he is in it).
func _gap(g: D22Sentry, base: Vector3, n: Vector3) -> float:
	var body := D22Cover.lean(g.rig, n, (g.position - base).dot(n) + 0.3, false)
	return minf(body, (watch.to_local(_on_head(g, HEAD_MID)) - base).dot(n) + 0.3 - 0.13)


## Along the passage, one foot on the wall across from him, off it at him, the shot as he comes down.
func _kick(g: D22Sentry, p: Dictionary) -> void:
	var n: Vector3 = p["n"]
	var base: Vector3 = p["base"]
	var foot: Vector3 = p["foot"]
	var to: Vector3 = p["to"]
	var along: Vector3 = p["along"]
	var tail := "" if along.cross(Vector3.UP).dot(n) < 0.0 else "_r"   # the wall on his left / right
	var way := ((base - to) * Vector3(1, 0, 1)).normalized()
	var me := D22Reload.of(walk.rig)
	const UP := 0.3       # until the foot is on the wall, then until he lands
	const DOWN := 0.46
	var from := walk.at
	var stood := g.position
	var yaw := g.rotation.y
	var t := 0.0
	var told := 0
	var shift := 0.0
	pistol.rush._look((way + along).normalized(), -1.0 if tail == "" else 1.0)
	_me("pk/towall" + tail, walk.rig.length_of("pk/towall" + tail) / UP, 0.0)
	AudioCues.play("dash_whoosh", 1.15)
	while t < LONG["kick"] and not _stopped() and is_instance_valid(g):
		await get_tree().process_frame
		var dt := _real()
		t += dt
		if t < UP:
			var k := t / UP
			walk.at = from.lerp(foot, k) + Vector3.UP * 0.25 * 4.0 * k * (1.0 - k)
			_turn_him(along, 1.0 - exp(-24.0 * dt))
		else:
			var k := minf((t - UP) / DOWN, 1.0)
			walk.at = foot.lerp(to, k) + Vector3.UP * 0.42 * 4.0 * k * (1.0 - k)
			_turn_him(way, 1.0 - exp(-13.0 * dt))
		walk.rig.position = walk.at
		var turned := smoothstep(0.15, 0.6, t)
		g.rotation.y = lerp_angle(yaw, atan2(-n.x, -n.z), turned)
		if t > 0.3:
			shift = clampf(shift + _gap(g, base, n) * (1.0 - exp(-18.0 * dt)), -0.3, 0.25)
		g.position = stood.lerp(base, turned) - n * shift
		if told == 0 and t >= 0.2:
			told = 1
			_he(g, "env/v_held")
		if told == 1 and t >= UP:
			told = 2
			_me("pk/offwall" + tail, walk.rig.length_of("pk/offwall" + tail) / 0.4, 0.0)
			AudioCues.play("footstep", 0.9)
			AudioCues.play("dash_whoosh", 1.35)
			walk.jolt(0.1, 2.0)
		if told == 2 and t >= UP + 0.24:
			told = 3
			_me("env/kick", 1.0, 0.0)
			_loses(g, along)
		if told >= 3:
			var h := _on_head(g, HEAD_MID)
			var w := smoothstep(UP + 0.12, UP + 0.34, t) * (1.0 - smoothstep(1.3, 1.55, t))
			var hold := walk.rig.global_transform * Vector3(0.03, 1.3, -0.44)
			if told == 3:
				_aimed_at = Transform3D(Basis.looking_at(hold.direction_to(h), Vector3.UP), hold)
			else:  # the arms sink with him, the gun stays on the man
				_aimed_at = Transform3D(_aimed_at.basis, hold)
			me.point(pistol._gun, _aimed_at, w)
			var c := pistol.rush._hold_at(g, "gun")
			me.hold_on(c[0], w, c[1], c[2])
			D22Hands.pose(walk.rig, 0, "cup" if w > 0.5 else "rest")
			me.look_at_place(h, smoothstep(UP, UP + 0.2, t) * (1.0 - smoothstep(1.3, 1.6, t)))
			if told == 3 and t >= UP + DOWN - 0.07:  # just before his feet are down
				told = 4
				var tip := pistol._gun.global_transform * Vector3(0, 0.045, -0.335)
				var brow := _on_head(g, Vector3(0, 0.17, 0.11))
				var d := tip.direction_to(brow)
				_shot(g, tip, brow, brow, -d)
				if D22Wounds.allowed():
					_stain(h - n * ((watch.to_local(h) - base).dot(n) + 0.3), n)
				_dies(g, "env/v_slide")
		elif t >= UP and told == 2:
			me.point(pistol._gun, Transform3D(), 0.0)
		if told == 4 and t >= UP + DOWN:
			told = 5
			AudioCues.play("pk_land", 0.95)
			walk.touch_down(5.6)


## In the air, one foot out, down on his head.
func _stomp(g: D22Sentry, p: Dictionary) -> void:
	var way: Vector3 = p["way"]
	var from := walk.at
	var head := watch.to_local(_on_head(g, HEAD_MID))
	var foot := Vector3(head.x, g.position.y, head.z)
	var aim := foot - way * 0.42       # (about where his middle is when the foot is on it)
	pistol.rush._look(way, 1.0)
	_me("env/stomp")
	AudioCues.play("dash_whoosh", 1.25)
	var t := 0.0
	var hit := false
	var sk := walk.rig.skeleton
	var toe := sk.find_bone(D4Rig.B + "RightToeBase")
	var ankle := sk.find_bone(D4Rig.B + "RightFoot")
	var off := Vector3.ZERO
	while t < LONG["stomp"] and not _stopped() and is_instance_valid(g):
		await get_tree().process_frame
		t += _real()
		_turn_him(way, 1.0 - exp(-20.0 * _real()))
		var k := minf(t / LEAP, 1.0)
		var at := _bow(from, aim + Vector3.UP * 0.19, k)
		# The middle of his sole goes to the head, whatever the pose is.
		var sole := sk.global_transform * (sk.get_bone_global_pose(toe).origin.lerp(sk.get_bone_global_pose(ankle).origin, 0.35))
		var miss := (foot - watch.to_local(sole) + (walk.rig.position - at)) * Vector3(1, 0, 1)
		off = off.lerp(miss.limit_length(0.7), 1.0 - exp(-24.0 * _real()))
		if not hit:
			at += off * smoothstep(0.45, 0.95, k)
		else:
			at = foot + (walk.at - foot) * Vector3(1, 0, 1)
			at.y = g.position.y + lerpf(0.19, 0.045 if g.rig.has_meta("crushed") else 0.12, smoothstep(0.0, 0.07, t - LEAP))
		walk.at = at
		walk.rig.position = at
		if not hit and t >= LEAP:
			hit = true
			_crush(g)
			_dies(g, "env/v_crush")


func _crush(g: D22Sentry) -> void:
	walk.jolt(0.34, 5.0)
	AudioCues.play("fin_crush")
	AudioCues.gore()
	AudioCues.play("fin_bone_crack", 0.8)
	AudioCues.play("pk_land_heavy", 0.9)
	if not D22Wounds.allowed():
		return
	g.rig.set_meta("crushed", true)
	var sk := g.rig.skeleton
	var b := sk.find_bone(D4Rig.B + "Head")
	create_tween().set_ignore_time_scale(true).tween_method(func(k: float) -> void:
		if is_instance_valid(sk) and g.rig.has_meta("crushed"):
			sk.set_bone_pose_scale(b, Vector3.ONE.lerp(Vector3(1.28, 1.12, 0.36), k)), 0.0, 1.0, 0.06)
	var at := _on_head(g, HEAD_MID)
	D22Wounds.hit(g.rig, "head", at, Vector3.DOWN)
	for i in 6:  # out to all sides
		var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 6.0 + 0.3)
		pistol.puff(watch.to_local(at) + d * 0.08, (d + Vector3.UP * 0.35).normalized(), Color(0.36, 0.008, 0.008), 14, 0.5, 2.6, false, false, 0.013)


## With the left hand on the wall or, sideways, on the pillar; the shot from under the chin.
func _smash(g: D22Sentry, p: Dictionary) -> void:
	var way: Vector3 = p["way"]
	var n: Vector3 = p["n"]
	var side: bool = p["kind"] == "pillar"
	var base: Vector3 = p["base"]
	var right := way.cross(Vector3.UP)
	var me := D22Reload.of(walk.rig)
	pistol.rush._look(way, 1.0 if not side else -1.0)
	_me("env/smash", 1.0, 0.0)
	_he(g, "env/v_held")
	AudioCues.play("dash_whoosh", 1.35)
	var stood := g.position
	var yaw := g.rotation.y
	var off := walk.at - base
	var mine := [[0.0, -off.dot(way), off.dot(right)], [0.14, 0.86, -0.04], [0.32, 0.66, -0.06], [0.6, 0.55 if not side else 0.64, -0.06], [1.0, 0.56 if not side else 0.65, -0.05], [1.3, 0.8, -0.04], [1.75, 1.0, 0.0]]
	var t := 0.0
	var told := 0
	var shift := 0.0
	while t < LONG["smash"] and not _stopped() and is_instance_valid(g):
		await get_tree().process_frame
		var dt := _real()
		t += dt
		_turn_him(way, 1.0 - exp(-18.0 * dt))
		walk.at = base - way * D22Reload._num(mine, t, 1) + right * D22Reload._num(mine, t, 2)
		walk.rig.position = walk.at
		# He is pulled round and pushed so far that his head is on the stone.
		g.rotation.y = lerp_angle(yaw, atan2(way.x, way.z), smoothstep(0.02, 0.2, t))
		var out := 0.16 * smoothstep(0.08, 0.2, t) * (1.0 - smoothstep(0.24, 0.31, t))
		if t > 0.24:
			shift = clampf(shift + _gap(g, base, n) * (1.0 - exp(-26.0 * dt)), -0.3, 0.25)
		g.position = stood.lerp(base, smoothstep(0.0, 0.22, t)) + n * (out - shift)
		var h := _on_head(g, HEAD_MID)
		var hold := smoothstep(0.04, 0.15, t) * (1.0 - smoothstep(1.02, 1.16, t))
		me.hold_on(h + n * 0.125, hold, (Vector3.UP + way * 0.25).normalized() if not side else (Vector3.UP * 0.6 + way).normalized(), -n)
		D22Hands.pose(walk.rig, 0, "open" if t < 0.12 else "clutch" if t < 1.05 else "rest")
		me.look_at_place(h, smoothstep(0.05, 0.2, t) * (1.0 - smoothstep(1.35, 1.6, t)))
		# From under his chin straight up through the head, however it is bent.
		var up := (Vector3.UP + way * 0.22).normalized()
		var tip := h - Vector3.UP * 0.135 - way * 0.045
		var crown := tip + up * 0.27
		if told < 3:
			_gun_at(tip - up * lerpf(0.16, 0.0, smoothstep(0.6, 0.82, t)), up, -way, smoothstep(0.5, 0.78, t))
		else:
			me.point(pistol._gun, Transform3D(), 0.0)
		if told == 0 and t >= 0.12:
			told = 1
			AudioCues.play("fin_grab", 1.2)
			AudioCues.play("driver_hurt", 1.0)
		elif told == 1 and t >= 0.3:  # his head hits the stone
			told = 2
			_he(g, "env/v_side" if side else "env/v_pin")
			_loses(g, right)
			AudioCues.play("stick_hit_heavy", 0.8)
			AudioCues.play("fin_bone_crack", 1.1)
			walk.jolt(0.24, 4.0)
			var at := h - n * 0.115
			pistol.puff(watch.to_local(at), n, Color(0.62, 0.58, 0.52), 14, 0.5, 1.6, false, false, 0.012)
			if D22Wounds.allowed():
				pistol.puff(watch.to_local(at), (n + Vector3.UP * 0.3).normalized(), Color(0.36, 0.008, 0.008), 14, 0.5, 2.0, false, false, 0.011)
				_stain(h - n * ((watch.to_local(h) - base).dot(n) + 0.3), n)
		elif told == 2 and t >= 0.94:
			told = 3
			_shot(g, tip - up * 0.02, crown + up * 1.6, crown, up)
			_dies(g, "env/v_side_die" if side and pistol.rush._room(base, way) > 1.9 else "env/v_slide")
	

## His gun falls out of his hand.
func _loses(g: D22Sentry, way: Vector3) -> void:
	var gun := g.rig.find_child("Pistol", true, false) as MeshInstance3D
	if gun == null or gun.mesh == null or not gun.visible:
		return
	gun.visible = false
	var he := D22Reload.of(g.rig)
	he._gun = gun
	he._real = true
	he._let_fall(gun.mesh, gun.global_transform, way * -1.1 + Vector3.UP * 0.6, Vector3(3, 6, 2), 8.0)
	he._real = false


## A splash on the wall where his head was.
func _stain(at: Vector3, n: Vector3) -> void:
	var m := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2.ONE * 0.5
	m.mesh = q
	var s := ShaderMaterial.new()
	s.shader = load("res://shaders/d22_blood_pool.gdshader")
	s.set_shader_parameter("blood", Config.value("d22_wounds", "pool_colour"))
	s.set_shader_parameter("seed", randf() * 40.0)
	s.set_shader_parameter("grown", 0.75)
	m.material_override = s
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visibility_range_end = 45.0
	watch.add_child(m)
	m.global_transform = Transform3D(Basis(n.cross(Vector3.UP), n, Vector3.UP).orthonormalized(), at + n * 0.012)
	get_tree().create_timer(_f("stain_seconds"), false).timeout.connect(m.queue_free)


## Over the thing beside him, down behind him, round, a shot in one eye.
func _vault(g: D22Sentry, p: Dictionary) -> void:
	var n: Vector3 = p["n"]
	var base: Vector3 = p["base"]
	var to: Vector3 = p["to"]
	var from := walk.at
	var high: float = p["high"]
	var fly := 0.56
	var kong: bool = p["thick"] > 0.8
	var clip := "kong" if kong else "vault" if p["side"] > 0.0 else "vault_r"
	var slides: bool = p["thick"] > 0.3 and high < D22Parkour._k("slide_high")
	var edge := (base - n * 0.3 - from).dot(n)     # the far edge of it
	var glide := D22Parkour.slide_way(from, to, edge - float(p["thick"]), edge, high)
	var palm := walk.to_global(from + n * (edge - float(p["thick"]) + 0.14) - n.cross(Vector3.UP) * 0.34 + Vector3.UP * (high + 0.03))
	if slides:
		clip = "slide"
		fly = 0.6
	var arc := maxf(high - 0.25, 0.42) if kong else maxf(high - 0.4, 0.4)
	var back := ((base - to) * Vector3(1, 0, 1)).normalized()
	var me := D22Reload.of(walk.rig)
	var eye := EYE * Vector3(1.0 if randf() < 0.5 else -1.0, 1, 1)
	pistol.rush._look(n, 1.0)
	_me("pk/" + clip, walk.rig.length_of("pk/" + clip) / fly, 0.0)
	AudioCues.play("dash_whoosh", 1.1)
	walk.facing = n
	var stood := g.position
	var yaw := g.rotation.y
	var t := 0.0
	var told := 0
	var shift := 0.0
	while t < LONG["vault"] and not _stopped() and is_instance_valid(g):
		await get_tree().process_frame
		var dt := _real()
		t += dt
		var k := minf(t / fly, 1.0)
		walk.at = glide.call(k) if slides else from.lerp(to, k) + Vector3.UP * arc * 4.0 * k * (1.0 - k)
		walk.rig.position = walk.at
		if slides and told < 2:
			me.hold_on(palm, smoothstep(0.1, 0.28, k) * (1.0 - smoothstep(0.5, 0.66, k)), n, Vector3.DOWN)
		if t < fly:
			walk.rig.rotation.y = lerp_angle(walk.rig.rotation.y, atan2(-n.x, -n.z), 1.0 - exp(-20.0 * dt))
		else:
			_turn_him(back, 1.0 - exp(-13.0 * dt))
		# He sinks back against it and looks up.
		var lower := smoothstep(0.1, 0.45, t)
		g.rotation.y = lerp_angle(yaw, atan2(-n.x, -n.z), lower)
		if t > 0.3:
			shift = clampf(shift + _gap(g, base, n) * (1.0 - exp(-14.0 * dt)), -0.4, 0.25)
		g.position = stood.lerp(base, lower) - n * shift
		var e := _on_head(g, eye)
		if told == 0 and t >= 0.08:
			told = 1
			_he(g, "env/v_up")
		elif told == 1 and t >= fly:
			told = 2
			_me("env/whirl", 1.0, 0.0)
			AudioCues.play("pk_land", 1.0)
			walk.touch_down(4.6)
			_loses(g, p["n"].cross(Vector3.UP))
			walk.jolt(0.1)
			pistol.rush._look(back, 1.0)
		if told >= 2:
			D22Reload.of(g.rig).look_at_place(walk.rig.global_position + Vector3.UP * 1.5, 0.8 if told == 2 else 0.0)
			var w := smoothstep(0.78, 1.0, t) * (1.0 - smoothstep(1.45, 1.65, t))
			var hold := walk.rig.global_transform * Vector3(0.03, 1.2, -0.42)
			var line := hold.direction_to(e) if told == 2 else -pistol._gun.global_basis.z
			if told == 2:
				var b := Basis.looking_at(line, Vector3.UP)
				me.point(pistol._gun, Transform3D(b, hold), w)
				_aimed_at = Transform3D(b, hold)
			else:
				me.point(pistol._gun, _aimed_at, w)
			var c := pistol.rush._hold_at(g, "gun")
			me.hold_on(c[0], w, c[1], c[2])
			D22Hands.pose(walk.rig, 0, "cup" if w > 0.5 else "rest")
			me.look_at_place(_on_head(g, HEAD_MID), smoothstep(0.6, 0.8, t) * (1.0 - smoothstep(1.4, 1.6, t)))
		if told == 2 and t >= 1.16:
			told = 3
			var tip := pistol._gun.global_transform * Vector3(0, 0.045, -0.335)
			var way := tip.direction_to(e)
			_shot(g, tip, e, e, -way)
			_dies(g, "env/v_eye")

var _aimed_at := Transform3D.IDENTITY
