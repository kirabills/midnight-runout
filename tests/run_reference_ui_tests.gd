extends SceneTree

var failures: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var app: Control = load("res://ui/main.tscn").instantiate()
	root.add_child(app)
	# A abertura inclui preload e uma tela temporizada. O sinal `ready` é emitido
	# antes de a continuação assíncrona terminar, então aguarde o menu estável.
	var startup_deadline := Time.get_ticks_msec() + 5000
	while app.screen != &"menu" and Time.get_ticks_msec() < startup_deadline:
		await process_frame
	_expect(app.screen == &"menu", "A inicialização deve chegar ao menu dentro do prazo")
	var fixture := {"type":"pocket_target", "name":"Caçapa marcada", "target_numbers":[2], "modifiers":[], "required_pocket":2, "shot_limit":1, "time_limit":0, "objective":"Encaçape a bola 2 na caçapa superior direita.", "layout":{"cue":[650.0, 350.0], "balls":[{"number":2, "target":true, "position":[850.0, 150.0]}], "obstacles":[]}}
	var manager: Node = root.get_node("ChallengeModeManager")
	manager.start_run(424242, 1)
	var saved_run: Dictionary = manager.snapshot()
	var save_service: Node = root.get_node("SaveService")
	var wallet_before: int = int(save_service.data.coins)
	app._start_challenge_training(fixture)
	await process_frame
	var tutorial_button := _find_button(app.modal, "ENTENDI • COMEÇAR")
	if tutorial_button != null:
		tutorial_button.pressed.emit()
		await process_frame
	app.challenge_training_failures = 2
	app.game.aim_angle = PI
	app.game.set_power(0.16)
	_expect(app.game.shoot(), "O controle normal deve iniciar a tacada de treino")
	await _wait_for_result(app)
	_expect(app.challenge_training_failures == 3, "A terceira falha física deve liberar a demonstração")
	var demo_button: Button = _find_button(app.modal, "DEMONSTRAR UMA TACADA")
	_expect(demo_button != null, "A terceira falha deve oferecer demonstração")
	if demo_button != null:
		demo_button.pressed.emit()
		await _wait_for_result(app)
		_expect(app.game._mode_finished and app.game.challenge_failure_reason.is_empty(), "Demonstração deve executar uma tacada física válida")
	_expect(manager.snapshot() == saved_run, "Treino e demonstração devem preservar a run")
	_expect(int(save_service.data.coins) == wallet_before, "Treino não pode conceder moedas")
	app.show_main_menu()
	await process_frame
	app.queue_free()
	await process_frame
	for message: String in failures:
		push_error(message)
	if failures.is_empty():
		print("REFERENCE UI TESTS: PASS • treino físico, terceira falha, demonstração validada, carteira e run preservadas")
	quit(0 if failures.is_empty() else 1)

func _wait_for_result(app: Control) -> void:
	var deadline := Time.get_ticks_msec() + 25000
	while app.game != null and not app.game._mode_finished and Time.get_ticks_msec() < deadline:
		await process_frame
	_expect(app.game != null and app.game._mode_finished, "Treino deve terminar dentro do prazo")

func _find_button(node: Node, text_value: String) -> Button:
	if node == null:
		return null
	if node is Button and node.text == text_value:
		return node
	for child: Node in node.get_children():
		var found := _find_button(child, text_value)
		if found != null:
			return found
	return null

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
