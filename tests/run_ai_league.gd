## Executa partidas completas de 8 bolas sem renderizacao nem esperas.
## Usa o mesmo PoolSimulation, EightBallRules e PoolAIController da partida real.
extends SceneTree

const MAX_SHOTS_PER_MATCH := 120
const MAX_PHYSICS_STEPS_PER_SHOT := 7200
const DEFAULT_MATCH_COUNT := 1

var _quality: StringName = &"balanced"
var _difficulty: StringName = &"master"


func _init() -> void:
	var options := _parse_options()
	_quality = StringName(options.get("quality", "balanced"))
	_difficulty = StringName(options.get("difficulty", "master"))
	var start_index := int(options.get("start", 0))
	var match_count := maxi(1, int(options.get("count", DEFAULT_MATCH_COUNT)))
	var started_usec := Time.get_ticks_usec()
	var aggregate := _empty_aggregate(start_index, match_count)
	for match_index in range(start_index, start_index + match_count):
		var match_result := _run_match(match_index)
		_merge_match(aggregate, match_result)
	aggregate["wall_ms"] = (Time.get_ticks_usec() - started_usec) / 1000.0
	print("AI_LEAGUE_RESULT=" + JSON.stringify(aggregate))
	quit(0)


func _parse_options() -> Dictionary:
	var options := {}
	for argument in OS.get_cmdline_user_args():
		if not argument.begins_with("--") or not argument.contains("="):
			continue
		var parts := argument.trim_prefix("--").split("=", true, 1)
		options[parts[0]] = parts[1]
	return options


func _empty_aggregate(start_index: int, match_count: int) -> Dictionary:
	return {
		"start": start_index,
		"requested_matches": match_count,
		"difficulty": String(_difficulty),
		"quality": String(_quality),
		"completed": 0,
		"stalled": 0,
		"winner_0": 0,
		"winner_1": 0,
		"starter_wins": 0,
		"shots": 0,
		"max_match_shots": 0,
		"physics_steps": 0,
		"unsettled_shots": 0,
		"breaks": 0,
		"legal_breaks": 0,
		"illegal_breaks": 0,
		"break_scratches": 0,
		"fouls": 0,
		"scratches": 0,
		"no_contact_shots": 0,
		"target_contact_hits": 0,
		"target_contact_checks": 0,
		"object_pots": 0,
		"target_pots": 0,
		"empty_shots": 0,
		"multi_pot_shots": 0,
		"eight_attempts": 0,
		"eight_misses": 0,
		"early_eights": 0,
		"ball_in_hand_placements": 0,
		"decision_ms_sum": 0.0,
		"max_decision_ms": 0.0,
		"candidates": 0,
		"simulations": 0,
		"validated_offense_available": 0,
		"validated_offense_selected": 0,
		"safety_with_validated_offense": 0,
		"safety_without_validated_offense": 0,
		"safety_with_playable_offense": 0,
		"safety_score_gap_sum": 0.0,
		"safety_score_gap_max": 0.0,
		"decision_samples": [],
		"shot_types": {},
		"match_summaries": [],
	}


func _run_match(match_index: int) -> Dictionary:
	var simulation := PoolSimulation.new()
	simulation.configure_mode(&"eight_ball")
	simulation._opening_player_override = match_index % 2
	simulation.new_match()
	var controllers: Array[PoolAIController] = [
		_make_controller(100003 + match_index * 7919),
		_make_controller(700001 + match_index * 104729),
	]
	var result := {
		"index": match_index,
		"starter": simulation.opening_player,
		"completed": false,
		"stalled": false,
		"winner": -1,
		"shots": 0,
		"physics_steps": 0,
		"unsettled_shots": 0,
		"breaks": 0,
		"legal_breaks": 0,
		"illegal_breaks": 0,
		"break_scratches": 0,
		"fouls": 0,
		"scratches": 0,
		"no_contact_shots": 0,
		"target_contact_hits": 0,
		"target_contact_checks": 0,
		"object_pots": 0,
		"target_pots": 0,
		"empty_shots": 0,
		"multi_pot_shots": 0,
		"eight_attempts": 0,
		"eight_misses": 0,
		"early_eights": 0,
		"ball_in_hand_placements": 0,
		"decision_ms_sum": 0.0,
		"max_decision_ms": 0.0,
		"candidates": 0,
		"simulations": 0,
		"validated_offense_available": 0,
		"validated_offense_selected": 0,
		"safety_with_validated_offense": 0,
		"safety_without_validated_offense": 0,
		"safety_with_playable_offense": 0,
		"safety_score_gap_sum": 0.0,
		"safety_score_gap_max": 0.0,
		"decision_samples": [],
		"shot_types": {},
	}

	while not simulation.rules.is_finished and int(result.shots) < MAX_SHOTS_PER_MATCH:
		var shooter: int = simulation.rules.current_player
		var controller: PoolAIController = controllers[shooter]
		var legal_numbers: Array[int] = simulation.rules.legal_targets(simulation.balls)
		if legal_numbers.is_empty():
			result.stalled = true
			break
		if simulation.ball_in_hand or simulation._ai_has_ball_in_hand or simulation._opening_placement_active:
			_place_cue_ball(simulation, controller, legal_numbers)
			result.ball_in_hand_placements += 1

		var is_break := simulation._rack_shot_number == 0
		var groups_before: Array = simulation.rules.groups.duplicate()
		var decision_started := Time.get_ticks_usec()
		var shot: Dictionary = controller.choose_shot(
			simulation.balls,
			legal_numbers,
			PoolSimulation.BALL_RADIUS,
			simulation._ai_context()
		)
		var measured_decision_ms := (Time.get_ticks_usec() - decision_started) / 1000.0
		var reported_decision_ms := float(shot.get("decision_time_ms", measured_decision_ms))
		var decision_ms := maxf(measured_decision_ms, reported_decision_ms)
		_record_decision(result, shot, decision_ms)
		_record_decision_quality(result, controller, shot)

		var target_number := int(shot.get("target_number", -1))
		var contact_number := int(shot.get("object_number", target_number))
		var aimed_at_eight := target_number == 8
		if aimed_at_eight:
			result.eight_attempts += 1
		_launch_ai_shot(simulation, shot)
		var steps := _settle_shot(simulation)
		result.physics_steps += absi(steps)
		if steps < 0:
			result.unsettled_shots += 1

		var first_hit: int = simulation._first_hit
		var pocketed: Array[int] = simulation._pocketed_this_shot.duplicate()
		var scratch := pocketed.has(0)
		var object_pots := 0
		for number in pocketed:
			if number != 0 and number != 8:
				object_pots += 1
		var foul := _is_foul_like_rules(simulation, groups_before, is_break, scratch, pocketed)
		var eight_was_pocketed := pocketed.has(8)

		result.shots += 1
		result.object_pots += object_pots
		if object_pots == 0 and not eight_was_pocketed:
			result.empty_shots += 1
		if object_pots >= 2:
			result.multi_pot_shots += 1
		if scratch:
			result.scratches += 1
		if first_hit < 0:
			result.no_contact_shots += 1
		if contact_number > 0:
			result.target_contact_checks += 1
			if first_hit == contact_number:
				result.target_contact_hits += 1
		if target_number > 0 and pocketed.has(target_number):
			result.target_pots += 1
		if foul:
			result.fouls += 1
		if aimed_at_eight and not eight_was_pocketed:
			result.eight_misses += 1
		if eight_was_pocketed and not aimed_at_eight:
			result.early_eights += 1
		if is_break:
			result.breaks += 1
			if scratch:
				result.break_scratches += 1
			if foul:
				result.illegal_breaks += 1
			else:
				result.legal_breaks += 1

		simulation._finish_shot()

	result.completed = simulation.rules.is_finished
	result.stalled = bool(result.stalled) or not bool(result.completed)
	result.winner = simulation.rules.winner
	simulation.free()
	return result


func _make_controller(seed_value: int) -> PoolAIController:
	var controller := PoolAIController.new()
	controller.quality = _quality
	controller.configure(_difficulty, &"strategic")
	controller.set_deterministic_seed(seed_value)
	return controller


func _place_cue_ball(simulation: PoolSimulation, controller: PoolAIController, legal_numbers: Array[int]) -> void:
	var cue := simulation._ball_by_number(0)
	if cue == null:
		return
	cue.position = controller.choose_ball_in_hand_position(
		simulation.balls,
		legal_numbers,
		PoolSimulation.BALL_RADIUS,
		simulation._ai_context()
	)
	cue.previous_position = cue.position
	cue.velocity = Vector2.ZERO
	cue.angular_velocity = Vector3.ZERO
	cue.spin = Vector2.ZERO
	cue.motion_state = &"SLEEPING"
	cue.pocketed = false
	simulation.ball_in_hand = false
	simulation._ai_has_ball_in_hand = false


func _launch_ai_shot(simulation: PoolSimulation, shot: Dictionary) -> void:
	var cue := simulation._ball_by_number(0)
	var direction := Vector2(shot.get("direction", Vector2.RIGHT)).normalized()
	var power := clampf(float(shot.get("power", 0.4)), 0.08, 1.0)
	var spin := Vector2(shot.get("spin", Vector2.ZERO)).limit_length(1.0)
	simulation.aim_angle = direction.angle()
	simulation.shot_power = power
	simulation.selected_spin = spin
	simulation._opening_placement_active = false
	simulation.controls_locked = true
	simulation._shot_active = true
	simulation._first_hit = -1
	simulation._pocketed_this_shot.clear()
	# Cada tacada deve medir seus proprios contatos com tabela. O caminho normal
	# do jogador ja faz esta limpeza; o harness tambem a aplica aos dois lados.
	simulation._rail_after_contact = false
	simulation._rail_balls.clear()
	simulation._required_ball_at_shot_start = simulation._lowest_active_object_ball()
	simulation._still_time = 0.0
	simulation._prepare_ball_shot(cue, direction, simulation.profile.shot_speed(power), spin)


func _settle_shot(simulation: PoolSimulation) -> int:
	for step_index in range(1, MAX_PHYSICS_STEPS_PER_SHOT + 1):
		simulation._step_simulation(PoolSimulation.FIXED_STEP)
		if simulation._all_stopped():
			return step_index
	return -MAX_PHYSICS_STEPS_PER_SHOT


func _is_foul_like_rules(
	simulation: PoolSimulation,
	groups_before: Array,
	is_break: bool,
	scratch: bool,
	pocketed: Array[int]
) -> bool:
	var pocketed_object := false
	for number in pocketed:
		if number > 0 and number != 8:
			pocketed_object = true
			break
	if is_break:
		# Espelha EightBallRules: uma saida e valida ao encaçapar objeto ou levar
		# quatro bolas a tabela. A regra atual nao transforma scratch isoladamente
		# em falta quando um desses criterios foi cumprido.
		return not pocketed_object and simulation._rail_balls.size() < 4
	var shooter: int = simulation.rules.current_player
	var own_group: int = int(groups_before[shooter])
	var valid_first_hit := false
	if own_group == EightBallRules.Group.OPEN:
		valid_first_hit = simulation._first_hit > 0 and simulation._first_hit != 8
	elif simulation._first_hit == 8:
		valid_first_hit = _remaining_in_group(simulation, own_group) == 0
	else:
		valid_first_hit = simulation.rules.group_for_ball(simulation._first_hit) == own_group
	if scratch or not valid_first_hit:
		return true
	return not pocketed_object and not pocketed.has(8) and not simulation._rail_after_contact


func _remaining_in_group(simulation: PoolSimulation, group: int) -> int:
	var count := 0
	for ball in simulation.balls:
		if not ball.pocketed and simulation.rules.group_for_ball(ball.number) == group:
			count += 1
	return count


func _record_decision(result: Dictionary, shot: Dictionary, decision_ms: float) -> void:
	result.decision_ms_sum += decision_ms
	result.max_decision_ms = maxf(float(result.max_decision_ms), decision_ms)
	result.candidates += int(shot.get("candidates_considered", 0))
	result.simulations += int(shot.get("simulations_run", 0))
	result.decision_samples.append(snappedf(decision_ms, 0.001))
	var shot_type := String(shot.get("shot_type", shot.get("type", "unknown")))
	result.shot_types[shot_type] = int(result.shot_types.get(shot_type, 0)) + 1


func _record_decision_quality(result: Dictionary, controller: PoolAIController, shot: Dictionary) -> void:
	var best_validated_score := -INF
	var best_playable_score := -INF
	for candidate in controller.planner.last_candidates:
		if candidate.shot_type not in [&"direct", &"bank", &"combination"]:
			continue
		if bool(candidate.simulation.get("validated_pot", false)):
			best_validated_score = maxf(best_validated_score, candidate.total_score)
		if (
			bool(candidate.simulation.get("valid", false))
			and bool(candidate.simulation.get("target_pocketed", false))
			and bool(candidate.simulation.get("intended_pocket_matched", false))
		):
			best_playable_score = maxf(best_playable_score, candidate.total_score)
	var has_validated_offense := best_validated_score > -INF
	if has_validated_offense:
		result.validated_offense_available += 1
	var shot_type := StringName(shot.get("type", shot.get("shot_type", "unknown")))
	if shot_type in [&"direct", &"bank", &"combination"] and has_validated_offense:
		result.validated_offense_selected += 1
	if shot_type != &"safety":
		return
	if not has_validated_offense:
		result.safety_without_validated_offense += 1
		if best_playable_score > -INF:
			result.safety_with_playable_offense += 1
		return
	result.safety_with_validated_offense += 1
	var gap := float(shot.get("score", 0.0)) - best_validated_score
	result.safety_score_gap_sum += gap
	result.safety_score_gap_max = maxf(float(result.safety_score_gap_max), gap)


func _merge_match(aggregate: Dictionary, match_result: Dictionary) -> void:
	if bool(match_result.completed):
		aggregate.completed += 1
	else:
		aggregate.stalled += 1
	var winner := int(match_result.winner)
	if winner == 0:
		aggregate.winner_0 += 1
	elif winner == 1:
		aggregate.winner_1 += 1
	if winner >= 0 and winner == int(match_result.starter):
		aggregate.starter_wins += 1
	for key in [
		"shots", "physics_steps", "unsettled_shots", "breaks", "legal_breaks",
		"illegal_breaks", "break_scratches", "fouls", "scratches", "no_contact_shots",
		"target_contact_hits", "target_contact_checks", "object_pots", "target_pots",
		"empty_shots", "multi_pot_shots", "eight_attempts", "eight_misses",
		"early_eights", "ball_in_hand_placements", "candidates", "simulations",
		"validated_offense_available", "validated_offense_selected",
		"safety_with_validated_offense", "safety_without_validated_offense",
		"safety_with_playable_offense",
	]:
		aggregate[key] = int(aggregate[key]) + int(match_result[key])
	aggregate.safety_score_gap_sum += float(match_result.safety_score_gap_sum)
	aggregate.safety_score_gap_max = maxf(float(aggregate.safety_score_gap_max), float(match_result.safety_score_gap_max))
	aggregate.decision_ms_sum += float(match_result.decision_ms_sum)
	aggregate.max_decision_ms = maxf(float(aggregate.max_decision_ms), float(match_result.max_decision_ms))
	aggregate.max_match_shots = maxi(int(aggregate.max_match_shots), int(match_result.shots))
	aggregate.decision_samples.append_array(match_result.decision_samples)
	for shot_type in match_result.shot_types:
		aggregate.shot_types[shot_type] = int(aggregate.shot_types.get(shot_type, 0)) + int(match_result.shot_types[shot_type])
	aggregate.match_summaries.append({
		"index": match_result.index,
		"starter": match_result.starter,
		"winner": match_result.winner,
		"shots": match_result.shots,
		"fouls": match_result.fouls,
		"scratches": match_result.scratches,
		"object_pots": match_result.object_pots,
		"eight_attempts": match_result.eight_attempts,
		"stalled": match_result.stalled,
	})
