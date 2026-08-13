class_name AIShotPlanner
extends RefCounted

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

	# Todos os níveis recebem a lista inteira de bolas legais. A primeira passada
	# garante ao menos a melhor caçapa de cada bola antes de gastar orçamento em
	# variações da mesma bola.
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
	# Segunda passada: outras caçapas e ângulos, agora sem sacrificar a leitura
	# global da mesa para favorecer as primeiras bolas ordenadas.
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

	# More expensive families are only explored by profiles that can reason about them.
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

	result.candidates_considered = last_candidates.size() + last_rejections.size()
	result.candidates_rejected = last_rejections.size()
	if last_candidates.is_empty():
		result.selected = _fallback(cue, targets, table, profile)
		result.reason = "sem corredor completo; contato legal conservador"
		return _finish(result, started)

	last_candidates.sort_custom(func(a: AIShotCandidate, b: AIShotCandidate) -> bool: return a.total_score > b.total_score)
	var simulation_candidates := _simulation_candidates(table, profile)
	for candidate in simulation_candidates:
		var calibrated := _simulate_with_power_search(candidate, table, profile, physics)
		candidate.simulation = Dictionary(calibrated.simulation)
		result.simulations_run += int(calibrated.attempts)
		if not bool(candidate.simulation.get("valid", false)):
			candidate.total_score -= 1800.0
		else:
			candidate.predicted_collisions = int(candidate.simulation.get("collisions", 0))
			candidate.predicted_cue_position = Vector2(candidate.simulation.get("final_cue", candidate.predicted_cue_position))
			candidate.next_shot_quality = analyzer.next_shot_quality(candidate.predicted_cue_position, table, [candidate.object_number])
			if _is_offensive(candidate):
				# A previsao fisica precisa confirmar o encaçape. Antes, uma falha
				# custava tão pouco que uma bola vistosa, mas improvavel, continuava
				# acima de uma bola simples que a simulacao realmente encaçapava.
				var validated_pot := bool(candidate.simulation.get("validated_pot", false))
				candidate.total_score += 680.0 if validated_pot else -5200.0
			else:
				candidate.total_score += 90.0
			var future_position_weight := (90.0 + float(profile.planning_depth) * 115.0) * profile.position_weight
			candidate.total_score += candidate.next_shot_quality * future_position_weight
	# Uma candidata que ficou fora do orçamento de simulação não pode ultrapassar
	# tacadas já validadas apenas por conservar uma estimativa otimista.
	for candidate in last_candidates:
		if _is_offensive(candidate) and candidate.simulation.is_empty():
			candidate.total_score -= 900.0
	last_candidates.sort_custom(func(a: AIShotCandidate, b: AIShotCandidate) -> bool: return a.total_score > b.total_score)
	result.selected = _select_candidate(profile, personality)
	result.selected.spin = spin_calculator.calculate(result.selected, table, profile, personality)
	result.state = &"preparing"
	result.reason = result.selected.reason
	return _finish(result, started)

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
	for target_number in targets:
		var first := analyzer.find_ball(table, target_number)
		for second_value: Variant in Array(table.balls):
			var second: Dictionary = second_value
			if bool(second.pocketed) or int(second.number) in [0, target_number]:
				continue
			# In eight-ball, never plan to pocket the opponent's group or an early 8.
			if StringName(table.mode) == &"eight_ball" and not Array(table.legal_numbers).has(int(second.number)):
				continue
			for pocket_index in pocket_selector.select_pockets(Vector2(first.position), Vector2(second.position), table, 2):
				var candidate := predictor.combination_candidate(cue, first, second, Vector2(Array(table.pockets)[pocket_index]), pocket_index, table, analyzer, profile)
				_add_candidate(candidate, table, profile, personality, physics)
				if _budget_used() >= family_limit:
					return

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
	candidate.power = 0.84
	candidate.success_probability = 0.72
	candidate.offensive_score = 720.0
	candidate.total_score = 950.0
	candidate.reason = "saída firme no centro da bola da frente"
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
			if candidate.target_number == number and _is_offensive(candidate):
				pool.append(candidate)
				pooled[candidate] = true
				break
		for candidate in last_candidates:
			if candidate.target_number == number and candidate.shot_type == &"direct":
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

func _simulate_with_power_search(candidate: AIShotCandidate, table: Dictionary, profile: AIDifficultyProfile, physics: Dictionary) -> Dictionary:
	if not _is_offensive(candidate):
		return {"simulation": simulator.simulate(candidate, table, profile, physics), "attempts": 1}
	var estimated_power := candidate.power
	var trials: Array[float] = []
	var offsets := [0.0, 0.07, 0.14] if candidate.shot_type == &"direct" else [0.0, 0.11, 0.20]
	for power_offset in offsets:
		var trial_power := clampf(estimated_power + float(power_offset), 0.06, 0.94)
		if trials.is_empty() or absf(trials[-1] - trial_power) > 0.001:
			trials.append(trial_power)
	var best_failure: Dictionary = {}
	var best_failure_distance := INF
	var best_success: Dictionary = {}
	var best_success_quality := -INF
	var best_success_power := estimated_power
	var best_success_direction := candidate.direction
	var attempts := 0
	var required_pocket_speed := 75.0 if candidate.shot_type == &"direct" else 90.0
	# Real jaw collisions are now the primary entry filter. The capture alignment
	# is only a final safety margin because valid corner entries can be oblique.
	var required_pocket_alignment := 0.22 if candidate.shot_type == &"direct" else 0.16
	for trial_power in trials:
		candidate.power = trial_power
		var trial := simulator.simulate(candidate, table, profile, physics)
		attempts += 1
		if bool(trial.get("valid", false)) and bool(trial.get("target_pocketed", false)) and bool(trial.get("intended_pocket_matched", false)):
			var pocket_speed := float(trial.get("target_pocket_speed", 0.0))
			var pocket_alignment := float(trial.get("target_pocket_alignment", 0.0))
			var success_quality := pocket_alignment * 220.0 + minf(pocket_speed, 180.0)
			if success_quality > best_success_quality:
				best_success = trial
				best_success_quality = success_quality
				best_success_power = trial_power
				best_success_direction = candidate.direction
			if pocket_speed >= required_pocket_speed and pocket_alignment >= required_pocket_alignment:
				candidate.validated_power_floor = trial_power
				trial["validated_pot"] = true
				trial["calibrated_power"] = trial_power
				trial["power_trials"] = attempts
				return {"simulation": trial, "attempts": attempts}
		var distance := float(trial.get("target_pocket_distance", INF))
		if bool(trial.get("valid", false)) and distance < best_failure_distance:
			best_failure = trial
			best_failure_distance = distance
	# Se força suficiente não resolve, procura uma pequena correção angular. Isso
	# compensa o desvio de contato (throw) que agora existe também na previsão.
	var original_direction := candidate.direction
	var correction_step := clampf(maxf(candidate.aim_tolerance_rad * 0.45, deg_to_rad(0.22)), deg_to_rad(0.22), deg_to_rad(1.1))
	var correction_power := clampf(estimated_power + 0.08, 0.06, 0.94)
	for correction in [-correction_step, correction_step]:
		candidate.direction = original_direction.rotated(float(correction)).normalized()
		candidate.power = correction_power
		var corrected_trial := simulator.simulate(candidate, table, profile, physics)
		attempts += 1
		if bool(corrected_trial.get("valid", false)) and bool(corrected_trial.get("target_pocketed", false)) and bool(corrected_trial.get("intended_pocket_matched", false)):
			var corrected_speed := float(corrected_trial.get("target_pocket_speed", 0.0))
			var corrected_alignment := float(corrected_trial.get("target_pocket_alignment", 0.0))
			var corrected_quality := corrected_alignment * 220.0 + minf(corrected_speed, 180.0)
			if corrected_quality > best_success_quality:
				best_success = corrected_trial
				best_success_quality = corrected_quality
				best_success_power = correction_power
				best_success_direction = candidate.direction
			if corrected_speed >= required_pocket_speed and corrected_alignment >= required_pocket_alignment:
				candidate.validated_power_floor = correction_power
				corrected_trial["validated_pot"] = true
				corrected_trial["calibrated_power"] = correction_power
				corrected_trial["power_trials"] = attempts
				corrected_trial["aim_correction_rad"] = float(correction)
				return {"simulation": corrected_trial, "attempts": attempts}
	if not best_success.is_empty():
		candidate.direction = best_success_direction
		candidate.power = best_success_power
		best_success["calibrated_power"] = best_success_power
		best_success["power_trials"] = attempts
		best_success["validated_pot"] = false
		best_success["unsafe_entry_rejected"] = true
		return {"simulation": best_success, "attempts": attempts}
	candidate.power = estimated_power
	candidate.direction = original_direction
	best_failure["calibrated_power"] = estimated_power
	best_failure["power_trials"] = attempts
	return {"simulation": best_failure, "attempts": attempts}

func _select_candidate(profile: AIDifficultyProfile, _personality: AIPersonalityProfile) -> AIShotCandidate:
	var best := last_candidates[0]
	if _is_offensive(best) and not best.simulation.is_empty() and not bool(best.simulation.get("validated_pot", false)):
		for alternative in last_candidates:
			if alternative.shot_type in [&"safety", &"kick"] and bool(alternative.simulation.get("valid", false)) and not bool(alternative.simulation.get("cue_pocketed", false)):
				return alternative
	# Dificuldade não sorteia decisões ruins. Todos os níveis escolhem a melhor
	# análise disponível; orçamento, repertório, posição e execução ainda escalam.
	# Esta salvaguarda também impede uma defesa marginal (ou uma bola muito mais
	# difícil) de superar um encaçape claramente confirmado e confiável.
	var reliable: AIShotCandidate = null
	var reliable_rank := -INF
	var same_ball_reliable: AIShotCandidate = null
	for candidate in last_candidates:
		if not _is_offensive(candidate):
			continue
		if candidate.success_probability < maxf(0.52, profile.minimum_success):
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
	if best.shot_type == &"safety" and reliable.total_score >= best.total_score - 520.0:
		return reliable
	if _is_offensive(best) and reliable.success_probability >= best.success_probability + 0.12 and reliable.total_score >= best.total_score - 500.0:
		return reliable
	return best

func _is_offensive(candidate: AIShotCandidate) -> bool:
	return candidate.shot_type in [&"direct", &"bank", &"combination"]

func _finish(result: AIShotResult, started: int) -> AIShotResult:
	result.elapsed_ms = float(Time.get_ticks_usec() - started) / 1000.0
	return result
