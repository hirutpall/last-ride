class_name D29Upright
extends RefCounted
## Draft 30: Player 1 and the four friends stand upright when they do nothing ([d30_stand] in data/draft4.cfg). The Mixamo clip "idle" bends up to 30 degrees.
## The straight stance of D18Stand, and he breathes: chest, shoulders and head move a little, the feet stay where they are.
## "idle" itself stays as it was: many moves are built on its first frame (D19Moves, D19Crawl, D4Rig.sit). Only D4Rig.play shows this
## clip in its place, and D4Rig.current() still says "idle".
##
##   D29Upright.of(rig)      # D25Hero.put: Player 1; D18Suit.friend: the four friends

const LIB := "upright"
const CLIP := "upright/stand"

static var _lib: AnimationLibrary


static func on() -> bool:
	return Config.has_value("d30_stand", "enabled") and bool(Config.value("d30_stand", "enabled"))


static func of(rig: D4Rig, pace := 1.0) -> void:
	if not on() or rig.anim == null:
		return
	if not rig.anim.has_animation_library(LIB):
		if _lib == null:
			_lib = AnimationLibrary.new()
			_lib.add_animation("stand", _clip(rig))
			D4Animations.more[LIB] = _lib  # (D22Mate: a friend who follows does as he does)
		rig.anim.add_animation_library(LIB, _lib)
	rig.stand_clip = CLIP
	rig.stand_pace = pace
	if rig.anim.current_animation == "idle":
		rig.play("idle")


static func _clip(rig: D4Rig) -> Animation:
	if not rig.anim.has_animation(D18Stand.CLIP):
		D18Stand._make(rig)
	var out := rig.anim.get_animation(D18Stand.CLIP).duplicate(true) as Animation
	var secs := float(Config.value("d30_stand", "breath_seconds"))
	var chest := float(Config.value("d30_stand", "chest"))
	out.length = secs
	var by := {"Spine1": -chest * 0.4, "Spine2": -chest * 0.6, "Neck": chest * 0.7}      # degrees at the top of the breath
	for t in out.get_track_count():
		if out.track_get_type(t) != Animation.TYPE_ROTATION_3D:
			continue
		var bone := String(out.track_get_path(t)).get_slice(":", 1).trim_prefix(D4Rig.B)
		var q: Quaternion = out.track_get_key_value(t, 0)
		while out.track_get_key_count(t) > 1:
			out.track_remove_key(t, 1)
		if not by.has(bone):
			continue
		for i in range(1, 13):      # (in a little quicker than out)
			var x := i / 12.0
			var k := smoothstep(0.0, 0.42, x) * (1.0 - smoothstep(0.5, 1.0, x))
			out.rotation_track_insert_key(t, x * secs, q * Quaternion(Vector3.RIGHT, deg_to_rad(float(by[bone]) * k)))
	return out
