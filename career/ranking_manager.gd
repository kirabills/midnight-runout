class_name CareerRankingManager
extends RefCounted

static func update_after_match(state: Dictionary, athlete: Dictionary, won: bool, opponent_overall: int, importance: float) -> Dictionary:
	var ranking: Dictionary = state.get("ranking", {})
	var points := int(ranking.get("points", 120))
	var delta := roundi((10.0 + maxf(0.0, opponent_overall - int(athlete.get("overall", 60))) * 0.7) * importance) if won else -roundi(4.0 * importance)
	points = maxi(0, points + delta)
	var old_position := int(ranking.get("position", 842))
	var new_position := clampi(1000 - floori(float(points) * 0.92), 1, 999)
	ranking["points"] = points
	ranking["position"] = new_position
	ranking["best_position"] = mini(int(ranking.get("best_position", old_position)), new_position)
	state["ranking"] = ranking
	return {"delta":delta, "old_position":old_position, "new_position":new_position}

