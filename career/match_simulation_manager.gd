class_name CareerMatchSimulationManager
extends RefCounted

static func simulate(home: Dictionary, away: Dictionary, strategy: String, importance: float, seed_value: int) -> Dictionary:
	var home_strength := _strength(home, strategy, importance)
	var away_strength := _strength(away, "balanced", importance)
	var probability := 1.0 / (1.0 + exp(-(home_strength - away_strength) / 8.5))
	probability = clampf(probability, 0.08, 0.92)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var won := rng.randf() <= probability
	var loser_frames := rng.randi_range(2, 6)
	var winner_frames := maxi(loser_frames + 1, rng.randi_range(7, 10))
	return {
		"won":won,
		"home_score":winner_frames if won else loser_frames,
		"away_score":loser_frames if won else winner_frames,
		"win_probability":probability,
		"home_strength":home_strength,
		"away_strength":away_strength,
		"mode":"simulated",
	}

static func _strength(athlete: Dictionary, strategy: String, importance: float) -> float:
	var effective := CareerAthleteManager.effective_attributes(athlete)
	var base := float(effective.overall) * 0.64
	base += float(effective.get("form", 70)) * 0.10
	base += float(effective.get("confidence", 65)) * 0.08
	base += float(effective.get("consistency", 60)) * 0.06
	base += float(effective.get("emotional_control", 60)) * 0.06 * importance
	base -= float(effective.get("fatigue", 0)) * 0.11
	match strategy:
		"aggressive": base += float(effective.get("precision", 50)) * 0.025 - float(effective.get("defense", 50)) * 0.01
		"defensive": base += float(effective.get("defense", 50)) * 0.025
		"position": base += float(effective.get("strategy", 50)) * 0.02
		"precision": base += float(effective.get("precision", 50)) * 0.02
		_ : pass
	return base

