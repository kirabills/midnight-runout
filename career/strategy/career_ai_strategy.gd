class_name CareerAIStrategy
extends RefCounted

static func build_profile(athlete: Dictionary, strategy: String, instruction: String = "") -> Dictionary:
	var effective := CareerAthleteManager.effective_attributes(athlete)
	var overall := int(effective.get("overall", 60))
	var difficulty := _difficulty_for_overall(overall)
	var profile := AIDifficultyProfile.for_id(difficulty)
	var personality := AIPersonalityProfile.from_descriptor(_personality_descriptor(athlete, strategy))
	var precision_factor := clampf(float(effective.get("precision", overall)) / 75.0, 0.62, 1.28)
	var control_factor := clampf(float(effective.get("power_control", overall)) / 75.0, 0.62, 1.28)
	var spin_factor := clampf(float(effective.get("spin", overall)) / 75.0, 0.62, 1.28)
	profile.aim_sigma = clampf(profile.aim_sigma / precision_factor, 0.001, 0.16)
	profile.power_sigma = clampf(profile.power_sigma / control_factor, 0.002, 0.24)
	profile.spin_sigma = clampf(profile.spin_sigma / spin_factor, 0.002, 0.22)
	profile.safety_weight *= lerpf(0.78, 1.25, float(effective.get("defense", overall)) / 100.0)
	profile.position_weight *= lerpf(0.82, 1.2, float(effective.get("strategy", overall)) / 100.0)
	match strategy:
		"aggressive":
			profile.offense_weight *= 1.22
			profile.safety_weight *= 0.78
			personality.risk_tolerance *= 1.18
		"defensive":
			profile.safety_weight *= 1.32
			profile.risk_weight *= 1.16
		"position": profile.position_weight *= 1.28
		"precision":
			profile.minimum_success = minf(0.82, profile.minimum_success + 0.08)
			personality.choice_variance *= 0.72
		_ : pass
	if instruction == "calm":
		personality.choice_variance *= 0.78
	elif instruction == "safe":
		profile.safety_weight *= 1.14
	elif instruction == "attack":
		profile.offense_weight *= 1.12
	return {"profile":profile, "personality":personality, "difficulty":difficulty, "effective":effective}

static func _difficulty_for_overall(overall: int) -> StringName:
	if overall < 58: return &"beginner"
	if overall < 66: return &"easy"
	if overall < 75: return &"normal"
	if overall < 84: return &"hard"
	if overall < 92: return &"professional"
	return &"master"

static func _personality_descriptor(athlete: Dictionary, strategy: String) -> String:
	if strategy == "aggressive": return "agressivo"
	if strategy == "defensive": return "defensivo"
	if strategy == "position": return "controle técnico"
	if strategy == "precision": return "precisão"
	return String(athlete.get("personality", "estratégico"))

