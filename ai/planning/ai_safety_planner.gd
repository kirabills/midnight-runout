class_name AISafetyPlanner
extends RefCounted

func generate(table: Dictionary, analyzer: AITableAnalyzer, profile: AIDifficultyProfile, _personality: AIPersonalityProfile) -> Array[AIShotCandidate]:
	var result: Array[AIShotCandidate] = []
	var cue: Dictionary = table.get("cue", {})
	if cue.is_empty():
		return result
	var cue_position := Vector2(cue.position)
	var radius := float(table.get("radius", 12.0))
	for number: int in Array(table.get("legal_numbers", [])):
		var target := analyzer.find_ball(table, number)
		if target.is_empty() or bool(target.pocketed):
			continue
		var target_position := Vector2(target.position)
		if not analyzer.is_path_clear(cue_position, target_position, table, [0, number], radius * 2.0 + profile.corridor_margin):
			continue
		var candidate := AIShotCandidate.new()
		candidate.shot_type = &"safety"
		candidate.target_number = number
		candidate.object_number = number
		candidate.direction = cue_position.direction_to(target_position)
		candidate.cue_distance = cue_position.distance_to(target_position)
		candidate.power = clampf(0.2 + candidate.cue_distance / 2400.0, 0.2, 0.38)
		candidate.ghost = target_position - candidate.direction * radius * 2.0
		candidate.predicted_cue_position = candidate.ghost + candidate.direction.orthogonal() * radius * 1.5
		var long_leave := clampf(candidate.predicted_cue_position.distance_to(target_position) / 700.0, 0.0, 1.0)
		var rail_safety := clampf(analyzer.distance_to_nearest_rail(candidate.predicted_cue_position, table) / 120.0, 0.0, 1.0)
		candidate.scratch_risk = 1.0 - clampf(analyzer.distance_to_nearest_pocket(candidate.predicted_cue_position, table) / 130.0, 0.0, 1.0)
		# A personalidade é aplicada uma única vez no ranking central. Aplicá-la
		# aqui também elevava o multiplicador ao quadrado e fazia todos os níveis
		# escolherem defesas demais, sobretudo os rivais cautelosos.
		candidate.defensive_score = long_leave * 0.55 + (1.0 - rail_safety) * 0.45
		# Probability here means legal controlled contact, not an arbitrary fixed
		# value comparable to a pot percentage. Distance, table complexity and cue
		# scratch exposure all reduce confidence.
		var contact_quality := exp(-candidate.cue_distance / 1250.0)
		var table_complexity := clampf(float(table.get("complexity", 0.0)), 0.0, 1.0)
		candidate.success_probability = clampf(0.70 + contact_quality * 0.24 - table_complexity * 0.10 - candidate.scratch_risk * 0.14, 0.52, 0.95)
		candidate.total_score = candidate.defensive_score * 620.0 - candidate.scratch_risk * 900.0
		candidate.reason = "contato legal com saída longa e baixo risco"
		result.append(candidate)
	return result
