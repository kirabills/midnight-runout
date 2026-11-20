class_name LeaguePlayoffs
extends RefCounted
## Real semifinals and final; only NPC fixtures use statistical simulation.

static func begin(season: Dictionary) -> void:
	var brackets: Dictionary = {}
	for division_value: Variant in Dictionary(season.get("world", {})).get("divisions", []):
		var division: Dictionary = division_value
		if int(division.get("tier", 0)) >= CareerConfig.DIVISION_COUNT - 1:
			continue
		var division_id := String(division.get("id", ""))
		var rows := CareerSeasonManager.standings(season, division_id)
		brackets[division_id] = {"semifinals":[
			_fixture(division_id, "semi_1", String(rows[3]["competitor_id"]), String(rows[6]["competitor_id"]), "Semifinal"),
			_fixture(division_id, "semi_2", String(rows[4]["competitor_id"]), String(rows[5]["competitor_id"]), "Semifinal")
		], "final":{}, "winner_id":""}
	season["playoffs"] = brackets
	season["phase"] = "playoffs"
	season["finished"] = false
	advance(season)

static func advance(season: Dictionary) -> void:
	var complete := true
	var brackets: Dictionary = season.get("playoffs", {})
	for division_id_value: Variant in brackets:
		var division_id := String(division_id_value)
		var bracket: Dictionary = brackets[division_id]
		var semifinals: Array = bracket.get("semifinals", [])
		var semifinals_finished := true
		for fixture_value: Variant in semifinals:
			var fixture: Dictionary = fixture_value
			_simulate_if_npc(season, fixture)
			semifinals_finished = semifinals_finished and String(fixture.get("status", "")) == CareerSeasonManager.MATCH_FINISHED
		if not semifinals_finished:
			complete = false
			continue
		var final: Dictionary = bracket.get("final", {})
		if final.is_empty():
			final = _fixture(division_id, "final", String(Dictionary(semifinals[0]).get("winner_id", "")), String(Dictionary(semifinals[1]).get("winner_id", "")), "Final de acesso")
			bracket["final"] = final
		_simulate_if_npc(season, final)
		if String(final.get("status", "")) == CareerSeasonManager.MATCH_FINISHED:
			bracket["winner_id"] = String(final.get("winner_id", ""))
		else:
			complete = false
	if complete:
		season["phase"] = "complete"
		season["finished"] = true

static func next_match(season: Dictionary) -> Dictionary:
	var division_id := String(CareerSeasonManager.player_division(season).get("id", ""))
	var bracket: Dictionary = Dictionary(season.get("playoffs", {})).get(division_id, {})
	var fixtures: Array = Array(bracket.get("semifinals", [])).duplicate()
	if not Dictionary(bracket.get("final", {})).is_empty():
		fixtures.append(bracket["final"])
	for fixture_value: Variant in fixtures:
		var fixture: Dictionary = fixture_value
		if _includes_player(fixture) and String(fixture.get("status", "")) != CareerSeasonManager.MATCH_FINISHED:
			return fixture
	return {}

static func record_result(season: Dictionary, won: bool, result_value: Dictionary, expected_id: String) -> bool:
	var fixture := next_match(season)
	if fixture.is_empty() or (not expected_id.is_empty() and String(fixture.get("id", "")) != expected_id):
		return false
	_finish(season, fixture, CareerSeasonManager._legal_player_result(fixture, won, result_value))
	advance(season)
	return true

static func _fixture(division_id: String, suffix: String, player_a: String, player_b: String, stage: String) -> Dictionary:
	return {"id":"%s_playoff_%s" % [division_id, suffix], "competition_id":division_id,
		"round":CareerSeasonManager.league_round_count() + 1, "stage":stage,
		"player_a_id":player_a, "player_b_id":player_b, "status":CareerSeasonManager.MATCH_SCHEDULED,
		"winner_id":"", "loser_id":"", "result":{}, "rules":CareerConfig.match_rules(5, 1.0, "Playoffs")}

static func _includes_player(fixture: Dictionary) -> bool:
	return String(fixture.get("player_a_id", "")) == CareerSeasonManager.PLAYER_ID or String(fixture.get("player_b_id", "")) == CareerSeasonManager.PLAYER_ID

static func _simulate_if_npc(season: Dictionary, fixture: Dictionary) -> void:
	if String(fixture.get("status", "")) == CareerSeasonManager.MATCH_FINISHED or _includes_player(fixture):
		return
	_finish(season, fixture, CareerSeasonManager._simulate_match(season, fixture, CareerSeasonManager.league_round_count() + 1))

static func _finish(season: Dictionary, fixture: Dictionary, result: Dictionary) -> void:
	CareerSeasonManager._finish_match(fixture, result)
	for side: String in ["a", "b"]:
		var competitor_id := String(fixture.get("player_%s_id" % side, ""))
		var opponent_side := "b" if side == "a" else "a"
		CareerSeasonManager._update_competitor_result(CareerSeasonManager.competitor_by_id(season, competitor_id),
			String(result.get("winner_id", "")) == competitor_id,
			int(result.get("player_%s_frames" % side, 0)), int(result.get("player_%s_frames" % opponent_side, 0)))
