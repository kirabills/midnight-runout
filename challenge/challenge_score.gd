class_name ChallengeScore
extends RefCounted

static func evaluate(challenge: Dictionary, performance: Dictionary) -> Dictionary:
	var success: bool = bool(performance.get("success", false))
	if not success:
		return {"stars":0, "score":0, "efficiency":0.0}
	var shots: int = maxi(1, int(performance.get("shots_taken", 1)))
	var elapsed: float = maxf(0.0, float(performance.get("elapsed", 0.0)))
	var par_shots: int = maxi(1, int(challenge.get("par_shots", shots)))
	var perfect_shots: int = maxi(1, int(challenge.get("perfect_shots", par_shots)))
	var time_limit: int = maxi(0, int(challenge.get("time_limit", 0)))
	var scratches: int = maxi(0, int(performance.get("scratch_count", 0)))
	var stars := 1
	var second_star := shots <= par_shots
	if time_limit > 0:
		second_star = second_star and elapsed <= float(time_limit) * 0.82
	if second_star:
		stars = 2
	var third_star := shots <= perfect_shots and scratches == 0
	if time_limit > 0:
		third_star = third_star and elapsed <= float(time_limit) * 0.62
	if third_star:
		stars = 3
	var efficiency: float = clampf(float(par_shots) / float(shots), 0.5, 2.0)
	var rating: float = maxf(1.0, float(challenge.get("rating", 1.0)))
	var risk: float = maxf(1.0, float(challenge.get("risk_multiplier", 1.0)))
	var score: int = roundi(100.0 * rating * risk * (0.65 + stars * 0.35) * efficiency)
	return {"stars":stars, "score":score, "efficiency":snappedf(efficiency, 0.01)}
