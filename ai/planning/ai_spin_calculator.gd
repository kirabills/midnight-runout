class_name AISpinCalculator
extends RefCounted

func calculate(candidate: AIShotCandidate, table: Dictionary, difficulty: AIDifficultyProfile, personality: AIPersonalityProfile) -> Vector2:
	if difficulty.planning_depth <= 0 or candidate.shot_type in [&"safety", &"kick"]:
		return Vector2.ZERO
	var cue_final := candidate.predicted_cue_position
	var rail_distance := AITableAnalyzer.new().distance_to_nearest_rail(cue_final, table)
	var vertical := 0.0
	if candidate.next_shot_quality < 0.42:
		vertical = 0.12
	elif candidate.power > 0.62:
		vertical = -0.10
	var side := 0.0
	if rail_distance < 70.0 and candidate.cut_angle_deg > 24.0:
		side = -signf(candidate.direction.cross(Vector2(candidate.pocket - candidate.ghost))) * 0.08
	var scale := clampf(personality.spin_preference * (0.65 + difficulty.planning_depth * 0.16), 0.0, 1.35)
	return Vector2(side, vertical).limit_length(0.28) * scale
