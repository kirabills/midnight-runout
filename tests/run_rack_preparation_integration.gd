extends SceneTree

var failures: Array[String] = []
var frame_times: Array[float] = []

func _init() -> void:
	call_deferred(&"_run")

func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	Engine.max_fps = 60
	var save_service := root.get_node("/root/SaveService")
	_expect(save_service.get("_storage_scope") == "tests", "As execuções devem preservar o save real")
	save_service.data.tutorial_complete = true
	save_service.data.settings.rack_preparation_animation = true
	_expect(change_scene_to_file("res://ui/main.tscn") == OK, "A cena principal deve iniciar desde o processo fechado")
	await create_timer(0.5).timeout
	var app := current_scene as Control
	var startup_deadline := Time.get_ticks_msec() + 10000
	while app.get("screen") != &"menu" and Time.get_ticks_msec() < startup_deadline:
		await process_frame
	_expect(app.get("screen") == &"menu", "A inicialização completa deve chegar ao menu")
	for mode: StringName in [&"practice", &"eight_ball", &"nine_ball", &"ten_ball", &"odd_even", &"mode_61", &"time_attack", &"arcade"]:
		await _test_main_scene_mode(app, mode, &"medium")
	for quality: StringName in [&"low", &"high"]:
		root.size = Vector2i(1600, 720) if quality == &"low" else Vector2i(1280, 800)
		root.content_scale_size = root.size
		await _test_main_scene_mode(app, &"eight_ball", quality)
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	if not _has_argument("capture-ui") and not frame_times.is_empty():
		frame_times.sort()
		print("RACK_PREPARATION_FRAME_TIMES ", JSON.stringify({"platform":OS.get_name(), "count":frame_times.size(), "median_ms":frame_times[int(frame_times.size() * 0.5)], "p95_ms":frame_times[int(frame_times.size() * 0.95)], "maximum_ms":frame_times.back()}))
	var simulation := PoolSimulation.new()
	simulation.configure_mode(&"practice")
	root.add_child(simulation)
	simulation.set_play_area(Rect2(20, 75, 1240, 565))
	await process_frame
	_expect(simulation._rack_preparation_active(), "A partida deve iniciar com a preparação visual ativada")
	_expect(simulation._rack_preparation.is_processing(), "A animação deve processar somente o próprio nó enquanto necessária")
	# O nó fica visível e processa somente durante a apresentação; avança aqui de
	# forma determinística para capturar exatamente a fase de montagem.
	simulation._rack_preparation.advance_for_test(0.64)
	await process_frame
	if _has_argument("capture-ui"):
		var image := root.get_texture().get_image()
		if image != null and not image.is_empty():
			var capture_path := "user://rack_preparation_preview.png"
			_expect(image.save_png(capture_path) == OK, "A captura visual da preparação deve ser gravada")
			print("RACK_PREPARATION_CAPTURE=%s" % ProjectSettings.globalize_path(capture_path))
		else:
			_expect(false, "A captura visual da preparação não pode estar vazia")
	simulation._rack_preparation.advance_for_test(2.0)
	await process_frame
	_expect(not simulation._rack_preparation_active(), "A apresentação deve liberar a partida ao terminar")
	_expect(not simulation._rack_preparation.is_processing(), "O processamento deve ser desligado ao final da apresentação")
	simulation.new_match()
	simulation._rack_preparation.advance_for_test(0.08)
	simulation._sync_ball_sphere_sprites()
	simulation._rack_preparation.cancel()
	simulation._sync_ball_sphere_sprites()
	for ball: PoolSimulation.BallState in simulation.balls:
		if ball.number > 0 and not ball.pocketed:
			var sprite: Sprite2D = simulation._ball_sphere_sprites[ball.number]
			_expect(sprite.visible and sprite.scale.is_equal_approx(simulation._ball_sphere_base_scale), "Cancelar durante a saída deve restaurar as bolas ocultas e seu tamanho")
	save_service.data.settings.rack_preparation_animation = false
	simulation.new_match()
	await process_frame
	_expect(not simulation._rack_preparation_active(), "A preferência desativada não pode iniciar a animação")
	save_service.data.settings.rack_preparation_animation = true
	simulation.queue_free()
	var rival_simulation := PoolSimulation.new()
	rival_simulation.configure_mode(&"eight_ball")
	rival_simulation._opening_player_override = 1
	rival_simulation._skip_opening_reveal_once = true
	root.add_child(rival_simulation)
	await create_timer(0.4).timeout
	_expect(rival_simulation._rack_preparation_active(), "A preparação deve aparecer antes da saída da IA")
	_expect(not rival_simulation._shot_active and rival_simulation._rack_shot_number == 0, "A IA deve aguardar a retirada do triângulo antes de tacar")
	rival_simulation.queue_free()
	if failures.is_empty():
		print("RACK_PREPARATION_INTEGRATION: PASS")
		quit(0)
	else:
		for failure: String in failures:
			push_error(failure)
		quit(1)

func _has_argument(name: String) -> bool:
	var arguments := OS.get_cmdline_args() + OS.get_cmdline_user_args()
	return arguments.has(name) or arguments.has("--" + name)

func _test_main_scene_mode(app: Control, mode: StringName, quality: StringName) -> void:
	var save_service := root.get_node("SaveService")
	save_service.data.settings.graphics = String(quality)
	app.set("current_mode", mode)
	app.call("show_match")
	await process_frame
	var game := app.get("game") as PoolSimulation
	game._opening_player_override = 0
	game._skip_opening_reveal_once = true
	game.new_match()
	_expect(game._rack_preparation_active(), "A cena principal deve montar o rack: " + String(mode))
	_expect(not game.shoot(), "A preparação deve bloquear a tacada: " + String(mode))
	var physical: Dictionary = {}
	for ball: PoolSimulation.BallState in game.balls:
		physical[ball.number] = {"position":ball.position, "orientation":ball.orientation}
		if ball.number > 0:
			var start: Vector2 = game._rack_preparation.visual_position(ball.number, ball.position)
			_expect(start == game._pocket_positions()[2] or start == game._pocket_positions()[5], "A saída deve usar uma caçapa da direita: " + String(mode))
	var start_time := Time.get_ticks_usec()
	var previous_frame := start_time
	var captured_departure := false
	var captured_arrival := false
	while game._rack_preparation_active() and Time.get_ticks_usec() - start_time < 4000000:
		await process_frame
		var now := Time.get_ticks_usec()
		frame_times.append(float(now - previous_frame) / 1000.0)
		previous_frame = now
		var elapsed := float(now - start_time) / 1000000.0
		if _has_argument("capture-ui"):
			if not captured_departure and elapsed >= 0.25:
				await _capture_main(String(mode) + "-" + String(quality) + "-departure")
				captured_departure = true
			elif not captured_arrival and elapsed >= 0.90:
				await _capture_main(String(mode) + "-" + String(quality) + "-arrival")
				captured_arrival = true
	var duration := float(Time.get_ticks_usec() - start_time) / 1000000.0
	_expect(not game._rack_preparation_active() and not game._rack_preparation.is_processing(), "A animação deve encerrar e desligar seu processamento: " + String(mode))
	# GPU readback and PNG encoding block this test's main thread. Measure wall
	# time in the separate run without captures; both runs verify the timeline.
	_expect(is_equal_approx(game._rack_preparation.normalized_progress(), 1.0) and RackPreparationAnimation.DURATION == 2.0, "A montagem deve completar a linha do tempo de dois segundos: " + String(mode))
	if not _has_argument("capture-ui"):
		_expect(duration >= 1.9 and duration < 2.25, "A apresentação deve durar dois segundos: " + String(mode))
	for ball: PoolSimulation.BallState in game.balls:
		_expect(ball.position.is_equal_approx(Vector2(physical[ball.number].position)) and ball.orientation.is_equal_approx(Quaternion(physical[ball.number].orientation)) and ball.velocity == Vector2.ZERO, "A preparação não pode modificar posição, orientação ou velocidade física: " + String(mode))
		if not ball.pocketed and ball.number > 0:
			var sprite: Sprite2D = game._ball_sphere_sprites[ball.number]
			_expect(sprite.visible and sprite.scale.is_equal_approx(game._ball_sphere_base_scale), "O renderer deve restaurar todas as bolas no tamanho final: " + String(mode))
	if _has_argument("capture-ui"):
		await _capture_main(String(mode) + "-" + String(quality) + "-complete")
	print("RACK_PREPARATION_MAIN_FLOW ", JSON.stringify({"mode":mode, "quality":quality, "duration_seconds":duration, "viewport":str(root.size)}))
	app.call("show_main_menu")
	await process_frame

func _capture_main(suffix: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	_expect(root.get_texture().get_image().save_png("res://.tooling/rack-right-" + suffix + ".png") == OK, "A captura deve usar a cena principal e os materiais reais")

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
