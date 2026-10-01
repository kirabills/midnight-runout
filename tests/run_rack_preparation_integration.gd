extends SceneTree

var failures: Array[String] = []

func _init() -> void:
	call_deferred(&"_run")

func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	var save_service := root.get_node("/root/SaveService")
	save_service.data.settings.rack_preparation_animation = true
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

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
