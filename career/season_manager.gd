class_name CareerSeasonManager
extends RefCounted

const COMPETITION_TIERS: Array[Dictionary] = [
	{"id":"regional", "name":"Circuito Regional", "short_name":"REGIONAL", "division":"Divisão 6", "min_reputation":0, "importance":0.80, "participants":8, "format":"Pontos corridos • turno único", "promotion_points":15, "relegation_points":5, "prize":90000, "entry_fee":2500, "color":"#55e7ee", "region":"Brasil"},
	{"id":"national", "name":"Liga Nacional", "short_name":"NACIONAL", "division":"Divisão 5", "min_reputation":12, "importance":1.00, "participants":8, "format":"Pontos corridos • fase final", "promotion_points":16, "relegation_points":6, "prize":180000, "entry_fee":6500, "color":"#63e6a5", "region":"Brasil"},
	{"id":"international_circuit", "name":"Circuito Internacional", "short_name":"CIRCUITO INT.", "division":"Divisão 4", "min_reputation":28, "importance":1.15, "participants":8, "format":"Tour continental • ranking", "promotion_points":17, "relegation_points":7, "prize":340000, "entry_fee":12000, "color":"#5aa9ff", "region":"Américas e Europa"},
	{"id":"international_league", "name":"Liga Internacional", "short_name":"LIGA INT.", "division":"Divisão 3", "min_reputation":42, "importance":1.25, "participants":8, "format":"Liga global • fase única", "promotion_points":18, "relegation_points":7, "prize":560000, "entry_fee":22000, "color":"#bc72ff", "region":"Global"},
	{"id":"world_league", "name":"Liga Mundial", "short_name":"MUNDIAL", "division":"Divisão 2", "min_reputation":60, "importance":1.38, "participants":8, "format":"Elite mundial • playoffs", "promotion_points":19, "relegation_points":8, "prize":950000, "entry_fee":38000, "color":"#ffbd4a", "region":"Global"},
	{"id":"world_championship", "name":"Campeonato Mundial", "short_name":"CAMPEONATO MUNDIAL", "division":"Divisão 1", "min_reputation":80, "importance":1.55, "participants":8, "format":"Temporada mundial • final", "promotion_points":21, "relegation_points":9, "prize":1800000, "entry_fee":65000, "color":"#ff668c", "region":"Global"},
]

const CUP_NAMES: Array[String] = [
	"Open da Cidade", "Copa Nacional de Clubes", "Continental Masters",
	"International Invitational", "World Tour Masters", "Copa dos Campeões",
]

const CLUB_NAMES: Array[String] = [
	"Royal London", "Círculo Paulista", "Dragões de Xangai", "Madrid Breakers",
	"Berlin Cue Club", "Tokyo Precision", "Buenos Aires 8", "Lisbon Masters",
	"Seoul Phoenix", "Toronto Break Club", "Dubai Golden Cue", "Paris Élite",
]

static func create_season(number: int, reputation: int, club_seed: int) -> Dictionary:
	var tier := competition_for_reputation(reputation)
	var tier_index := COMPETITION_TIERS.find(tier)
	var schedule: Array[Dictionary] = []
	var tournaments: Array[Dictionary] = []
	var league_round := 0
	for index in range(10):
		var is_tournament := index == 2 or index == 7
		var tournament_slot := 0 if index == 2 else 1
		if not is_tournament:
			league_round += 1
		var event_name := String(tier.name)
		var event_id := String(tier.id)
		var stage := "RODADA %d" % league_round
		var event_importance := float(tier.importance) + (0.12 if index >= 8 else 0.0)
		var prize := roundi(float(tier.prize) * 0.055)
		if is_tournament:
			event_name = CUP_NAMES[clampi(tier_index + tournament_slot, 0, CUP_NAMES.size() - 1)]
			event_id = "cup_%d_%d" % [number, tournament_slot]
			stage = "QUARTAS DE FINAL" if tournament_slot == 0 else "FINAL FOUR"
			event_importance = float(tier.importance) + 0.22 + tournament_slot * 0.10
			prize = roundi(float(tier.prize) * (0.18 + tournament_slot * 0.08))
			tournaments.append({
				"id":event_id, "name":event_name, "stage":stage, "week":index + 1,
				"status":"scheduled", "prize":prize, "prestige":roundi(event_importance * 100.0),
				"format":"Eliminatória • partida decisiva", "color":String(tier.color),
			})
		var opponent_level := clampi(57 + number * 2 + index * 2 + int(tier.min_reputation * 0.11) + (3 if is_tournament else 0), 50, 97)
		var opponent := CareerAthleteManager.create_athlete(
			"rival_%d_%02d" % [number, index], _opponent_name(index + club_seed),
			20 + ((index * 3 + number) % 17),
			["Brasil", "Argentina", "Inglaterra", "Espanha", "China", "Alemanha", "Japão", "Canadá"][index % 8],
			opponent_level, mini(99, opponent_level + 6),
			CareerAthleteManager.PERSONALITIES[index % CareerAthleteManager.PERSONALITIES.size()],
			club_seed + number * 100 + index
		)
		var match_id := "season_%d_match_%02d" % [number, index]
		schedule.append({
			"id":match_id, "week":index + 1, "month":1 + index / 4,
			"date_label":"SEMANA %02d" % (index + 1),
			"event_type":"tournament" if is_tournament else "league",
			"competition_id":event_id, "competition":event_name, "stage":stage,
			"importance":event_importance, "opponent_club":_club_name(index + club_seed),
			"opponent":opponent, "venue":"CASA" if index % 2 == 0 else "FORA",
			"location":_location(index + club_seed), "broadcast":_broadcast_for(tier_index, is_tournament),
			"prize":prize, "travel_cost":0 if index % 2 == 0 else roundi(900.0 * event_importance),
			"status":"scheduled", "result":{},
		})
	return {
		"number":number, "week":1, "competition_id":String(tier.id), "competition":String(tier.name),
		"tier":tier.duplicate(true), "schedule":schedule, "tournaments":tournaments,
		"current_match_index":0, "wins":0, "losses":0, "points":0,
		"league_wins":0, "league_losses":0, "league_played":0, "league_position":8,
		"form":[], "finished":false,
	}

static func normalize_season(value: Dictionary, reputation: int, club_seed: int) -> Dictionary:
	if value.is_empty():
		return create_season(1, reputation, club_seed)
	var season := value.duplicate(true)
	var tier := competition_by_id(String(season.get("competition_id", "")))
	if tier.is_empty():
		tier = competition_for_reputation(reputation)
	var saved_tier: Dictionary = season.get("tier", {})
	for key in tier:
		if not saved_tier.has(key):
			saved_tier[key] = tier[key]
	season["tier"] = saved_tier
	season["tournaments"] = Array(season.get("tournaments", []))
	season["league_wins"] = int(season.get("league_wins", season.get("wins", 0)))
	season["league_losses"] = int(season.get("league_losses", season.get("losses", 0)))
	season["league_played"] = int(season.get("league_played", int(season.league_wins) + int(season.league_losses)))
	season["league_position"] = int(season.get("league_position", 8))
	season["form"] = Array(season.get("form", []))
	var schedule: Array = season.get("schedule", [])
	for index in range(schedule.size()):
		var match_data: Dictionary = schedule[index]
		match_data["event_type"] = String(match_data.get("event_type", "league"))
		match_data["stage"] = String(match_data.get("stage", "RODADA %d" % (index + 1)))
		match_data["month"] = int(match_data.get("month", 1 + index / 4))
		match_data["date_label"] = String(match_data.get("date_label", "SEMANA %02d" % int(match_data.get("week", index + 1))))
		match_data["venue"] = String(match_data.get("venue", "CASA" if index % 2 == 0 else "FORA"))
		match_data["location"] = String(match_data.get("location", _location(index + club_seed)))
		match_data["broadcast"] = String(match_data.get("broadcast", _broadcast_for(COMPETITION_TIERS.find(tier), false)))
		match_data["prize"] = int(match_data.get("prize", roundi(float(tier.prize) * 0.055)))
		match_data["travel_cost"] = int(match_data.get("travel_cost", 0))
	season["schedule"] = schedule
	return season

static func competition_for_reputation(reputation: int) -> Dictionary:
	var selected: Dictionary = COMPETITION_TIERS[0]
	for tier in COMPETITION_TIERS:
		if reputation >= int(tier.min_reputation):
			selected = tier
	return selected

static func competition_by_id(competition_id: String) -> Dictionary:
	for tier in COMPETITION_TIERS:
		if String(tier.id) == competition_id:
			return tier
	return {}

static func next_competition(competition_id: String) -> Dictionary:
	for index in range(COMPETITION_TIERS.size()):
		if String(COMPETITION_TIERS[index].id) == competition_id:
			return COMPETITION_TIERS[mini(index + 1, COMPETITION_TIERS.size() - 1)]
	return COMPETITION_TIERS[0]

static func next_match(season: Dictionary) -> Dictionary:
	var schedule: Array = season.get("schedule", [])
	var index := int(season.get("current_match_index", 0))
	return schedule[index] if index >= 0 and index < schedule.size() else {}

static func record_result(season: Dictionary, won: bool, result: Dictionary) -> bool:
	var match_data := next_match(season)
	if match_data.is_empty():
		return false
	match_data["status"] = "finished"
	match_data["result"] = result.duplicate(true)
	season["wins"] = int(season.get("wins", 0)) + (1 if won else 0)
	season["losses"] = int(season.get("losses", 0)) + (0 if won else 1)
	var form: Array = season.get("form", [])
	form.append("V" if won else "D")
	if form.size() > 5:
		form.pop_front()
	season["form"] = form
	if String(match_data.get("event_type", "league")) == "league":
		season["league_wins"] = int(season.get("league_wins", 0)) + (1 if won else 0)
		season["league_losses"] = int(season.get("league_losses", 0)) + (0 if won else 1)
		season["league_played"] = int(season.get("league_played", 0)) + 1
		season["points"] = int(season.get("points", 0)) + (3 if won else 0)
	else:
		for tournament: Dictionary in season.get("tournaments", []):
			if String(tournament.id) == String(match_data.competition_id):
				tournament["status"] = "champion" if won else "eliminated"
				tournament["result"] = result.duplicate(true)
				break
	season["current_match_index"] = int(season.get("current_match_index", 0)) + 1
	season["week"] = int(season.get("current_match_index", 0)) + 1
	season["finished"] = int(season.current_match_index) >= Array(season.schedule).size()
	return true

static func standings(season: Dictionary, club_name: String) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var played := int(season.get("league_played", 0))
	rows.append({"club":club_name, "played":played, "wins":int(season.get("league_wins", 0)), "losses":int(season.get("league_losses", 0)), "points":int(season.get("points", 0)), "player":true})
	var season_number := int(season.get("number", 1))
	for index in range(7):
		var ai_played := clampi(played + ((index + season_number) % 3) - 1, 0, 8)
		var strength := 38 + index * 7 + season_number * 2
		var variance := absi(hash("table:%d:%d:%d" % [season_number, played, index])) % 4
		var wins := clampi(roundi(float(ai_played) * clampf(0.34 + strength * 0.0045, 0.36, 0.78)) - variance / 2, 0, ai_played)
		rows.append({"club":CLUB_NAMES[(index + season_number) % CLUB_NAMES.size()], "played":ai_played, "wins":wins, "losses":ai_played - wins, "points":wins * 3, "player":false})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a.points) == int(b.points):
			return int(a.wins) > int(b.wins)
		return int(a.points) > int(b.points)
	)
	for index in range(rows.size()):
		rows[index]["position"] = index + 1
	return rows

static func season_outcome(season: Dictionary, club_name: String) -> Dictionary:
	var table := standings(season, club_name)
	var position := 8
	for row: Dictionary in table:
		if bool(row.player):
			position = int(row.position)
			break
	return {"position":position, "champion":position == 1, "promoted":position <= 2, "relegated":position >= 7, "qualified_playoffs":position <= 4, "points":int(season.get("points", 0))}

static func _opponent_name(index: int) -> String:
	var first := ["Carlos", "Oliver", "Wei", "Mateo", "Noah", "Rafael", "Liam", "Kenji", "Diego", "Amir", "Hugo", "Milan"]
	var last := ["Mendes", "Bennett", "Zhang", "Navarro", "Fischer", "Costa", "Wilson", "Sato", "Ramos", "Haddad", "Morel", "Petrov"]
	return "%s %s" % [first[index % first.size()], last[(index * 3) % last.size()]]

static func _club_name(index: int) -> String:
	return CLUB_NAMES[index % CLUB_NAMES.size()]

static func _location(index: int) -> String:
	var locations := ["São Paulo", "Londres", "Xangai", "Madri", "Berlim", "Tóquio", "Buenos Aires", "Lisboa", "Seul", "Toronto", "Dubai", "Paris"]
	return locations[index % locations.size()]

static func _broadcast_for(tier_index: int, is_tournament: bool) -> String:
	if tier_index >= 4 or is_tournament and tier_index >= 2:
		return "TRANSMISSÃO GLOBAL"
	if tier_index >= 1 or is_tournament:
		return "TV ESPORTIVA"
	return "STREAM DO CIRCUITO"
