class_name AITrajectoryPredictor
extends RefCounted

func direct_candidate(cue: Dictionary, target: Dictionary, pocket: Vector2, pocket_index: int, table: Dictionary, analyzer: AITableAnalyzer, profile: AIDifficultyProfile) -> AIShotCandidate:
	var candidate := AIShotCandidate.new()
	candidate.target_number = int(target.number)
	candidate.object_number = candidate.target_number
	candidate.pocket = pocket
	candidate.pocket_index = pocket_index
	var radius := float(table.get("radius", 12.0))
	var cue_position := Vector2(cue.position)
	var target_position := Vector2(target.position)
	var target_to_pocket := pocket - target_position
	if target_to_pocket.length() <= radius:
		return _reject(candidate, "bola-alvo já está dentro da zona da caçapa")
	var pocket_direction := target_to_pocket.normalized()
	candidate.ghost = target_position - pocket_direction * radius * 2.0
	if not analyzer.in_playable_bounds(candidate.ghost, table, 0.5):
		return _reject(candidate, "ghost ball fora da área jogável")
	var cue_to_ghost := candidate.ghost - cue_position
	if cue_to_ghost.length() < radius * 0.25:
		return _reject(candidate, "branca próxima demais do ponto de contato")
	candidate.direction = cue_to_ghost.normalized()
	candidate.cue_distance = cue_to_ghost.length()
	candidate.object_distance = target_to_pocket.length()
	var clearance := radius * 2.0 + profile.corridor_margin
	if not analyzer.is_path_clear(cue_position, candidate.ghost, table, [0, candidate.target_number], clearance):
		return _reject(candidate, "corredor da branca bloqueado")
	if not analyzer.is_path_clear(target_position, pocket, table, [0, candidate.target_number], clearance):
		return _reject(candidate, "corredor da bola-alvo bloqueado")
	candidate.cut_angle_deg = rad_to_deg(acos(clampf(candidate.direction.dot(pocket_direction), -1.0, 1.0)))
	if candidate.cut_angle_deg > profile.maximum_cut_angle:
		return _reject(candidate, "ângulo de corte acima do perfil")
	_predict_quality(candidate, table, analyzer, profile, pocket_direction)
	return candidate

func bank_candidates(cue: Dictionary, target: Dictionary, pocket: Vector2, pocket_index: int, table: Dictionary, analyzer: AITableAnalyzer, profile: AIDifficultyProfile) -> Array[AIShotCandidate]:
	var result: Array[AIShotCandidate] = []
	var radius := float(table.get("radius", 12.0))
	var size := Vector2(table.get("table_size", Vector2(1000, 500)))
	var rails := [
		{"axis": 0, "value": radius, "minimum": radius * 3.0, "maximum": size.y - radius * 3.0},
		{"axis": 0, "value": size.x - radius, "minimum": radius * 3.0, "maximum": size.y - radius * 3.0},
		{"axis": 1, "value": radius, "minimum": radius * 3.0, "maximum": size.x - radius * 3.0},
		{"axis": 1, "value": size.y - radius, "minimum": radius * 3.0, "maximum": size.x - radius * 3.0},
	]
	var target_position := Vector2(target.position)
	for rail: Dictionary in rails:
		var reflected := pocket
		if int(rail.axis) == 0:
			reflected.x = float(rail.value) * 2.0 - pocket.x
		else:
			reflected.y = float(rail.value) * 2.0 - pocket.y
		var ray := reflected - target_position
		var denominator := ray.x if int(rail.axis) == 0 else ray.y
		if absf(denominator) < 0.001:
			continue
		var t := (float(rail.value) - (target_position.x if int(rail.axis) == 0 else target_position.y)) / denominator
		if t <= 0.05 or t >= 0.95:
			continue
		var bank_point := target_position + ray * t
		var along := bank_point.y if int(rail.axis) == 0 else bank_point.x
		if along < float(rail.minimum) or along > float(rail.maximum):
			continue
		var object_direction := target_position.direction_to(bank_point)
		var candidate := AIShotCandidate.new()
		candidate.shot_type = &"bank"
		candidate.target_number = int(target.number)
		candidate.object_number = candidate.target_number
		candidate.pocket = pocket
		candidate.pocket_index = pocket_index
		candidate.bank_point = bank_point
		candidate.ghost = target_position - object_direction * radius * 2.0
		candidate.direction = Vector2(cue.position).direction_to(candidate.ghost)
		candidate.cue_distance = Vector2(cue.position).distance_to(candidate.ghost)
		candidate.object_distance = target_position.distance_to(bank_point) + bank_point.distance_to(pocket)
		var clearance := radius * 2.0 + profile.corridor_margin
		if not analyzer.in_playable_bounds(candidate.ghost, table) or not analyzer.is_path_clear(Vector2(cue.position), candidate.ghost, table, [0, candidate.target_number], clearance):
			continue
		if not analyzer.is_path_clear(target_position, bank_point, table, [0, candidate.target_number], clearance) or not analyzer.is_path_clear(bank_point, pocket, table, [0, candidate.target_number], clearance):
			continue
		candidate.cut_angle_deg = rad_to_deg(acos(clampf(candidate.direction.dot(object_direction), -1.0, 1.0)))
		if candidate.cut_angle_deg > profile.maximum_cut_angle - 5.0:
			continue
		_predict_quality(candidate, table, analyzer, profile, object_direction)
		candidate.success_probability *= 0.68
		candidate.computation_cost = 3
		candidate.reason = "uma tabela na trajetória da bola-alvo"
		result.append(candidate)
	return result

func kick_candidates(cue: Dictionary, target: Dictionary, table: Dictionary, analyzer: AITableAnalyzer, profile: AIDifficultyProfile) -> Array[AIShotCandidate]:
	var result: Array[AIShotCandidate] = []
	var radius := float(table.get("radius", 12.0))
	var size := Vector2(table.get("table_size", Vector2(1000, 500)))
	var cue_position := Vector2(cue.position)
	var target_position := Vector2(target.position)
	var contact_direction := cue_position.direction_to(target_position)
	var ghost := target_position - contact_direction * radius * 2.0
	var rails := [{"axis": 0, "value": radius}, {"axis": 0, "value": size.x - radius}, {"axis": 1, "value": radius}, {"axis": 1, "value": size.y - radius}]
	for rail: Dictionary in rails:
		var reflected := ghost
		if int(rail.axis) == 0:
			reflected.x = float(rail.value) * 2.0 - ghost.x
		else:
			reflected.y = float(rail.value) * 2.0 - ghost.y
		var ray := reflected - cue_position
		var denominator := ray.x if int(rail.axis) == 0 else ray.y
		if absf(denominator) < 0.001:
			continue
		var t := (float(rail.value) - (cue_position.x if int(rail.axis) == 0 else cue_position.y)) / denominator
		if t <= 0.05 or t >= 0.95:
			continue
		var bank_point := cue_position + ray * t
		if not analyzer.in_playable_bounds(bank_point, table):
			continue
		var clearance := radius * 2.0 + profile.corridor_margin
		if not analyzer.is_path_clear(cue_position, bank_point, table, [0, int(target.number)], clearance) or not analyzer.is_path_clear(bank_point, ghost, table, [0, int(target.number)], clearance):
			continue
		var candidate := AIShotCandidate.new()
		candidate.shot_type = &"kick"
		candidate.target_number = int(target.number)
		candidate.object_number = candidate.target_number
		candidate.bank_point = bank_point
		candidate.ghost = ghost
		candidate.direction = cue_position.direction_to(bank_point)
		candidate.cue_distance = cue_position.distance_to(bank_point) + bank_point.distance_to(ghost)
		candidate.object_distance = 0.0
		candidate.power = clampf(0.28 + candidate.cue_distance / 1600.0, 0.3, 0.72)
		candidate.success_probability = clampf(0.7 - candidate.cue_distance / 2400.0, 0.25, 0.65)
		candidate.foul_risk = 1.0 - candidate.success_probability
		candidate.predicted_cue_position = target_position
		candidate.total_score = candidate.success_probability * 420.0 - candidate.foul_risk * 780.0
		candidate.computation_cost = 4
		candidate.reason = "uma tabela antes do contato legal"
		result.append(candidate)
	return result

func combination_candidate(cue: Dictionary, first: Dictionary, second: Dictionary, pocket: Vector2, pocket_index: int, table: Dictionary, analyzer: AITableAnalyzer, profile: AIDifficultyProfile) -> AIShotCandidate:
	var candidate := AIShotCandidate.new()
	candidate.shot_type = &"combination"
	candidate.target_number = int(first.number)
	candidate.object_number = int(second.number)
	candidate.pocket = pocket
	candidate.pocket_index = pocket_index
	var radius := float(table.get("radius", 12.0))
	var first_position := Vector2(first.position)
	var second_position := Vector2(second.position)
	var second_direction := second_position.direction_to(pocket)
	var first_destination := second_position - second_direction * radius * 2.0
	var first_direction := first_position.direction_to(first_destination)
	candidate.ghost = first_position - first_direction * radius * 2.0
	candidate.direction = Vector2(cue.position).direction_to(candidate.ghost)
	candidate.cue_distance = Vector2(cue.position).distance_to(candidate.ghost)
	candidate.object_distance = first_position.distance_to(first_destination) + second_position.distance_to(pocket)
	var clearance := radius * 2.0 + profile.corridor_margin
	var ignored: Array[int] = [0, candidate.target_number, candidate.object_number]
	if not analyzer.in_playable_bounds(candidate.ghost, table) or not analyzer.is_path_clear(Vector2(cue.position), candidate.ghost, table, ignored, clearance):
		return _reject(candidate, "entrada da combinação bloqueada")
	if not analyzer.is_path_clear(first_position, first_destination, table, ignored, clearance) or not analyzer.is_path_clear(second_position, pocket, table, ignored, clearance):
		return _reject(candidate, "saída da combinação bloqueada")
	candidate.cut_angle_deg = rad_to_deg(acos(clampf(candidate.direction.dot(first_direction), -1.0, 1.0)))
	if candidate.cut_angle_deg > profile.maximum_cut_angle - 8.0:
		return _reject(candidate, "combinação exige corte extremo")
	_predict_quality(candidate, table, analyzer, profile, first_direction)
	candidate.success_probability *= 0.55
	candidate.computation_cost = 5
	candidate.reason = "combinação legal por uma bola intermediária"
	return candidate

func _predict_quality(candidate: AIShotCandidate, table: Dictionary, analyzer: AITableAnalyzer, profile: AIDifficultyProfile, object_direction: Vector2) -> void:
	var size := Vector2(table.get("table_size", Vector2(1000, 500)))
	candidate.pocket_entry_quality = AIPocketSelector.pocket_entry_quality(object_direction, candidate.pocket, size)
	var angle_quality := pow(clampf(cos(deg_to_rad(candidate.cut_angle_deg)), 0.0, 1.0), 1.55)
	var distance_quality := exp(-(candidate.cue_distance / 1150.0 + candidate.object_distance / 820.0))
	var radius := float(table.get("radius", 12.0))
	var usable_window := maxf(21.5 - radius * 0.72, 3.0)
	var angular_window := atan2(usable_window, maxf(candidate.object_distance, radius * 2.0)) * maxf(cos(deg_to_rad(candidate.cut_angle_deg)), 0.12)
	candidate.aim_tolerance_rad = angular_window
	var aim_uncertainty := maxf(profile.aim_sigma * 1.35, 0.00045)
	var precision_quality := clampf(angular_window / (aim_uncertainty * 2.2), 0.0, 1.0)
	candidate.success_probability = clampf(
		0.05 + angle_quality * 0.38 + distance_quality * 0.23 + candidate.pocket_entry_quality * 0.12 + precision_quality * 0.22,
		0.03,
		0.985
	)
	candidate.route_difficulty = clampf(1.0 - candidate.success_probability, 0.0, 1.0)
	_refresh_power_dependent_prediction(candidate, table, analyzer, object_direction)
	candidate.offensive_score = candidate.success_probability * 1000.0
	candidate.total_score = candidate.offensive_score + candidate.next_shot_quality * 420.0 - candidate.scratch_risk * 1050.0 - candidate.out_of_bounds_risk * 180.0
	candidate.reason = "encaçapada direta com corredor livre"

func refresh_after_power(candidate: AIShotCandidate, table: Dictionary, analyzer: AITableAnalyzer) -> void:
	var target := analyzer.find_ball(table, candidate.target_number)
	if target.is_empty():
		return
	var object_direction := candidate.ghost.direction_to(Vector2(target.position))
	_refresh_power_dependent_prediction(candidate, table, analyzer, object_direction)

func _refresh_power_dependent_prediction(candidate: AIShotCandidate, table: Dictionary, analyzer: AITableAnalyzer, object_direction: Vector2) -> void:
	var normal_component := maxf(candidate.direction.dot(object_direction), 0.0)
	var cue_exit := candidate.direction - object_direction * normal_component
	var exit_ratio := cue_exit.length()
	if exit_ratio > 0.01:
		var travel := (45.0 + candidate.power * candidate.power * 620.0) * exit_ratio
		candidate.predicted_cue_position = candidate.ghost + cue_exit.normalized() * travel
	else:
		candidate.predicted_cue_position = candidate.ghost
	var size := Vector2(table.get("table_size", Vector2(1000, 500)))
	var radius := float(table.get("radius", 12.0))
	candidate.predicted_cue_position.x = clampf(candidate.predicted_cue_position.x, radius, size.x - radius)
	candidate.predicted_cue_position.y = clampf(candidate.predicted_cue_position.y, radius, size.y - radius)
	var pocket_distance := analyzer.distance_to_nearest_pocket(candidate.predicted_cue_position, table)
	candidate.scratch_risk = 1.0 - clampf((pocket_distance - radius * 1.5) / (radius * 8.0), 0.0, 1.0)
	candidate.out_of_bounds_risk = 1.0 - clampf(analyzer.distance_to_nearest_rail(candidate.predicted_cue_position, table) / (radius * 4.0), 0.0, 1.0)
	candidate.next_shot_quality = analyzer.next_shot_quality(candidate.predicted_cue_position, table, [candidate.object_number])

func _reject(candidate: AIShotCandidate, reason: String) -> AIShotCandidate:
	candidate.accepted = false
	candidate.reason = reason
	return candidate
