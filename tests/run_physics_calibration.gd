extends SceneTree

const STEP := PoolSimulation.FIXED_STEP

var failures: Array[String] = []
var results: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var simulation := PoolSimulation.new()
	_test_rollout(simulation, "A", 0.16)
	_test_rollout(simulation, "B", 0.55)
	_test_rollout(simulation, "C", 1.0)
	_test_ball_collision(simulation, "D", 0.0)
	_test_ball_collision(simulation, "E", 30.0)
	_test_ball_collision(simulation, "F", 45.0)
	_test_ball_collision(simulation, "G", 60.0)
	_test_cushion(simulation)
	_test_english(simulation)
	_test_break(simulation)
	_test_starter_cue_break(simulation)
	_test_story_mode_breaks()
	for result in results:
		print(result)
	if failures.is_empty():
		print("PHYSICS CALIBRATION A-O: PASS")
		simulation.free()
		call_deferred("_finish", 0)
		return
	for failure in failures:
		push_error(failure)
	simulation.free()
	call_deferred("_finish", 1)

func _finish(exit_code: int, frames_remaining: int = 3) -> void:
	# Encerra somente depois de a pilha de calibração liberar seus RefCounted e
	# os autoloads processarem uma iteração final. O quit imediato mascarava uma
	# limpeza incompleta como leaks no modo headless não verboso.
	if frames_remaining > 0:
		call_deferred("_finish", exit_code, frames_remaining - 1)
		return
	quit(exit_code)

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func _test_rollout(simulation: PoolSimulation, label: String, power: float) -> void:
	var ball: Variant = PoolSimulation.BallState.new(1, Vector2.ZERO)
	simulation._prepare_ball_shot(ball, Vector2.RIGHT, simulation.profile.shot_speed(power), Vector2.ZERO)
	var initial_speed: float = ball.velocity.length()
	var elapsed: float = 0.0
	while elapsed < 30.0 and ball.velocity.length() > simulation.profile.sleep_speed:
		ball.position += ball.velocity * STEP
		simulation._apply_motion_decay(ball, STEP)
		simulation._integrate_ball_orientation(ball, STEP)
		elapsed += STEP
	var distance: float = ball.position.length()
	results.append("Teste %s • força %.0f%% • v0 %.1f • distância %.1f • repouso %.2fs" % [label, power * 100.0, initial_speed, distance, elapsed])
	_expect(elapsed < 30.0, "Teste %s: a bola não entrou em repouso" % label)
	_expect(distance > 80.0, "Teste %s: a tacada percorreu distância insuficiente" % label)
	if label == "A":
		_expect(elapsed > 1.0 and elapsed < 5.0, "Teste A: tacada fraca fora da janela de controle")
	elif label == "B":
		_expect(elapsed > 4.0 and elapsed < 14.0, "Teste B: tacada média fora da janela principal")
	else:
		_expect(elapsed > 9.0 and elapsed < 24.0, "Teste C: tacada máxima sem peso ou longa demais")

func _test_ball_collision(simulation: PoolSimulation, label: String, angle_degrees: float) -> void:
	var cue: Variant = PoolSimulation.BallState.new(0, Vector2(300.0, 250.0))
	var normal: Vector2 = Vector2.RIGHT.rotated(deg_to_rad(angle_degrees))
	var target: Variant = PoolSimulation.BallState.new(1, cue.position + normal * (PoolSimulation.BALL_RADIUS * 2.0 - 0.2))
	cue.velocity = Vector2.RIGHT * 620.0
	var initial_energy: float = cue.velocity.length_squared()
	simulation._resolve_ball_collision(cue, target)
	var final_energy: float = cue.velocity.length_squared() + target.velocity.length_squared()
	results.append("Teste %s • colisão %.0f° • branca %.1f • alvo %.1f • energia %.3f" % [label, angle_degrees, cue.velocity.length(), target.velocity.length(), final_energy / initial_energy])
	_expect(target.velocity.dot(normal) > 120.0, "Teste %s: transferência normal insuficiente" % label)
	_expect(final_energy <= initial_energy * 1.01, "Teste %s: colisão criou energia linear" % label)
	_expect(is_finite(cue.velocity.x) and is_finite(target.velocity.x), "Teste %s: colisão gerou valor inválido" % label)

func _test_cushion(simulation: PoolSimulation) -> void:
	var perpendicular: Variant = PoolSimulation.BallState.new(2, Vector2(400, 40))
	perpendicular.velocity = Vector2(0, -600)
	var bounced_h: bool = simulation._apply_cushion_response(perpendicular, Vector2.DOWN)
	results.append("Teste H • tabela perpendicular • retorno %.1f" % perpendicular.velocity.y)
	_expect(bounced_h and perpendicular.velocity.y > 400.0 and absf(perpendicular.velocity.x) < 0.1, "Teste H: reflexão perpendicular inconsistente")
	var diagonal: Variant = PoolSimulation.BallState.new(3, Vector2(400, 40))
	diagonal.velocity = Vector2(420, -420)
	var before_speed: float = diagonal.velocity.length()
	var bounced_i: bool = simulation._apply_cushion_response(diagonal, Vector2.DOWN)
	results.append("Teste I • tabela diagonal • saída (%.1f, %.1f) • retenção %.3f" % [diagonal.velocity.x, diagonal.velocity.y, diagonal.velocity.length() / before_speed])
	_expect(bounced_i and diagonal.velocity.x > 0.0 and diagonal.velocity.y > 0.0, "Teste I: ângulo de tabela diagonal incorreto")
	_expect(diagonal.velocity.length() < before_speed, "Teste I: tabela adicionou energia sem spin")

func _cue_after_contact(simulation: PoolSimulation, english_y: float) -> Variant:
	var cue: Variant = PoolSimulation.BallState.new(0, Vector2(300, 250))
	var target: Variant = PoolSimulation.BallState.new(1, Vector2(323.8, 250))
	cue.velocity = Vector2(600, 0)
	cue.spin = Vector2(0, english_y)
	simulation._resolve_ball_collision(cue, target)
	return cue

func _test_english(simulation: PoolSimulation) -> void:
	var neutral: Variant = _cue_after_contact(simulation, 0.0)
	var top: Variant = _cue_after_contact(simulation, 1.0)
	var back: Variant = _cue_after_contact(simulation, -1.0)
	results.append("Teste J • topspin pós-impacto %.1f (neutro %.1f)" % [top.velocity.x, neutral.velocity.x])
	results.append("Teste K • backspin pós-impacto %.1f (neutro %.1f)" % [back.velocity.x, neutral.velocity.x])
	_expect(top.velocity.x > neutral.velocity.x + 80.0, "Teste J: topspin não produz follow perceptível")
	_expect(back.velocity.x < neutral.velocity.x - 80.0, "Teste K: backspin não produz draw perceptível")
	var no_side: Variant = PoolSimulation.BallState.new(0, Vector2.ZERO)
	no_side.velocity = Vector2(260, -520)
	var with_side: Variant = PoolSimulation.BallState.new(0, Vector2.ZERO)
	with_side.velocity = no_side.velocity
	with_side.spin.x = 1.0
	simulation._apply_cushion_response(no_side, Vector2.DOWN)
	simulation._apply_cushion_response(with_side, Vector2.DOWN)
	results.append("Teste L • side spin • tangente neutra %.1f / com efeito %.1f" % [no_side.velocity.x, with_side.velocity.x])
	_expect(absf(with_side.velocity.x - no_side.velocity.x) > 30.0, "Teste L: side spin não altera a resposta da tabela")

func _test_break(simulation: PoolSimulation) -> void:
	simulation.new_match()
	var cue: Variant = simulation._ball_by_number(0)
	cue.position = Vector2(260, 250)
	cue.previous_position = cue.position
	simulation._prepare_ball_shot(cue, Vector2.RIGHT, simulation.profile.shot_speed(1.0), Vector2(0.0, 0.18))
	var initial_energy: float = _linear_energy(simulation)
	var peak_energy: float = initial_energy
	var peak_moving_objects: int = 0
	var elapsed: float = 0.0
	while elapsed < 24.0 and not simulation._all_stopped():
		simulation._step_simulation(STEP)
		peak_energy = maxf(peak_energy, _linear_energy(simulation))
		var moving_objects: int = 0
		for ball in simulation.balls:
			if ball.number != 0 and not ball.pocketed and ball.velocity.length() > 25.0:
				moving_objects += 1
		peak_moving_objects = maxi(peak_moving_objects, moving_objects)
		elapsed += STEP
	results.append("Teste M • break • objetos em movimento %d • pico energia %.3f • repouso %.2fs" % [peak_moving_objects, peak_energy / initial_energy, elapsed])
	_expect(peak_moving_objects >= 8, "Teste M: o rack quase não dispersou")
	_expect(peak_energy <= initial_energy * 1.08, "Teste M: a energia aumentou durante o break")
	_expect(elapsed < 24.0, "Teste M: bolas permaneceram em movimento por tempo excessivo")

func _test_starter_cue_break(simulation: PoolSimulation) -> void:
	simulation.new_match()
	simulation._assign_cue_attributes({"id":"aurora", "power":0.90, "spin":0.82, "aim":0.92, "control":0.94})
	var first_ball: Variant = simulation.balls[1]
	var second_row_ball: Variant = simulation.balls[2]
	var rack_distance: float = first_ball.position.distance_to(second_row_ball.position)
	var cue: Variant = simulation._ball_by_number(0)
	cue.position = Vector2(230.0, 250.0)
	cue.previous_position = cue.position
	simulation._shot_active = true
	simulation._first_hit = -1
	simulation._pocketed_this_shot.clear()
	simulation._rail_balls.clear()
	var launch_speed: float = simulation._cue_shot_speed(1.0, 1.0, true)
	simulation._prepare_ball_shot(cue, Vector2.RIGHT, launch_speed, Vector2.ZERO)
	var elapsed := 0.0
	while elapsed < 24.0 and not simulation._all_stopped():
		simulation._step_simulation(STEP)
		elapsed += STEP
	var object_pots := 0
	for number in simulation._pocketed_this_shot:
		if number > 0:
			object_pots += 1
	results.append("Teste N • taco inicial • v0 %.1f • tabelas %d • caçapadas %d • repouso %.2fs" % [launch_speed, simulation._rail_balls.size(), object_pots, elapsed])
	_expect(absf(rack_distance - PoolSimulation.BALL_RADIUS * 2.0) < 0.01, "Teste N: o rack inicial contém folga entre as bolas")
	_expect(object_pots > 0 or simulation._rail_balls.size() >= 4, "Teste N: a força máxima do taco inicial não produz uma saída legal centralizada")
	simulation.balls.clear()

func _test_story_mode_breaks() -> void:
	var summaries: Array[String] = []
	for mode in [&"nine_ball", &"ten_ball", &"odd_even", &"mode_61"]:
		var simulation := PoolSimulation.new()
		simulation.configure_mode(mode)
		simulation._opening_player_override = 0
		simulation.new_match()
		simulation._assign_cue_attributes({"id":"aurora", "power":0.90, "spin":0.82, "aim":0.92, "control":0.94})
		var cue: Variant = simulation._ball_by_number(0)
		var target: Variant = simulation._ball_by_number(1)
		cue.position = Vector2(230.0, 250.0)
		cue.previous_position = cue.position
		simulation._shot_active = true
		simulation._first_hit = -1
		simulation._pocketed_this_shot.clear()
		simulation._rail_balls.clear()
		simulation._prepare_ball_shot(cue, cue.position.direction_to(target.position), simulation._cue_shot_speed(1.0, 1.0, true), Vector2.ZERO)
		var elapsed := 0.0
		while elapsed < 24.0 and not simulation._all_stopped():
			simulation._step_simulation(STEP)
			elapsed += STEP
		var legal_break := not simulation._pocketed_this_shot.is_empty() or simulation._rail_balls.size() >= 4
		summaries.append("%s:%d" % [mode, simulation._rail_balls.size()])
		_expect(legal_break, "Teste O: saída máxima do taco inicial é ilegal no modo %s" % mode)
		simulation.balls.clear()
		simulation.free()
	results.append("Teste O • tabelas por modo • " + ", ".join(summaries))

func _linear_energy(simulation: PoolSimulation) -> float:
	var energy: float = 0.0
	for ball in simulation.balls:
		if not ball.pocketed:
			energy += ball.velocity.length_squared()
	return energy
