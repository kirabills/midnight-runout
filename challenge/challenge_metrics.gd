class_name ChallengeMetrics
extends RefCounted

const TABLE_UNIT_TO_CM := 0.254

static func evaluate(challenge: Dictionary, performance: Dictionary) -> Dictionary:
	var family_id: String = String(challenge.get("family_id", challenge.get("type", "precision")))
	var shots: int = maxi(1, int(performance.get("shots_taken", 1)))
	var elapsed: float = maxf(0.0, float(performance.get("elapsed", 0.0)))
	var scratches: int = maxi(0, int(performance.get("scratch_count", 0)))
	var par_shots: int = maxi(1, int(challenge.get("par_shots", shots)))
	var perfect_shots: int = maxi(1, int(challenge.get("perfect_shots", par_shots)))
	var time_limit: int = maxi(0, int(challenge.get("time_limit", 0)))
	var mastery := 0.0
	var second_star := false
	var third_star := false
	var feedback := "Contrato concluído."
	match family_id:
		"cue_control", "spin_control":
			var distance: float = float(performance.get("zone_distance", INF))
			var zone: Dictionary = challenge.get("target_zone", {})
			var radius: float = maxf(1.0, float(zone.get("radius", 90.0)))
			mastery = clampf(1.0 - distance / radius, 0.0, 1.0)
			second_star = distance <= radius * 0.65 and shots <= par_shots
			third_star = distance <= radius * 0.32 and shots <= perfect_shots and scratches == 0
			feedback = "Branca a %.0f cm do centro da zona." % (distance * TABLE_UNIT_TO_CM)
		"time_control":
			var time_remaining: float = maxf(0.0, float(performance.get("time_remaining", 0.0)))
			mastery = clampf(time_remaining / maxf(1.0, float(time_limit)), 0.0, 1.0)
			second_star = time_remaining >= float(time_limit) * 0.18
			third_star = time_remaining >= float(time_limit) * 0.36 and scratches == 0
			feedback = "Relógio preservado: %.1fs." % time_remaining
		"bank":
			var bank_used: bool = bool(performance.get("bank_used", false))
			mastery = 1.0 if bank_used and scratches == 0 else 0.55
			second_star = bank_used and shots <= par_shots
			third_star = bank_used and shots <= perfect_shots and scratches == 0
			feedback = "Tabela válida confirmada." if bank_used else "A rota de tabela não foi confirmada."
		"sequence":
			var max_combo: int = maxi(0, int(performance.get("max_combo", 0)))
			var targets: int = maxi(1, Array(challenge.get("target_numbers", [])).size())
			mastery = clampf(float(max_combo) / float(targets), 0.0, 1.0)
			second_star = shots <= par_shots
			third_star = shots <= perfect_shots and max_combo >= mini(targets, 3) and scratches == 0
			feedback = "Maior sequência: x%d." % max_combo
		_:
			mastery = clampf(float(par_shots) / float(shots), 0.0, 1.0)
			second_star = shots <= par_shots
			third_star = shots <= perfect_shots and scratches == 0
			feedback = "%d tacadas; par em %d." % [shots, par_shots]
	if time_limit > 0 and family_id != "time_control":
		second_star = second_star and elapsed <= float(time_limit) * 0.84
		third_star = third_star and elapsed <= float(time_limit) * 0.66
	return {"mastery":snappedf(mastery, 0.01), "second_star":second_star, "third_star":third_star, "feedback":feedback}

static func completion_failure(challenge: Dictionary, cue_position: Vector2) -> String:
	var family_id: String = String(challenge.get("family_id", challenge.get("type", "precision")))
	if family_id not in ["cue_control", "spin_control"] and not bool(challenge.get("require_target_zone", false)):
		return ""
	var zone: Dictionary = challenge.get("target_zone", {})
	if zone.is_empty():
		return ""
	var center_value: Array = zone.get("center", [500.0, 250.0])
	var center := Vector2(float(center_value[0]), float(center_value[1]))
	var radius: float = maxf(1.0, float(zone.get("radius", 90.0)))
	var distance: float = cue_position.distance_to(center)
	if distance > radius:
		return "A branca parou %.0f cm fora da zona de controle." % ((distance - radius) * TABLE_UNIT_TO_CM)
	return ""
