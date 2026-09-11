class_name ChallengeScore
extends RefCounted

const METRICS := preload("res://challenge/challenge_metrics.gd")

static func evaluate(challenge: Dictionary, performance: Dictionary) -> Dictionary:
	var success: bool = bool(performance.get("success", false))
	if not success:
		return {"stars":0, "score":0, "efficiency":0.0}
	var shots: int = maxi(1, int(performance.get("shots_taken", 1)))
	var par_shots: int = maxi(1, int(challenge.get("par_shots", shots)))
	var perfect_shots: int = maxi(1, int(challenge.get("perfect_shots", par_shots)))
	var scratches: int = maxi(0, int(performance.get("scratch_count", 0)))
	var metrics: Dictionary = METRICS.evaluate(challenge, performance)
	var stars := 1
	var second_star: bool = bool(metrics.get("second_star", shots <= par_shots))
	if second_star:
		stars = 2
	var third_star: bool = bool(metrics.get("third_star", shots <= perfect_shots and scratches == 0))
	if third_star:
		stars = 3
	var efficiency: float = clampf(float(par_shots) / float(shots), 0.5, 2.0)
	var rating: float = maxf(1.0, float(challenge.get("rating", 1.0)))
	var risk: float = maxf(1.0, float(challenge.get("risk_multiplier", 1.0)))
	var mastery: float = clampf(float(metrics.get("mastery", 0.0)), 0.0, 1.0)
	var rule_bonus := 1.0
	match String(challenge.get("sector_rule", "")):
		"steady_line":
			rule_bonus += 0.08 if scratches == 0 else 0.0
		"clean_streak":
			rule_bonus += minf(0.12, float(performance.get("max_combo", 0)) * 0.03)
		"position_bonus":
			var bonus_zone: Dictionary = challenge.get("bonus_zone", {})
			var bonus_distance: float = float(performance.get("bonus_zone_distance", -1.0))
			if not bonus_zone.is_empty() and bonus_distance >= 0.0 and bonus_distance <= float(bonus_zone.get("radius", 105.0)):
				rule_bonus += 0.12
		"pulse_clock":
			if int(challenge.get("time_limit", 0)) > 0 and float(performance.get("time_remaining", 0.0)) > 0.0:
				rule_bonus += 0.08
	var score: int = roundi(100.0 * rating * risk * rule_bonus * (0.65 + stars * 0.28 + mastery * 0.22) * efficiency)
	return {
		"stars":stars,
		"score":score,
		"efficiency":snappedf(efficiency, 0.01),
		"mastery":snappedf(mastery, 0.01),
		"feedback":String(metrics.get("feedback", "Contrato concluído.")),
	}
