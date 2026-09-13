extends Node

const SAMPLE_RATE := 44100
const PLAYER_COUNT := 14
const CUE_MAX_DURATION := 0.50
const CUE_FADE_DURATION := 0.08
const MUSIC_DEFAULT_VOLUME := 0.35
const MUSIC_BASE_VOLUME_DB := -8.0

# Efeitos frequentes ficam prontos; a playlist carrega uma faixa por vez.
const _PATH_CUE     := "res://assets/audio/cue_strike_zoom_h5.mp3"
const _PATH_BALL    := "res://assets/audio/ball_collision_real.mp3"
const _PATH_CUSHION := "res://assets/audio/cushion_real.mp3"
const _PATH_POCKET  := "res://assets/audio/ball_pocket_cc0_routenote.mp3"
const MUSIC_PATHS := [
	"res://assets/audio/jazzy_blues_lushogames_cc0.mp3",
	"res://assets/audio/jazz_pop_prosensory_cc0.mp3",
	"res://assets/audio/empty_stretch_zane_little_cc0.mp3",
	"res://assets/audio/bossa_nova_joth_cc0.mp3",
	"res://assets/audio/catchy_swing_doge_cc0.mp3",
	"res://assets/audio/chromatic_jazz_prosensory_cc0.mp3",
	"res://assets/audio/wild_jazz_prosensory_cc0.mp3",
	"res://assets/audio/jazz_snippet_prosensory_cc0.mp3",
	"res://assets/audio/moil_ruskerdax_cc0.mp3",
	"res://assets/audio/the_chime_prosensory_cc0.mp3",
]

var _players: Array[AudioStreamPlayer] = []
var _cursor: int = 0
var _cue_stream: AudioStream = preload(_PATH_CUE)
var _ball_stream: AudioStream = preload(_PATH_BALL)
var _cushion_stream: AudioStream = preload(_PATH_CUSHION)
var _pocket_stream: AudioStream = preload(_PATH_POCKET)
var _music_stream: AudioStream
var _foul_stream: AudioStreamWAV
var _ui_stream: AudioStreamWAV
var _roulette_tick_stream: AudioStreamWAV
var _tick_stream: AudioStream = preload("res://assets/audio/timer_tick.wav")
var _cue_player: AudioStreamPlayer
var _music_player: AudioStreamPlayer
var _cue_time_remaining: float = 0.0
var _cue_base_volume: float = -6.0
var _configured_music_volume: float = MUSIC_DEFAULT_VOLUME
var _music_playback_allowed: bool = true
var _effects_playback_allowed: bool = true
var _music_enabled: bool = true
var _effects_enabled: bool = true
var _effects_volume: float = 0.8
var _ui_volume: float = 0.75
var _tick_player: AudioStreamPlayer
var _roulette_tick_player: AudioStreamPlayer
var _music_rng := RandomNumberGenerator.new()
var _music_order: Array[int] = []
var _music_order_cursor: int = 0
var _music_last_index: int = -1
var _music_pending_index: int = -1
var _music_pending_path: String = ""

func _ready() -> void:
	var is_headless := DisplayServer.get_name() == "headless"
	_effects_playback_allowed = not is_headless
	_cue_player = AudioStreamPlayer.new()
	_cue_player.name = "CueStrike"
	_cue_player.stream = _cue_stream
	add_child(_cue_player)
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "BackgroundMusic"
	_music_player.finished.connect(_on_music_finished)
	add_child(_music_player)
	_tick_player = AudioStreamPlayer.new()
	_tick_player.name = "TimerTick"
	_tick_player.stream = _tick_stream
	_tick_player.volume_db = -8.0
	add_child(_tick_player)
	_roulette_tick_stream = _make_impact(0.028, 1520.0, 680.0, 0.12, 72.0, 0.2)
	_roulette_tick_player = AudioStreamPlayer.new()
	_roulette_tick_player.name = "RouletteTick"
	_roulette_tick_player.stream = _roulette_tick_stream
	add_child(_roulette_tick_player)
	_music_rng.randomize()
	for index in range(PLAYER_COUNT):
		var player := AudioStreamPlayer.new()
		player.name = "PoolSound%d" % index
		add_child(player)
		_players.append(player)
	# Sons sintetizados gerados proceduralmente (leves, sem I/O de arquivo)
	_foul_stream = _make_impact(0.34, 310.0, 116.0, 0.08, 5.5, 0.16)
	_ui_stream = _make_impact(0.045, 980.0, 490.0, 0.04, 48.0, 0.04)
	_music_playback_allowed = not is_headless
	var initial_settings: Dictionary = {}
	var save_service: Node = get_node_or_null("/root/SaveService") if is_inside_tree() else null
	if save_service != null:
		var save_data: Variant = save_service.get("data")
		if save_data is Dictionary:
			initial_settings = Dictionary(Dictionary(save_data).get("settings", {}))
	apply_audio_settings(initial_settings)

func apply_audio_settings(settings: Dictionary) -> void:
	_effects_enabled = bool(settings.get("effects_enabled", true))
	_effects_volume = clampf(float(settings.get("effects_volume", 0.8)), 0.0, 1.0)
	_ui_volume = clampf(float(settings.get("ui_volume", 0.75)), 0.0, 1.0)
	if not _effects_enabled or _effects_volume <= 0.0:
		stop_all()
		stop_tick()
		if _roulette_tick_player != null:
			_roulette_tick_player.stop()
	apply_music_settings(settings)

func apply_music_settings(settings: Dictionary) -> void:
	_music_enabled = bool(settings.get("music_enabled", true))
	_configured_music_volume = clampf(float(settings.get("music_volume", MUSIC_DEFAULT_VOLUME)), 0.0, 1.0)
	if _music_player == null:
		return
	if not _music_playback_allowed or not _music_enabled or _configured_music_volume <= 0.0:
		_stop_music_playback()
		return
	_music_player.volume_db = linear_to_db(_configured_music_volume) + MUSIC_BASE_VOLUME_DB
	if not _music_player.playing and _music_pending_path.is_empty():
		_request_next_music()

func music_is_playing() -> bool:
	return _music_player != null and _music_player.playing

func music_volume_value() -> float:
	return _configured_music_volume

func music_should_play() -> bool:
	return _music_enabled and _configured_music_volume > 0.0

func music_playback_allowed() -> bool:
	return _music_playback_allowed

func music_loops() -> bool:
	# A playlist inteira é contínua; as faixas individuais não repetem em loop.
	return MUSIC_PATHS.size() > 1

func music_track_count() -> int:
	return MUSIC_PATHS.size()

func music_current_path() -> String:
	return MUSIC_PATHS[_music_last_index] if _music_last_index >= 0 else _music_pending_path

func shutdown_music() -> void:
	_stop_music_playback()
	_clear_pending_music()

func shutdown_music_for_quit() -> void:
	if _music_player == null:
		return
	_clear_pending_music()
	var player: AudioStreamPlayer = _music_player
	player.stop()
	await get_tree().create_timer(0.12).timeout
	player.stream = null
	player.queue_free()
	_music_player = null
	_music_stream = null
	await get_tree().process_frame
	await get_tree().process_frame

func _exit_tree() -> void:
	shutdown_music()
	_music_stream = null

func play_cue(intensity: float = 1.0) -> void:
	if not _effects_playback_allowed or not _effects_enabled or _effects_volume <= 0.0 or _cue_player == null:
		return
	var amount := clampf(intensity, 0.0, 1.0)
	_cue_player.stop()
	_cue_base_volume = lerpf(-13.0, -3.5, amount)
	_cue_player.volume_db = _cue_base_volume + linear_to_db(_effects_volume)
	_cue_player.pitch_scale = 1.0
	_cue_player.play()
	# Somente o ataque do taco: a longa cauda de rolamento da gravação não
	# pertence à tacada e as colisões reais da simulação cuidam do restante.
	_cue_time_remaining = lerpf(0.34, CUE_MAX_DURATION, amount)

func _process(delta: float) -> void:
	_poll_music_load()
	if _cue_player == null or not _cue_player.playing or _cue_time_remaining <= 0.0:
		return
	_cue_time_remaining = maxf(0.0, _cue_time_remaining - delta)
	if _cue_time_remaining <= 0.0:
		stop_cue()
	elif _cue_time_remaining < CUE_FADE_DURATION:
		var fade := _cue_time_remaining / CUE_FADE_DURATION
		_cue_player.volume_db = lerpf(-42.0, _cue_base_volume + linear_to_db(_effects_volume), fade)

func _request_next_music() -> void:
	if MUSIC_PATHS.is_empty() or not _music_playback_allowed or not _music_enabled or _configured_music_volume <= 0.0:
		return
	if _music_order_cursor >= _music_order.size():
		_refill_music_order()
	_music_pending_index = _music_order[_music_order_cursor]
	_music_order_cursor += 1
	_music_pending_path = MUSIC_PATHS[_music_pending_index]
	var request_error := ResourceLoader.load_threaded_request(_music_pending_path, "AudioStream")
	if request_error != OK:
		push_error("Falha ao iniciar carregamento da música: %s" % _music_pending_path)
		_music_pending_index = -1
		_music_pending_path = ""

func _refill_music_order() -> void:
	_music_order.clear()
	for index in range(MUSIC_PATHS.size()):
		_music_order.append(index)
	for index in range(_music_order.size() - 1, 0, -1):
		var swap_index := _music_rng.randi_range(0, index)
		var held := _music_order[index]
		_music_order[index] = _music_order[swap_index]
		_music_order[swap_index] = held
	if _music_order.size() > 1 and _music_order[0] == _music_last_index:
		var held := _music_order[0]
		_music_order[0] = _music_order[1]
		_music_order[1] = held
	_music_order_cursor = 0

func _poll_music_load() -> void:
	if _music_pending_path.is_empty():
		return
	var load_status := ResourceLoader.load_threaded_get_status(_music_pending_path)
	if load_status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return
	var loaded_path := _music_pending_path
	var loaded_index := _music_pending_index
	_music_pending_path = ""
	_music_pending_index = -1
	if load_status != ResourceLoader.THREAD_LOAD_LOADED:
		push_error("Falha ao carregar música: %s" % loaded_path)
		return
	var loaded_resource := ResourceLoader.load_threaded_get(loaded_path)
	if not loaded_resource is AudioStream:
		push_error("Arquivo de música inválido: %s" % loaded_path)
		return
	if not _music_enabled or _configured_music_volume <= 0.0 or not _music_playback_allowed:
		return
	if _music_player == null:
		return
	_music_stream = loaded_resource as AudioStream
	if _music_stream is AudioStreamMP3:
		(_music_stream as AudioStreamMP3).loop = false
	_music_last_index = loaded_index
	_music_player.stream = _music_stream
	_music_player.volume_db = linear_to_db(_configured_music_volume) + MUSIC_BASE_VOLUME_DB
	_music_player.play()

func _on_music_finished() -> void:
	if _music_player == null:
		return
	_music_player.stream = null
	_music_stream = null
	_request_next_music()

func _stop_music_playback() -> void:
	if _music_player != null:
		_music_player.stop()
		_music_player.stream = null
	_music_stream = null

func _clear_pending_music() -> void:
	# ResourceLoader não cancela uma leitura já iniciada, mas remover a referência
	# impede que o resultado toque ou acesse um player durante o encerramento.
	_music_pending_index = -1
	_music_pending_path = ""

func stop_cue(_intensity: float = 0.0) -> void:
	_cue_time_remaining = 0.0
	if _cue_player != null and _cue_player.playing:
		_cue_player.stop()

func play_ball_collision(intensity: float = 1.0) -> void:
	_play_effect(_ball_stream, lerpf(-20.0, -5.5, clampf(intensity, 0.0, 1.0)), randf_range(0.96, 1.045))

func play_cushion(intensity: float = 1.0) -> void:
	_play_effect(_cushion_stream, lerpf(-21.0, -8.0, clampf(intensity, 0.0, 1.0)), randf_range(0.97, 1.025))

func play_pocket(intensity: float = 1.0) -> void:
	_play_effect(_pocket_stream, lerpf(-16.0, -6.0, clampf(intensity, 0.0, 1.0)), randf_range(0.985, 1.015))

func play_foul(_intensity: float = 1.0) -> void:
	_play_effect(_foul_stream, -8.0, 1.0)

func play_ui(_intensity: float = 1.0) -> void:
	_play(_ui_stream, -13.0, randf_range(0.98, 1.04), _ui_volume)

func play_roulette_tick(speed_factor: float) -> void:
	if not _effects_playback_allowed or not _effects_enabled or _effects_volume <= 0.0 or _roulette_tick_player == null:
		return
	var speed := clampf(speed_factor, 0.0, 1.0)
	_roulette_tick_player.stop()
	_roulette_tick_player.volume_db = lerpf(-15.0, -9.0, speed) + linear_to_db(_effects_volume)
	_roulette_tick_player.pitch_scale = lerpf(0.82, 1.16, speed)
	_roulette_tick_player.play()

func start_tick(seconds_remaining: int) -> void:
	if not _effects_playback_allowed or not _effects_enabled or _effects_volume <= 0.0 or _tick_player == null:
		return
	if not _tick_player.playing:
		var pitch = 1.0 + (5 - seconds_remaining) * 0.1
		_tick_player.pitch_scale = pitch
		_tick_player.volume_db = -8.0 + linear_to_db(_effects_volume)
		_tick_player.play()

func stop_tick() -> void:
	if _tick_player != null and _tick_player.playing:
		_tick_player.stop()

func update_roll(_intensity: float = 0.0) -> void:
	# A antiga rolagem sintetizada contaminava o ataque da tacada. Mantemos a
	# entrada por compatibilidade com a simulação, mas sem gerar som artificial.
	pass

func stop_all(_intensity: float = 0.0) -> void:
	stop_cue()
	for player in _players:
		player.stop()

func _play_effect(stream: AudioStream, volume_db: float, pitch: float) -> AudioStreamPlayer:
	if not _effects_enabled:
		return null
	return _play(stream, volume_db, pitch, _effects_volume)

func _play(stream: AudioStream, volume_db: float, pitch: float, linear_volume: float) -> AudioStreamPlayer:
	if not _effects_playback_allowed or _players.is_empty() or stream == null or linear_volume <= 0.0:
		return null
	var player := _players[_cursor]
	_cursor = (_cursor + 1) % _players.size()
	player.stop()
	player.stream = stream
	player.volume_db = volume_db + linear_to_db(linear_volume)
	player.pitch_scale = pitch
	player.play()
	return player

func _make_impact(duration: float, click_frequency: float, body_frequency: float, noise_mix: float, decay: float, body_mix: float) -> AudioStreamWAV:
	var frame_count := int(SAMPLE_RATE * duration)
	var bytes := PackedByteArray()
	bytes.resize(frame_count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(click_frequency * 100.0 + body_frequency * 10.0 + duration * 100000.0)
	var last_noise := 0.0
	for index in range(frame_count):
		var time := float(index) / SAMPLE_RATE
		var progress := float(index) / float(frame_count)
		var release := 1.0 - smoothstep(0.0, 1.0, progress)
		var click_envelope := exp(-decay * time) * release
		var body_envelope := exp(-decay * 0.42 * time) * release
		var raw_noise := rng.randf_range(-1.0, 1.0)
		last_noise = lerpf(last_noise, raw_noise, 0.38)
		var click := sin(TAU * click_frequency * time) * click_envelope
		var body := (sin(TAU * body_frequency * time) + sin(TAU * body_frequency * 2.03 * time) * 0.28) * body_envelope
		var transient := last_noise * noise_mix * click_envelope
		var sample_value := click * (1.0 - body_mix) + body * body_mix + transient
		var attack := smoothstep(0.0, 1.0, minf(time / 0.0015, 1.0))
		var sample := int(clampf(sample_value * attack, -1.0, 1.0) * 26500.0)
		bytes.encode_s16(index * 2, sample)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = bytes
	return stream
