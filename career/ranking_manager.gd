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

static func rebuild_individual_rankings(season: Dictionary) -> Array[Dictionary]:
	var athletes: Array[Dictionary] = CareerSeasonManager.all_athletes(season)
	for athlete: Dictionary in athletes:
		var wins: int = int(athlete.get("wins", 0))
		var losses: int = int(athlete.get("losses", 0))
		var frames_difference: int = int(athlete.get("frames_won", 0)) - int(athlete.get("frames_lost", 0))
		var titles: int = int(athlete.get("titles", 0))
		var recent_form: int = roundi((float(athlete.get("form", 70)) - 50.0) * 1.8)
		athlete["ranking_points"] = maxi(0, wins * 18 - losses * 4 + frames_difference * 2 + titles * 120 + recent_form + int(athlete.get("reputation", 20)) * 2 + int(athlete.get("ranking_bonus", 0)))
	athletes.sort_custom(func(left: Dictionary, right: Dictionary) -> bool:
		if int(left.get("ranking_points", 0)) == int(right.get("ranking_points", 0)):
			if int(left.get("wins", 0)) == int(right.get("wins", 0)):
				return String(left.get("id", "")) < String(right.get("id", ""))
			return int(left.get("wins", 0)) > int(right.get("wins", 0))
		return int(left.get("ranking_points", 0)) > int(right.get("ranking_points", 0))
	)
	for index in range(athletes.size()):
		athletes[index]["ranking_position"] = index + 1
		athletes[index]["best_ranking"] = mini(int(athletes[index].get("best_ranking", index + 1)), index + 1)
	return athletes

static func ranking_scope(season: Dictionary, scope: String, club_id: String = "", division_id: String = "") -> Array[Dictionary]:
	var ranked: Array[Dictionary] = rebuild_individual_rankings(season)
	if scope == "world":
		return ranked
	var filtered: Array[Dictionary] = []
	for athlete: Dictionary in ranked:
		if scope == "club" and String(athlete.get("club_id", "")) == club_id:
			filtered.append(athlete)
		elif scope == "division":
			var club: Dictionary = CareerSeasonManager.club_by_id(season, String(athlete.get("club_id", "")))
			if String(club.get("division_id", "")) == division_id:
				filtered.append(athlete)
		elif scope == "national":
			var nationality: String = String(athlete.get("nationality", ""))
			if nationality == "Brasil":
				filtered.append(athlete)
	return filtered
