extends SceneTree

var failures: Array[String] = []

func _init() -> void:
	call_deferred(&"_run")

func _run() -> void:
	var audio_service: Node = root.get_node("AudioService")
	var music_paths: Array = audio_service.get_script().get_script_constant_map().get("MUSIC_PATHS", [])
	_expect(audio_service.music_track_count() >= 2, "A playlist deve permitir alternância sem repetição imediata")
	for music_path: String in music_paths:
		_expect(ResourceLoader.exists(music_path), "Toda faixa configurada deve estar disponível: %s" % music_path)
	# A execução com áudio real já inicia uma leitura no _ready(). Consuma essa
	# leitura antes de iniciar a playlist determinística usada pelo teste.
	if not String(audio_service._music_pending_path).is_empty():
		await _wait_for_music(audio_service)
	audio_service.shutdown_music()
	audio_service._music_playback_allowed = true
	audio_service._music_enabled = true
	audio_service._configured_music_volume = 0.35
	audio_service._music_rng.seed = 13579
	audio_service._music_order.clear()
	audio_service._music_order_cursor = 0
	audio_service._music_last_index = -1
	audio_service._request_next_music()
	await _wait_for_music(audio_service)
	var first_index: int = audio_service._music_last_index
	_expect(first_index >= 0 and audio_service.music_is_playing(), "A primeira música aleatória deve carregar e tocar")
	audio_service._on_music_finished()
	await _wait_for_music(audio_service)
	var second_index: int = audio_service._music_last_index
	_expect(second_index >= 0 and second_index != first_index, "A troca automática não deve repetir a mesma música")
	_expect(audio_service.music_is_playing(), "A playlist deve continuar tocando após a troca")
	await audio_service.shutdown_music_for_quit()
	if failures.is_empty():
		print("MUSIC PLAYLIST TESTS: PASS • %d faixas disponíveis, carregamento assíncrono, ordem aleatória e sem repetição imediata" % audio_service.music_track_count())
		quit()
	else:
		for failure: String in failures:
			push_error(failure)
		quit(1)

func _wait_for_music(audio_service: Node) -> void:
	var deadline: int = Time.get_ticks_msec() + 10000
	while Time.get_ticks_msec() < deadline and not audio_service.music_is_playing():
		await process_frame

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
