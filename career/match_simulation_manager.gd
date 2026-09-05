class_name CareerMatchSimulationManager
extends RefCounted

static func simulate_match(competitor_a: Dictionary, competitor_b: Dictionary, rules_value: Dictionary, seed_value: int) -> Dictionary:
	var rules: Dictionary = _normalize_rules(rules_value)
	var strength_a: float = _strength(competitor_a)
	var strength_b: float = _strength(competitor_b)
	var probability_a: float = clampf(1.0 / (1.0 + exp(-(strength_a - strength_b) / 9.2)), 0.09, 0.91)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var winner_is_a: bool = rng.randf() <= probability_a
	var frames_to_win: int = int(rules.get("frames_to_win", 4))
	var closeness: float = 1.0 - clampf(absf(strength_a - strength_b) / 38.0, 0.0, 0.88)
	var losing_ceiling: int = maxi(0, frames_to_win - 1)
	var expected_loser_frames: float = float(losing_ceiling) * (0.28 + closeness * 0.58)
	var loser_frames: int = clampi(roundi(expected_loser_frames + rng.randf_range(-1.35, 1.15)), 0, losing_ceiling)
	var score_a: int = frames_to_win if winner_is_a else loser_frames
	var score_b: int = loser_frames if winner_is_a else frames_to_win
	var player_a_id: String = String(competitor_a.get("id", "player_a"))
	var player_b_id: String = String(competitor_b.get("id", "player_b"))
	return {
		"winner_id":player_a_id if winner_is_a else player_b_id,
		"loser_id":player_b_id if winner_is_a else player_a_id,
		"player_a_id":player_a_id, "player_b_id":player_b_id,
		"player_a_frames":score_a, "player_b_frames":score_b,
		"home_score":score_a, "away_score":score_b, "won":winner_is_a,
		"win_probability":probability_a, "player_a_strength":strength_a, "player_b_strength":strength_b,
		"rules":rules, "mode":"simulated",
	}

static func legalize_result(result: Dictionary, rules_value: Dictionary, winner_is_a: bool, seed_value: int) -> Dictionary:
	var rules: Dictionary = _normalize_rules(rules_value)
	var frames_to_win: int = int(rules.get("frames_to_win", 4))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var existing_loser: int = int(result.get("away_score", 0)) if winner_is_a else int(result.get("home_score", 0))
	var loser_frames: int = clampi(existing_loser, 0, frames_to_win - 1)
	if existing_loser <= 1 and frames_to_win > 2:
		loser_frames = rng.randi_range(0, frames_to_win - 1)
	result["home_score"] = frames_to_win if winner_is_a else loser_frames
	result["away_score"] = loser_frames if winner_is_a else frames_to_win
	result["player_a_frames"] = int(result.get("home_score", 0))
	result["player_b_frames"] = int(result.get("away_score", 0))
	result["rules"] = rules
	return result

static func is_legal_score(result: Dictionary, rules_value: Dictionary) -> bool:
	var rules: Dictionary = _normalize_rules(rules_value)
	var target: int = int(rules.get("frames_to_win", 4))
	var score_a: int = int(result.get("player_a_frames", result.get("home_score", -1)))
	var score_b: int = int(result.get("player_b_frames", result.get("away_score", -1)))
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

static func _strength(competitor: Dictionary) -> float:
	var overall: float = float(competitor.get("overall", 55))
	var base: float = overall * 0.62
	base += float(competitor.get("precision", overall)) * 0.10
	base += float(competitor.get("spin", overall)) * 0.07
	base += float(competitor.get("defense", overall)) * 0.08
	base += float(competitor.get("power_control", overall)) * 0.07
	base += float(competitor.get("emotional_control", overall)) * 0.06
	var form: Array = competitor.get("form", [])
	for result_value: Variant in form:
		base += 0.55 if String(result_value) == "V" else -0.42
	return base
