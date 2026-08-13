extends Node

const SAMPLE_RATE := 44100
const PLAYER_COUNT := 14
const CUE_MAX_DURATION := 0.50
const CUE_FADE_DURATION := 0.08

# Caminhos dos streams — carregados de forma assíncrona no _ready()
const _PATH_CUE     := "res://assets/audio/cue_strike_zoom_h5.mp3"
const _PATH_BALL    := "res://assets/audio/ball_collision_real.mp3"
const _PATH_CUSHION := "res://assets/audio/cushion_real.mp3"
const _PATH_POCKET  := "res://assets/audio/ball_pocket_cc0_routenote.mp3"

var _players: Array[AudioStreamPlayer] = []
var _cursor: int = 0
var _cue_stream: AudioStream
var _ball_stream: AudioStream
var _cushion_stream: AudioStream
var _pocket_stream: AudioStream
var _foul_stream: AudioStreamWAV
var _ui_stream: AudioStreamWAV
var _cue_player: AudioStreamPlayer
var _cue_time_remaining: float = 0.0
var _cue_base_volume: float = -6.0

func _ready() -> void:
	# Solicita carregamento assíncrono dos streams de áudio — não bloqueia a Main Thread
	ResourceLoader.load_threaded_request(_PATH_CUE)
	ResourceLoader.load_threaded_request(_PATH_BALL)
	ResourceLoader.load_threaded_request(_PATH_CUSHION)
	ResourceLoader.load_threaded_request(_PATH_POCKET)
	_cue_player = AudioStreamPlayer.new()
	_cue_player.name = "CueStrike"
	add_child(_cue_player)
	for index in range(PLAYER_COUNT):
		var player := AudioStreamPlayer.new()
		player.name = "PoolSound%d" % index
		add_child(player)
		_players.append(player)
	# Sons sintetizados gerados proceduralmente (leves, sem I/O de arquivo)
	_foul_stream = _make_impact(0.34, 310.0, 116.0, 0.08, 5.5, 0.16)
	_ui_stream = _make_impact(0.045, 980.0, 490.0, 0.04, 48.0, 0.04)

func _get_stream(path: String, cached: AudioStream) -> AudioStream:
	if cached != null:
		return cached
	var status := ResourceLoader.load_threaded_get_status(path)
	if status == ResourceLoader.THREAD_LOAD_LOADED:
		return ResourceLoader.load_threaded_get(path) as AudioStream
	# Fallback síncrono caso o recurso ainda não tenha terminado de carregar
	return ResourceLoader.load(path) as AudioStream

func play_cue(intensity: float = 1.0) -> void:
	if _cue_stream == null:
		_cue_stream = _get_stream(_PATH_CUE, null)
		_cue_player.stream = _cue_stream
	var amount := clampf(intensity, 0.0, 1.0)
	_cue_player.stop()
	_cue_base_volume = lerpf(-13.0, -3.5, amount)
	_cue_player.volume_db = _cue_base_volume
	_cue_player.pitch_scale = 1.0
	_cue_player.play()
	# Somente o ataque do taco: a longa cauda de rolamento da gravação não
	# pertence à tacada e as colisões reais da simulação cuidam do restante.
	_cue_time_remaining = lerpf(0.34, CUE_MAX_DURATION, amount)

func _process(delta: float) -> void:
	if _cue_player == null or not _cue_player.playing or _cue_time_remaining <= 0.0:
		return
	_cue_time_remaining = maxf(0.0, _cue_time_remaining - delta)
	if _cue_time_remaining <= 0.0:
		stop_cue()
	elif _cue_time_remaining < CUE_FADE_DURATION:
		var fade := _cue_time_remaining / CUE_FADE_DURATION
		_cue_player.volume_db = lerpf(-42.0, _cue_base_volume, fade)

func stop_cue(_intensity: float = 0.0) -> void:
	_cue_time_remaining = 0.0
	if _cue_player != null and _cue_player.playing:
		_cue_player.stop()

func play_ball_collision(intensity: float = 1.0) -> void:
	if _ball_stream == null:
		_ball_stream = _get_stream(_PATH_BALL, null)
	_play(_ball_stream, lerpf(-20.0, -5.5, clampf(intensity, 0.0, 1.0)), randf_range(0.96, 1.045))

func play_cushion(intensity: float = 1.0) -> void:
	if _cushion_stream == null:
		_cushion_stream = _get_stream(_PATH_CUSHION, null)
	_play(_cushion_stream, lerpf(-21.0, -8.0, clampf(intensity, 0.0, 1.0)), randf_range(0.97, 1.025))

func play_pocket(intensity: float = 1.0) -> void:
	if _pocket_stream == null:
		_pocket_stream = _get_stream(_PATH_POCKET, null)
	_play(_pocket_stream, lerpf(-16.0, -6.0, clampf(intensity, 0.0, 1.0)), randf_range(0.985, 1.015))

func play_foul(_intensity: float = 1.0) -> void:
	_play(_foul_stream, -8.0, 1.0)

func play_ui(_intensity: float = 1.0) -> void:
	_play(_ui_stream, -13.0, randf_range(0.98, 1.04))

func update_roll(_intensity: float = 0.0) -> void:
	# A antiga rolagem sintetizada contaminava o ataque da tacada. Mantemos a
	# entrada por compatibilidade com a simulação, mas sem gerar som artificial.
	pass

func stop_all(_intensity: float = 0.0) -> void:
	stop_cue()
	for player in _players:
		player.stop()

func _play(stream: AudioStream, volume_db: float, pitch: float) -> AudioStreamPlayer:
	if _players.is_empty() or stream == null:
		return null
	var player := _players[_cursor]
	_cursor = (_cursor + 1) % _players.size()
	player.stop()
	player.stream = stream
	player.volume_db = volume_db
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
