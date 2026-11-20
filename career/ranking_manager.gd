class_name CareerRankingManager
extends RefCounted

static func update_after_match(state: Dictionary, player: Dictionary, _won: bool, _opponent_overall: int, _importance: float = 1.0) -> Dictionary:
	var ranking: Dictionary = state.get("ranking", {})
	var old_points: int = int(ranking.get("points", player.get("ranking_points", 0)))
	var old_position: int = int(ranking.get("position", 72))
	sync_state(state)
	var updated: Dictionary = state.get("ranking", {})
	return {"delta":int(updated.get("points", 0)) - old_points,
		"old_position":old_position, "new_position":int(updated.get("position", old_position))}

static func sync_state(state: Dictionary) -> void:
	var ranking: Dictionary = state.get("ranking", {})
	var season: Dictionary = state.get("season", {})
	for competitor: Dictionary in rebuild_rankings(season):
		var source: Dictionary = CareerSeasonManager.competitor_by_id(season, String(competitor.get("id", "")))
		source["ranking_position"] = int(competitor["ranking_position"])
		source["best_ranking"] = mini(int(source.get("best_ranking", 72)), int(competitor["ranking_position"]))
		if String(competitor.get("id", "")) == CareerSeasonManager.PLAYER_ID:
			ranking["points"] = int(competitor.get("ranking_points", 0))
			ranking["position"] = int(competitor["ranking_position"])
			ranking["best_position"] = mini(int(ranking.get("best_position", 72)), int(competitor["ranking_position"]))
	state["ranking"] = ranking

static func rebuild_rankings(season: Dictionary) -> Array[Dictionary]:
	var competitors: Array[Dictionary] = []
	for source: Dictionary in CareerSeasonManager.all_competitors(season):
		competitors.append(source.duplicate(true))
	competitors.sort_custom(func(left: Dictionary, right: Dictionary) -> bool:
		if int(left.get("ranking_points", 0)) == int(right.get("ranking_points", 0)):
			if int(left.get("wins", 0)) == int(right.get("wins", 0)):
				return String(left.get("id", "")) < String(right.get("id", ""))
			return int(left.get("wins", 0)) > int(right.get("wins", 0))
		return int(left.get("ranking_points", 0)) > int(right.get("ranking_points", 0))
	)
	for index in range(competitors.size()):
		competitors[index]["ranking_position"] = index + 1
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
