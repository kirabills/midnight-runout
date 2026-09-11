extends SceneTree

var failures: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var manager: Node = root.get_node_or_null("ChallengeModeManager")
	_expect(manager != null, "ChallengeModeManager precisa estar ativo")
	if manager == null:
		_finish()
		return
	manager.persistence_enabled = false
	manager.reset_for_tests()
	manager.start_run(20260909, 1)
	var app: Control = load("res://ui/main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	await process_frame
	app.show_challenge_map()
	await process_frame
	await process_frame
	_expect(String(app.screen) == "challenge_map", "O menu deve abrir o mapa do Circuito Infinito")
	_expect(app.find_child("ChallengeMapView", true, false) != null, "O mapa precisa criar sua superfície touch")
	_expect(manager.available_node_ids().size() == 3, "A abertura precisa oferecer as três rotas")
	_expect(_find_label_contains(app, "FÔLEGO") != null, "O mapa precisa comunicar o fôlego")
	var node_id: String = manager.available_node_ids()[0]
	app._on_challenge_node_selected(node_id)
	await process_frame
	_expect(_find_button(app.modal, "JOGAR") != null, "A prévia precisa oferecer a ação Jogar")
	_expect(_find_label_contains(app.modal, "EXECUÇÃO") != null, "A prévia precisa mostrar os quatro eixos")
	_expect(_find_label_contains(app.modal, "RISCO:") != null, "A prévia precisa explicar a condição de falha")
	_expect(_find_label_contains(app.modal, "★★★") != null, "A prévia precisa explicar as três estrelas")
	_expect(_find_label_contains(app.modal, "OBSTÁCULOS ESTÁTICOS") != null, "A prévia precisa identificar os obstáculos como objetos estáticos")
	app._start_selected_challenge()
	await process_frame
	await process_frame
	var tutorial_button: Button = _find_button(app.modal, "ENTENDI • COMEÇAR")
	if tutorial_button != null:
		tutorial_button.pressed.emit()
		await process_frame
	_expect(app.game != null and String(app.game.game_mode) == "challenge", "Jogar precisa abrir a mesa física no modo challenge")
	if app.game != null:
		_expect(app.game.challenge_obstacles.size() > 0, "A mesa precisa instanciar colisores estáticos para os obstáculos")
		_expect(app.game.balls.size() == Array(manager.current_challenge().get("target_numbers", [])).size() + 1, "Obstáculos não podem entrar na lista de bolas")
		app.game.challenge_failure_reason = "Teste de fôlego."
		app._finish_challenge_match(false, 0)
		await process_frame
		_expect(manager.has_active_run(), "A primeira derrota não deve encerrar a run")
		_expect(int(manager.current_run().get("breath", 0)) == 2, "A primeira derrota deve consumir um fôlego")
		_expect(_find_button(app.modal, "REPETIR A MESMA MESA") != null, "A derrota recuperável precisa oferecer repetição imediata")
	app.show_main_menu()
	await process_frame
	app.queue_free()
	await process_frame
	manager.abandon_run()
	manager.persistence_enabled = true
	_finish()

func _find_button(node: Node, text_value: String) -> Button:
	if node == null:
		return null
	if node is Button and node.text == text_value:
		return node
	for child: Node in node.get_children():
		var found: Button = _find_button(child, text_value)
		if found != null:
			return found
	return null

func _find_label_contains(node: Node, fragment: String) -> Label:
	if node == null:
		return null
	if node is Label and String(node.text).contains(fragment):
		return node
	for child: Node in node.get_children():
		var found: Label = _find_label_contains(child, fragment)
		if found != null:
			return found
	return null

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func _finish() -> void:
	for failure: String in failures:
		push_error(failure)
	if failures.is_empty():
		print("CHALLENGE UI FLOW: PASS • mapa, obstáculos estáticos, contrato, mesa, fôlego e repetição")
	quit(0 if failures.is_empty() else 1)
