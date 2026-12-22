class_name D19Detail
extends RefCounted
## Draft 19: every "how much detail" number in one place: [d19_detail] in
## data/draft4.cfg. Each key is [LOW, HIGH]. LOW is used when the pause menu's
## STREET LIGHTS is on LOW, HIGH otherwise.
##   D19Detail.value("race_sight")


static func low() -> bool:
	return D18StreetLights.level() == "low"


static func value(key: String) -> float:
	return float((Config.value("d19_detail", key) as Array)[0 if low() else 1])
