extends Node

const ONLINE_MODES := preload("res://network/online_mode_catalog.gd")
const ONLINE_SOCIAL := preload("res://network/online_social_catalog.gd")

signal status_changed(message: String, is_error: bool)
signal room_created(code: String)
signal match_started(local_player: int)
signal opponent_disconnected()
signal connection_recovering(seconds_remaining: int)
signal connection_recovered()
signal latency_updated(milliseconds: int)
signal state_received(state: Dictionary)
signal remote_profile_received(profile: Dictionary)
signal remote_shot_received(angle: float, power: float, spin: Vector2, cue_id: String)
signal authoritative_shot_received(angle: float, power: float, spin: Vector2, cue_id: String)
signal remote_cue_placement_received(placement_position: Vector2, committed: bool)
signal remote_cue_pose_received(angle: float, power: float, spin: Vector2, phase: int, cosmetic_cue_id: String)
signal desync_detected()
signal quick_chat_received(message_id: int)
signal rematch_state_changed(local_requested: bool, remote_requested: bool)
signal rematch_started()

const ROOM_CODE_LENGTH := 6
const ROOM_ALPHABET := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const PING_INTERVAL_SECONDS := 3.0
const LATENCY_SMOOTHING_WEIGHT := 0.35
const INITIAL_SYNC_RETRY_SECONDS := 0.5
const STATE_ACK_RETRY_SECONDS := 0.35
const QUICK_CHAT_COOLDOWN_MSEC := 1200
const REMATCH_RETRY_SECONDS := 0.5

enum MatchState {
	OFFLINE,
	AUTHENTICATING,
	MATCHING,
	WAITING,
	STARTING,
	PLAYING,
	SHOT_IN_PROGRESS,
	TURN_CHANGE,
	RECONNECTING,
	FINISHED,
	CANCELLED,
}

var is_host: bool = false
var local_player: int = 0
var active: bool = false
var room_code: String = ""
var match_state: MatchState = MatchState.OFFLINE
var selected_mode: StringName = ONLINE_MODES.DEFAULT_MODE
var remote_profile: Dictionary = {}
var latency_milliseconds: int = -1

var _rng := RandomNumberGenerator.new()
var _operation_pending := false
var _state_sequence := 0
var _last_received_state_sequence := 0
var _last_state_packet := PackedByteArray()
var _last_state_hash := 0
var _shot_id := 0
var _last_remote_shot_id := 0
var _pending_remote_shot_id := 0
var _placement_id := 0
var _last_remote_placement_id := 0
var _cue_pose_sequence := 0
var _last_remote_cue_pose_sequence := 0
var _ping_accumulator := 0.0
var _pending_ping_id := 0
var _pending_ping_started := 0
var _initial_sync_accumulator := 0.0
var _awaiting_initial_state := false
var _state_ack_accumulator := 0.0
var _awaiting_state_ack := false
var _state_receiver_ready := false
var _pending_received_state: Dictionary = {}
var _local_profile_packet := PackedByteArray()
var _quick_chat_sequence := 0
var _last_remote_quick_chat_sequence := 0
var _last_quick_chat_msec := -QUICK_CHAT_COOLDOWN_MSEC
var _rematch_sequence := 0
var _last_remote_rematch_sequence := 0
var _local_rematch_requested := false
var _remote_rematch_requested := false
var _rematch_start_pending := false
var _rematch_retry_accumulator := 0.0

func _ready() -> void:
	_rng.randomize()
	set_process(false)
	EOSManager.status_changed.connect(_forward_status)
	EOSLobbyManager.status_changed.connect(_forward_status)
	EOSLobbyManager.lobby_created.connect(_on_lobby_created)
	EOSLobbyManager.lobby_ready.connect(_on_lobby_ready)
	EOSLobbyManager.packet_received.connect(_on_packet_received)
	EOSLobbyManager.opponent_connection_changed.connect(_on_opponent_connection_changed)
	EOSLobbyManager.reconnecting.connect(_on_reconnecting)
	EOSLobbyManager.session_expired.connect(_on_session_expired)

func create_room() -> Error:
	if _operation_pending:
		return ERR_BUSY
	if not EOSManager.is_configured():
		status_changed.emit(EOSManager.configuration_error(), true)
		return ERR_UNCONFIGURED
	_reset_protocol_state()
	_create_room_async()
	return OK

func find_match() -> Error:
	if _operation_pending:
		return ERR_BUSY
	if not EOSManager.is_configured():
		status_changed.emit(EOSManager.configuration_error(), true)
		return ERR_UNCONFIGURED
	_reset_protocol_state()
	_find_match_async()
	return OK

func join_room(code: String) -> Error:
	if _operation_pending:
		return ERR_BUSY
	var normalized := normalize_room_code(code)
	if normalized.length() != ROOM_CODE_LENGTH:
		status_changed.emit("Digite o código de 6 caracteres enviado pelo anfitrião.", true)
		return ERR_INVALID_PARAMETER
	if not EOSManager.is_configured():
		status_changed.emit(EOSManager.configuration_error(), true)
		return ERR_UNCONFIGURED
	_reset_protocol_state()
	_join_room_async(normalized)
	return OK

func disconnect_session() -> void:
	_operation_pending = false
	active = false
	room_code = ""
	match_state = MatchState.CANCELLED if match_state != MatchState.FINISHED else MatchState.FINISHED
	_reset_protocol_state()
	EOSLobbyManager.disconnect_session()
	set_process(false)

func send_state(state: Dictionary) -> void:
	if not active or not is_host:
		return
	_state_sequence += 1
	var packet := PoolStateCodec.encode_state(state, _state_sequence)
	if packet.size() > PoolStateCodec.MAX_STATE_PACKET_BYTES:
		status_changed.emit("Snapshot excedeu o orçamento seguro do canal EOS e foi descartado.", true)
		return
	_last_state_packet = packet
	_last_state_hash = PoolStateCodec.packet_hash(packet)
	match_state = MatchState.SHOT_IN_PROGRESS if bool(state.get("shot_active", false)) else (MatchState.FINISHED if bool(state.get("finished", false)) else MatchState.PLAYING)
	if state_requires_reliable_delivery(state):
		_send_last_state_reliably()
	else:
		# Motion snapshots supersede one another. Unreliable delivery keeps a lost
		# frame from blocking every newer position on a jittery mobile link. Packet
		# sequence numbers discard late snapshots because EOSG has no ordered mode.
		_awaiting_state_ack = true
		_state_ack_accumulator = 0.0
		EOSLobbyManager.send_packet(_last_state_packet, false)

func send_shot(angle: float, power: float, spin: Vector2, cue_id: String = "aurora") -> void:
	if not active or is_host or not _valid_shot(angle, power, spin):
		return
	_shot_id += 1
	EOSLobbyManager.send_packet(PoolStateCodec.encode_shot(_shot_id, angle, power, spin.limit_length(1.0), cue_id, false))

func send_authoritative_shot_started(angle: float, power: float, spin: Vector2, cue_id: String = "aurora") -> void:
	if not active or not is_host or not _valid_shot(angle, power, spin):
		return
	if _pending_remote_shot_id > 0:
		_shot_id = maxi(_shot_id, _pending_remote_shot_id)
		_pending_remote_shot_id = 0
	else:
		_shot_id += 1
	match_state = MatchState.SHOT_IN_PROGRESS
	EOSLobbyManager.send_packet(PoolStateCodec.encode_shot(_shot_id, angle, power, spin.limit_length(1.0), cue_id, true))

func send_cue_placement(placement_position: Vector2, committed: bool = true) -> void:
	if not active or not is_finite(placement_position.x) or not is_finite(placement_position.y):
		return
	_placement_id += 1
	EOSLobbyManager.send_packet(PoolStateCodec.encode_cue_placement(_placement_id, placement_position, committed), committed)

func send_cue_pose(angle: float, power: float, spin: Vector2, phase: int, cosmetic_cue_id: String = "") -> void:
	if not active or not _valid_shot(angle, power, spin):
		return
	_cue_pose_sequence += 1
	EOSLobbyManager.send_packet(
		PoolStateCodec.encode_cue_pose(_cue_pose_sequence, angle, power, spin.limit_length(1.0), phase, cosmetic_cue_id),
		cue_pose_requires_reliable_delivery(phase)
	)

func send_player_profile(profile: Dictionary) -> void:
	if not active:
		return
	var player_name := String(profile.get("name", "Jogador")).strip_edges()
	if player_name.is_empty():
		player_name = "Jogador"
	var avatar := clampi(int(profile.get("avatar", 0)), 0, 255)
	var level := clampi(int(profile.get("level", 1)), 1, 65535)
	_local_profile_packet = PoolStateCodec.encode_profile(player_name, avatar, level)
	EOSLobbyManager.send_packet(_local_profile_packet)

func send_quick_chat(message_id: int) -> bool:
	if not active or not ONLINE_SOCIAL.is_valid(message_id):
		return false
	var now := Time.get_ticks_msec()
	if now - _last_quick_chat_msec < QUICK_CHAT_COOLDOWN_MSEC:
		return false
	_quick_chat_sequence += 1
	if not EOSLobbyManager.send_packet(PoolStateCodec.encode_quick_chat(_quick_chat_sequence, message_id)):
		_quick_chat_sequence -= 1
		return false
	_last_quick_chat_msec = now
	return true

func request_rematch() -> Error:
	if not active:
		return ERR_UNAVAILABLE
	if _local_rematch_requested:
		return ERR_ALREADY_IN_USE
	_rematch_sequence += 1
	var packet := PoolStateCodec.encode_rematch(_rematch_sequence, PoolStateCodec.RematchAction.REQUEST)
	if not EOSLobbyManager.send_packet(packet):
		_rematch_sequence -= 1
		return ERR_CANT_CONNECT
	_local_rematch_requested = true
	rematch_state_changed.emit(true, _remote_rematch_requested)
	_try_start_rematch()
	return OK

func rematch_snapshot() -> Dictionary:
	return {
		"local_requested": _local_rematch_requested,
		"remote_requested": _remote_rematch_requested,
	}

func reject_remote_action() -> void:
	if not active or not is_host:
		return
	_pending_remote_shot_id = 0
	if not _last_state_packet.is_empty():
		_send_last_state_reliably()

func _process(delta: float) -> void:
	if not active:
		return
	if _awaiting_initial_state and not is_host:
		_initial_sync_accumulator += delta
		if _initial_sync_accumulator >= INITIAL_SYNC_RETRY_SECONDS:
			_initial_sync_accumulator = 0.0
			_request_state_sync()
	if _awaiting_state_ack and is_host and not _last_state_packet.is_empty():
		_state_ack_accumulator += delta
		if _state_ack_accumulator >= STATE_ACK_RETRY_SECONDS:
			_state_ack_accumulator = 0.0
			EOSLobbyManager.send_packet(_last_state_packet)
	if _rematch_start_pending and is_host:
		_rematch_retry_accumulator += delta
		if _rematch_retry_accumulator >= REMATCH_RETRY_SECONDS:
			_rematch_retry_accumulator = 0.0
			_send_rematch_start()
	_ping_accumulator += delta
	if _ping_accumulator >= PING_INTERVAL_SECONDS:
		_send_latency_probe()

func _create_room_async() -> void:
	_operation_pending = true
	match_state = MatchState.AUTHENTICATING
	var code := _generate_room_code()
	var created := await EOSLobbyManager.create_lobby(code, true, selected_mode)
	_operation_pending = false
	if not created:
		match_state = MatchState.OFFLINE

func _find_match_async() -> void:
	_operation_pending = true
	match_state = MatchState.MATCHING
	var joined := await EOSLobbyManager.find_public_match(selected_mode)
	if joined:
		_operation_pending = false
		room_code = EOSLobbyManager.room_code
		selected_mode = ONLINE_MODES.normalize(EOSLobbyManager.match_mode)
		is_host = false
		local_player = 1
		active = true
		match_state = MatchState.STARTING
		return
	status_changed.emit("Nenhuma sala disponível • criando uma nova partida pública…", false)
	var code := _generate_room_code()
	var created := await EOSLobbyManager.create_lobby(code, true, selected_mode)
	_operation_pending = false
	if not created:
		match_state = MatchState.OFFLINE

func _join_room_async(code: String) -> void:
	_operation_pending = true
	match_state = MatchState.MATCHING
	var joined := await EOSLobbyManager.join_room(code, selected_mode)
	_operation_pending = false
	if joined:
		room_code = code
		selected_mode = ONLINE_MODES.normalize(EOSLobbyManager.match_mode)
		is_host = false
		local_player = 1
		active = true
		match_state = MatchState.STARTING
	else:
		match_state = MatchState.OFFLINE

func _on_lobby_created(code: String) -> void:
	room_code = code
	selected_mode = ONLINE_MODES.normalize(EOSLobbyManager.match_mode)
	is_host = true
	local_player = 0
	active = true
	match_state = MatchState.WAITING
	room_created.emit(code)

func _on_lobby_ready(lobby_owner: bool) -> void:
	var was_reconnecting := match_state == MatchState.RECONNECTING
	is_host = lobby_owner
	selected_mode = ONLINE_MODES.normalize(EOSLobbyManager.match_mode)
	local_player = 0 if lobby_owner else 1
	active = true
	_state_receiver_ready = was_reconnecting
	_pending_received_state.clear()
	_awaiting_initial_state = not lobby_owner and _last_received_state_sequence == 0
	_initial_sync_accumulator = 0.0
	match_state = MatchState.STARTING
	set_process(true)
	_send_latency_probe()
	if was_reconnecting:
		match_state = MatchState.PLAYING
		connection_recovered.emit()
		if lobby_owner and not _last_state_packet.is_empty():
			_send_last_state_reliably()
		elif not lobby_owner:
			_request_state_sync()
		if not _local_profile_packet.is_empty():
			EOSLobbyManager.send_packet(_local_profile_packet)
		return
	status_changed.emit("Jogador conectado • iniciando partida EOS…", false)
	match_started.emit(local_player)
	if not lobby_owner:
		_request_state_sync()

func _on_packet_received(packet: PackedByteArray) -> void:
	var message := PoolStateCodec.decode(packet)
	if message.is_empty():
		return
	match int(message.type):
		PoolStateCodec.PacketType.STATE:
			_handle_state_packet(message)
		PoolStateCodec.PacketType.SHOT:
			_handle_shot_packet(message)
		PoolStateCodec.PacketType.CUE_PLACEMENT:
			_handle_placement_packet(message)
		PoolStateCodec.PacketType.CUE_POSE:
			_handle_cue_pose_packet(message)
		PoolStateCodec.PacketType.SYNC_REQUEST:
			if is_host and not _last_state_packet.is_empty():
				_send_last_state_reliably()
			if is_host and not _local_profile_packet.is_empty():
				EOSLobbyManager.send_packet(_local_profile_packet)
		PoolStateCodec.PacketType.STATE_ACK:
			_handle_state_ack(message)
		PoolStateCodec.PacketType.PING:
			EOSLobbyManager.send_packet(PoolStateCodec.encode_latency_probe(PoolStateCodec.PacketType.PONG, int(message.probe_id)), false)
		PoolStateCodec.PacketType.PONG:
			_handle_latency_pong(message)
		PoolStateCodec.PacketType.PROFILE:
			_handle_profile_packet(message)
		PoolStateCodec.PacketType.QUICK_CHAT:
			_handle_quick_chat_packet(message)
		PoolStateCodec.PacketType.REMATCH:
			_handle_rematch_packet(message)

func _handle_state_packet(message: Dictionary) -> void:
	if is_host:
		return
	var sequence := int(message.get("sequence", 0))
	if sequence <= _last_received_state_sequence:
		if sequence == _last_received_state_sequence:
			EOSLobbyManager.send_packet(PoolStateCodec.encode_state_ack(sequence, int(message.hash)), false)
		return
	_last_received_state_sequence = sequence
	_initial_sync_accumulator = 0.0
	var state: Dictionary = message.get("state", {})
	var authoritative_mode := StringName(state.get("game_mode", selected_mode))
	if ONLINE_MODES.is_supported(authoritative_mode):
		# O estado do host é a última autoridade. Isso cobre atributos do lobby que
		# chegam atrasados no EOS sem deixar o cliente preso em um modo diferente.
		selected_mode = ONLINE_MODES.normalize(authoritative_mode)
	_pending_received_state = state.duplicate(true)
	match_state = MatchState.SHOT_IN_PROGRESS if bool(state.get("shot_active", false)) else (MatchState.FINISHED if bool(state.get("finished", false)) else MatchState.PLAYING)
	if _state_receiver_ready:
		_awaiting_initial_state = false
		state_received.emit(state)
	# Only the newest ACK matters; a lost ACK is requested again by the host's
	# reliable settled-state retry without blocking newer client traffic.
	EOSLobbyManager.send_packet(PoolStateCodec.encode_state_ack(sequence, int(message.hash)), false)

func _send_latency_probe() -> void:
	_ping_accumulator = 0.0
	_pending_ping_id += 1
	_pending_ping_started = Time.get_ticks_msec()
	EOSLobbyManager.send_packet(PoolStateCodec.encode_latency_probe(PoolStateCodec.PacketType.PING, _pending_ping_id), false)

func _handle_latency_pong(message: Dictionary) -> void:
	if int(message.get("probe_id", 0)) != _pending_ping_id or _pending_ping_started <= 0:
		return
	var measured_milliseconds := maxi(0, Time.get_ticks_msec() - _pending_ping_started)
	if latency_milliseconds < 0:
		latency_milliseconds = measured_milliseconds
	else:
		latency_milliseconds = int(round(lerpf(float(latency_milliseconds), float(measured_milliseconds), LATENCY_SMOOTHING_WEIGHT)))
	_pending_ping_started = 0
	latency_updated.emit(latency_milliseconds)

func _handle_shot_packet(message: Dictionary) -> void:
	var shot_id := int(message.get("shot_id", 0))
	var authoritative := bool(message.get("authoritative", false))
	var angle := float(message.get("angle", 0.0))
	var power := float(message.get("power", 0.0))
	var spin := Vector2(message.get("spin", Vector2.ZERO)).limit_length(1.0)
	var cue_id := String(message.get("cue_id", "aurora"))
	if not _valid_shot(angle, power, spin):
		return
	if authoritative:
		if is_host or shot_id < _last_remote_shot_id:
			return
		_last_remote_shot_id = shot_id
		match_state = MatchState.SHOT_IN_PROGRESS
		authoritative_shot_received.emit(angle, power, spin, cue_id)
		return
	if not is_host or shot_id <= _last_remote_shot_id:
		return
	_last_remote_shot_id = shot_id
	_pending_remote_shot_id = shot_id
	remote_shot_received.emit(angle, power, spin, cue_id)

func _handle_placement_packet(message: Dictionary) -> void:
	var request_id := int(message.get("request_id", 0))
	if request_id <= _last_remote_placement_id:
		return
	var position := Vector2(message.get("position", Vector2.ZERO))
	if not is_finite(position.x) or not is_finite(position.y):
		return
	_last_remote_placement_id = request_id
	remote_cue_placement_received.emit(position, bool(message.get("committed", true)))

func _handle_cue_pose_packet(message: Dictionary) -> void:
	var sequence := int(message.get("sequence", 0))
	if sequence <= _last_remote_cue_pose_sequence:
		return
	var angle := float(message.get("angle", 0.0))
	var power := clampf(float(message.get("power", 0.0)), 0.0, 1.0)
	var spin := Vector2(message.get("spin", Vector2.ZERO)).limit_length(1.0)
	if not _valid_shot(angle, power, spin):
		return
	_last_remote_cue_pose_sequence = sequence
	remote_cue_pose_received.emit(angle, power, spin, int(message.get("phase", 0)), String(message.get("cosmetic_cue_id", "")))

func _handle_state_ack(message: Dictionary) -> void:
	if not is_host or int(message.get("sequence", 0)) != _state_sequence:
		return
	if int(message.get("state_hash", 0)) != _last_state_hash:
		desync_detected.emit()
		status_changed.emit("Divergência de estado detectada • reenviando estado autoritativo.", false)
		_send_last_state_reliably()
		return
	_awaiting_state_ack = false
	_state_ack_accumulator = 0.0

func _handle_profile_packet(message: Dictionary) -> void:
	var player_name := String(message.get("player_name", "Jogador")).strip_edges()
	if player_name.is_empty():
		player_name = "Jogador"
	remote_profile = {
		"name": player_name,
		"avatar": clampi(int(message.get("avatar", 0)), 0, 255),
		"level": clampi(int(message.get("level", 1)), 1, 65535),
	}
	remote_profile_received.emit(remote_profile.duplicate(true))

func _handle_quick_chat_packet(message: Dictionary) -> void:
	var sequence := int(message.get("sequence", 0))
	var message_id := int(message.get("message_id", -1))
	if sequence <= _last_remote_quick_chat_sequence or not ONLINE_SOCIAL.is_valid(message_id):
		return
	_last_remote_quick_chat_sequence = sequence
	quick_chat_received.emit(message_id)

func _handle_rematch_packet(message: Dictionary) -> void:
	var sequence := int(message.get("sequence", 0))
	if sequence <= _last_remote_rematch_sequence:
		return
	_last_remote_rematch_sequence = sequence
	var action := int(message.get("action", 0))
	if action == PoolStateCodec.RematchAction.REQUEST:
		_remote_rematch_requested = true
		rematch_state_changed.emit(_local_rematch_requested, true)
		_try_start_rematch()
	elif action == PoolStateCodec.RematchAction.START and not is_host:
		_begin_rematch_round()

func _try_start_rematch() -> void:
	if not is_host or not _local_rematch_requested or not _remote_rematch_requested:
		return
	_rematch_start_pending = true
	_rematch_retry_accumulator = REMATCH_RETRY_SECONDS

func _send_rematch_start() -> void:
	if not _rematch_start_pending or not active or not is_host:
		return
	_rematch_sequence += 1
	var packet := PoolStateCodec.encode_rematch(_rematch_sequence, PoolStateCodec.RematchAction.START)
	if not EOSLobbyManager.send_packet(packet):
		_rematch_sequence -= 1
		return
	_begin_rematch_round()

func _begin_rematch_round() -> void:
	_local_rematch_requested = false
	_remote_rematch_requested = false
	_rematch_start_pending = false
	_rematch_retry_accumulator = 0.0
	match_state = MatchState.STARTING
	_state_receiver_ready = false
	_pending_received_state.clear()
	_awaiting_initial_state = not is_host
	_initial_sync_accumulator = 0.0
	_awaiting_state_ack = false
	_state_ack_accumulator = 0.0
	if is_host:
		_last_state_packet = PackedByteArray()
		_last_state_hash = 0
	rematch_state_changed.emit(false, false)
	rematch_started.emit()

func _on_opponent_connection_changed(connected: bool) -> void:
	if connected and match_state == MatchState.RECONNECTING:
		match_state = MatchState.PLAYING
		connection_recovered.emit()
		if is_host and not _last_state_packet.is_empty():
			_send_last_state_reliably()
		elif not is_host:
			_request_state_sync()
		if not _local_profile_packet.is_empty():
			EOSLobbyManager.send_packet(_local_profile_packet)

func _on_reconnecting(seconds_remaining: int) -> void:
	if not active:
		return
	match_state = MatchState.RECONNECTING
	connection_recovering.emit(seconds_remaining)
	status_changed.emit("Conexão instável • aguardando reconexão (%ds)…" % seconds_remaining, false)

func _on_session_expired() -> void:
	if not active:
		return
	active = false
	match_state = MatchState.CANCELLED
	set_process(false)
	_reset_protocol_state()
	opponent_disconnected.emit()

func _forward_status(message: String, is_error: bool) -> void:
	status_changed.emit(message, is_error)

func _reset_protocol_state() -> void:
	_state_sequence = 0
	_last_received_state_sequence = 0
	_last_state_packet = PackedByteArray()
	_last_state_hash = 0
	_shot_id = 0
	_last_remote_shot_id = 0
	_pending_remote_shot_id = 0
	_placement_id = 0
	_last_remote_placement_id = 0
	_cue_pose_sequence = 0
	_last_remote_cue_pose_sequence = 0
	_ping_accumulator = 0.0
	_pending_ping_id = 0
	_pending_ping_started = 0
	latency_milliseconds = -1
	_initial_sync_accumulator = 0.0
	_awaiting_initial_state = false
	_state_ack_accumulator = 0.0
	_awaiting_state_ack = false
	_state_receiver_ready = false
	_pending_received_state.clear()
	_local_profile_packet = PackedByteArray()
	_quick_chat_sequence = 0
	_last_remote_quick_chat_sequence = 0
	_last_quick_chat_msec = -QUICK_CHAT_COOLDOWN_MSEC
	_rematch_sequence = 0
	_last_remote_rematch_sequence = 0
	_local_rematch_requested = false
	_remote_rematch_requested = false
	_rematch_start_pending = false
	_rematch_retry_accumulator = 0.0
	remote_profile.clear()

func request_state_sync() -> void:
	if not active or is_host:
		return
	EOSLobbyManager.send_packet(PoolStateCodec.encode_sync_request(_last_received_state_sequence))

func notify_state_receiver_ready() -> void:
	if not active:
		return
	_state_receiver_ready = true
	if is_host:
		return
	if not _pending_received_state.is_empty():
		state_received.emit(_pending_received_state.duplicate(true))
		_awaiting_initial_state = false
	else:
		_awaiting_initial_state = true
	_initial_sync_accumulator = 0.0
	# Mesmo com um estado retido, peça novamente: o sorteio pode ter mudado de
	# fase enquanto a cena e o HUD eram construídos no aparelho do convidado.
	request_state_sync()

func _request_state_sync() -> void:
	request_state_sync()

static func state_requires_reliable_delivery(state: Dictionary) -> bool:
	return not bool(state.get("shot_active", false))

static func cue_pose_requires_reliable_delivery(phase: int) -> bool:
	return phase in [PoolStateCodec.CuePhase.PREPARE, PoolStateCodec.CuePhase.END, PoolStateCodec.CuePhase.STRIKE]

func _send_last_state_reliably() -> void:
	if not active or not is_host or _last_state_packet.is_empty():
		return
	_awaiting_state_ack = true
	_state_ack_accumulator = 0.0
	EOSLobbyManager.send_packet(_last_state_packet)

func _generate_room_code() -> String:
	var code := ""
	for _index in range(ROOM_CODE_LENGTH):
		code += ROOM_ALPHABET[_rng.randi_range(0, ROOM_ALPHABET.length() - 1)]
	return code

func _valid_shot(angle: float, power: float, spin: Vector2) -> bool:
	return is_finite(angle) and is_finite(power) and is_finite(spin.x) and is_finite(spin.y) and power >= 0.0 and power <= 1.0

func normalize_room_code(value: String) -> String:
	return PoolStateCodec.normalize_room_code(value)

func select_mode(mode: StringName) -> void:
	if active or _operation_pending:
		return
	selected_mode = ONLINE_MODES.normalize(mode)
