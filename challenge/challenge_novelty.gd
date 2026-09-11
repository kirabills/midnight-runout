class_name ChallengeNovelty
extends RefCounted

static func fingerprint(challenge: Dictionary) -> String:
	var difficulty: Dictionary = challenge.get("difficulty", {})
	var zone: Dictionary = challenge.get("target_zone", {})
	var zone_band := "none"
	if not zone.is_empty():
		var center: Array = zone.get("center", [500.0, 250.0])
		zone_band = "%d:%d:%d" % [roundi(float(center[0]) / 125.0), roundi(float(center[1]) / 125.0), roundi(float(zone.get("radius", 80.0)) / 20.0)]
	var modifiers: Array[String] = []
	for modifier_value: Variant in challenge.get("modifiers", []):
		modifiers.append(String(modifier_value))
	modifiers.sort()
	return "|".join([
		String(challenge.get("family_id", challenge.get("type", "precision"))),
		String(challenge.get("role", "challenge")),
		String(challenge.get("grammar", challenge.get("template", ""))),
		String(challenge.get("route_id", "control")),
		String(challenge.get("failure_condition", "shot_limit")),
		str(int(difficulty.get("execution", 1))),
		str(int(difficulty.get("planning", 1))),
		str(int(challenge.get("required_pocket", -1))),
		zone_band,
		",".join(modifiers),
	])

static func semantic_key(challenge: Dictionary) -> String:
	return ":".join([
		String(challenge.get("family_id", challenge.get("type", "precision"))),
		String(challenge.get("grammar", challenge.get("template", ""))),
		String(challenge.get("failure_condition", "shot_limit")),
		String(challenge.get("route_id", "control")),
	])

static func acceptable(challenge: Dictionary, recent_fingerprints: Array) -> bool:
	var candidate: String = fingerprint(challenge)
	var semantic: String = semantic_key(challenge)
	for recent_value: Variant in recent_fingerprints:
		var recent: String = String(recent_value)
		var recent_parts: PackedStringArray = recent.split("|")
		var recent_semantic := ""
		if recent_parts.size() >= 5:
			recent_semantic = ":".join([recent_parts[0], recent_parts[2], recent_parts[4], recent_parts[3]])
		if recent == candidate or recent_semantic == semantic:
			return false
	# A frequência da família é controlada pelo planejador pedagógico do setor;
	# aqui bloqueamos repetição da mesma experiência dentro dessa sequência.
	return true
