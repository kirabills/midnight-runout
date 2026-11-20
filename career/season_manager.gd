class_name CareerSeasonManager
extends RefCounted

const PLAYER_ID := "player"
const MATCH_SCHEDULED := "scheduled"
const MATCH_FINISHED := "finished"

static func create_season(season_number: int = 1, seed_value: int = 31771, player_name: String = "Você") -> Dictionary:
	var competitors: Dictionary = _generate_competitors(seed_value, player_name)
	return _build_season(season_number, seed_value, competitors)

static func create_next_season(previous_season: Dictionary, player_name: String = "Você", seed_value: int = 31771) -> Dictionary:
	if String(previous_season.get("phase", "regular")) == "playoffs" and not bool(previous_season.get("finished", false)):
		return {}
	if not bool(previous_season.get("finalized", false)):
		finalize_season(previous_season)
	var previous_world: Dictionary = previous_season.get("world", {})
	var competitors: Dictionary = Dictionary(previous_world.get("competitors", {})).duplicate(true)
	if competitors.is_empty():
		competitors = _generate_competitors(seed_value, player_name)
	var final_report: Dictionary = previous_season.get("final_report", {})
	var promotions: Dictionary = final_report.get("promotions", {})
	var relegations: Dictionary = final_report.get("relegations", {})
	for tier in range(CareerConfig.DIVISION_COUNT - 1):
		var promoted_ids: Array = promotions.get(tier, promotions.get(str(tier), []))
		var relegated_ids: Array = relegations.get(tier + 1, relegations.get(str(tier + 1), []))
		for competitor_id_value: Variant in promoted_ids:
			_set_competitor_division(competitors, String(competitor_id_value), tier + 1)
		for competitor_id_value: Variant in relegated_ids:
			_set_competitor_division(competitors, String(competitor_id_value), tier)
	for competitor_value: Variant in competitors.values():
		var competitor: Dictionary = competitor_value
		competitor["form"] = []
		competitor["season_wins"] = 0
		competitor["season_losses"] = 0
		competitor["season_frames_for"] = 0
		competitor["season_frames_against"] = 0
	var player: Dictionary = competitors.get(PLAYER_ID, {})
	if not player.is_empty():
		player["name"] = player_name
	return _build_season(int(previous_season.get("number", 1)) + 1, seed_value, competitors)

static func next_match(season: Dictionary) -> Dictionary:
	if String(season.get("phase", "regular")) == "playoffs":
		return LeaguePlayoffs.next_match(season)
	if bool(season.get("finished", false)):
		return {}
	var division: Dictionary = player_division(season)
	if division.is_empty():
		return {}
	var round_number: int = int(season.get("current_round", 1))
	var round_data: Dictionary = round_by_number(division, round_number)
	for match_value: Variant in round_data.get("matches", []):
		var match_data: Dictionary = match_value
		if String(match_data.get("player_a_id", "")) == PLAYER_ID or String(match_data.get("player_b_id", "")) == PLAYER_ID:
			return match_data
	return {}

static func current_event(season: Dictionary) -> Dictionary:
	var match_data: Dictionary = next_match(season)
	if match_data.is_empty():
		return {}
	return {
		"type":"league", "round":int(season.get("current_round", 1)),
		"label":"Rodada %d" % int(season.get("current_round", 1)),
	}

static func record_result(season: Dictionary, player_won: bool, result_value: Dictionary, expected_match_id: String = "") -> bool:
	if String(season.get("phase", "regular")) == "playoffs":
		return LeaguePlayoffs.record_result(season, player_won, result_value, expected_match_id)
	var player_match: Dictionary = next_match(season)
	if player_match.is_empty() or String(player_match.get("status", "")) == MATCH_FINISHED:
		return false
	if not expected_match_id.is_empty() and String(player_match.get("id", "")) != expected_match_id:
		return false
	var round_number: int = int(season.get("current_round", 1))
	var world: Dictionary = season.get("world", {})
	for division_value: Variant in world.get("divisions", []):
		var division: Dictionary = division_value
		var round_data: Dictionary = round_by_number(division, round_number)
		for match_value: Variant in round_data.get("matches", []):
			var match_data: Dictionary = match_value
			if String(match_data.get("status", "")) == MATCH_FINISHED:
				continue
			var includes_player: bool = String(match_data.get("player_a_id", "")) == PLAYER_ID or String(match_data.get("player_b_id", "")) == PLAYER_ID
			var result: Dictionary
			if includes_player:
				result = _legal_player_result(match_data, player_won, result_value)
			else:
				result = _simulate_match(season, match_data, round_number)
			_finish_match(match_data, result)
		_apply_completed_round(season, division, round_data)
		division["current_round"] = round_number + 1
		division["finished"] = round_number >= Array(division.get("rounds", [])).size()
	season["last_round_results"] = Array(round_by_number(player_division(season), round_number).get("matches", [])).duplicate(true)
	season["current_round"] = round_number + 1
	season["finished"] = round_number >= league_round_count()
	if bool(season["finished"]):
		LeaguePlayoffs.begin(season)
	return true

static func standings(season: Dictionary, division_id: String = "") -> Array[Dictionary]:
	var division: Dictionary = division_by_id(season, division_id) if not division_id.is_empty() else player_division(season)
	if division.is_empty():
		return []
	var table: Dictionary = division.get("table", {})
	var rows: Array[Dictionary] = []
	for competitor_id_value: Variant in division.get("competitor_ids", []):
		var competitor_id: String = String(competitor_id_value)
		var row: Dictionary = Dictionary(table.get(competitor_id, {})).duplicate(true)
		var competitor: Dictionary = competitor_by_id(season, competitor_id)
		row["name"] = String(competitor.get("name", "Jogador"))
		row["player"] = competitor_id == PLAYER_ID
		row["frame_difference"] = int(row.get("frames_for", 0)) - int(row.get("frames_against", 0))
		rows.append(row)
	rows.sort_custom(_standing_precedes)
	for index in range(rows.size()):
		rows[index]["position"] = index + 1
		rows[index]["zone"] = _zone_for_position(index + 1, int(division.get("tier", 0)), rows.size())
	return rows

static func competitive_context(season: Dictionary) -> Dictionary:
	var division: Dictionary = player_division(season)
	var rows: Array[Dictionary] = standings(season)
	if division.is_empty() or rows.is_empty():
		return {}
	var player_row: Dictionary = _player_standing(rows)
	if player_row.is_empty():
		return {}
	var tier: int = int(division.get("tier", 0))
	var player_position: int = int(player_row.get("position", rows.size()))
	var player_points: int = int(player_row.get("points", 0))
	var leader_points: int = int(rows[0].get("points", 0))
	var promotion_cutoff_points := -1
	if tier < CareerConfig.DIVISION_COUNT - 1:
		promotion_cutoff_points = int(rows[mini(CareerConfig.DIRECT_PROMOTION_COUNT, rows.size()) - 1].get("points", 0))
	var relegation_start: int = rows.size() - CareerConfig.RELEGATION_COUNT + 1 if tier > 0 else rows.size() + 1
	var safety_points := -1
	var relegation_cutoff_points := -1
	if tier > 0:
		safety_points = int(rows[relegation_start - 2].get("points", 0))
		relegation_cutoff_points = int(rows[relegation_start - 1].get("points", 0))
	var in_relegation: bool = String(player_row.get("zone", "neutral")) == "relegation"
	return {
		"position":player_position, "points":player_points,
		"played":int(player_row.get("played", 0)), "wins":int(player_row.get("wins", 0)),
		"losses":int(player_row.get("losses", 0)), "zone":String(player_row.get("zone", "neutral")),
		"matches_remaining":maxi(0, league_round_count() - int(player_row.get("played", 0))),
		"leader_points":leader_points, "points_to_title":maxi(0, leader_points - player_points),
		"promotion_cutoff_points":promotion_cutoff_points,
		"points_to_promotion":maxi(0, promotion_cutoff_points - player_points) if promotion_cutoff_points >= 0 else -1,
		"relegation_start":relegation_start, "relegation_cutoff_points":relegation_cutoff_points,
		"in_relegation":in_relegation,
		"points_to_safety":maxi(0, safety_points - player_points) if in_relegation else 0,
		"safety_margin":maxi(0, player_points - relegation_cutoff_points) if tier > 0 and not in_relegation else 0,
		"tier":tier, "division":String(division.get("name", "Liga")),
	}

static func match_stakes(season: Dictionary, match_data: Dictionary = {}) -> Dictionary:
	var target_match: Dictionary = match_data if not match_data.is_empty() else next_match(season)
	var context: Dictionary = competitive_context(season)
	if target_match.is_empty() or context.is_empty():
		return {}
	var player_is_a: bool = String(target_match.get("player_a_id", "")) == PLAYER_ID
	var opponent_id: String = String(target_match.get("player_b_id", "")) if player_is_a else String(target_match.get("player_a_id", ""))
	var opponent_row: Dictionary = {}
	for row: Dictionary in standings(season):
		if String(row.get("competitor_id", "")) == opponent_id:
			opponent_row = row
			break
	var opponent: Dictionary = competitor_by_id(season, opponent_id)
	var player_points: int = int(context.get("points", 0))
	var opponent_points: int = int(opponent_row.get("points", 0))
	var projected_points: int = player_points + CareerConfig.LEAGUE_WIN_POINTS
	var statement := "Cada vitória vale %d pontos na corrida da temporada." % CareerConfig.LEAGUE_WIN_POINTS
	if int(context.get("position", 0)) == 1:
		statement = "Vitória mantém você na liderança."
	elif projected_points >= int(context.get("leader_points", 0)):
		statement = "Vitória pode colocar você na liderança."
	elif int(context.get("tier", 0)) < CareerConfig.DIVISION_COUNT - 1 and int(context.get("position", 0)) > CareerConfig.DIRECT_PROMOTION_COUNT and projected_points >= int(context.get("promotion_cutoff_points", 0)):
		statement = "Vitória pode colocar você na zona de promoção direta."
	elif bool(context.get("in_relegation", false)) and projected_points >= int(context.get("relegation_cutoff_points", 0)):
		statement = "Vitória pode tirar você da zona de rebaixamento."
	elif opponent_points > player_points and projected_points >= opponent_points:
		statement = "Vitória pode fazer você ultrapassar %s." % String(opponent.get("name", "o adversário"))
	elif absi(opponent_points - player_points) <= CareerConfig.LEAGUE_WIN_POINTS:
		statement = "Duelo direto: apenas %d ponto(s) separam os dois." % absi(opponent_points - player_points)
	return {
		"statement":statement, "opponent_id":opponent_id,
		"opponent_position":int(opponent_row.get("position", 0)), "opponent_points":opponent_points,
		"player_position":int(context.get("position", 0)), "player_points":player_points,
		"projected_points":projected_points,
	}

static func player_calendar(season: Dictionary) -> Array[Dictionary]:
	var calendar: Array[Dictionary] = []
	var division: Dictionary = player_division(season)
	for round_value: Variant in division.get("rounds", []):
		var round_data: Dictionary = round_value
		for match_value: Variant in round_data.get("matches", []):
			var match_data: Dictionary = match_value
			var player_is_a: bool = String(match_data.get("player_a_id", "")) == PLAYER_ID
			if not player_is_a and String(match_data.get("player_b_id", "")) != PLAYER_ID:
				continue
			var opponent_id: String = String(match_data.get("player_b_id", "")) if player_is_a else String(match_data.get("player_a_id", ""))
			var result: Dictionary = match_data.get("result", {})
			calendar.append({
				"round":int(round_data.get("number", 1)), "date_label":"RODADA %02d" % int(round_data.get("number", 1)),
				"competition":String(season.get("competition", "Liga")), "event_type":"league",
				"opponent":String(competitor_by_id(season, opponent_id).get("name", "Adversário")),
				"opponent_id":opponent_id, "home":player_is_a, "status":String(match_data.get("status", MATCH_SCHEDULED)),
				"is_next":int(round_data.get("number", 1)) == int(season.get("current_round", 1)) and not bool(season.get("finished", false)),
				"result":result.duplicate(true),
				"won":String(result.get("winner_id", "")) == PLAYER_ID,
				"player_frames":int(result.get("player_a_frames", 0)) if player_is_a else int(result.get("player_b_frames", 0)),
				"opponent_frames":int(result.get("player_b_frames", 0)) if player_is_a else int(result.get("player_a_frames", 0)),
			})
	return calendar

static func competitor_by_id(season: Dictionary, competitor_id: String) -> Dictionary:
	return Dictionary(Dictionary(season.get("world", {})).get("competitors", {})).get(competitor_id, {})

static func all_competitors(season: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for competitor_value: Variant in Dictionary(Dictionary(season.get("world", {})).get("competitors", {})).values():
		if competitor_value is Dictionary:
			result.append(competitor_value)
	return result

static func player_division(season: Dictionary) -> Dictionary:
	var player: Dictionary = competitor_by_id(season, PLAYER_ID)
	return division_by_id(season, String(player.get("division_id", "division_1")))

static func division_by_id(season: Dictionary, division_id: String) -> Dictionary:
	for division_value: Variant in Dictionary(season.get("world", {})).get("divisions", []):
		var division: Dictionary = division_value
		if String(division.get("id", "")) == division_id:
			return division
	return {}

static func round_by_number(division: Dictionary, round_number: int) -> Dictionary:
	for round_value: Variant in division.get("rounds", []):
		var round_data: Dictionary = round_value
		if int(round_data.get("number", 0)) == round_number:
			return round_data
	return {}

static func season_outcome(season: Dictionary) -> Dictionary:
	var division: Dictionary = player_division(season)
	var rows: Array[Dictionary] = standings(season)
	var player_row: Dictionary = {}
	for row: Dictionary in rows:
		if bool(row.get("player", false)):
			player_row = row
			break
	var zone: String = String(player_row.get("zone", "neutral"))
	var tier: int = int(division.get("tier", 0))
	var promoted := false
	if tier < CareerConfig.DIVISION_COUNT - 1:
		promoted = int(player_row.get("position", rows.size())) <= CareerConfig.DIRECT_PROMOTION_COUNT
		if zone == "playoffs":
			promoted = _playoff_winner(season, rows, tier) == PLAYER_ID
	return {
		"season":int(season.get("number", 1)), "division":String(division.get("name", "Liga")),
		"division_id":String(division.get("id", "division_1")), "position":int(player_row.get("position", rows.size())),
		"points":int(player_row.get("points", 0)), "wins":int(player_row.get("wins", 0)),
		"losses":int(player_row.get("losses", 0)), "promoted":promoted,
		"relegated":zone == "relegation", "champion":int(player_row.get("position", 0)) == 1,
		"zone":zone, "tier":tier,
	}

static func finalize_season(season: Dictionary) -> Dictionary:
	if String(season.get("phase", "regular")) == "playoffs" and not bool(season.get("finished", false)):
		return {}
	if bool(season.get("finalized", false)):
		return Dictionary(season.get("final_report", {}))
	var outcome: Dictionary = season_outcome(season)
	var divisions: Array = Dictionary(season.get("world", {})).get("divisions", [])
	var promoted_by_tier: Dictionary = {}
	var relegated_by_tier: Dictionary = {}
	for division_value: Variant in divisions:
		var division: Dictionary = division_value
		var tier: int = int(division.get("tier", 0))
		var rows: Array[Dictionary] = standings(season, String(division.get("id", "")))
		if tier < CareerConfig.DIVISION_COUNT - 1:
			var promoted: Array[String] = []
			for index in range(mini(CareerConfig.DIRECT_PROMOTION_COUNT, rows.size())):
				promoted.append(String(rows[index].get("competitor_id", "")))
			var playoff_winner: String = _playoff_winner(season, rows, tier)
			if not playoff_winner.is_empty():
				promoted.append(playoff_winner)
			promoted_by_tier[tier] = promoted
		if tier > 0:
			var relegated: Array[String] = []
			for index in range(maxi(0, rows.size() - CareerConfig.RELEGATION_COUNT), rows.size()):
				relegated.append(String(rows[index].get("competitor_id", "")))
			relegated_by_tier[tier] = relegated
	var report: Dictionary = {
		"season":int(season.get("number", 1)), "player":outcome,
		"promotions":promoted_by_tier.duplicate(true), "relegations":relegated_by_tier.duplicate(true),
	}
	season["finalized"] = true
	season["final_report"] = report
	return report

static func apply_legacy_progress(season: Dictionary, wins: int, losses: int) -> void:
	var safe_wins: int = maxi(0, wins)
	var safe_losses: int = maxi(0, losses)
	var total: int = mini(league_round_count(), safe_wins + safe_losses)
	for index in range(total):
		var won: bool = index < safe_wins
		record_result(season, won, {"player_frames":4 if won else 2, "opponent_frames":2 if won else 4})

static func league_round_count() -> int:
	return (CareerConfig.PLAYERS_PER_DIVISION - 1) * 2

static func _build_season(season_number: int, seed_value: int, competitors: Dictionary) -> Dictionary:
	var divisions: Array[Dictionary] = []
	for tier in range(CareerConfig.DIVISION_COUNT):
		var division_id := "division_%d" % (tier + 1)
		var ids: Array[String] = []
		for competitor_value: Variant in competitors.values():
			var competitor: Dictionary = competitor_value
			if String(competitor.get("division_id", "")) == division_id:
				ids.append(String(competitor.get("id", "")))
		ids.sort()
		var table: Dictionary = {}
		for competitor_id: String in ids:
			table[competitor_id] = _empty_table_row(competitor_id)
		divisions.append({
			"id":division_id, "name":CareerConfig.DIVISION_NAMES[tier], "tier":tier,
			"competitor_ids":ids, "rounds":_create_rounds(ids, division_id), "table":table,
			"current_round":1, "finished":false,
		})
	return {
		"version":CareerConfig.STATE_VERSION, "number":season_number, "seed":seed_value,
		"competition":"Liga Mundial", "current_round":1, "finished":false, "finalized":false, "phase":"regular", "playoffs":{},
		"world":{"player_id":PLAYER_ID, "competitors":competitors, "divisions":divisions},
		"last_round_results":[], "final_report":{},
	}

static func _generate_competitors(seed_value: int, player_name: String) -> Dictionary:
	var competitors: Dictionary = {}
	var total: int = CareerConfig.DIVISION_COUNT * CareerConfig.PLAYERS_PER_DIVISION
	for index in range(total):
		var competitor_id: String = PLAYER_ID if index == 0 else "competitor_%03d" % index
		var tier: int = floori(float(index) / float(CareerConfig.PLAYERS_PER_DIVISION))
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value + index * 7919
		var base: int = clampi(44 + tier * 8 + rng.randi_range(-4, 5), 38, 94)
		var name: String = player_name if index == 0 else "%s %s" % [CareerConfig.FIRST_NAMES[index % CareerConfig.FIRST_NAMES.size()], CareerConfig.LAST_NAMES[(index * 7) % CareerConfig.LAST_NAMES.size()]]
		competitors[competitor_id] = {
			"id":competitor_id, "name":name, "division_id":"division_%d" % (tier + 1),
			"nationality":"Brasil" if index == 0 else CareerConfig.NATIONALITIES[(index * 3) % CareerConfig.NATIONALITIES.size()],
			"overall":base, "precision":clampi(base + rng.randi_range(-5, 5), 30, 99),
			"spin":clampi(base + rng.randi_range(-6, 6), 30, 99), "defense":clampi(base + rng.randi_range(-6, 6), 30, 99),
			"power_control":clampi(base + rng.randi_range(-5, 5), 30, 99), "emotional_control":clampi(base + rng.randi_range(-7, 7), 30, 99),
			"personality":StringName(["strategic", "aggressive", "defensive", "unpredictable"][index % 4]),
			"portrait":index % 60, "wins":0, "losses":0, "frames_for":0, "frames_against":0,
			"season_wins":0, "season_losses":0, "season_frames_for":0, "season_frames_against":0,
			"ranking_points":maxi(0, base * 12 + tier * 80), "ranking_position":index + 1,
			"best_ranking":index + 1, "form":[],
		}
	return competitors

static func _create_rounds(ids_value: Array[String], division_id: String) -> Array[Dictionary]:
	var rotation: Array[String] = ids_value.duplicate()
	var first_half: Array[Dictionary] = []
	for round_index in range(rotation.size() - 1):
		var matches: Array[Dictionary] = []
		for pair_index in range(floori(float(rotation.size()) / 2.0)):
			var player_a_id: String = rotation[pair_index]
			var player_b_id: String = rotation[rotation.size() - 1 - pair_index]
			if round_index % 2 == 1:
				var temporary: String = player_a_id
				player_a_id = player_b_id
				player_b_id = temporary
			matches.append(_new_match("%s_r%02d_m%02d" % [division_id, round_index + 1, pair_index + 1], division_id, round_index + 1, player_a_id, player_b_id))
		first_half.append({"number":round_index + 1, "status":MATCH_SCHEDULED, "matches":matches, "stats_applied":false})
		var moved: String = rotation.pop_back()
		rotation.insert(1, moved)
	var rounds: Array[Dictionary] = first_half.duplicate(true)
	for first_round_value: Variant in first_half:
		var first_round: Dictionary = first_round_value
		var second_round_number: int = int(first_round.get("number", 1)) + first_half.size()
		var return_matches: Array[Dictionary] = []
		for match_value: Variant in first_round.get("matches", []):
			var match_data: Dictionary = match_value
			return_matches.append(_new_match(
				"%s_r%02d_m%02d" % [division_id, second_round_number, return_matches.size() + 1], division_id,
				second_round_number, String(match_data.get("player_b_id", "")), String(match_data.get("player_a_id", ""))))
		rounds.append({"number":second_round_number, "status":MATCH_SCHEDULED, "matches":return_matches, "stats_applied":false})
	return rounds

static func _new_match(match_id: String, division_id: String, round_number: int, player_a_id: String, player_b_id: String) -> Dictionary:
	return {
		"id":match_id, "competition_id":division_id, "round":round_number,
		"player_a_id":player_a_id, "player_b_id":player_b_id, "status":MATCH_SCHEDULED,
		"winner_id":"", "loser_id":"", "result":{}, "rules":CareerConfig.LEAGUE_RULES.duplicate(true),
	}

static func _empty_table_row(competitor_id: String) -> Dictionary:
	return {
		"competitor_id":competitor_id, "played":0, "wins":0, "losses":0, "points":0,
		"frames_for":0, "frames_against":0, "frame_difference":0, "form":[],
	}

static func _simulate_match(season: Dictionary, match_data: Dictionary, round_number: int) -> Dictionary:
	var competitor_a: Dictionary = competitor_by_id(season, String(match_data.get("player_a_id", "")))
	var competitor_b: Dictionary = competitor_by_id(season, String(match_data.get("player_b_id", "")))
	var seed_value: int = int(season.get("seed", 1)) ^ absi(hash(String(match_data.get("id", "")))) ^ round_number * 7919
	return CareerMatchSimulationManager.simulate_match(competitor_a, competitor_b, Dictionary(match_data.get("rules", {})), seed_value)

static func _legal_player_result(match_data: Dictionary, player_won: bool, result_value: Dictionary) -> Dictionary:
	var player_is_a: bool = String(match_data.get("player_a_id", "")) == PLAYER_ID
	var target: int = int(Dictionary(match_data.get("rules", {})).get("frames_to_win", 4))
	var player_frames: int = clampi(int(result_value.get("player_frames", target if player_won else target - 1)), 0, target)
	var opponent_frames: int = clampi(int(result_value.get("opponent_frames", target - 1 if player_won else target)), 0, target)
	if player_won:
		player_frames = target
		opponent_frames = mini(opponent_frames, target - 1)
	else:
		opponent_frames = target
		player_frames = mini(player_frames, target - 1)
	var score_a: int = player_frames if player_is_a else opponent_frames
	var score_b: int = opponent_frames if player_is_a else player_frames
	var winner_id: String = PLAYER_ID if player_won else (String(match_data.get("player_b_id", "")) if player_is_a else String(match_data.get("player_a_id", "")))
	var loser_id: String = String(match_data.get("player_b_id", "")) if winner_id == String(match_data.get("player_a_id", "")) else String(match_data.get("player_a_id", ""))
	return {
		"winner_id":winner_id, "loser_id":loser_id, "player_a_frames":score_a, "player_b_frames":score_b,
		"home_score":score_a, "away_score":score_b, "won":player_won, "mode":String(result_value.get("mode", "play")),
	}

static func _finish_match(match_data: Dictionary, result: Dictionary) -> void:
	match_data["status"] = MATCH_FINISHED
	match_data["result"] = result.duplicate(true)
	match_data["winner_id"] = String(result.get("winner_id", ""))
	match_data["loser_id"] = String(result.get("loser_id", ""))

static func _apply_completed_round(season: Dictionary, division: Dictionary, round_data: Dictionary) -> void:
	if bool(round_data.get("stats_applied", false)):
		return
	var table: Dictionary = division.get("table", {})
	for match_value: Variant in round_data.get("matches", []):
		var match_data: Dictionary = match_value
		var result: Dictionary = match_data.get("result", {})
		var player_a_id: String = String(match_data.get("player_a_id", ""))
		var player_b_id: String = String(match_data.get("player_b_id", ""))
		var score_a: int = int(result.get("player_a_frames", 0))
		var score_b: int = int(result.get("player_b_frames", 0))
		var winner_id: String = String(result.get("winner_id", ""))
		_update_table_row(table[player_a_id], winner_id == player_a_id, score_a, score_b)
		_update_table_row(table[player_b_id], winner_id == player_b_id, score_b, score_a)
		_update_competitor_result(competitor_by_id(season, player_a_id), winner_id == player_a_id, score_a, score_b)
		_update_competitor_result(competitor_by_id(season, player_b_id), winner_id == player_b_id, score_b, score_a)
	round_data["stats_applied"] = true
	round_data["status"] = MATCH_FINISHED

static func _update_table_row(row: Dictionary, won: bool, frames_for: int, frames_against: int) -> void:
	row["played"] = int(row.get("played", 0)) + 1
	row["wins"] = int(row.get("wins", 0)) + (1 if won else 0)
	row["losses"] = int(row.get("losses", 0)) + (0 if won else 1)
	row["points"] = int(row.get("points", 0)) + (CareerConfig.LEAGUE_WIN_POINTS if won else CareerConfig.LEAGUE_LOSS_POINTS)
	row["frames_for"] = int(row.get("frames_for", 0)) + frames_for
	row["frames_against"] = int(row.get("frames_against", 0)) + frames_against
	row["frame_difference"] = int(row.get("frames_for", 0)) - int(row.get("frames_against", 0))
	var form: Array = row.get("form", [])
	form.push_front("V" if won else "D")
	if form.size() > CareerConfig.MAX_RECENT_FORM:
		form.resize(CareerConfig.MAX_RECENT_FORM)
	row["form"] = form

static func _update_competitor_result(competitor: Dictionary, won: bool, frames_for: int, frames_against: int) -> void:
	competitor["wins"] = int(competitor.get("wins", 0)) + (1 if won else 0)
	competitor["losses"] = int(competitor.get("losses", 0)) + (0 if won else 1)
	competitor["frames_for"] = int(competitor.get("frames_for", 0)) + frames_for
	competitor["frames_against"] = int(competitor.get("frames_against", 0)) + frames_against
	competitor["season_wins"] = int(competitor.get("season_wins", 0)) + (1 if won else 0)
	competitor["season_losses"] = int(competitor.get("season_losses", 0)) + (0 if won else 1)
	competitor["season_frames_for"] = int(competitor.get("season_frames_for", 0)) + frames_for
	competitor["season_frames_against"] = int(competitor.get("season_frames_against", 0)) + frames_against
	var delta: int = 18 if won else -4
	competitor["ranking_points"] = maxi(0, int(competitor.get("ranking_points", 0)) + delta + frames_for - frames_against)

static func _standing_precedes(left: Dictionary, right: Dictionary) -> bool:
	if int(left.get("points", 0)) != int(right.get("points", 0)):
		return int(left.get("points", 0)) > int(right.get("points", 0))
	if int(left.get("wins", 0)) != int(right.get("wins", 0)):
		return int(left.get("wins", 0)) > int(right.get("wins", 0))
	if int(left.get("frame_difference", 0)) != int(right.get("frame_difference", 0)):
		return int(left.get("frame_difference", 0)) > int(right.get("frame_difference", 0))
	if int(left.get("frames_for", 0)) != int(right.get("frames_for", 0)):
		return int(left.get("frames_for", 0)) > int(right.get("frames_for", 0))
	return String(left.get("competitor_id", "")) < String(right.get("competitor_id", ""))

static func _player_standing(rows: Array[Dictionary]) -> Dictionary:
	for row: Dictionary in rows:
		if bool(row.get("player", false)):
			return row
	return {}

static func _zone_for_position(position: int, tier: int, competitor_count: int) -> String:
	if tier == CareerConfig.DIVISION_COUNT - 1 and position == 1:
		return "title"
	if tier < CareerConfig.DIVISION_COUNT - 1 and position <= CareerConfig.DIRECT_PROMOTION_COUNT:
		return "direct_promotion"
	if tier < CareerConfig.DIVISION_COUNT - 1 and position >= CareerConfig.PLAYOFF_FIRST_POSITION and position <= CareerConfig.PLAYOFF_LAST_POSITION:
		return "playoffs"
	if tier > 0 and position > competitor_count - CareerConfig.RELEGATION_COUNT:
		return "relegation"
	return "neutral"

static func _playoff_winner(season: Dictionary, rows: Array[Dictionary], tier: int) -> String:
	var division_id := "division_%d" % (tier + 1)
	var brackets: Dictionary = season.get("playoffs", {})
	if brackets.has(division_id):
		return String(Dictionary(brackets[division_id]).get("winner_id", ""))
	# Preserve reports from old saves whose playoffs were already resolved.
	if rows.size() < CareerConfig.PLAYOFF_LAST_POSITION:
		return ""
	var winner_id := ""
	var winner_score := -1
	for index in range(CareerConfig.PLAYOFF_FIRST_POSITION - 1, CareerConfig.PLAYOFF_LAST_POSITION):
		var competitor_id: String = String(rows[index].get("competitor_id", ""))
		var score: int = int(competitor_by_id(season, competitor_id).get("overall", 50)) + absi(hash("%s:%d" % [competitor_id, tier])) % 12
		if score > winner_score or (score == winner_score and (winner_id.is_empty() or competitor_id < winner_id)):
			winner_id = competitor_id
			winner_score = score
	return winner_id

static func _set_competitor_division(competitors: Dictionary, competitor_id: String, target_tier: int) -> void:
	var competitor: Dictionary = competitors.get(competitor_id, {})
	if competitor.is_empty():
		return
	competitor["division_id"] = "division_%d" % (target_tier + 1)
