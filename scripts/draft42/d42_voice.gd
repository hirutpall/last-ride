class_name D42Voice
extends RefCounted
## Draft 42: Player 1's voice is a bit higher than recorded, and never lower ([d42_voice] in data/draft4.cfg; asked by AudioCues.play and
## D4Audio). The cue `climb_grunt` is the groan when he pulls himself up: silent while `climb_grunts` is false.


static func on() -> bool:
	return Config.has_value("d42_voice", "enabled") and bool(Config.value("d42_voice", "enabled"))


static func pitch(cue: String, was: float) -> float:
	if not on():
		return was
	var up: Dictionary = Config.value("d42_voice", "higher")
	return maxf(was, 1.0) * float(up[cue]) if up.has(cue) else was
