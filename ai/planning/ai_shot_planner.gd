class_name AIShotPlanner
extends RefCounted

const INCREMENTAL_SLICE_USEC: int = 1800

var analyzer := AITableAnalyzer.new()
var target_selector := AITargetSelector.new()
var pocket_selector := AIPocketSelector.new()
var predictor := AITrajectoryPredictor.new()
var power_calculator := AIPowerCalculator.new()
var spin_calculator := AISpinCalculator.new()
var safety_planner := AISafetyPlanner.new()
var simulator := AIPhysicsSimulator.new()
var point_race_strategy := AI61Strategy.new()
var rng := RandomNumberGenerator.new()

var last_candidates: Array[AIShotCandidate] = []
var last_rejections: Array[AIShotCandidate] = []
var last_peak_slice_ms: float = 0.0
var last_yield_count: int = 0

func _init() -> void:
	rng.randomize()

func set_deterministic_seed(value: int) -> void:
	rng.seed = value

func plan(table: Dictionary, profile: AIDifficultyProfile, personality: AIPersonalityProfile, physics: Dictionary = {}) -> AIShotResult:
	var started := Time.get_ticks_usec()
	var result := AIShotResult.new()
	result.state = &"analyzing"
	result.complexity = float(table.get("complexity", 0.0))
	last_candidates.clear()
	last_rejections.clear()
	var cue: Dictionary = table.get("cue", {})
	if cue.is_empty():
		result.reason = "bola branca ausente"
		return _finish(result, started)
	if bool(table.get("is_break", false)):
		result.selected = _break_candidate(cue, table)
		result.candidates_considered = 1
		result.state = &"preparing"
		result.reason = result.selected.reason
		last_candidates.append(result.selected)
		return _finish(result, started)

	var targets := _generate_candidates(cue, table, profile, personality, physics)

	result.candidates_considered = last_candidates.size() + last_rejections.size()
	result.candidates_rejected = last_rejections.size()
	if last_candidates.is_empty():
		result.selected = _fallback(cue, targets, table, profile)
		result.reason = "sem corredor completo; contato legal conservador"
		return _finish(result, started)

	last_candidates.sort_custom(func(a: AIShotCandidate, b: AIShotCandidate) -> bool: return a.total_score > b.total_score)
	var simulation_candidates := _simulation_candidates(table, profile)
	var time_limit_usec := int(profile.maximum_think_time * 1000000.0 * 1.5) # Limite firme + 50% gordura
	for candidate in simulation_candidates:
		if Time.get_ticks_usec() - started > time_limit_usec:
			break
		var calibrated := _simulate_with_power_search(candidate, table, profile, physics)
		_apply_simulation_result(candidate, calibrated, result, table, profile)
	return _complete_plan(result, table, profile, personality, started)

func plan_incremental(table: Dictionary, profile: AIDifficultyProfile, personality: AIPersonalityProfile, physics: Dictionary, tree: SceneTree) -> AIShotResult:
	var started := Time.get_ticks_usec()
	last_peak_slice_ms = 0.0
	last_yield_count = 0
	var result := AIShotResult.new()
	result.state = &"analyzing"
	result.complexity = float(table.get("complexity", 0.0))
	last_candidates.clear()
	last_rejections.clear()
	var cue: Dictionary = table.get("cue", {})
	if cue.is_empty():
		result.reason = "bola branca ausente"
		return _finish(result, started)
	if bool(table.get("is_break", false)):
		result.selected = _break_candidate(cue, table)
		result.candidates_considered = 1
		result.state = &"preparing"
		result.reason = result.selected.reason
		last_candidates.append(result.selected)
		return _finish(result, started)

	var targets: Array[int] = await _generate_candidates_incremental(cue, table, profile, personality, physics, tree)
	result.candidates_considered = last_candidates.size() + last_rejections.size()
	result.candidates_rejected = last_rejections.size()
	if last_candidates.is_empty():
		result.selected = _fallback(cue, targets, table, profile)
		result.reason = "sem corredor completo; contato legal conservador"
		return _finish(result, started)

	# A geração geométrica já terminou; entrega um frame antes das simulações
	# físicas, evitando somar as duas fases na mesma fatia.
	last_yield_count += 1
	await tree.process_frame
	last_candidates.sort_custom(func(a: AIShotCandidate, b: AIShotCandidate) -> bool: return a.total_score > b.total_score)
	var simulation_candidates := _simulation_candidates(table, profile)
	var time_limit_usec := int(profile.maximum_think_time * 1000000.0 * 1.5)
	for candidate in simulation_candidates:
		if Time.get_ticks_usec() - started > time_limit_usec:
			break
		var calibrated: Dictionary = await _simulate_with_power_search_incremental(candidate, table, profile, physics, tree)
		_apply_simulation_result(candidate, calibrated, result, table, profile)
	return _complete_plan(result, table, profile, personality, started)

func _apply_simulation_result(candidate: AIShotCandidate, calibrated: Dictionary, result: AIShotResult, table: Dictionary, profile: AIDifficultyProfile) -> void:
	candidate.simulation = Dictionary(calibrated.simulation)
	result.simulations_run += int(calibrated.attempts)
	# Uma rota que encaçapa a branca não é uma decisão aceitável. A penalidade
	# antiga ainda permitia que ela vencesse quando todas as alternativas tinham
	# pontuação baixa. O mesmo vale para uma trajetória que, pela desaceleração
	# real restante, continua diretamente até uma caçapa.
	if bool(candidate.simulation.get("cue_pocketed", false)) or bool(candidate.simulation.get("projected_cue_scratch", false)):
		candidate.scratch_risk = 1.0
		candidate.foul_risk = 1.0
		candidate.total_score = -INF
		return
	if bool(table.get("avoid_wrong_pockets", false)):
		var accidental_count := 0
		for value: Variant in Array(candidate.simulation.get("pocketed", [])):
			var pocketed_number := int(value)
			if pocketed_number > 0 and pocketed_number != int(table.get("lucky_target", candidate.target_number)):
				accidental_count += 1
		var target_first := int(candidate.simulation.get("first_hit", -1)) == int(table.get("lucky_target", -1))
		if accidental_count > 0 and not target_first:
			candidate.total_score -= float(accidental_count) * 6200.0
			candidate.foul_risk = 1.0
	if not bool(candidate.simulation.get("valid", false)):
		candidate.total_score -= 1800.0
		return
	candidate.predicted_collisions = int(candidate.simulation.get("collisions", 0))
	candidate.predicted_cue_position = Vector2(candidate.simulation.get("final_cue", candidate.predicted_cue_position))
	var radius := float(table.get("radius", 12.0))
	var final_pocket_distance := analyzer.distance_to_nearest_pocket(candidate.predicted_cue_position, table)
	var simulated_scratch_risk := 1.0 - clampf((final_pocket_distance - radius * 1.5) / (radius * 8.0), 0.0, 1.0)
	if simulated_scratch_risk > candidate.scratch_risk:
		candidate.total_score -= (simulated_scratch_risk - candidate.scratch_risk) * 1500.0
		candidate.scratch_risk = simulated_scratch_risk
	candidate.next_shot_quality = analyzer.next_shot_quality(candidate.predicted_cue_position, table, [candidate.object_number])
	if _is_offensive(candidate):
		var validated_pot := bool(candidate.simulation.get("validated_pot", false))
		candidate.total_score += 680.0 if validated_pot else -5200.0
	else:
		candidate.total_score += 90.0
	var future_position_weight := (90.0 + float(profile.planning_depth) * 115.0) * profile.position_weight
	candidate.total_score += candidate.next_shot_quality * future_position_weight

func _complete_plan(result: AIShotResult, table: Dictionary, profile: AIDifficultyProfile, personality: AIPersonalityProfile, started: int) -> AIShotResult:
	for candidate in last_candidates:
		if _is_offensive(candidate) and candidate.simulation.is_empty():
			candidate.total_score -= 900.0
	last_candidates.sort_custom(func(a: AIShotCandidate, b: AIShotCandidate) -> bool: return a.total_score > b.total_score)
	result.selected = _select_candidate(profile, personality)
	if result.selected == null:
		var fallback_targets: Array[int] = []
		for value: Variant in Array(table.get("legal_numbers", [])):
			fallback_targets.append(int(value))
		result.selected = _fallback(Dictionary(table.get("cue", {})), fallback_targets, table, profile)
	# O efeito já participou da simulação física. Recalculá-lo aqui criava uma
	# trajetória diferente da aprovada e podia transformar uma tacada segura em
	# scratch durante a execução real.
	result.state = &"preparing"
	result.reason = result.selected.reason
	return _finish(result, started)

func _record_slice(started_usec: int) -> void:
	last_peak_slice_ms = maxf(last_peak_slice_ms, float(Time.get_ticks_usec() - started_usec) / 1000.0)

func _incremental_checkpoint(tree: SceneTree, slice_started: int, force: bool = false) -> int:
	if not force and Time.get_ticks_usec() - slice_started < INCREMENTAL_SLICE_USEC:
		return slice_started
	_record_slice(slice_started)
	last_yield_count += 1
	await tree.process_frame
	return Time.get_ticks_usec()

func _generate_candidates_incremental(cue: Dictionary, table: Dictionary, profile: AIDifficultyProfile, personality: AIPersonalityProfile, physics: Dictionary, tree: SceneTree) -> Array[int]:
	var slice_started := Time.get_ticks_usec()
	var target_limit := maxi(1, Array(table.get("legal_numbers", [])).size())
	var targets: Array[int] = target_selector.select_targets(table, analyzer, target_limit, profile)
	slice_started = await _incremental_checkpoint(tree, slice_started)
	var pockets: Array = table.get("pockets", [])
	for target_number: int in targets:
		if _budget_used() >= profile.maximum_candidates:
			break
		var target := analyzer.find_ball(table, target_number)
		var pocket_indexes := pocket_selector.select_pockets(Vector2(cue.position), Vector2(target.position), table, 6)
		if not pocket_indexes.is_empty():
			var best_pocket_index: int = int(pocket_indexes[0])
			var direct := predictor.direct_candidate(cue, target, Vector2(pockets[best_pocket_index]), best_pocket_index, table, analyzer, profile)
			_add_candidate(direct, table, profile, personality, physics)
		slice_started = await _incremental_checkpoint(tree, slice_started)
	for target_number: int in targets:
		if _budget_used() >= profile.maximum_candidates:
			break
		var target := analyzer.find_ball(table, target_number)
		var pocket_indexes := pocket_selector.select_pockets(Vector2(cue.position), Vector2(target.position), table, 6)
		for pocket_offset in range(1, pocket_indexes.size()):
			var pocket_index: int = int(pocket_indexes[pocket_offset])
			var direct := predictor.direct_candidate(cue, target, Vector2(pockets[pocket_index]), pocket_index, table, analyzer, profile)
			_add_candidate(direct, table, profile, personality, physics)
			slice_started = await _incremental_checkpoint(tree, slice_started)
			if _budget_used() >= profile.maximum_candidates:
				break
	if _budget_used() < profile.maximum_candidates and profile.planning_depth >= 1 and personality.bank_preference * profile.bank_frequency >= 0.08:
		var bank_limit := mini(profile.maximum_candidates, _budget_used() + maxi(4, floori(float(profile.maximum_candidates) / 6.0)))
		for target_number: int in targets:
			var target := analyzer.find_ball(table, target_number)
			for pocket_index: int in pocket_selector.select_pockets(Vector2(cue.position), Vector2(target.position), table, 3):
				var pocket := Vector2(pockets[pocket_index])
				for bank_candidate: AIShotCandidate in predictor.bank_candidates(cue, target, pocket, pocket_index, table, analyzer, profile):
					_add_candidate(bank_candidate, table, profile, personality, physics)
					slice_started = await _incremental_checkpoint(tree, slice_started)
					if _budget_used() >= bank_limit:
						break
				if _budget_used() >= bank_limit:
					break
			if _budget_used() >= bank_limit:
				break
	if _budget_used() < profile.maximum_candidates and profile.planning_depth >= 2 and profile.combination_frequency >= 0.06:
		var combination_limit := mini(profile.maximum_candidates, _budget_used() + maxi(5, floori(float(profile.maximum_candidates) / 5.0)))
		for target_number: int in targets:
			for combination_candidate: AIShotCandidate in _combination_candidates_for_target(cue, target_number, table, profile):
				_add_candidate(combination_candidate, table, profile, personality, physics)
				slice_started = await _incremental_checkpoint(tree, slice_started)
				if _budget_used() >= combination_limit:
					break
			if _budget_used() >= combination_limit:
				break
	if _budget_used() < profile.maximum_candidates and profile.planning_depth >= 1 and not analyzer.legal_contact_available(table, table.get("legal_numbers", []), profile.corridor_margin):
		for target_number: int in targets:
			var target := analyzer.find_ball(table, target_number)
			for kick_candidate: AIShotCandidate in predictor.kick_candidates(cue, target, table, analyzer, profile):
				_add_candidate(kick_candidate, table, profile, personality, physics)
				slice_started = await _incremental_checkpoint(tree, slice_started)
				if _budget_used() >= profile.maximum_candidates:
					break
			if _budget_used() >= profile.maximum_candidates:
				break
	if _budget_used() < profile.maximum_candidates and profile.planning_depth >= 1:
		for safety_candidate: AIShotCandidate in safety_planner.generate(table, analyzer, profile, personality):
			_add_candidate(safety_candidate, table, profile, personality, physics)
			slice_started = await _incremental_checkpoint(tree, slice_started)
			if _budget_used() >= profile.maximum_candidates:
				break
	_record_slice(slice_started)
	return targets

func _generate_candidates(cue: Dictionary, table: Dictionary, profile: AIDifficultyProfile, personality: AIPersonalityProfile, physics: Dictionary) -> Array[int]:
	# A primeira passada garante a melhor caçapa de cada bola antes de gastar o
	# orçamento com variações da mesma bola.
	var target_limit := maxi(1, Array(table.get("legal_numbers", [])).size())
	var targets := target_selector.select_targets(table, analyzer, target_limit, profile)
	for target_number: int in targets:
		if _budget_used() >= profile.maximum_candidates:
			break
		var target := analyzer.find_ball(table, target_number)
		var pocket_indexes := pocket_selector.select_pockets(Vector2(cue.position), Vector2(target.position), table, 6)
		if pocket_indexes.is_empty():
			continue
		var best_pocket_index: int = int(pocket_indexes[0])
		var pockets: Array = table.get("pockets", [])
		var direct := predictor.direct_candidate(cue, target, Vector2(pockets[best_pocket_index]), best_pocket_index, table, analyzer, profile)
		_add_candidate(direct, table, profile, personality, physics)
	for target_number: int in targets:
		if _budget_used() >= profile.maximum_candidates:
			break
		var target := analyzer.find_ball(table, target_number)
		var pocket_indexes := pocket_selector.select_pockets(Vector2(cue.position), Vector2(target.position), table, 6)
		for pocket_offset in range(1, pocket_indexes.size()):
			var pocket_index: int = int(pocket_indexes[pocket_offset])
			var pockets: Array = table.get("pockets", [])
			var direct := predictor.direct_candidate(cue, target, Vector2(pockets[pocket_index]), pocket_index, table, analyzer, profile)
			_add_candidate(direct, table, profile, personality, physics)
			if _budget_used() >= profile.maximum_candidates:
				break
	if _budget_used() < profile.maximum_candidates and profile.planning_depth >= 1 and personality.bank_preference * profile.bank_frequency >= 0.08:
		var bank_limit := mini(profile.maximum_candidates, _budget_used() + maxi(4, floori(float(profile.maximum_candidates) / 6.0)))
		_generate_banks(cue, targets, table, profile, personality, physics, bank_limit)
	if _budget_used() < profile.maximum_candidates and profile.planning_depth >= 2 and profile.combination_frequency >= 0.06:
		var combination_limit := mini(profile.maximum_candidates, _budget_used() + maxi(5, floori(float(profile.maximum_candidates) / 5.0)))
		_generate_combinations(cue, targets, table, profile, personality, physics, combination_limit)
	if _budget_used() < profile.maximum_candidates and profile.planning_depth >= 1 and not analyzer.legal_contact_available(table, table.get("legal_numbers", []), profile.corridor_margin):
		_generate_kicks(cue, targets, table, profile, personality, physics)
	if _budget_used() < profile.maximum_candidates and profile.planning_depth >= 1:
		for safety in safety_planner.generate(table, analyzer, profile, personality):
			_add_candidate(safety, table, profile, personality, physics)
			if _budget_used() >= profile.maximum_candidates:
				break
	return targets

func _generate_banks(cue: Dictionary, targets: Array[int], table: Dictionary, profile: AIDifficultyProfile, personality: AIPersonalityProfile, physics: Dictionary, family_limit: int) -> void:
	for target_number in targets:
		var target := analyzer.find_ball(table, target_number)
		for pocket_index in pocket_selector.select_pockets(Vector2(cue.position), Vector2(target.position), table, 3):
			var pocket := Vector2(Array(table.pockets)[pocket_index])
			for candidate in predictor.bank_candidates(cue, target, pocket, pocket_index, table, analyzer, profile):
				_add_candidate(candidate, table, profile, personality, physics)
				if _budget_used() >= family_limit:
					return

func _generate_combinations(cue: Dictionary, targets: Array[int], table: Dictionary, profile: AIDifficultyProfile, personality: AIPersonalityProfile, physics: Dictionary, family_limit: int) -> void:
	for target_number: int in targets:
		for candidate: AIShotCandidate in _combination_candidates_for_target(cue, target_number, table, profile):
			_add_candidate(candidate, table, profile, personality, physics)
			if _budget_used() >= family_limit:
				return

func _combination_candidates_for_target(cue: Dictionary, target_number: int, table: Dictionary, profile: AIDifficultyProfile) -> Array[AIShotCandidate]:
	var result: Array[AIShotCandidate] = []
	var mode := StringName(table.get("mode", &""))
	var target := analyzer.find_ball(table, target_number)
	if target.is_empty() or bool(target.get("pocketed", true)):
		return result
	for other_value: Variant in Array(table.get("balls", [])):
		var other: Dictionary = other_value
		if bool(other.get("pocketed", true)) or int(other.get("number", -1)) in [0, target_number]:
			continue
		var first := target
		var second := other
		if mode == &"lucky_ball":
			# Na Bola da Sorte, a intermediária pode ser qualquer bola, mas quem
			# precisa cair é sempre o alvo sorteado.
			first = other
			second = target
		elif mode == &"eight_ball" and not Array(table.get("legal_numbers", [])).has(int(other.number)):
			continue
		for pocket_index: int in pocket_selector.select_pockets(Vector2(first.position), Vector2(second.position), table, 2):
			result.append(predictor.combination_candidate(cue, first, second, Vector2(Array(table.pockets)[pocket_index]), pocket_index, table, analyzer, profile))
	return result

func _generate_kicks(cue: Dictionary, targets: Array[int], table: Dictionary, profile: AIDifficultyProfile, personality: AIPersonalityProfile, physics: Dictionary) -> void:
	for target_number in targets:
		var target := analyzer.find_ball(table, target_number)
		for candidate in predictor.kick_candidates(cue, target, table, analyzer, profile):
			_add_candidate(candidate, table, profile, personality, physics)
			if _budget_used() >= profile.maximum_candidates:
				return

func _add_candidate(candidate: AIShotCandidate, table: Dictionary, profile: AIDifficultyProfile, personality: AIPersonalityProfile, physics: Dictionary) -> void:
	if candidate == null:
		return
	if not candidate.accepted:
		last_rejections.append(candidate)
		return
	if candidate.shot_type != &"safety" and candidate.shot_type != &"kick":
		candidate.power = power_calculator.calculate(candidate.cue_distance, candidate.object_distance, candidate.cut_angle_deg, candidate.shot_type, physics)
		predictor.refresh_after_power(candidate, table, analyzer)
	candidate.spin = spin_calculator.calculate(candidate, table, profile, personality)
	candidate.foul_risk = maxf(candidate.foul_risk, (1.0 - candidate.success_probability) * 0.32)
	var offense := candidate.offensive_score * profile.offense_weight * personality.offense_multiplier
	var position := candidate.next_shot_quality * 430.0 * profile.position_weight * personality.position_multiplier
	var defense := candidate.defensive_score * 620.0 * profile.safety_weight * personality.safety_multiplier
	var risk := (candidate.foul_risk * 900.0 + candidate.scratch_risk * 1250.0 + candidate.out_of_bounds_risk * 220.0) * profile.risk_weight / maxf(personality.risk_tolerance, 0.1)
	var complexity_penalty := float(candidate.computation_cost - 1) * 65.0
	if candidate.shot_type == &"bank":
		complexity_penalty /= maxf(personality.bank_preference, 0.25)
	var reliability_bonus := 0.0
	var miss_penalty := 0.0
	if _is_offensive(candidate):
		reliability_bonus = candidate.success_probability * candidate.success_probability * 480.0
		miss_penalty = pow(1.0 - candidate.success_probability, 2.0) * 420.0
		if candidate.shot_type == &"direct":
			# A hanging ball deserves a meaningful tie-break bonus, but never an
			# unconditional override of a safer, more valuable confirmed pot.
			var hanger_quality := clampf((64.0 - candidate.object_distance) / 40.0, 0.0, 1.0)
			reliability_bonus += hanger_quality * 320.0 * (1.0 - candidate.scratch_risk)
	candidate.total_score = offense + position + defense + reliability_bonus - risk - miss_penalty - complexity_penalty
	if candidate.shot_type != &"safety" and candidate.success_probability < profile.minimum_success:
		candidate.total_score -= (profile.minimum_success - candidate.success_probability) * 1400.0
	point_race_strategy.adjust_candidate(candidate, table, profile)
	last_candidates.append(candidate)

func _fallback(cue: Dictionary, targets: Array[int], table: Dictionary, _profile: AIDifficultyProfile) -> AIShotCandidate:
	var candidate := AIShotCandidate.new()
	candidate.shot_type = &"fallback"
	if not targets.is_empty():
		var target := analyzer.find_ball(table, targets[0])
		candidate.target_number = targets[0]
		candidate.object_number = targets[0]
		candidate.direction = Vector2(cue.position).direction_to(Vector2(target.position))
		candidate.power = 0.32
		candidate.reason = "contato legal de emergência"
	else:
		candidate.direction = Vector2.RIGHT
		candidate.power = 0.25
		candidate.reason = "nenhuma bola legal ativa"
	candidate.total_score = -5000.0
	return candidate

func _break_candidate(cue: Dictionary, table: Dictionary) -> AIShotCandidate:
	var candidate := AIShotCandidate.new()
	candidate.shot_type = &"break"
	var nearest := INF
	for number: int in Array(table.get("legal_numbers", [])):
		var target := analyzer.find_ball(table, number)
		if target.is_empty() or bool(target.pocketed):
			continue
		var distance := Vector2(cue.position).distance_to(Vector2(target.position))
		if distance < nearest:
			nearest = distance
			candidate.target_number = number
			candidate.object_number = number
			candidate.direction = Vector2(cue.position).direction_to(Vector2(target.position))
	# Com as bolas tangentes no rack, força máxima preserva a regra das quatro
	# tabelas nos seis níveis sem criar um impulso especial que
	# se comportaria diferente da tacada do jogador.
	candidate.power = 1.0
	candidate.validated_power_floor = 1.0
	candidate.success_probability = 0.9
	candidate.offensive_score = 720.0
	candidate.total_score = 950.0
	candidate.reason = "saída legal calibrada no centro da bola da frente"
	return candidate

func _budget_used() -> int:
	return last_candidates.size() + last_rejections.size()

func _simulation_candidates(table: Dictionary, profile: AIDifficultyProfile) -> Array[AIShotCandidate]:
	var pool: Array[AIShotCandidate] = []
	var pooled: Dictionary = {}
	# Primeiro valida fisicamente a melhor rota de cada bola legal. Só depois usa
	# o orçamento restante em caçapas alternativas, tabelas ou combinações.
	for number: int in Array(table.get("legal_numbers", [])):
		for candidate in last_candidates:
			if _candidate_scores_number(candidate, number, table) and _is_offensive(candidate):
				pool.append(candidate)
				pooled[candidate] = true
				break
		for candidate in last_candidates:
			if _candidate_scores_number(candidate, number, table) and candidate.shot_type == &"direct":
				if not pooled.has(candidate) and candidate.success_probability >= maxf(0.68, profile.minimum_success - 0.04):
					pool.append(candidate)
					pooled[candidate] = true
				break
	# Reserve a bounded number of extra slots for strong direct pots. Production
	# high quality receives many; constrained benchmarks and weaker devices do not
	# explode to two full simulations per remaining ball.
	pool.sort_custom(func(a: AIShotCandidate, b: AIShotCandidate) -> bool:
		var a_priority := a.total_score + (a.success_probability * 420.0 if a.shot_type == &"direct" else 0.0)
		var b_priority := b.total_score + (b.success_probability * 420.0 if b.shot_type == &"direct" else 0.0)
		return a_priority > b_priority
	)
	var selected: Array[AIShotCandidate] = []
	var seen: Dictionary = {}
	var simulation_limit := mini(maxi(profile.maximum_simulations, 1), last_candidates.size())
	for candidate in pool:
		if selected.size() >= simulation_limit:
			break
		selected.append(candidate)
		seen[candidate] = true
	for candidate in last_candidates:
		if selected.size() >= simulation_limit:
			break
		if not seen.has(candidate):
			selected.append(candidate)
			seen[candidate] = true
	return selected

func _candidate_scores_number(candidate: AIShotCandidate, number: int, table: Dictionary) -> bool:
	if StringName(table.get("mode", &"")) == &"lucky_ball" and candidate.shot_type == &"combination":
		return candidate.object_number == number
	return candidate.target_number == number

func _create_power_search_job(candidate: AIShotCandidate, table: Dictionary, profile: AIDifficultyProfile, physics: Dictionary) -> Dictionary:
	var estimated_power := candidate.power
	var trials: Array[float] = []
	var offsets := [0.0, 0.07, 0.14] if candidate.shot_type == &"direct" else [0.0, 0.11, 0.20]
	for power_offset in offsets:
		var trial_power := clampf(estimated_power + float(power_offset), 0.06, 0.94)
		if trials.is_empty() or absf(trials[-1] - trial_power) > 0.001:
			trials.append(trial_power)
	var original_direction := candidate.direction
	var correction_step := clampf(maxf(candidate.aim_tolerance_rad * 0.45, deg_to_rad(0.22)), deg_to_rad(0.22), deg_to_rad(1.1))
	return {
		"candidate": candidate,
		"table": table,
		"profile": profile,
		"physics": physics,
		"phase": &"single" if not _is_offensive(candidate) else &"power",
		"index": 0,
		"trials": trials,
		"corrections": [-correction_step, correction_step],
		"estimated_power": estimated_power,
		"correction_power": clampf(estimated_power + 0.08, 0.06, 0.94),
		"original_direction": original_direction,
		"best_failure": {},
		"best_failure_distance": INF,
		"best_success": {},
		"best_success_quality": -INF,
		"best_success_power": estimated_power,
		"best_success_direction": original_direction,
		"attempts": 0,
		"done": false,
		"result": {},
	}

func _advance_power_search(job: Dictionary) -> void:
	if bool(job.done):
		return
	var candidate: AIShotCandidate = job.candidate
	var table: Dictionary = job.table
	var profile: AIDifficultyProfile = job.profile
	var physics: Dictionary = job.physics
	match StringName(job.phase):
		&"single":
			var single_trial := simulator.simulate(candidate, table, profile, physics)
			job.attempts = 1
			job.result = {"simulation": single_trial, "attempts": 1}
			job.done = true
		&"power":
			var power_index := int(job.index)
			var trials: Array = job.trials
			var trial_power := float(trials[power_index])
			candidate.power = trial_power
			var trial := simulator.simulate(candidate, table, profile, physics)
			job.attempts = int(job.attempts) + 1
			if _record_power_trial(job, trial, trial_power, candidate.direction, 0.0):
				return
			power_index += 1
			job.index = power_index
			if power_index >= trials.size():
				job.phase = &"correction"
				job.index = 0
		&"correction":
			var correction_index := int(job.index)
			var corrections: Array = job.corrections
			var correction := float(corrections[correction_index])
			var original_direction := Vector2(job.original_direction)
			var correction_power := float(job.correction_power)
			candidate.direction = original_direction.rotated(correction).normalized()
			candidate.power = correction_power
			var corrected_trial := simulator.simulate(candidate, table, profile, physics)
			job.attempts = int(job.attempts) + 1
			if _record_power_trial(job, corrected_trial, correction_power, candidate.direction, correction):
				return
			correction_index += 1
			job.index = correction_index
			if correction_index >= corrections.size():
				_finalize_power_search(job)

func _record_power_trial(job: Dictionary, trial: Dictionary, trial_power: float, trial_direction: Vector2, correction: float) -> bool:
	var candidate: AIShotCandidate = job.candidate
	var matches_pocket := (
		bool(trial.get("valid", false))
		and bool(trial.get("target_pocketed", false))
		and bool(trial.get("intended_pocket_matched", false))
	)
	if matches_pocket:
		var pocket_speed := float(trial.get("target_pocket_speed", 0.0))
		var pocket_alignment := float(trial.get("target_pocket_alignment", 0.0))
		var success_quality := pocket_alignment * 220.0 + minf(pocket_speed, 180.0)
		if success_quality > float(job.best_success_quality):
			job.best_success = trial
			job.best_success_quality = success_quality
			job.best_success_power = trial_power
			job.best_success_direction = trial_direction
		var required_pocket_speed := 75.0 if candidate.shot_type == &"direct" else 90.0
		var required_pocket_alignment := 0.22 if candidate.shot_type == &"direct" else 0.16
		if pocket_speed >= required_pocket_speed and pocket_alignment >= required_pocket_alignment:
			candidate.validated_power_floor = trial_power
			candidate.power = trial_power
			candidate.direction = trial_direction
			trial["validated_pot"] = true
			trial["calibrated_power"] = trial_power
			trial["power_trials"] = int(job.attempts)
			if absf(correction) > 0.0:
				trial["aim_correction_rad"] = correction
			job.result = {"simulation": trial, "attempts": int(job.attempts)}
			job.done = true
			return true
	var distance := float(trial.get("target_pocket_distance", INF))
	if bool(trial.get("valid", false)) and distance < float(job.best_failure_distance):
		job.best_failure = trial
		job.best_failure_distance = distance
	return false

func _finalize_power_search(job: Dictionary) -> void:
	var candidate: AIShotCandidate = job.candidate
	var best_success: Dictionary = job.best_success
	if not best_success.is_empty():
		candidate.direction = Vector2(job.best_success_direction)
		candidate.power = float(job.best_success_power)
		best_success["calibrated_power"] = candidate.power
		best_success["power_trials"] = int(job.attempts)
		best_success["validated_pot"] = false
		best_success["unsafe_entry_rejected"] = true
		job.result = {"simulation": best_success, "attempts": int(job.attempts)}
	else:
		candidate.power = float(job.estimated_power)
		candidate.direction = Vector2(job.original_direction)
		var best_failure: Dictionary = job.best_failure
		best_failure["calibrated_power"] = candidate.power
		best_failure["power_trials"] = int(job.attempts)
		job.result = {"simulation": best_failure, "attempts": int(job.attempts)}
	job.done = true

func _simulate_with_power_search(candidate: AIShotCandidate, table: Dictionary, profile: AIDifficultyProfile, physics: Dictionary) -> Dictionary:
	var job := _create_power_search_job(candidate, table, profile, physics)
	while not bool(job.done):
		_advance_power_search(job)
	return Dictionary(job.result)

func _simulate_with_power_search_incremental(candidate: AIShotCandidate, table: Dictionary, profile: AIDifficultyProfile, physics: Dictionary, tree: SceneTree) -> Dictionary:
	var job := _create_power_search_job(candidate, table, profile, physics)
	while not bool(job.done):
		await _advance_power_search_incremental(job, tree)
		if not bool(job.done):
			last_yield_count += 1
			await tree.process_frame
	return Dictionary(job.result)

func _advance_power_search_incremental(job: Dictionary, tree: SceneTree) -> void:
	if bool(job.done):
		return
	var candidate: AIShotCandidate = job.candidate
	var table: Dictionary = job.table
	var profile: AIDifficultyProfile = job.profile
	var physics: Dictionary = job.physics
	match StringName(job.phase):
		&"single":
			var single_trial := await _simulate_trial_incremental(candidate, table, profile, physics, tree)
			job.attempts = 1
			job.result = {"simulation": single_trial, "attempts": 1}
			job.done = true
		&"power":
			var power_index := int(job.index)
			var trials: Array = job.trials
			var trial_power := float(trials[power_index])
			candidate.power = trial_power
			var trial := await _simulate_trial_incremental(candidate, table, profile, physics, tree)
			job.attempts = int(job.attempts) + 1
			if _record_power_trial(job, trial, trial_power, candidate.direction, 0.0):
				return
			power_index += 1
			job.index = power_index
			if power_index >= trials.size():
				job.phase = &"correction"
				job.index = 0
		&"correction":
			var correction_index := int(job.index)
			var corrections: Array = job.corrections
			var correction := float(corrections[correction_index])
			var original_direction := Vector2(job.original_direction)
			var correction_power := float(job.correction_power)
			candidate.direction = original_direction.rotated(correction).normalized()
			candidate.power = correction_power
			var corrected_trial := await _simulate_trial_incremental(candidate, table, profile, physics, tree)
			job.attempts = int(job.attempts) + 1
			if _record_power_trial(job, corrected_trial, correction_power, candidate.direction, correction):
				return
			correction_index += 1
			job.index = correction_index
			if correction_index >= corrections.size():
				_finalize_power_search(job)

func _simulate_trial_incremental(candidate: AIShotCandidate, table: Dictionary, profile: AIDifficultyProfile, physics: Dictionary, tree: SceneTree) -> Dictionary:
	var trial: Dictionary = await simulator.simulate_incremental(candidate, table, profile, physics, tree, INCREMENTAL_SLICE_USEC)
	last_peak_slice_ms = maxf(last_peak_slice_ms, simulator.last_peak_slice_ms)
	last_yield_count += simulator.last_yield_count
	return trial

func _select_candidate(profile: AIDifficultyProfile, personality: AIPersonalityProfile) -> AIShotCandidate:
	var selectable: Array[AIShotCandidate] = []
	for candidate: AIShotCandidate in last_candidates:
		if bool(candidate.simulation.get("cue_pocketed", false)) or bool(candidate.simulation.get("projected_cue_scratch", false)):
			continue
		selectable.append(candidate)
	if selectable.is_empty():
		return null
	selectable.sort_custom(func(a: AIShotCandidate, b: AIShotCandidate) -> bool: return a.total_score > b.total_score)
	var best := selectable[0]
	if _is_offensive(best) and not best.simulation.is_empty() and not bool(best.simulation.get("validated_pot", false)):
		for alternative in selectable:
			if alternative.shot_type in [&"safety", &"kick"] and bool(alternative.simulation.get("valid", false)) and not bool(alternative.simulation.get("cue_pocketed", false)):
				return alternative
	# Dificuldade não sorteia decisões ruins. Todos os níveis escolhem a melhor
	# análise disponível; orçamento, repertório, posição e execução ainda escalam.
	# Esta salvaguarda também impede uma defesa marginal (ou uma bola muito mais
	# difícil) de superar um encaçape claramente confirmado e confiável.
	var reliable: AIShotCandidate = null
	var reliable_rank := -INF
	var same_ball_reliable: AIShotCandidate = null
	for candidate in selectable:
		if not _is_offensive(candidate):
			continue
		# Uma encaçapada fisicamente confirmada não deve ser descartada por uma
		# defesa marginal. O limiar continua mais exigente nos níveis superiores.
		if candidate.success_probability < maxf(0.50, profile.minimum_success - 0.04):
			continue
		if not bool(candidate.simulation.get("validated_pot", false)):
			continue
		if _is_offensive(best) and candidate.object_number == best.object_number:
			if same_ball_reliable == null or candidate.success_probability > same_ball_reliable.success_probability:
				same_ball_reliable = candidate
		var rank := candidate.success_probability * 1400.0 + candidate.total_score * 0.15
		if rank > reliable_rank:
			reliable_rank = rank
			reliable = candidate
	if reliable == null:
		return best
	if same_ball_reliable != null and same_ball_reliable != best and same_ball_reliable.success_probability >= best.success_probability + 0.045:
		return same_ball_reliable
	if reliable == best:
		return best
	var offensive_commitment := (
		760.0
		* profile.offense_weight
		* personality.offense_multiplier
		/ maxf(personality.safety_multiplier, 0.5)
	)
	if best.shot_type == &"safety" and reliable.total_score >= best.total_score - offensive_commitment:
		return reliable
	if _is_offensive(best) and reliable.success_probability >= best.success_probability + 0.12 and reliable.total_score >= best.total_score - 500.0:
		return reliable
	return best

func _is_offensive(candidate: AIShotCandidate) -> bool:
	return candidate.shot_type in [&"direct", &"bank", &"combination"]

func _finish(result: AIShotResult, started: int) -> AIShotResult:
	result.elapsed_ms = float(Time.get_ticks_usec() - started) / 1000.0
	return result
