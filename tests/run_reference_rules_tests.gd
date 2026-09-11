extends SceneTree

var failures: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	_test_events()
	_test_static_challenge_obstacle()
	_test_breaks()
	_test_physical_shot()
	_test_lag_calibration()
	_test_physical_opening_modes()
	for failure: String in failures:
		push_error(failure)
	if failures.is_empty():
		print("REFERENCE RULES TESTS: PASS • obstáculos estáticos, contatos, ordem, tabela, efeito, caçapa, saída e física real")
	var audio_service: Node = root.get_node("AudioService")
	audio_service.stop_all()
	audio_service.stop_tick()
	for child: Node in audio_service.get_children():
		if child is AudioStreamPlayer:
			(child as AudioStreamPlayer).stream = null
	await process_frame
	await create_timer(0.25).timeout
	quit(0 if failures.is_empty() else 1)

func _test_events() -> void:
	var ledger := ChallengeShotRules.new()
	ledger.configure({"target_numbers":[2, 7], "modifiers":["order_required", "no_obstacle_contact"]})
	ledger.begin([2, 7], Vector2.ZERO)
	ledger.contact(0, 7)
	_expect(not ledger.finish(false).is_empty(), "Primeiro contato fora da ordem deve falhar")
	ledger.begin([2, 7], Vector2.ZERO)
	ledger.contact(0, 2)
	ledger.pocket(7, 2)
	_expect(not ledger.finish(false).is_empty(), "Encaçapada fora de ordem também deve falhar")
	ledger.begin([2, 7], Vector2.ZERO)
	ledger.obstacle_contact("bumper_1")
	_expect(not ledger.finish(false).is_empty(), "Contato com obstáculo protegido deve falhar")
	ledger.configure({"target_numbers":[2], "modifiers":[]})
	ledger.begin([2], Vector2.ZERO)
	ledger.contact(0, 2)
	ledger.pocket(2, 2)
	ledger.cushion(0)
	_expect(not ledger.bank_pot, "Tabela posterior à encaçapada não pode cumprir o objetivo")
	ledger.begin([2], Vector2.ZERO)
	ledger.contact(0, 2)
	ledger.cushion(7)
	ledger.pocket(2, 2)
	_expect(not ledger.bank_pot, "Tabela de outra bola não pode cumprir o objetivo")
	ledger.begin([2], Vector2(0, -0.5))
	ledger.cushion(0)
	ledger.contact(0, 2)
	ledger.pocket(2, 2)
	_expect(ledger.bank_pot and ledger.spin_pot, "Tabela anterior ao contato e efeito com encaçapada devem contar")
	ledger.begin([2], Vector2(0, -0.5))
	_expect(not ledger.spin_pot, "Selecionar efeito sem encaçapar não deve contar")
	ledger.configure({"target_numbers":[2], "required_pocket":2, "modifiers":["no_cue_rail"]})
	ledger.begin([2], Vector2.ZERO)
	ledger.pocket(2, 5)
	_expect(ledger.finish(false).contains("caçapa errada"), "Caçapa obrigatória precisa ser validada")
	ledger.begin([2], Vector2.ZERO)
	ledger.cushion(0)
	_expect(ledger.finish(false).contains("branca"), "Branca sem tabela deve falhar no contato")
	ledger.begin([2], Vector2.ZERO)
	ledger.pocket(2, 2)
	_expect(not ledger.finish(true).is_empty(), "Encaçapar último alvo junto com branca não pode vencer")
	ledger.configure({"target_numbers":[0], "required_pocket":4, "modifiers":[]})
	ledger.begin([0], Vector2.ZERO)
	ledger.pocket(0, 4)
	_expect(ledger.finish(true).is_empty(), "Branca como objetivo explícito é permitida")

func _test_breaks() -> void:
	var rules := EightBallRules.new()
	rules.reference_break_rules = true
	var outcome: Dictionary = rules.evaluate_shot(1, [], false, [], true, true, 3)
	_expect(bool(outcome.get("rerack", false)) and rules.current_player == 1, "Saída fraca deve reorganizar e trocar jogador")
	rules.reset()
	outcome = rules.evaluate_shot(1, [8], false, [], true, true, 4)
	_expect(bool(outcome.get("rerack", false)) and not rules.is_finished, "Bola 8 na saída reorganiza sem vitória")
	rules.reset()
	outcome = rules.evaluate_shot(1, [3], false, [], true, true, 1)
	_expect(bool(outcome.legal) and rules.groups[0] == EightBallRules.Group.OPEN, "Encaçapar na saída mantém mesa aberta")

func _test_static_challenge_obstacle() -> void:
	var table := PoolSimulation.new()
	table.configure_challenge({
		"target_numbers":[2], "modifiers":["no_obstacle_contact"], "shot_limit":2,
		"layout":{
			"cue":[300.0,250.0],
			"balls":[{"number":2, "target":true, "position":[760.0,100.0]}],
			"obstacles":[{"id":"bumper_test", "type":"static_bumper", "position":[340.0,250.0], "radius":18.0}],
		},
	})
	table.new_match()
	_expect(table.balls.size() == 2 and table.challenge_obstacles.size() == 1, "O obstáculo estático não pode ser criado como bola")
	var obstacle: PoolSimulation.StaticObstacle = table.challenge_obstacles[0]
	var original_position: Vector2 = obstacle.position
	var cue: PoolSimulation.BallState = table._ball_by_number(0)
	cue.velocity = Vector2(420.0, 0.0)
	cue.motion_state = &"MOVING"
	table._shot_active = true
	table.challenge_shot.begin([2], Vector2.ZERO)
	for _step in range(12):
		table._step_simulation(PoolSimulation.FIXED_STEP)
	_expect(obstacle.position == original_position, "O obstáculo precisa permanecer imóvel após a colisão")
	_expect(cue.velocity.x < 0.0, "A bola precisa rebater fisicamente no obstáculo estático")
	_expect(not table.challenge_shot.failure.is_empty(), "O contrato protegido precisa registrar contato com o obstáculo")
	table.free()

func _test_physical_shot() -> void:
	var table := PoolSimulation.new()
	table.configure_challenge({"target_numbers":[2], "modifiers":[], "required_pocket":2, "shot_limit":1, "layout":{"cue":[650.0, 350.0], "balls":[{"number":2, "position":[850.0, 150.0]}], "obstacles":[]}})
	table.new_match()
	_expect(table._execute_shot(Vector2(1, -1).angle(), 0.35, Vector2(0, -0.3)), "Tacada física deve iniciar")
	for _step in range(3600):
		table._step_simulation(PoolSimulation.FIXED_STEP)
		if table._all_stopped():
			break
	print("PHYSICAL_TARGET=", table._ball_by_number(2).position, " cue=", table.balls[0].position, " pockets=", table._pocketed_this_shot)
	table._finish_shot()
	_expect(table._mode_finished and table.challenge_failure_reason.is_empty() and table._ball_by_number(2).pocketed, "Fluxo físico deve detectar a caçapa correta e concluir: %s" % table.challenge_failure_reason)
	var mission_snapshot: Dictionary = table.get_mission_match_snapshot(true)
	_expect(int(mission_snapshot.shots) == 1 and int(mission_snapshot.scoring_shots) == 1 and int(mission_snapshot.player_balls) == 1, "A telemetria de missão deve refletir a tacada física concluída")
	table.free()

func _test_lag_calibration() -> void:
	for power: float in [0.38, 0.42, 0.46]:
		var table := PoolSimulation.new()
		table.configure_mode(&"eight_ball")
		table.new_match()
		table._begin_lag()
		table._execute_shot(0, power, Vector2.ZERO)
		var stopped := false
		var elapsed_steps := 0
		for step in range(2400):
			table._step_simulation(PoolSimulation.FIXED_STEP)
			if table._all_stopped():
				stopped = true
				elapsed_steps = step + 1
				break
		print("LAG_CALIBRATION power=", power, " x=", table.balls[0].position.x, " rails=", table._lag_far_rails, " invalid=", table._lag_invalid, " seconds=", float(elapsed_steps) * PoolSimulation.FIXED_STEP)
		_expect(stopped, "A disputa precisa parar em até 20 segundos por participante")
		_expect(table._lag_far_rails == 1 and not table._lag_invalid, "Força de disputa da IA precisa atingir e voltar de uma única tabela")
		table.free()

func _test_physical_opening_modes() -> void:
	var table := PoolSimulation.new()
	root.add_child(table)
	for mode: StringName in [&"eight_ball", &"nine_ball", &"ten_ball", &"odd_even", &"mode_61", &"time_attack", &"precision", &"trick_shot", &"arcade"]:
		table.configure_mode(mode)
		table._opening_player_override = -1
		table.new_match()
		_expect(table._lag_active and table._lag_player == 0, "O modo %s deve iniciar com disputa física, não sorteio" % mode)
	table.configure_mode(&"practice")
	table.new_match()
	_expect(not table._lag_active and not table._opening_draw_visible and table.opening_player == 0, "A prática deve começar direto com o jogador, sem sorteio")
	table.free()

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
