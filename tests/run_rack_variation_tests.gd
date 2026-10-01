extends SceneTree

const VARIATION := preload("res://gameplay/physics/rack_layout_variation.gd")

var failures: Array[String] = []

func _init() -> void:
	_test_legal_number_orders()
	_test_tight_rack_variation()
	_test_lucky_ball_spread()
	_test_simulation_modes()
	_test_normal_break_spread_changes()
	print("RACK_VARIATION_TESTS: %d failures" % failures.size())
	quit(0 if failures.is_empty() else 1)

func _test_legal_number_orders() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9127
	var standard := VARIATION.standard_numbers(rng)
	check(standard.size() == 15 and standard[0] == 1 and standard[4] == 8, "Rack normal deve manter a bola 1 no ápice e a bola 8 no centro")
	check((standard[10] <= 7) != (standard[14] <= 7), "Rack normal deve ter lisa e listrada nos cantos inferiores")
	var nine := VARIATION.nine_ball_numbers(rng)
	check(nine.size() == 9 and nine[0] == 1 and nine[4] == 9, "Rack de bola 9 deve preservar ápice e centro regulamentares")
	var ten := VARIATION.ten_ball_numbers(rng)
	check(ten.size() == 10 and ten[0] == 1 and ten[4] == 10, "Rack de bola 10 deve preservar ápice e centro regulamentares")

func _test_tight_rack_variation() -> void:
	var base: Array[Vector2] = [Vector2(675, 250), Vector2(695.7846, 238), Vector2(695.7846, 262)]
	var first_rng := RandomNumberGenerator.new()
	first_rng.seed = 101
	var second_rng := RandomNumberGenerator.new()
	second_rng.seed = 202
	var first := VARIATION.tight_positions(base, first_rng)
	var second := VARIATION.tight_positions(base, second_rng)
	check(first[0].is_equal_approx(base[0]) and second[0].is_equal_approx(base[0]), "Variação não pode deslocar a bola do ápice")
	check(absf(first[0].distance_to(first[1]) - 24.0) < 0.01, "Rack normal deve continuar totalmente fechado")
	check(first == second, "Rack normal não deve receber folgas ou rotação oculta")

func _test_lucky_ball_spread() -> void:
	var base: Array[Vector2] = [Vector2(470, 86), Vector2(620, 82), Vector2(790, 92), Vector2(905, 145)]
	var first_rng := RandomNumberGenerator.new()
	first_rng.seed = 303
	var second_rng := RandomNumberGenerator.new()
	second_rng.seed = 404
	var first := VARIATION.lucky_positions(base, first_rng, Vector2(1000, 500), 12.0)
	var second := VARIATION.lucky_positions(base, second_rng, Vector2(1000, 500), 12.0)
	check(first != second, "Bola da Sorte deve variar o espalhamento entre partidas")
	for positions: Array[Vector2] in [first, second]:
		for index: int in range(positions.size()):
			check(Rect2(Vector2(52, 52), Vector2(896, 396)).has_point(positions[index]), "Bola da Sorte deve manter todas as bolas na área segura")
			for other_index: int in range(index + 1, positions.size()):
				check(positions[index].distance_to(positions[other_index]) >= 29.0, "Bola da Sorte não pode iniciar com bolas sobrepostas")

func _test_simulation_modes() -> void:
	for mode: StringName in [&"eight_ball", &"nine_ball", &"ten_ball", &"odd_even", &"mode_61", &"lucky_ball"]:
		var first := _rack_signature(mode, 7001)
		var repeated := _rack_signature(mode, 7001)
		var second := _rack_signature(mode, 7002)
		check(first == repeated, "%s deve reproduzir a montagem com a mesma seed" % mode)
		check(first != second, "%s deve variar a montagem entre partidas" % mode)

func _rack_signature(mode: StringName, seed_value: int) -> Array[String]:
	var simulation := PoolSimulation.new()
	simulation.configure_mode(mode)
	simulation.set_rack_variation_seed(seed_value)
	simulation.new_match()
	var result: Array[String] = []
	for ball: PoolSimulation.BallState in simulation.balls:
		if ball.number > 0:
			result.append("%d@%.3f,%.3f" % [ball.number, ball.position.x, ball.position.y])
	simulation.free()
	return result

func _test_normal_break_spread_changes() -> void:
	var first := _break_signature(8101)
	var second := _break_signature(8102)
	check(first != second, "A ordem variada do rack deve levar cada bola numerada a espalhamentos diferentes")

func _break_signature(seed_value: int) -> Array[String]:
	var simulation := PoolSimulation.new()
	simulation.configure_mode(&"eight_ball")
	simulation.set_rack_variation_seed(seed_value)
	simulation.new_match()
	var cue := simulation._ball_by_number(0)
	var apex := simulation._ball_by_number(1)
	simulation._shot_active = true
	simulation._first_hit = -1
	simulation._pocketed_this_shot.clear()
	simulation._rail_balls.clear()
	simulation._prepare_ball_shot(cue, cue.position.direction_to(apex.position), simulation._cue_shot_speed(1.0, 1.0, true), Vector2.ZERO)
	var elapsed := 0.0
	while elapsed < 24.0 and not simulation._all_stopped():
		simulation._step_simulation(1.0 / 120.0)
		elapsed += 1.0 / 120.0
	check(not simulation._pocketed_this_shot.is_empty() or simulation._rail_balls.size() >= 4, "Rack normal variado deve manter uma saída legal")
	var by_number: Dictionary = {}
	for ball: PoolSimulation.BallState in simulation.balls:
		if ball.number > 0:
			by_number[ball.number] = "%d:%.2f,%.2f,%s" % [ball.number, ball.position.x, ball.position.y, ball.pocketed]
	var result: Array[String] = []
	for number: int in range(1, 16):
		result.append(String(by_number.get(number, "missing")))
	simulation.free()
	return result

func check(condition: bool, message: String) -> void:
	if condition:
		return
	failures.append(message)
	push_error("RACK_VARIATION_TEST: %s" % message)
