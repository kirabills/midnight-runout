extends SceneTree

var _failures: Array[String] = []
var _feedback: Array[StringName] = []

func _initialize() -> void:
	_run.call_deferred()

func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)

func _capture(suffix: String) -> void:
	await create_timer(0.15).timeout
	if DisplayServer.get_name() != "headless":
		_expect(root.get_texture().get_image().save_png("res://.tooling/lucky-carom-" + suffix + ".png") == OK, "A captura deve usar a partida renderizada")

func _on_feedback(kind: StringName, _number: int, _message: String) -> void:
	_feedback.append(kind)

func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	Engine.max_fps = 60
	var save := root.get_node("SaveService")
	_expect(save.get("_storage_scope") == "tests", "O teste deve preservar o save real")
	var data: Dictionary = save.get("data")
	data.tutorial_complete = true
	data.settings.rack_preparation_animation = false
	_expect(change_scene_to_file("res://ui/main.tscn") == OK, "A cena principal deve iniciar")
	await create_timer(0.5).timeout
	var app := current_scene as Control
	var startup_deadline := Time.get_ticks_msec() + 10000
	while app.get("screen") != &"menu" and Time.get_ticks_msec() < startup_deadline:
		await process_frame
	_expect(app.get("screen") == &"menu", "Inicialização completa deve chegar ao menu")
	app.set("current_mode", &"lucky_ball")
	app.call("show_match")
	await create_timer(0.2).timeout
	var game := app.get("game") as PoolSimulation
	game._opening_player_override = 0
	game._skip_opening_reveal_once = true
	game.new_match()
	var roulette_deadline := Time.get_ticks_msec() + 6000
	while not game.lucky_ball_mode.can_shoot() and Time.get_ticks_msec() < roulette_deadline:
		await process_frame
	_expect(game.lucky_ball_mode.can_shoot(), "Roleta real deve liberar a mira")
	if game.ball_in_hand:
		game._finish_ball_in_hand_placement()
	game.lucky_ball_feedback.connect(_on_feedback)
	var drawer := app.get("ball_drawer") as PocketedBallDrawer
	drawer.clear_balls()
	for ball: PoolSimulation.BallState in game.balls:
		game._reset_ball_motion(ball)
		ball.pocketed = ball.number not in [0, 5, 9]
	for number: int in [1, 3, 2]:
		game.ball_pocketed.emit(number, 4)
	await create_timer(3.0).timeout
	await _capture("drawer-before-return")
	_expect(game._respot_lucky_ball(2), "Bola deve voltar pelo fluxo real de reposição")
	await create_timer(0.5).timeout
	_expect(_drawer_contiguous(drawer), "Retornar a bola central deve fechar a lacuna")
	await _capture("drawer-after-return")
	game._ball_by_number(2).pocketed = true
	var cue := game._ball_by_number(0)
	var target := game._ball_by_number(5)
	var other := game._ball_by_number(9)
	cue.position = Vector2(500, 180)
	target.position = Vector2(500, 315)
	other.position = Vector2(500, 448)
	for ball: PoolSimulation.BallState in [cue, target, other]:
		ball.previous_position = ball.position
	game.lucky_ball_mode.target_ball = 5
	game.lucky_ball_mode.current_player = 0
	game.lucky_ball_mode.state = LuckyBallGameMode.State.AIMING
	game.lucky_ball_mode.target_selected.emit(5)
	game.controls_locked = false
	game.aim_angle = PI * 0.5
	game.set_power(0.27)
	await _capture("target-first-before-shot")
	_expect(game.shoot(), "A carambola deve começar com uma tacada física real")
	var frames: Array[float] = []
	var previous_frame := Time.get_ticks_usec()
	var shot_deadline := Time.get_ticks_msec() + 15000
	while game._shot_active and Time.get_ticks_msec() < shot_deadline:
		await process_frame
		var now := Time.get_ticks_usec()
		frames.append(float(now - previous_frame) / 1000.0)
		previous_frame = now
	_expect(not game._shot_active, "A simulação deve concluir a tacada")
	_expect(game._first_hit == 5, "Branca deve tocar primeiro a bola alvo")
	_expect(game._pocketed_this_shot.has(9), "A física deve encaçapar a outra bola")
	_expect(_feedback.has(&"carom") and not _feedback.has(&"wrong_ball"), "Carambola deve receber feedback válido, sem bola errada")
	_expect(game.lucky_ball_mode.current_player == 0, "Carambola física deve manter a vez")
	_expect(not game._ball_by_number(9).pocketed, "Bola fora do alvo deve voltar à mesa")
	_expect(game.lucky_ball_mode.scores == [0, 0], "Bola devolvida deve preservar a pontuação")
	_expect(int(game._mission_tracker.metrics.fouls) == 0 and int(game._mission_tracker.metrics.legal_shots) == 1, "Missões devem registrar a carambola física como tacada legal")
	await create_timer(1.5).timeout
	_expect(_drawer_contiguous(drawer), "Devolução após tacada real não pode deixar lacuna")
	_expect(drawer.get("_entries").size() == 2 and not drawer.is_processing(), "Canaleta deve conter apenas bolas retidas e voltar ao repouso")
	await _capture("target-first-after-shot")
	if not frames.is_empty():
		frames.sort()
		print("LUCKY_CAROM_FRAME_TIMES ", JSON.stringify({"platform":OS.get_name(), "count":frames.size(), "median_ms":frames[int(frames.size() * 0.5)], "p95_ms":frames[int(frames.size() * 0.95)], "maximum_ms":frames.back()}))
	print("LUCKY_CAROM_PHYSICS ", JSON.stringify({"first_hit":game._first_hit, "pocketed":game._pocketed_this_shot, "turn":game.lucky_ball_mode.current_player, "feedback":_feedback}))
	app.call("show_main_menu")
	await create_timer(0.2).timeout
	if _failures.is_empty():
		print("LUCKY_BALL_INTEGRATION_TESTS_OK")
		quit(0)
	else:
		for failure: String in _failures:
			push_error(failure)
		quit(1)

func _drawer_contiguous(drawer: PocketedBallDrawer) -> bool:
	var positions: Array[float] = []
	for entry: Dictionary in drawer.get("_entries"):
		positions.append(float(entry.x))
	positions.sort()
	for index: int in range(1, positions.size()):
		if not is_equal_approx(positions[index] - positions[index - 1], PocketedBallDrawer.BALL_SPACING):
			return false
	return true
