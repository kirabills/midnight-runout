class_name CareerMatchSimulationManager
extends RefCounted

static func simulate_match(club_a: Dictionary, club_b: Dictionary, competition_rules: Dictionary, seed_value: int, context: Dictionary = {}) -> Dictionary:
	var rules: Dictionary = _normalize_rules(competition_rules)
	var athlete_a: Dictionary = _representative_athlete(club_a)
	var athlete_b: Dictionary = _representative_athlete(club_b)
	var strength_a: float = _club_strength(club_a, athlete_a, String(context.get("strategy_a", "balanced")), float(rules.importance), context)
	var strength_b: float = _club_strength(club_b, athlete_b, String(context.get("strategy_b", "balanced")), float(rules.importance), context)
	var probability_a: float = 1.0 / (1.0 + exp(-(strength_a - strength_b) / 9.2))
	probability_a = clampf(probability_a, 0.09, 0.91)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var winner_is_a: bool = rng.randf() <= probability_a
	var frames_to_win: int = int(rules.frames_to_win)
	var closeness: float = 1.0 - clampf(absf(strength_a - strength_b) / 38.0, 0.0, 0.88)
	var losing_ceiling: int = maxi(0, frames_to_win - 1)
	var expected_loser_frames: float = float(losing_ceiling) * (0.28 + closeness * 0.58)
	var loser_frames: int = clampi(roundi(expected_loser_frames + rng.randf_range(-1.35, 1.15)), 0, losing_ceiling)
	var score_a: int = frames_to_win if winner_is_a else loser_frames
	var score_b: int = loser_frames if winner_is_a else frames_to_win
	var club_a_id: String = String(club_a.get("id", athlete_a.get("club_id", "club_a")))
	var club_b_id: String = String(club_b.get("id", athlete_b.get("club_id", "club_b")))
	var winner_id: String = club_a_id if winner_is_a else club_b_id
	var loser_id: String = club_b_id if winner_is_a else club_a_id
	return {
		"winner_id":winner_id, "loser_id":loser_id, "club_a_id":club_a_id, "club_b_id":club_b_id,
		"club_a_frames":score_a, "club_b_frames":score_b, "home_score":score_a, "away_score":score_b,
		"won":winner_is_a, "win_probability":probability_a, "club_a_strength":strength_a, "club_b_strength":strength_b,
		"home_strength":strength_a, "away_strength":strength_b, "rules":rules.duplicate(true), "mode":"simulated",
		"player_performances":[
			{"athlete_id":String(athlete_a.get("id", "")), "club_id":club_a_id, "won":winner_is_a, "frames_for":score_a, "frames_against":score_b},
			{"athlete_id":String(athlete_b.get("id", "")), "club_id":club_b_id, "won":not winner_is_a, "frames_for":score_b, "frames_against":score_a},
		],
		"events":_match_events(club_a, club_b, athlete_a, athlete_b, winner_is_a, score_a, score_b, rng),
	}

static func simulate(home: Dictionary, away: Dictionary, strategy: String, importance: float, seed_value: int) -> Dictionary:
	var home_club: Dictionary = _athlete_as_club(home, "home")
	var away_club: Dictionary = _athlete_as_club(away, "away")
	var rules: Dictionary = CareerConfig.match_rules(19, importance, "Simulação clássica")
	return simulate_match(home_club, away_club, rules, seed_value, {"strategy_a":strategy})

static func legalize_result(result: Dictionary, rules_value: Dictionary, winner_is_a: bool, seed_value: int) -> Dictionary:
	var rules: Dictionary = _normalize_rules(rules_value)
	var frames_to_win: int = int(rules.frames_to_win)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var existing_loser: int = int(result.get("away_score", 0)) if winner_is_a else int(result.get("home_score", 0))
	var loser_frames: int = clampi(existing_loser, 0, frames_to_win - 1)
	if existing_loser <= 1 and frames_to_win > 2:
		loser_frames = rng.randi_range(0, frames_to_win - 1)
	result["home_score"] = frames_to_win if winner_is_a else loser_frames
	result["away_score"] = loser_frames if winner_is_a else frames_to_win
	result["club_a_frames"] = int(result.home_score)
	result["club_b_frames"] = int(result.away_score)
	result["rules"] = rules.duplicate(true)
	return result

static func is_legal_score(result: Dictionary, rules_value: Dictionary) -> bool:
	var rules: Dictionary = _normalize_rules(rules_value)
	var target: int = int(rules.frames_to_win)
	var score_a: int = int(result.get("club_a_frames", result.get("home_score", -1)))
	var score_b: int = int(result.get("club_b_frames", result.get("away_score", -1)))
	return score_a >= 0 and score_b >= 0 and ((score_a == target and score_b < target) or (score_b == target and score_a < target))

static func _normalize_rules(value: Dictionary) -> Dictionary:
	var best_of: int = int(value.get("best_of", 7))
	if best_of <= 0:
		best_of = 7
	if best_of % 2 == 0:
		best_of += 1
	var rules: Dictionary = value.duplicate(true)
	rules["best_of"] = best_of
	rules["frames_to_win"] = int(value.get("frames_to_win", floori(float(best_of) / 2.0) + 1))
	rules["importance"] = float(value.get("importance", 1.0))
	return rules

static func _athlete_as_club(athlete: Dictionary, fallback_id: String) -> Dictionary:
	return {
		"id":String(athlete.get("club_id", fallback_id)), "name":String(athlete.get("name", fallback_id)),
		"roster":[athlete], "reputation":int(athlete.get("reputation", 30)), "morale":int(athlete.get("morale", athlete.get("confidence", 65))),
		"form":["V"] if int(athlete.get("form", 70)) >= 75 else [], "squad_quality":int(athlete.get("overall", 60)),
	}

static func _representative_athlete(club: Dictionary) -> Dictionary:
	if club.has("roster"):
		var selected: Dictionary = CareerClubManager.best_available_athlete(club)
		if not selected.is_empty():
			return selected
	if club.has("precision") or club.has("overall"):
		return club
	return CareerAthleteManager.create_athlete("fallback_%08x" % absi(hash(String(club.get("id", "club")))), String(club.get("name", "Atleta")), 25, "Brasil", int(club.get("squad_quality", 55)), int(club.get("squad_quality", 55)), "trabalhador", absi(hash(String(club.get("id", "club")))))

static func _club_strength(club: Dictionary, athlete: Dictionary, strategy: String, importance: float, context: Dictionary) -> float:
	var effective: Dictionary = CareerAthleteManager.effective_attributes(athlete)
	var squad_quality: float = float(CareerClubManager.squad_quality(club))
	var base: float = float(effective.overall) * 0.43 + squad_quality * 0.28
	base += float(effective.get("form", 70)) * 0.075
	base += float(effective.get("morale", effective.get("confidence", 65))) * 0.065
	base += float(effective.get("consistency", 60)) * 0.045
	base += float(effective.get("emotional_control", 60)) * 0.045 * importance
	base += float(club.get("reputation", 30)) * 0.035
	base += float(club.get("prestige", club.get("reputation", 30))) * 0.025
	base -= float(effective.get("fatigue", 0)) * 0.10
	base -= float(Array(club.get("injuries", [])).size()) * 1.35
	var form: Array = club.get("form", [])
	for recent_value: Variant in form:
		base += 0.55 if String(recent_value) == "V" else -0.42
	var season_moment: float = float(context.get("season_progress", 0.5))
	base += (float(effective.get("experience", 45)) - 45.0) * season_moment * importance * 0.012
	match strategy:
		"aggressive": base += float(effective.get("precision", 50)) * 0.018 - float(effective.get("defense", 50)) * 0.006
		"defensive": base += float(effective.get("defense", 50)) * 0.018
		"position": base += float(effective.get("strategy", 50)) * 0.016
		"precision": base += float(effective.get("precision", 50)) * 0.015
		_: pass
	return base

static func _match_events(club_a: Dictionary, club_b: Dictionary, athlete_a: Dictionary, athlete_b: Dictionary, winner_is_a: bool, score_a: int, score_b: int, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var winner_name: String = String(club_a.get("name", "Clube A")) if winner_is_a else String(club_b.get("name", "Clube B"))
	var standout: String = String(athlete_a.get("name", "Atleta")) if winner_is_a else String(athlete_b.get("name", "Atleta"))
	var events: Array[Dictionary] = [{"type":"result", "text":"%s venceu por %d × %d." % [winner_name, score_a, score_b]}]
	if rng.randf() < 0.24:
		events.append({"type":"standout", "text":"%s decidiu os frames sob pressão." % standout})
	return events
