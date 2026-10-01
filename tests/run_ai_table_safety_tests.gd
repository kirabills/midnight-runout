extends SceneTree

var failures: Array[String] = []

class FakeBall:
	extends RefCounted
	var number: int
	var position: Vector2
	var pocketed := false

	func _init(ball_number: int, ball_position: Vector2) -> void:
		number = ball_number
		position = ball_position

class FakeMotionBall:
	extends RefCounted
	var velocity := Vector2.ZERO
	var angular_velocity := Vector3.ZERO
	var spin := Vector2.ZERO
	var rolling_ratio := 1.0
	var motion_state: StringName = &"MOVING"

func _init() -> void:
	_test_lucky_ball_carom_generation()
	_test_target_first_carom_is_not_a_foul()
	_test_known_scratch_is_never_selected()
	_test_remaining_cue_path_detects_scratch()
	_test_ai_deceleration_matches_table_physics()
	_test_ai_cushion_response_matches_table_physics()
	_test_ball_pacing()
	print("AI_TABLE_SAFETY_TESTS: %d failures" % failures.size())
	quit(0 if failures.is_empty() else 1)

func _test_lucky_ball_carom_generation() -> void:
	var balls: Array = [
		FakeBall.new(0, Vector2(500, 450)),
		FakeBall.new(3, Vector2(500, 300)),
		FakeBall.new(5, Vector2(500, 150)),
	]
	var pockets: Array[Vector2] = [Vector2(500, 0)]
	var context := {
		"mode": &"lucky_ball",
		"lucky_target": 5,
		"avoid_wrong_pockets": true,
		"table_size": Vector2(1000, 500),
		"pockets": pockets,
	}
	var analyzer := AITableAnalyzer.new()
	var table := analyzer.analyze(balls, [5], pockets, 12.0, Vector2(context.table_size), context)
	var planner := AIShotPlanner.new()
	var profile := AIDifficultyProfile.for_id(&"master")
	planner._generate_combinations(table.cue, [5], table, profile, AIPersonalityProfile.new(), {}, 12)
	var valid_carom := false
	for candidate: AIShotCandidate in planner.last_candidates:
		if candidate.shot_type == &"combination" and candidate.target_number == 3 and candidate.object_number == 5:
			valid_carom = true
			break
	check(valid_carom, "Bola da Sorte deve permitir intermediária, mas encaçapar o alvo sorteado")
	var ai := PoolAIController.new()
	ai.configure(&"master", &"technical")
	ai.set_deterministic_seed(55731)
	var shot := ai.choose_shot(balls, [5], 12.0, context)
	check(StringName(shot.get("type", &"")) == &"combination" and int(shot.get("object_number", -1)) == 5, "IA deve executar a carambolada quando o alvo direto está bloqueado")
	check(bool(Dictionary(shot.get("simulation", {})).get("validated_pot", false)), "Carambolada da IA deve ser validada pela física antes da execução")

func _test_target_first_carom_is_not_a_foul() -> void:
	var planner := AIShotPlanner.new()
	var profile := AIDifficultyProfile.for_id(&"normal")
	for first_hit: int in [5, 11]:
		var candidate := AIShotCandidate.new()
		candidate.target_number = 5
		candidate.total_score = 10000.0
		var calibrated := {"attempts":1, "simulation":{"first_hit":first_hit, "pocketed":[9], "valid":false}}
		planner._apply_simulation_result(candidate, calibrated, AIShotResult.new(), {"avoid_wrong_pockets":true, "lucky_target":5}, profile)
		check(candidate.foul_risk < 1.0 if first_hit == 5 else candidate.foul_risk == 1.0, "IA deve distinguir carambola no alvo de uma bola errada sem contato no alvo")

func _test_known_scratch_is_never_selected() -> void:
	var doomed := AIShotCandidate.new()
	doomed.shot_type = &"direct"
	doomed.total_score = 100000.0
	doomed.simulation = {"valid":false, "cue_pocketed":true}
	var safe := AIShotCandidate.new()
	safe.shot_type = &"safety"
	safe.total_score = 10.0
	safe.simulation = {"valid":true, "cue_pocketed":false}
	var planner := AIShotPlanner.new()
	planner.last_candidates = [doomed, safe]
	check(planner._select_candidate(AIDifficultyProfile.for_id(&"normal"), AIPersonalityProfile.new()) == safe, "IA nunca deve escolher uma rota que a simulação sabe que encaçapa a branca")

func _test_remaining_cue_path_detects_scratch() -> void:
	var simulator := AIPhysicsSimulator.new()
	var physics := {"cloth_deceleration":72.0, "sliding_deceleration":128.0, "sleep_speed":2.6}
	var pockets: Array = [Vector2(500, 0)]
	check(simulator._projects_into_pocket(Vector2(500, 180), Vector2(0, -260), Vector2(1000, 500), pockets, 12.0, physics), "Previsão deve acompanhar a branca até a caçapa usando sua desaceleração restante")
	check(not simulator._projects_into_pocket(Vector2(500, 180), Vector2(220, 0), Vector2(1000, 500), pockets, 12.0, physics), "Trajetória paralela à caçapa não pode gerar falso scratch")

func _test_ai_deceleration_matches_table_physics() -> void:
	var profile := PhysicsProfile.balanced()
	var real_ball := FakeMotionBall.new()
	real_ball.velocity = Vector2(420, -35)
	real_ball.angular_velocity = Vector3(2.5, -8.0, 0.0)
	real_ball.spin = Vector2(0.08, -0.04)
	real_ball.rolling_ratio = 0.25
	var predicted := {
		"velocity":real_ball.velocity,
		"angular_velocity":Vector2(real_ball.angular_velocity.x, real_ball.angular_velocity.y),
		"spin":real_ball.spin,
		"rolling_ratio":real_ball.rolling_ratio,
	}
	var physics := {
		"maximum_speed":profile.maximum_speed,
		"cloth_deceleration":profile.cloth_deceleration,
		"sliding_deceleration":profile.sliding_deceleration,
		"rolling_transition_rate":profile.rolling_transition_rate,
		"spin_decay":profile.spin_decay,
		"sleep_speed":profile.sleep_speed,
		"sleep_angular_speed":profile.sleep_angular_speed,
		"low_speed_damping":profile.low_speed_damping,
	}
	var simulator := AIPhysicsSimulator.new()
	for _step in range(90):
		PoolMotionKernel.apply_motion_decay(real_ball, 1.0 / 120.0, 12.0, profile)
		simulator._apply_motion_decay(predicted, 1.0 / 120.0, 12.0, profile.maximum_speed, physics)
	check(real_ball.velocity.distance_to(Vector2(predicted.velocity)) < 0.001, "IA e mesa devem aplicar a mesma desaceleração linear")
	var real_angular := Vector2(real_ball.angular_velocity.x, real_ball.angular_velocity.y)
	check(real_angular.distance_to(Vector2(predicted.angular_velocity)) < 0.001, "IA e mesa devem usar a mesma transição entre deslizamento e rolamento")

func _test_ai_cushion_response_matches_table_physics() -> void:
	var profile := PhysicsProfile.balanced()
	var velocity := Vector2(-420, 75)
	var angular_velocity := Vector2(3.0, -7.0)
	var predicted := {
		"velocity": velocity,
		"angular_velocity": angular_velocity,
		"spin": Vector2(0.1, 0.0),
	}
	var physics := {
		"cushion_restitution":profile.cushion_restitution,
		"cushion_tangent_friction":profile.cushion_tangent_friction,
		"side_spin_cushion_factor":profile.side_spin_cushion_factor,
	}
	var simulator := AIPhysicsSimulator.new()
	check(simulator._apply_cushion_response(predicted, Vector2.RIGHT, 12.0, AIShotCandidate.new(), physics), "Resposta de tabela da IA deve detectar a colisão")
	var normal := Vector2.RIGHT
	var tangent := normal.orthogonal()
	var incoming_speed := velocity.dot(normal)
	var expected_velocity := normal * (-incoming_speed * profile.cushion_restitution)
	expected_velocity += tangent * (velocity.dot(tangent) * (1.0 - profile.cushion_tangent_friction) + 0.1 * absf(incoming_speed) * profile.side_spin_cushion_factor)
	var expected_angular := Vector2(
		lerpf(angular_velocity.x, expected_velocity.y / 12.0, 0.42),
		lerpf(angular_velocity.y, -expected_velocity.x / 12.0, 0.42)
	)
	check(Vector2(predicted.velocity).distance_to(expected_velocity) < 0.001, "IA e mesa devem perder a mesma velocidade ao bater na tabela")
	check(Vector2(predicted.angular_velocity).distance_to(expected_angular) < 0.001, "IA e mesa devem retomar o mesmo rolamento depois da tabela")

func _test_ball_pacing() -> void:
	var medium := _measure_ball_pacing(0.55)
	var strong := _measure_ball_pacing(0.75)
	var maximum := _measure_ball_pacing(1.0)
	check(int(medium.rail_hits) in [1, 2] and float(medium.seconds) >= 4.0 and float(medium.seconds) <= 6.2, "Força média deve percorrer a mesa sem ricochetear ou parar cedo demais")
	check(int(strong.rail_hits) <= 2 and float(strong.seconds) <= 7.2, "Tacada forte não deve ficar rebatendo excessivamente nas tabelas")
	check(int(maximum.rail_hits) in [2, 3] and float(maximum.seconds) <= 7.8, "Força máxima deve preservar jogadas de várias tabelas, mas parar em tempo adequado")

func _measure_ball_pacing(power: float) -> Dictionary:
	var simulation := PoolSimulation.new()
	simulation.profile = PhysicsProfile.balanced()
	var cue := PoolSimulation.BallState.new(0, Vector2(500, 250))
	simulation.balls = [cue]
	simulation._prepare_ball_shot(cue, Vector2.RIGHT, simulation.profile.shot_speed(power), Vector2.ZERO)
	var previous_sign := signf(cue.velocity.x)
	var rail_hits := 0
	var steps := 0
	while steps < 7200 and not simulation._all_stopped():
		simulation._step_simulation(1.0 / 120.0)
		var current_sign := signf(cue.velocity.x)
		if current_sign != 0.0 and previous_sign != 0.0 and current_sign != previous_sign:
			rail_hits += 1
		previous_sign = current_sign if current_sign != 0.0 else previous_sign
		steps += 1
	var result := {
		"seconds": float(steps) / 120.0,
		"rail_hits": rail_hits,
		"distance": cue.distance_travelled,
	}
	simulation.free()
	return result

func check(condition: bool, message: String) -> void:
	if condition:
		return
	failures.append(message)
	push_error("AI_TABLE_SAFETY_TEST: %s" % message)
