class_name CareerSeasonManager
extends RefCounted

const PLAYER_CLUB_ID := "player_club"
const MATCH_SCHEDULED := "scheduled"
const MATCH_IN_PROGRESS := "in_progress"
const MATCH_FINISHED := "finished"

const COMPETITION_TIERS: Array[Dictionary] = [
	{"id":"regional", "name":"Circuito Regional", "short_name":"REGIONAL", "division":"Divisão 6", "min_reputation":0, "importance":0.80, "participants":CareerConfig.CLUBS_PER_DIVISION, "format":"Pontos corridos • turno e returno", "prize":90000, "entry_fee":2500, "color":"#55e7ee", "region":"Brasil"},
	{"id":"national", "name":"Liga Nacional", "short_name":"NACIONAL", "division":"Divisão 5", "min_reputation":12, "importance":1.00, "participants":CareerConfig.CLUBS_PER_DIVISION, "format":"Pontos corridos • turno e returno", "prize":180000, "entry_fee":6500, "color":"#63e6a5", "region":"Brasil"},
	{"id":"international_circuit", "name":"Circuito Internacional", "short_name":"CIRCUITO INT.", "division":"Divisão 4", "min_reputation":28, "importance":1.15, "participants":CareerConfig.CLUBS_PER_DIVISION, "format":"Pontos corridos • turno e returno", "prize":340000, "entry_fee":12000, "color":"#5aa9ff", "region":"Américas"},
	{"id":"international_league", "name":"Liga Internacional", "short_name":"LIGA INT.", "division":"Divisão 3", "min_reputation":42, "importance":1.25, "participants":CareerConfig.CLUBS_PER_DIVISION, "format":"Pontos corridos • turno e returno", "prize":560000, "entry_fee":22000, "color":"#bc72ff", "region":"Europa e Américas"},
	{"id":"world_league", "name":"Liga Mundial", "short_name":"MUNDIAL", "division":"Divisão 2", "min_reputation":60, "importance":1.38, "participants":CareerConfig.CLUBS_PER_DIVISION, "format":"Pontos corridos • turno e returno", "prize":950000, "entry_fee":38000, "color":"#ffbd4a", "region":"Global"},
	{"id":"world_championship", "name":"Liga Suprema", "short_name":"SUPREMA", "division":"Divisão 1", "min_reputation":80, "importance":1.55, "participants":CareerConfig.CLUBS_PER_DIVISION, "format":"Elite • turno e returno", "prize":1800000, "entry_fee":65000, "color":"#ff668c", "region":"Global"},
]

const CUP_STAGE_ORDER: Array[String] = ["round_of_32", "round_of_16", "quarterfinal", "semifinal", "final"]
const WORLD_STAGE_ORDER: Array[String] = ["round_of_16", "quarterfinal", "semifinal", "final"]

static func create_season(number: int, reputation: int, club_seed: int, player_club_value: Dictionary = {}) -> Dictionary:
	var player_club: Dictionary = _create_player_club(player_club_value, reputation)
	var world: Dictionary = _create_world(player_club, club_seed)
	return _season_from_world(number, world, club_seed, {})

static func normalize_season(value: Dictionary, reputation: int, club_seed: int, player_club_value: Dictionary = {}) -> Dictionary:
	if value.is_empty():
		return create_season(1, reputation, club_seed, player_club_value)
	if int(value.get("career_structure_version", 0)) < CareerConfig.STATE_VERSION or not value.get("world", null) is Dictionary:
		var migrated: Dictionary = create_season(int(value.get("number", 1)), reputation, club_seed, player_club_value)
		migrated["legacy_snapshot"] = {
			"number":int(value.get("number", 1)), "wins":int(value.get("wins", 0)), "losses":int(value.get("losses", 0)),
			"points":int(value.get("points", 0)), "completed_events":int(value.get("current_match_index", 0)),
		}
		return migrated
	var season: Dictionary = value.duplicate(true)
	season["career_structure_version"] = CareerConfig.STATE_VERSION
	var world: Dictionary = season.get("world", {})
	var clubs: Dictionary = world.get("clubs", {})
	var normalized_clubs: Dictionary = {}
	for club_id_value: Variant in clubs:
		var club_id: String = String(club_id_value)
		if clubs[club_id_value] is Dictionary:
			normalized_clubs[club_id] = CareerClubManager.normalize_club(clubs[club_id_value])
	world["clubs"] = normalized_clubs
	world["player_club_id"] = String(world.get("player_club_id", PLAYER_CLUB_ID))
	world["divisions"] = Array(world.get("divisions", []))
	world["free_agents"] = Array(world.get("free_agents", []))
	season["world"] = world
	season["event_queue"] = Array(season.get("event_queue", []))
	season["current_event_index"] = clampi(int(season.get("current_event_index", 0)), 0, Array(season.event_queue).size())
	season["tournaments"] = Array(season.get("tournaments", []))
	season["last_round_results"] = Array(season.get("last_round_results", []))
	season["finished"] = bool(season.get("finished", false))
	_sync_legacy_summary(season)
	return season

static func next_match(season: Dictionary) -> Dictionary:
	if season.is_empty() or bool(season.get("finished", false)):
		return {}
	var event: Dictionary = current_event(season)
	if event.is_empty():
		return {}
	if String(event.get("type", "")) == "league":
		var division: Dictionary = division_by_id(season, String(event.division_id))
		var round_data: Dictionary = round_by_number(division, int(event.round))
		return _player_match_in(round_data, String(Dictionary(season.world).get("player_club_id", PLAYER_CLUB_ID)))
	if String(event.get("type", "")) == "tournament":
		var tournament: Dictionary = tournament_by_id(season, String(event.tournament_id))
		var round_data: Dictionary = tournament_round(tournament, String(event.stage))
		return _player_match_in(round_data, String(Dictionary(season.world).get("player_club_id", PLAYER_CLUB_ID)))
	return {}

static func current_event(season: Dictionary) -> Dictionary:
	var queue: Array = season.get("event_queue", [])
	var index: int = int(season.get("current_event_index", 0))
	return queue[index] if index >= 0 and index < queue.size() else {}

static func record_result(season: Dictionary, won: bool, result_value: Dictionary) -> bool:
	var event: Dictionary = current_event(season)
	var match_data: Dictionary = next_match(season)
	if event.is_empty() or match_data.is_empty() or String(match_data.get("status", "")) == MATCH_FINISHED:
		return false
	var submitted_match_id: String = String(result_value.get("match_id", ""))
	if not submitted_match_id.is_empty() and submitted_match_id != String(match_data.get("id", "")):
		return false
	var player_id: String = String(Dictionary(season.world).get("player_club_id", PLAYER_CLUB_ID))
	var player_is_a: bool = String(match_data.club_a_id) == player_id
	var opponent_id: String = String(match_data.club_b_id) if player_is_a else String(match_data.club_a_id)
	var result: Dictionary = result_value.duplicate(true)
	result["winner_id"] = player_id if won else opponent_id
	result["loser_id"] = opponent_id if won else player_id
	result["club_a_id"] = String(match_data.club_a_id)
	result["club_b_id"] = String(match_data.club_b_id)
	var legalized: Dictionary = CareerMatchSimulationManager.legalize_result(result, Dictionary(match_data.rules), won == player_is_a, absi(hash(String(match_data.id))))
	_finish_match(match_data, legalized)
	if String(event.type) == "league":
		_complete_league_event(season, event)
	else:
		_complete_tournament_event(season, event)
	season["current_event_index"] = int(season.get("current_event_index", 0)) + 1
	_advance_non_playable_events(season)
	_sync_legacy_summary(season)
	return true

static func advance_non_playable_events(season: Dictionary) -> void:
	_advance_non_playable_events(season)
	_sync_legacy_summary(season)

static func standings(season: Dictionary, club_name: String = "") -> Array[Dictionary]:
	var division: Dictionary = player_division(season)
	if division.is_empty():
		return []
	var rows: Array[Dictionary] = []
	var table: Dictionary = division.get("table", {})
	var player_id: String = String(Dictionary(season.world).get("player_club_id", PLAYER_CLUB_ID))
	for club_id_value: Variant in Array(division.get("club_ids", [])):
		var club_id: String = String(club_id_value)
		var club: Dictionary = club_by_id(season, club_id)
		var row: Dictionary = Dictionary(table.get(club_id, _empty_table_row(club_id))).duplicate(true)
		row["club"] = String(club.get("name", club_name if club_id == player_id else club_id))
		row["short"] = String(club.get("short", "CLU"))
		row["player"] = club_id == player_id
		row["frame_difference"] = int(row.get("frames_for", 0)) - int(row.get("frames_against", 0))
		row["form"] = Array(club.get("form", [])).duplicate()
		rows.append(row)
	rows.sort_custom(func(left: Dictionary, right: Dictionary) -> bool: return _standing_precedes(left, right, division))
	for index in range(rows.size()):
		rows[index]["position"] = index + 1
		rows[index]["zone"] = _zone_for_position(index + 1, int(division.get("tier_index", 0)), rows.size())
	return rows

static func standings_for_division(season: Dictionary, division_id: String) -> Array[Dictionary]:
	var division: Dictionary = division_by_id(season, division_id)
	if division.is_empty():
		return []
	var original_id: String = String(Dictionary(season.world).get("player_club_id", PLAYER_CLUB_ID))
	var rows: Array[Dictionary] = []
	var table: Dictionary = division.get("table", {})
	for club_id_value: Variant in Array(division.club_ids):
		var club_id: String = String(club_id_value)
		var club: Dictionary = club_by_id(season, club_id)
		var row: Dictionary = Dictionary(table.get(club_id, _empty_table_row(club_id))).duplicate(true)
		row["club"] = String(club.get("name", club_id))
		row["short"] = String(club.get("short", "CLU"))
		row["player"] = club_id == original_id
		row["frame_difference"] = int(row.frames_for) - int(row.frames_against)
		row["form"] = Array(club.get("form", [])).duplicate()
		rows.append(row)
	rows.sort_custom(func(left: Dictionary, right: Dictionary) -> bool: return _standing_precedes(left, right, division))
	for index in range(rows.size()):
		rows[index]["position"] = index + 1
		rows[index]["zone"] = _zone_for_position(index + 1, int(division.get("tier_index", 0)), rows.size())
	return rows

static func season_outcome(season: Dictionary, _club_name: String = "") -> Dictionary:
	var table: Array[Dictionary] = standings(season)
	var position: int = table.size()
	var zone: String = "relegation"
	for row: Dictionary in table:
		if bool(row.player):
			position = int(row.position)
			zone = String(row.zone)
			break
	return {
		"position":position, "champion":position == 1, "promoted":zone in ["direct_promotion", "playoff_winner"],
		"relegated":zone == "relegation", "qualified_playoffs":zone == "playoffs", "qualified_world":zone == "world",
		"points":int(Dictionary(table[position - 1]).get("points", 0)) if position > 0 and position <= table.size() else 0,
	}

static func finalize_season(season: Dictionary) -> Dictionary:
	if not bool(season.get("finished", false)):
		return {}
	if not Dictionary(season.get("season_report", {})).is_empty():
		return Dictionary(season.season_report)
	var report: Dictionary = {"season":int(season.number), "divisions":[], "promotions":[], "relegations":[], "playoffs":[], "world_qualifiers":[], "champions":{}}
	var divisions: Array = Dictionary(season.world).get("divisions", [])
	var promoted_by_boundary: Dictionary = {}
	var relegated_by_boundary: Dictionary = {}
	for division_index in range(divisions.size()):
		var division: Dictionary = divisions[division_index]
		var table: Array[Dictionary] = standings_for_division(season, String(division.id))
		if table.is_empty():
			continue
		report.champions[String(division.id)] = String(table[0].club_id)
		var champion_club: Dictionary = club_by_id(season, String(table[0].club_id))
		var champion_stats: Dictionary = champion_club.get("stats", {})
		champion_stats["titles"] = int(champion_stats.get("titles", 0)) + 1
		champion_club["stats"] = champion_stats
		if division_index == divisions.size() - 1:
			for qualifier_index in range(mini(2, table.size())):
				report.world_qualifiers.append(String(table[qualifier_index].club_id))
		if division_index < divisions.size() - 1:
			var promoted: Array[String] = []
			for direct_index in range(mini(CareerConfig.DIRECT_PROMOTION_COUNT, table.size())):
				promoted.append(String(table[direct_index].club_id))
			var playoff: Dictionary = _simulate_playoffs(season, division, table)
			if not playoff.is_empty():
				promoted.append(String(playoff.champion_id))
				report.playoffs.append(playoff)
			promoted_by_boundary[division_index] = promoted
			report.promotions.append_array(promoted)
		if division_index > 0:
			var relegated: Array[String] = []
			for relegation_index in range(maxi(0, table.size() - CareerConfig.RELEGATION_COUNT), table.size()):
				relegated.append(String(table[relegation_index].club_id))
			relegated_by_boundary[division_index - 1] = relegated
			report.relegations.append_array(relegated)
		report.divisions.append({"division_id":String(division.id), "champion_id":String(table[0].club_id), "table":table.duplicate(true)})
	for boundary in range(divisions.size() - 1):
		var lower: Dictionary = divisions[boundary]
		var upper: Dictionary = divisions[boundary + 1]
		var promoted: Array = promoted_by_boundary.get(boundary, [])
		var relegated: Array = relegated_by_boundary.get(boundary, [])
		for club_id_value: Variant in promoted:
			lower.club_ids.erase(String(club_id_value))
			upper.club_ids.append(String(club_id_value))
			club_by_id(season, String(club_id_value))["division_id"] = String(upper.id)
			var stats: Dictionary = club_by_id(season, String(club_id_value)).get("stats", {})
			stats["promotions"] = int(stats.get("promotions", 0)) + 1
		for club_id_value: Variant in relegated:
			upper.club_ids.erase(String(club_id_value))
			lower.club_ids.append(String(club_id_value))
			club_by_id(season, String(club_id_value))["division_id"] = String(lower.id)
			var stats: Dictionary = club_by_id(season, String(club_id_value)).get("stats", {})
			stats["relegations"] = int(stats.get("relegations", 0)) + 1
	season["season_report"] = report
	return report

static func create_next_season(previous_season: Dictionary, player_club: Dictionary, player_roster: Array, _reputation: int, club_seed: int) -> Dictionary:
	var world: Dictionary = Dictionary(previous_season.get("world", {})).duplicate(true)
	var clubs: Dictionary = world.get("clubs", {})
	var player_id: String = String(world.get("player_club_id", PLAYER_CLUB_ID))
	var normalized_player: Dictionary = CareerClubManager.normalize_club(player_club)
	normalized_player["id"] = player_id
	normalized_player["roster"] = player_roster
	clubs[player_id] = normalized_player
	world["clubs"] = clubs
	_process_world_rosters(world, int(previous_season.get("number", 1)) + 1, club_seed)
	return _season_from_world(int(previous_season.get("number", 1)) + 1, world, club_seed, {"world_qualifiers":Dictionary(previous_season.get("season_report", {})).get("world_qualifiers", [])})

static func club_by_id(season: Dictionary, club_id: String) -> Dictionary:
	var world: Dictionary = season.get("world", {})
	var clubs: Dictionary = world.get("clubs", {})
	var value: Variant = clubs.get(club_id, {})
	return value if value is Dictionary else {}

static func division_by_id(season: Dictionary, division_id: String) -> Dictionary:
	for division: Dictionary in Dictionary(season.get("world", {})).get("divisions", []):
		if String(division.get("id", "")) == division_id:
			return division
	return {}

static func player_division(season: Dictionary) -> Dictionary:
	var player_id: String = String(Dictionary(season.get("world", {})).get("player_club_id", PLAYER_CLUB_ID))
	for division: Dictionary in Dictionary(season.get("world", {})).get("divisions", []):
		if Array(division.get("club_ids", [])).has(player_id):
			return division
	return {}

static func round_by_number(division: Dictionary, round_number: int) -> Dictionary:
	for round_data: Dictionary in division.get("rounds", []):
		if int(round_data.get("number", 0)) == round_number:
			return round_data
	return {}

static func tournament_by_id(season: Dictionary, tournament_id: String) -> Dictionary:
	for tournament: Dictionary in season.get("tournaments", []):
		if String(tournament.get("id", "")) == tournament_id:
			return tournament
	return {}

static func tournament_round(tournament: Dictionary, stage: String) -> Dictionary:
	for round_data: Dictionary in tournament.get("rounds", []):
		if String(round_data.get("stage", "")) == stage:
			return round_data
	return {}

static func next_competition(competition_id: String) -> Dictionary:
	for index in range(COMPETITION_TIERS.size()):
		if String(COMPETITION_TIERS[index].id) == competition_id:
			return COMPETITION_TIERS[mini(index + 1, COMPETITION_TIERS.size() - 1)]
	return COMPETITION_TIERS[0]

static func competition_for_reputation(reputation: int) -> Dictionary:
	var selected: Dictionary = COMPETITION_TIERS[0]
	for tier: Dictionary in COMPETITION_TIERS:
		if reputation >= int(tier.min_reputation):
			selected = tier
	return selected

static func competition_by_id(competition_id: String) -> Dictionary:
	for tier: Dictionary in COMPETITION_TIERS:
		if String(tier.id) == competition_id:
			return tier
	return {}

static func all_clubs(season: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var clubs: Dictionary = Dictionary(season.get("world", {})).get("clubs", {})
	for club_value: Variant in clubs.values():
		if club_value is Dictionary:
			result.append(club_value)
	return result

static func all_athletes(season: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for club: Dictionary in all_clubs(season):
		for athlete: Dictionary in club.get("roster", []):
			result.append(athlete)
	for athlete_value: Variant in Dictionary(season.get("world", {})).get("free_agents", []):
		if athlete_value is Dictionary:
			result.append(athlete_value)
	return result

static func player_calendar(season: Dictionary) -> Array[Dictionary]:
	var calendar: Array[Dictionary] = []
	var queue: Array = season.get("event_queue", [])
	var current_index: int = int(season.get("current_event_index", 0))
	var player_id: String = String(Dictionary(season.get("world", {})).get("player_club_id", PLAYER_CLUB_ID))
	for event_index in range(queue.size()):
		var event: Dictionary = queue[event_index]
		var match_data: Dictionary = {}
		var competition_name: String = "Liga"
		if String(event.get("type", "")) == "league":
			var division: Dictionary = division_by_id(season, String(event.get("division_id", "")))
			match_data = _player_match_in(round_by_number(division, int(event.get("round", 0))), player_id)
			var tier_index: int = clampi(int(division.get("tier_index", 0)), 0, COMPETITION_TIERS.size() - 1)
			competition_name = String(COMPETITION_TIERS[tier_index].name)
		else:
			var tournament: Dictionary = tournament_by_id(season, String(event.get("tournament_id", "")))
			competition_name = String(tournament.get("name", "Torneio"))
			match_data = _player_match_in(tournament_round(tournament, String(event.get("stage", ""))), player_id)
		var item: Dictionary = match_data.duplicate(true) if not match_data.is_empty() else {
			"id":"calendar_%03d" % event_index, "status":MATCH_FINISHED if event_index < current_index else MATCH_SCHEDULED,
			"result":{}, "club_a_id":"", "club_b_id":"", "rules":{},
		}
		var player_is_a: bool = String(item.get("club_a_id", "")) == player_id
		var opponent_id: String = String(item.get("club_b_id", "")) if player_is_a else String(item.get("club_a_id", ""))
		var opponent: Dictionary = club_by_id(season, opponent_id)
		item["event_index"] = event_index
		item["event_type"] = String(event.get("type", ""))
		item["competition"] = competition_name
		item["stage"] = String(event.get("label", "Evento"))
		item["date_label"] = "SEMANA %02d" % (event_index + 1)
		item["opponent_club_id"] = opponent_id
		item["opponent_club"] = String(opponent.get("name", "A definir"))
		item["participating"] = not match_data.is_empty()
		item["venue"] = "CASA" if player_is_a else "FORA"
		item["location"] = String(opponent.get("city", "Circuito"))
		item["is_next"] = event_index == current_index
		var result: Dictionary = item.get("result", {})
		if not result.is_empty():
			item["won"] = String(result.get("winner_id", "")) == player_id
			item["player_frames"] = int(result.get("club_a_frames", 0)) if player_is_a else int(result.get("club_b_frames", 0))
			item["opponent_frames"] = int(result.get("club_b_frames", 0)) if player_is_a else int(result.get("club_a_frames", 0))
		calendar.append(item)
	return calendar

static func _create_player_club(value: Dictionary, reputation: int) -> Dictionary:
	var roster: Array = value.get("roster", CareerAthleteManager.starter_roster())
	var club: Dictionary = {
		"id":PLAYER_CLUB_ID, "name":String(value.get("name", "Clube Aurora")), "short":String(value.get("short", "AUR")),
		"city":String(value.get("city", "São Paulo")), "profile":"player", "division_id":String(value.get("division_id", "")),
		"reputation":clampi(int(value.get("reputation", reputation)), 0, 100), "fan_reputation":clampi(int(value.get("fan_reputation", 55)), 0, 100),
		"popularity":clampi(int(value.get("popularity", 42)), 0, 100), "prestige":clampi(int(value.get("prestige", reputation)), 0, 100),
		"money":maxi(0, int(value.get("money", 55000))), "morale":clampi(int(value.get("morale", 65)), 0, 100),
		"form":Array(value.get("form", [])), "roster":roster, "injuries":Array(value.get("injuries", [])),
		"facilities":Dictionary(value.get("facilities", {"training":0, "academy":0, "analysis":0, "recovery":0, "arena":0})),
		"stats":Dictionary(value.get("stats", {"played":0, "wins":0, "losses":0, "frames_for":0, "frames_against":0, "titles":0, "promotions":0, "relegations":0})),
		"transfer_profile":"balanced", "history":Array(value.get("history", [])), "level":int(value.get("level", 1)), "seed":int(value.get("seed", 31771)),
	}
	for athlete: Dictionary in club.roster:
		athlete["club_id"] = PLAYER_CLUB_ID
	club["squad_quality"] = CareerClubManager.squad_quality(club)
	return club

static func _create_world(player_club: Dictionary, seed_value: int) -> Dictionary:
	var clubs: Dictionary = {}
	var divisions: Array[Dictionary] = []
	var desired_tier: Dictionary = competition_for_reputation(int(player_club.get("reputation", 0)))
	var player_division_index: int = maxi(0, COMPETITION_TIERS.find(desired_tier))
	var identity_cursor: int = 0
	for division_index in range(CareerConfig.DIVISION_COUNT):
		var club_ids: Array[String] = []
		for club_index in range(CareerConfig.CLUBS_PER_DIVISION):
			if division_index == player_division_index and club_index == 0:
				player_club["division_id"] = "division_%d" % (division_index + 1)
				clubs[PLAYER_CLUB_ID] = player_club
				club_ids.append(PLAYER_CLUB_ID)
				identity_cursor += 1
				continue
			var identity: Dictionary = CareerConfig.CLUB_IDENTITIES[identity_cursor % CareerConfig.CLUB_IDENTITIES.size()]
			var club: Dictionary = CareerClubManager.create_club(identity, division_index, club_index, seed_value + identity_cursor * 13007)
			while clubs.has(String(club.id)):
				club["id"] = "%s_x" % String(club.id)
			for athlete: Dictionary in club.roster:
				athlete["club_id"] = String(club.id)
			clubs[String(club.id)] = club
			club_ids.append(String(club.id))
			identity_cursor += 1
		divisions.append({"id":"division_%d" % (division_index + 1), "tier_index":division_index, "club_ids":club_ids})
	var world: Dictionary = {"clubs":clubs, "divisions":divisions, "player_club_id":PLAYER_CLUB_ID, "free_agents":[], "generated_players":0}
	_generate_free_agents(world, 1, seed_value)
	return world

static func _season_from_world(number: int, world_value: Dictionary, seed_value: int, carry: Dictionary) -> Dictionary:
	var world: Dictionary = world_value.duplicate(true)
	var divisions: Array = world.get("divisions", [])
	for division: Dictionary in divisions:
		division["rounds"] = _generate_double_round_robin(Array(division.club_ids), String(division.id), int(division.tier_index), number, seed_value)
		division["table"] = _create_table(Array(division.club_ids))
		division["current_round"] = 1
		division["finished"] = false
	world["divisions"] = divisions
	var player_id: String = String(world.get("player_club_id", PLAYER_CLUB_ID))
	var player_division_id: String = "division_1"
	for division: Dictionary in divisions:
		if Array(division.club_ids).has(player_id):
			player_division_id = String(division.id)
			break
	world["player_division_id"] = player_division_id
	var tournaments: Array[Dictionary] = _create_tournaments(world, number, seed_value, carry)
	var event_queue: Array[Dictionary] = _create_event_queue(player_division_id, tournaments)
	var player_division_index: int = int(division_by_id({"world":world}, player_division_id).get("tier_index", 0))
	var tier: Dictionary = COMPETITION_TIERS[player_division_index]
	var season: Dictionary = {
		"career_structure_version":CareerConfig.STATE_VERSION, "number":number, "week":1,
		"competition_id":String(tier.id), "competition":String(tier.name), "tier":tier.duplicate(true),
		"division_id":player_division_id, "world":world, "tournaments":tournaments, "event_queue":event_queue,
		"current_event_index":0, "current_match_index":0, "wins":0, "losses":0, "points":0,
		"league_wins":0, "league_losses":0, "league_played":0, "league_position":CareerConfig.CLUBS_PER_DIVISION,
		"frames_for":0, "frames_against":0, "form":[], "last_round_results":[], "finished":false,
		"seed":seed_value, "season_report":{}, "schedule":event_queue,
	}
	_advance_non_playable_events(season)
	_sync_legacy_summary(season)
	return season

static func _generate_double_round_robin(club_ids_value: Array, division_id: String, _tier_index: int, season_number: int, _seed_value: int) -> Array[Dictionary]:
	var rotation: Array = club_ids_value.duplicate()
	var rounds: Array[Dictionary] = []
	var club_count: int = rotation.size()
	for round_index in range(club_count - 1):
		var matches: Array[Dictionary] = []
		for pair_index in range(floori(float(club_count) / 2.0)):
			var left: String = String(rotation[pair_index])
			var right: String = String(rotation[club_count - 1 - pair_index])
			var swap_home: bool = (round_index + pair_index) % 2 == 1
			var home_id: String = right if swap_home else left
			var away_id: String = left if swap_home else right
			matches.append(_new_match("%s_s%02d_r%02d_m%02d" % [division_id, season_number, round_index + 1, pair_index + 1], "league", division_id, round_index + 1, home_id, away_id, CareerConfig.LEAGUE_RULES))
		rounds.append({"number":round_index + 1, "turn":1, "status":MATCH_SCHEDULED, "matches":matches, "stats_applied":false})
		var last_value: Variant = rotation.pop_back()
		rotation.insert(1, last_value)
	var first_leg_count: int = rounds.size()
	for round_index in range(first_leg_count):
		var first_round: Dictionary = rounds[round_index]
		var return_matches: Array[Dictionary] = []
		for match_data: Dictionary in first_round.matches:
			return_matches.append(_new_match("%s_s%02d_r%02d_m%02d" % [division_id, season_number, first_leg_count + round_index + 1, return_matches.size() + 1], "league", division_id, first_leg_count + round_index + 1, String(match_data.club_b_id), String(match_data.club_a_id), CareerConfig.LEAGUE_RULES))
		rounds.append({"number":first_leg_count + round_index + 1, "turn":2, "status":MATCH_SCHEDULED, "matches":return_matches, "stats_applied":false})
	return rounds

static func _new_match(match_id: String, event_type: String, competition_id: String, round_number: int, club_a_id: String, club_b_id: String, rules: Dictionary) -> Dictionary:
	return {
		"id":match_id, "match_id":match_id, "event_type":event_type, "competition_id":competition_id,
		"round":round_number, "club_a_id":club_a_id, "club_b_id":club_b_id, "home_club_id":club_a_id, "away_club_id":club_b_id,
		"status":MATCH_SCHEDULED, "rules":rules.duplicate(true), "result":{}, "winner_id":"", "loser_id":"",
	}

static func _create_table(club_ids: Array) -> Dictionary:
	var table: Dictionary = {}
	for club_id_value: Variant in club_ids:
		var club_id: String = String(club_id_value)
		table[club_id] = _empty_table_row(club_id)
	return table

static func _empty_table_row(club_id: String) -> Dictionary:
	return {"club_id":club_id, "played":0, "wins":0, "losses":0, "points":0, "frames_for":0, "frames_against":0, "frame_difference":0}

static func _create_tournaments(world: Dictionary, season_number: int, seed_value: int, carry: Dictionary) -> Array[Dictionary]:
	var all_ids: Array[String] = []
	for division: Dictionary in world.get("divisions", []):
		for club_id_value: Variant in division.club_ids:
			all_ids.append(String(club_id_value))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value ^ season_number * 0x435550
	_shuffle(all_ids, rng)
	var player_id: String = String(world.get("player_club_id", PLAYER_CLUB_ID))
	var national_ids: Array[String] = [player_id]
	for club_id: String in all_ids:
		if club_id != player_id and national_ids.size() < 32:
			national_ids.append(club_id)
	var world_ids: Array[String] = []
	for qualifier_value: Variant in Array(carry.get("world_qualifiers", [])):
		var qualifier_id: String = String(qualifier_value)
		if all_ids.has(qualifier_id) and not world_ids.has(qualifier_id):
			world_ids.append(qualifier_id)
	var top_division: Dictionary = Dictionary(Array(world.get("divisions", []))[-1])
	for club_id_value: Variant in Array(top_division.club_ids):
		var club_id: String = String(club_id_value)
		if not world_ids.has(club_id) and world_ids.size() < 16:
			world_ids.append(club_id)
	for club_id: String in all_ids:
		if not world_ids.has(club_id) and world_ids.size() < 16:
			world_ids.append(club_id)
	return [
		_create_tournament("national_cup_%02d" % season_number, "Copa Nacional de Sinuca", national_ids, CUP_STAGE_ORDER, CareerConfig.CUP_STAGE_RULES, seed_value ^ 0x4E4154),
		_create_tournament("world_cup_%02d" % season_number, "Torneio Mundial de Clubes", world_ids, WORLD_STAGE_ORDER, CareerConfig.WORLD_STAGE_RULES, seed_value ^ 0x574F52),
	]

static func _create_tournament(tournament_id: String, name: String, participant_ids: Array[String], stage_order: Array[String], rules_by_stage: Dictionary, seed_value: int) -> Dictionary:
	var participants: Array[String] = participant_ids.duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	_shuffle(participants, rng)
	var first_stage: String = stage_order[0]
	var tournament: Dictionary = {
		"id":tournament_id, "name":name, "status":"active", "participants":participants,
		"stage_order":stage_order.duplicate(), "rules_by_stage":rules_by_stage.duplicate(true), "rounds":[],
		"current_stage":first_stage, "champion_id":"", "runner_up_id":"", "history":[], "seed":seed_value,
	}
	tournament.rounds.append(_create_tournament_round(tournament, first_stage, participants))
	return tournament

static func _create_tournament_round(tournament: Dictionary, stage: String, entrants: Array[String]) -> Dictionary:
	var matches: Array[Dictionary] = []
	var rules: Dictionary = Dictionary(tournament.rules_by_stage).get(stage, CareerConfig.match_rules(7, 1.2, stage))
	for index in range(0, entrants.size(), 2):
		if index + 1 >= entrants.size():
			break
		matches.append(_new_match("%s_%s_%02d" % [String(tournament.id), stage, floori(float(index) / 2.0) + 1], "tournament", String(tournament.id), 0, entrants[index], entrants[index + 1], rules))
	return {"stage":stage, "label":String(rules.get("label", stage)), "status":MATCH_SCHEDULED, "matches":matches, "stats_applied":false}

static func _create_event_queue(player_division_id: String, tournaments: Array[Dictionary]) -> Array[Dictionary]:
	var queue: Array[Dictionary] = []
	var national: Dictionary = tournaments[0]
	var world: Dictionary = tournaments[1]
	var national_at := {2:"round_of_32", 6:"round_of_16", 10:"quarterfinal", 14:"semifinal", 18:"final"}
	var world_at := {4:"round_of_16", 8:"quarterfinal", 12:"semifinal", 16:"final"}
	var league_rounds: int = (CareerConfig.CLUBS_PER_DIVISION - 1) * 2
	for round_number in range(1, league_rounds + 1):
		queue.append({"type":"league", "division_id":player_division_id, "round":round_number, "label":"Rodada %d" % round_number})
		if national_at.has(round_number):
			queue.append({"type":"tournament", "tournament_id":String(national.id), "stage":String(national_at[round_number]), "label":"%s • %s" % [String(national.name), String(national_at[round_number])]})
		if world_at.has(round_number):
			queue.append({"type":"tournament", "tournament_id":String(world.id), "stage":String(world_at[round_number]), "label":"%s • %s" % [String(world.name), String(world_at[round_number])]})
	return queue

static func _complete_league_event(season: Dictionary, event: Dictionary) -> void:
	var player_division_id: String = String(event.division_id)
	var round_number: int = int(event.round)
	for division: Dictionary in Dictionary(season.world).get("divisions", []):
		var division_round: Dictionary = round_by_number(division, round_number)
		if division_round.is_empty() or bool(division_round.get("stats_applied", false)):
			continue
		for match_data: Dictionary in division_round.matches:
			if String(match_data.status) == MATCH_FINISHED:
				continue
			var result: Dictionary = _simulate_match_for_state(season, match_data, float(round_number - 1) / maxf(1.0, float((CareerConfig.CLUBS_PER_DIVISION - 1) * 2)))
			_finish_match(match_data, result)
		_apply_completed_round(season, division, division_round)
		division["current_round"] = round_number + 1
		division["finished"] = round_number >= Array(division.rounds).size()
		if String(division.id) == player_division_id:
			season["last_round_results"] = Array(division_round.matches).duplicate(true)

static func _complete_tournament_event(season: Dictionary, event: Dictionary) -> void:
	var tournament: Dictionary = tournament_by_id(season, String(event.tournament_id))
	var round_data: Dictionary = tournament_round(tournament, String(event.stage))
	if round_data.is_empty():
		return
	for match_data: Dictionary in round_data.matches:
		if String(match_data.status) == MATCH_FINISHED:
			continue
		_finish_match(match_data, _simulate_match_for_state(season, match_data, 0.72))
	_apply_tournament_round_stats(season, tournament, round_data)
	_advance_tournament(tournament, String(event.stage))
	if String(tournament.get("status", "")) == "completed" and Array(tournament.get("history", [])).is_empty():
		var champion: Dictionary = club_by_id(season, String(tournament.get("champion_id", "")))
		var runner_up: Dictionary = club_by_id(season, String(tournament.get("runner_up_id", "")))
		if not champion.is_empty():
			var champion_stats: Dictionary = champion.get("stats", {})
			champion_stats["titles"] = int(champion_stats.get("titles", 0)) + 1
			champion["stats"] = champion_stats
			var champion_athlete: Dictionary = CareerClubManager.best_available_athlete(champion)
			if not champion_athlete.is_empty():
				champion_athlete["titles"] = int(champion_athlete.get("titles", 0)) + 1
		if not runner_up.is_empty():
			var finalist: Dictionary = CareerClubManager.best_available_athlete(runner_up)
			if not finalist.is_empty():
				finalist["finals"] = int(finalist.get("finals", 0)) + 1
		var history: Array = tournament.get("history", [])
		history.append({"season":int(season.number), "champion_id":String(tournament.get("champion_id", "")), "runner_up_id":String(tournament.get("runner_up_id", ""))})
		tournament["history"] = history

static func _advance_non_playable_events(season: Dictionary) -> void:
	while true:
		var event: Dictionary = current_event(season)
		if event.is_empty():
			season["finished"] = true
			return
		var match_data: Dictionary = next_match(season)
		if not match_data.is_empty() and String(match_data.status) != MATCH_FINISHED:
			return
		if String(event.type) == "league":
			_complete_league_event(season, event)
		else:
			_complete_tournament_event(season, event)
		season["current_event_index"] = int(season.get("current_event_index", 0)) + 1

static func _simulate_match_for_state(season: Dictionary, match_data: Dictionary, season_progress: float) -> Dictionary:
	var club_a: Dictionary = club_by_id(season, String(match_data.club_a_id))
	var club_b: Dictionary = club_by_id(season, String(match_data.club_b_id))
	var seed_value: int = int(season.get("seed", 1)) ^ absi(hash(String(match_data.id))) ^ int(season.number) * 7919
	return CareerMatchSimulationManager.simulate_match(club_a, club_b, Dictionary(match_data.rules), seed_value, {"season_progress":season_progress})

static func _finish_match(match_data: Dictionary, result: Dictionary) -> void:
	if String(match_data.get("status", "")) == MATCH_FINISHED:
		return
	match_data["status"] = MATCH_FINISHED
	match_data["result"] = result.duplicate(true)
	match_data["winner_id"] = String(result.get("winner_id", ""))
	match_data["loser_id"] = String(result.get("loser_id", ""))

static func _apply_completed_round(season: Dictionary, division: Dictionary, round_data: Dictionary) -> void:
	if bool(round_data.get("stats_applied", false)):
		return
	for match_data: Dictionary in round_data.matches:
		if String(match_data.status) != MATCH_FINISHED:
			return
	var table: Dictionary = division.table
	for match_data: Dictionary in round_data.matches:
		var result: Dictionary = match_data.result
		var club_a_id: String = String(match_data.club_a_id)
		var club_b_id: String = String(match_data.club_b_id)
		var score_a: int = int(result.get("club_a_frames", result.get("home_score", 0)))
		var score_b: int = int(result.get("club_b_frames", result.get("away_score", 0)))
		var winner_id: String = String(result.winner_id)
		_update_table_row(table[club_a_id], winner_id == club_a_id, score_a, score_b)
		_update_table_row(table[club_b_id], winner_id == club_b_id, score_b, score_a)
		_apply_club_and_athlete_result(season, club_a_id, club_b_id, winner_id == club_a_id, score_a, score_b, String(match_data.competition_id), float(Dictionary(match_data.rules).get("importance", 1.0)))
		_apply_club_and_athlete_result(season, club_b_id, club_a_id, winner_id == club_b_id, score_b, score_a, String(match_data.competition_id), float(Dictionary(match_data.rules).get("importance", 1.0)))
	round_data["stats_applied"] = true
	round_data["status"] = MATCH_FINISHED

static func _apply_tournament_round_stats(season: Dictionary, tournament: Dictionary, round_data: Dictionary) -> void:
	if bool(round_data.get("stats_applied", false)):
		return
	for match_data: Dictionary in round_data.matches:
		if String(match_data.status) != MATCH_FINISHED:
			return
	for match_data: Dictionary in round_data.matches:
		var result: Dictionary = match_data.result
		var club_a_id: String = String(match_data.club_a_id)
		var club_b_id: String = String(match_data.club_b_id)
		var score_a: int = int(result.get("club_a_frames", 0))
		var score_b: int = int(result.get("club_b_frames", 0))
		var winner_id: String = String(result.winner_id)
		_apply_club_and_athlete_result(season, club_a_id, club_b_id, winner_id == club_a_id, score_a, score_b, String(tournament.id), float(Dictionary(match_data.rules).get("importance", 1.2)))
		_apply_club_and_athlete_result(season, club_b_id, club_a_id, winner_id == club_b_id, score_b, score_a, String(tournament.id), float(Dictionary(match_data.rules).get("importance", 1.2)))
	round_data["stats_applied"] = true
	round_data["status"] = MATCH_FINISHED

static func _apply_club_and_athlete_result(season: Dictionary, club_id: String, opponent_id: String, won: bool, frames_for: int, frames_against: int, competition_id: String, importance: float) -> void:
	var club: Dictionary = club_by_id(season, club_id)
	if club.is_empty():
		return
	CareerClubManager.apply_match_result(club, won, frames_for, frames_against)
	var athlete: Dictionary = CareerClubManager.best_available_athlete(club)
	if not athlete.is_empty():
		CareerAthleteManager.apply_match_result(athlete, won, importance, frames_for, frames_against, opponent_id, competition_id)
		var opponent: Dictionary = CareerClubManager.best_available_athlete(club_by_id(season, opponent_id))
		var quality_difference: int = int(opponent.get("overall", 50)) - int(athlete.get("overall", 50))
		var quality_bonus: int = roundi((4.0 + maxf(0.0, float(quality_difference)) * 0.55) * importance) if won else -roundi(2.0 * importance)
		athlete["ranking_bonus"] = clampi(int(athlete.get("ranking_bonus", 0)) + quality_bonus, -300, 5000)

static func _update_table_row(row: Dictionary, won: bool, frames_for: int, frames_against: int) -> void:
	row["played"] = int(row.get("played", 0)) + 1
	row["wins"] = int(row.get("wins", 0)) + (1 if won else 0)
	row["losses"] = int(row.get("losses", 0)) + (0 if won else 1)
	row["points"] = int(row.get("points", 0)) + (CareerConfig.LEAGUE_WIN_POINTS if won else CareerConfig.LEAGUE_LOSS_POINTS)
	row["frames_for"] = int(row.get("frames_for", 0)) + frames_for
	row["frames_against"] = int(row.get("frames_against", 0)) + frames_against
	row["frame_difference"] = int(row.frames_for) - int(row.frames_against)

static func _advance_tournament(tournament: Dictionary, completed_stage: String) -> void:
	var round_data: Dictionary = tournament_round(tournament, completed_stage)
	var winners: Array[String] = []
	for match_data: Dictionary in round_data.get("matches", []):
		if String(match_data.status) == MATCH_FINISHED:
			winners.append(String(match_data.winner_id))
	var stage_order: Array = tournament.get("stage_order", [])
	var stage_index: int = stage_order.find(completed_stage)
	if stage_index < 0 or stage_index >= stage_order.size() - 1 or winners.size() <= 1:
		tournament["status"] = "completed"
		tournament["champion_id"] = winners[0] if not winners.is_empty() else ""
		if not round_data.matches.is_empty():
			var final_match: Dictionary = round_data.matches[0]
			tournament["runner_up_id"] = String(final_match.loser_id)
		return
	var next_stage: String = String(stage_order[stage_index + 1])
	if tournament_round(tournament, next_stage).is_empty():
		tournament.rounds.append(_create_tournament_round(tournament, next_stage, winners))
	tournament["current_stage"] = next_stage

static func _player_match_in(round_data: Dictionary, player_id: String) -> Dictionary:
	if round_data.is_empty():
		return {}
	for match_data: Dictionary in round_data.get("matches", []):
		if String(match_data.club_a_id) == player_id or String(match_data.club_b_id) == player_id:
			return match_data
	return {}

static func _standing_precedes(left: Dictionary, right: Dictionary, division: Dictionary) -> bool:
	if int(left.points) != int(right.points):
		return int(left.points) > int(right.points)
	if int(left.wins) != int(right.wins):
		return int(left.wins) > int(right.wins)
	var direct: String = _head_to_head_winner(division, String(left.club_id), String(right.club_id))
	if not direct.is_empty():
		return direct == String(left.club_id)
	if int(left.frame_difference) != int(right.frame_difference):
		return int(left.frame_difference) > int(right.frame_difference)
	if int(left.frames_for) != int(right.frames_for):
		return int(left.frames_for) > int(right.frames_for)
	return String(left.club_id) < String(right.club_id)

static func _head_to_head_winner(division: Dictionary, club_a_id: String, club_b_id: String) -> String:
	var wins_a: int = 0
	var wins_b: int = 0
	for round_data: Dictionary in division.get("rounds", []):
		for match_data: Dictionary in round_data.get("matches", []):
			if String(match_data.status) != MATCH_FINISHED:
				continue
			var same_pair: bool = (String(match_data.club_a_id) == club_a_id and String(match_data.club_b_id) == club_b_id) or (String(match_data.club_a_id) == club_b_id and String(match_data.club_b_id) == club_a_id)
			if same_pair:
				wins_a += 1 if String(match_data.winner_id) == club_a_id else 0
				wins_b += 1 if String(match_data.winner_id) == club_b_id else 0
	return club_a_id if wins_a > wins_b else (club_b_id if wins_b > wins_a else "")

static func _zone_for_position(position: int, tier_index: int, club_count: int) -> String:
	if tier_index == CareerConfig.DIVISION_COUNT - 1 and position <= 2:
		return "world"
	if tier_index < CareerConfig.DIVISION_COUNT - 1 and position <= CareerConfig.DIRECT_PROMOTION_COUNT:
		return "direct_promotion"
	if tier_index < CareerConfig.DIVISION_COUNT - 1 and position >= CareerConfig.PLAYOFF_FIRST_POSITION and position <= CareerConfig.PLAYOFF_LAST_POSITION:
		return "playoffs"
	if tier_index > 0 and position > club_count - CareerConfig.RELEGATION_COUNT:
		return "relegation"
	return "neutral"

static func _simulate_playoffs(season: Dictionary, division: Dictionary, table: Array[Dictionary]) -> Dictionary:
	if table.size() < CareerConfig.PLAYOFF_LAST_POSITION:
		return {}
	var ids: Array[String] = [String(table[3].club_id), String(table[4].club_id), String(table[5].club_id), String(table[6].club_id)]
	var rules: Dictionary = CareerConfig.match_rules(9, 1.45, "Playoff de acesso")
	var semifinal_one: Dictionary = CareerMatchSimulationManager.simulate_match(club_by_id(season, ids[0]), club_by_id(season, ids[3]), rules, absi(hash("playoff:%d:%s:1" % [int(season.number), String(division.id)])))
	var semifinal_two: Dictionary = CareerMatchSimulationManager.simulate_match(club_by_id(season, ids[1]), club_by_id(season, ids[2]), rules, absi(hash("playoff:%d:%s:2" % [int(season.number), String(division.id)])))
	var final_result: Dictionary = CareerMatchSimulationManager.simulate_match(club_by_id(season, String(semifinal_one.winner_id)), club_by_id(season, String(semifinal_two.winner_id)), CareerConfig.match_rules(11, 1.58, "Final do playoff"), absi(hash("playoff:%d:%s:final" % [int(season.number), String(division.id)])))
	return {"division_id":String(division.id), "semifinals":[semifinal_one, semifinal_two], "final":final_result, "champion_id":String(final_result.winner_id)}

static func _sync_legacy_summary(season: Dictionary) -> void:
	var rows: Array[Dictionary] = standings(season)
	var player_row: Dictionary = {}
	for row: Dictionary in rows:
		if bool(row.player):
			player_row = row
			break
	if not player_row.is_empty():
		season["league_played"] = int(player_row.played)
		season["league_wins"] = int(player_row.wins)
		season["league_losses"] = int(player_row.losses)
		season["points"] = int(player_row.points)
		season["frames_for"] = int(player_row.frames_for)
		season["frames_against"] = int(player_row.frames_against)
		season["league_position"] = int(player_row.get("position", rows.size()))
		season["form"] = Array(player_row.form).duplicate()
	season["wins"] = int(season.get("league_wins", 0))
	season["losses"] = int(season.get("league_losses", 0))
	season["current_match_index"] = int(season.get("current_event_index", 0))
	season["week"] = int(season.get("current_event_index", 0)) + 1
	season["schedule"] = season.get("event_queue", [])
	season["finished"] = int(season.get("current_event_index", 0)) >= Array(season.get("event_queue", [])).size()

static func _process_world_rosters(world: Dictionary, season_number: int, seed_value: int) -> void:
	var clubs: Dictionary = world.get("clubs", {})
	var generated_count: int = int(world.get("generated_players", 0))
	var released_agents: Array[Dictionary] = []
	var player_id: String = String(world.get("player_club_id", PLAYER_CLUB_ID))
	for club_id_value: Variant in clubs:
		var club: Dictionary = clubs[club_id_value]
		var retained: Array[Dictionary] = []
		for athlete: Dictionary in club.get("roster", []):
			var facilities: Dictionary = club.get("facilities", {})
			var outcome: Dictionary = CareerAthleteManager.process_new_season(athlete, int(facilities.get("training", 0)), 1, season_number)
			if bool(outcome.retired):
				continue
			var contract_expired: bool = int(athlete.get("contract_seasons", 0)) <= 0
			var release_roll: int = absi(hash("release:%s:%d" % [String(athlete.id), season_number])) % 100
			if String(club.get("id", "")) != player_id and contract_expired and release_roll < 28:
				athlete["club_id"] = ""
				athlete["current_club"] = "Sem clube"
				released_agents.append(athlete)
				continue
			if String(club.get("id", "")) != player_id and contract_expired:
				athlete["contract_seasons"] = 2 + release_roll % 3
				athlete["salary"] = roundi(float(athlete.get("salary", 1000)) * (1.03 + float(release_roll % 10) / 100.0))
			retained.append(athlete)
		while retained.size() < CareerConfig.SQUAD_SIZE:
			generated_count += 1
			var division_index: int = clampi(int(String(club.get("division_id", "division_1")).trim_prefix("division_")) - 1, 0, CareerConfig.DIVISION_COUNT - 1)
			var athlete: Dictionary = CareerAthleteManager.generate_athlete("regen_s%02d_%05d" % [season_number, generated_count], String(club.get("id", "")), division_index, retained.size(), seed_value + generated_count * 3571)
			athlete["age"] = 17 + generated_count % 4
			athlete["potential"] = clampi(int(athlete.overall) + 8 + generated_count % 10, int(athlete.overall), 99)
			retained.append(athlete)
		club["roster"] = retained
		club["squad_quality"] = CareerClubManager.squad_quality(club)
		var form_wins: int = Array(club.get("form", [])).count("V")
		var business_shift: int = (absi(hash("business:%s:%d" % [String(club.id), season_number])) % 24001) - 12000
		club["money"] = maxi(0, int(club.get("money", 0)) + business_shift + form_wins * 3500 - (CareerConfig.MAX_RECENT_FORM - form_wins) * 1800)
		club["morale"] = clampi(int(club.get("morale", 65)) + form_wins - 2, 20, 95)
		club["reputation"] = clampi(int(club.get("reputation", 20)) + (1 if form_wins >= 4 else (-1 if form_wins <= 1 else 0)), 5, 99)
	world["generated_players"] = generated_count
	world["free_agents"] = released_agents
	_generate_free_agents(world, season_number, seed_value)

static func _generate_free_agents(world: Dictionary, season_number: int, seed_value: int) -> void:
	var free_agents: Array[Dictionary] = []
	for athlete_value: Variant in Array(world.get("free_agents", [])):
		if athlete_value is Dictionary and free_agents.size() < CareerConfig.FREE_AGENT_COUNT:
			free_agents.append(athlete_value)
	var preserved_count: int = free_agents.size()
	var missing_count: int = CareerConfig.FREE_AGENT_COUNT - free_agents.size()
	for generated_index in range(missing_count):
		var index: int = generated_index + preserved_count
		var division_index: int = clampi(floori(float(index) / 5.0), 0, CareerConfig.DIVISION_COUNT - 1)
		var athlete: Dictionary = CareerAthleteManager.generate_athlete("free_s%02d_%03d" % [season_number, index], "", division_index, index % CareerConfig.SQUAD_SIZE, seed_value + season_number * 1901 + index * 613)
		athlete["club_id"] = ""
		athlete["current_club"] = "Sem clube"
		athlete["contract_seasons"] = 0
		free_agents.append(athlete)
	world["free_agents"] = free_agents

static func _shuffle(values: Array, rng: RandomNumberGenerator) -> void:
	for index in range(values.size() - 1, 0, -1):
		var swap_index: int = rng.randi_range(0, index)
		var temporary: Variant = values[index]
		values[index] = values[swap_index]
		values[swap_index] = temporary
