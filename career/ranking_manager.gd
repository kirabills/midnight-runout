class_name CareerRankingManager
extends RefCounted

static func update_after_match(state: Dictionary, player: Dictionary, won: bool, opponent_overall: int, importance: float = 1.0) -> Dictionary:
	var ranking: Dictionary = state.get("ranking", {})
	var points: int = int(ranking.get("points", 120))
	var player_overall: int = int(player.get("overall", 55))
	var delta: int = roundi((10.0 + maxf(0.0, float(opponent_overall - player_overall)) * 0.7) * importance) if won else -roundi(4.0 * importance)
	points = maxi(0, points + delta)
	var old_position: int = int(ranking.get("position", 72))
	var ranked: Array[Dictionary] = rebuild_rankings(Dictionary(state.get("season", {})))
	var new_position: int = old_position
	for index in range(ranked.size()):
		if String(ranked[index].get("id", "")) == CareerSeasonManager.PLAYER_ID:
			new_position = index + 1
			break
	ranking["points"] = points
	ranking["position"] = new_position
	ranking["best_position"] = mini(int(ranking.get("best_position", old_position)), new_position)
	state["ranking"] = ranking
	return {"delta":delta, "old_position":old_position, "new_position":new_position}

static func rebuild_rankings(season: Dictionary) -> Array[Dictionary]:
	var competitors: Array[Dictionary] = CareerSeasonManager.all_competitors(season)
	competitors.sort_custom(func(left: Dictionary, right: Dictionary) -> bool:
		if int(left.get("ranking_points", 0)) == int(right.get("ranking_points", 0)):
			if int(left.get("wins", 0)) == int(right.get("wins", 0)):
				return String(left.get("id", "")) < String(right.get("id", ""))
			return int(left.get("wins", 0)) > int(right.get("wins", 0))
		return int(left.get("ranking_points", 0)) > int(right.get("ranking_points", 0))
	)
	for index in range(competitors.size()):
		competitors[index]["ranking_position"] = index + 1
		competitors[index]["best_ranking"] = mini(int(competitors[index].get("best_ranking", index + 1)), index + 1)
	return competitors

static func ranking_scope(season: Dictionary, division_id: String = "") -> Array[Dictionary]:
	var ranked: Array[Dictionary] = rebuild_rankings(season)
	if division_id.is_empty():
		return ranked
	var filtered: Array[Dictionary] = []
	for competitor: Dictionary in ranked:
		if String(competitor.get("division_id", "")) == division_id:
			filtered.append(competitor)
	return filtered
