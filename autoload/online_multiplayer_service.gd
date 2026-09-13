extends Node

signal status_changed(message: String, is_error: bool)
signal room_created(code: String)
signal match_started(local_player: int)
signal opponent_disconnected()
signal connection_recovering(seconds_remaining: int)
signal connection_recovered()
signal latency_updated(milliseconds: int)
signal state_received(state: Dictionary)
signal remote_shot_received(angle: float, power: float, spin: Vector2, cue_id: String)
signal authoritative_shot_received(angle: float, power: float, spin: Vector2, cue_id: String)
signal remote_cue_placement_received(placement_position: Vector2, committed: bool)
signal remote_cue_pose_received(angle: float, power: float, spin: Vector2, phase: int, cosmetic_cue_id: String)
signal desync_detected()

const ROOM_CODE_LENGTH := 6
const ROOM_ALPHABET := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const PING_INTERVAL_SECONDS := 3.0
const INITIAL_SYNC_RETRY_SECONDS := 0.5
const STATE_ACK_RETRY_SECONDS := 0.35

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
	_create_room_async()
	return OK

func find_match() -> Error:
	if _operation_pending:
		return ERR_BUSY
	if not EOSManager.is_configured():
		status_changed.emit(EOSManager.configuration_error(), true)
		return ERR_UNCONFIGURED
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
	if packet.size() > PoolStateCodec.MAX_PACKET_BYTES:
		status_changed.emit("Snapshot excedeu o limite do canal EOS e foi descartado.", true)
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
	_ping_accumulator += delta
	if _ping_accumulator >= PING_INTERVAL_SECONDS:
		_ping_accumulator = 0.0
		_pending_ping_id += 1
		_pending_ping_started = Time.get_ticks_msec()
		EOSLobbyManager.send_packet(PoolStateCodec.encode_latency_probe(PoolStateCodec.PacketType.PING, _pending_ping_id))

func _create_room_async() -> void:
	_operation_pending = true
	match_state = MatchState.AUTHENTICATING
	var code := _generate_room_code()
	var created := await EOSLobbyManager.create_lobby(code, true)
	_operation_pending = false
	if not created:
		match_state = MatchState.OFFLINE

func _find_match_async() -> void:
	_operation_pending = true
	match_state = MatchState.MATCHING
	var joined := await EOSLobbyManager.find_public_match()
	if joined:
		_operation_pending = false
		room_code = EOSLobbyManager.room_code
		is_host = false
		local_player = 1
		active = true
		match_state = MatchState.STARTING
		return
	status_changed.emit("Nenhuma sala disponível • criando uma nova partida pública…", false)
	var code := _generate_room_code()
	var created := await EOSLobbyManager.create_lobby(code, true)
	_operation_pending = false
	if not created:
		match_state = MatchState.OFFLINE

func _join_room_async(code: String) -> void:
	_operation_pending = true
	match_state = MatchState.MATCHING
	var joined := await EOSLobbyManager.join_room(code)
	_operation_pending = false
	if joined:
		room_code = code
		is_host = false
		local_player = 1
		active = true
		match_state = MatchState.STARTING
	else:
		match_state = MatchState.OFFLINE

func _on_lobby_created(code: String) -> void:
	room_code = code
	is_host = true
	local_player = 0
	active = true
	match_state = MatchState.WAITING
	room_created.emit(code)

func _on_lobby_ready(lobby_owner: bool) -> void:
	var was_reconnecting := match_state == MatchState.RECONNECTING
	is_host = lobby_owner
	local_player = 0 if lobby_owner else 1
	active = true
	_awaiting_initial_state = not lobby_owner and _last_received_state_sequence == 0
	_initial_sync_accumulator = 0.0
	match_state = MatchState.STARTING
	set_process(true)
	if was_reconnecting:
		match_state = MatchState.PLAYING
		connection_recovered.emit()
		if lobby_owner and not _last_state_packet.is_empty():
			_send_last_state_reliably()
		elif not lobby_owner:
			_request_state_sync()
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
		PoolStateCodec.PacketType.STATE_ACK:
			_handle_state_ack(message)
		PoolStateCodec.PacketType.PING:
			EOSLobbyManager.send_packet(PoolStateCodec.encode_latency_probe(PoolStateCodec.PacketType.PONG, int(message.probe_id)), false)
		PoolStateCodec.PacketType.PONG:
			if int(message.probe_id) == _pending_ping_id:
				latency_updated.emit(maxi(0, Time.get_ticks_msec() - _pending_ping_started))

func _handle_state_packet(message: Dictionary) -> void:
	if is_host:
		return
	var sequence := int(message.get("sequence", 0))
	if sequence <= _last_received_state_sequence:
		if sequence == _last_received_state_sequence:
			EOSLobbyManager.send_packet(PoolStateCodec.encode_state_ack(sequence, int(message.hash)), false)
		return
	_last_received_state_sequence = sequence
	_awaiting_initial_state = false
	_initial_sync_accumulator = 0.0
	var state: Dictionary = message.get("state", {})
	match_state = MatchState.SHOT_IN_PROGRESS if bool(state.get("shot_active", false)) else (MatchState.FINISHED if bool(state.get("finished", false)) else MatchState.PLAYING)
	state_received.emit(state)
	# Only the newest ACK matters; a lost ACK is requested again by the host's
	# reliable settled-state retry without blocking newer client traffic.
	EOSLobbyManager.send_packet(PoolStateCodec.encode_state_ack(sequence, int(message.hash)), false)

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

func _on_opponent_connection_changed(connected: bool) -> void:
	if connected and match_state == MatchState.RECONNECTING:
		match_state = MatchState.PLAYING
		connection_recovered.emit()
		if is_host and not _last_state_packet.is_empty():
			_send_last_state_reliably()
		elif not is_host:
			_request_state_sync()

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
	_initial_sync_accumulator = 0.0
	_awaiting_initial_state = false
	_state_ack_accumulator = 0.0
	_awaiting_state_ack = false

func _request_state_sync() -> void:
	if not active or is_host:
		return
	EOSLobbyManager.send_packet(PoolStateCodec.encode_sync_request(_last_received_state_sequence))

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
