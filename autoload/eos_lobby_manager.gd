extends Node

const ONLINE_MODES := preload("res://network/online_mode_catalog.gd")

signal status_changed(message: String, is_error: bool)
signal lobby_created(code: String)
signal lobby_joined(is_owner: bool)
signal lobby_ready(is_owner: bool)
signal packet_received(packet: PackedByteArray)
signal opponent_connection_changed(connected: bool)
signal reconnecting(seconds_remaining: int)
signal session_expired()

const BUCKET_ID := "midnight_runout_pool_v1"
const GAME_ATTRIBUTE := "game"
const GAME_VALUE := "pool_versus"
const STATUS_ATTRIBUTE := "match_state"
const ROOM_CODE_ATTRIBUTE := "room_code"
const PROTOCOL_ATTRIBUTE := "protocol"
const MODE_ATTRIBUTE := "mode"
# Lobby e payload precisam avançar juntos. Caso contrário, uma instalação com
# codec antigo entra na sala e descarta silenciosamente todos os snapshots.
const PROTOCOL_VERSION := PoolStateCodec.VERSION
const RECONNECT_GRACE_SECONDS := 20
const P2P_SOCKET_ID := "MidnightRunoutPool"
const P2P_MAX_PACKET_SIZE := 1170

var active_lobby: HLobby
var room_code: String = ""
var is_owner: bool = false
var is_public: bool = true
var busy: bool = false
var match_mode: StringName = ONLINE_MODES.DEFAULT_MODE

var _intentional_leave := false
var _ready_emitted := false
var _marking_playing := false
var _opponent_present := false
var _reconnect_generation := 0
var _cached_lobby_id := ""
var _p2p_peer: EOSGMultiplayerPeer
var _p2p_had_opponent := false

func _process(_delta: float) -> void:
	if _p2p_peer == null or _p2p_peer.get_active_mode() == EOS.P2P.Mode.None:
		return
	_p2p_peer.poll()
	while _p2p_peer.get_available_packet_count() > 0:
		var packet := _p2p_peer.get_packet()
		if not packet.is_empty():
			packet_received.emit(packet)
	var has_opponent := _p2p_has_opponent()
	if has_opponent != _p2p_had_opponent:
		_p2p_had_opponent = has_opponent
		_evaluate_lobby()

func create_lobby(code: String, public_lobby: bool = true, requested_mode: StringName = ONLINE_MODES.DEFAULT_MODE) -> bool:
	if busy:
		return false
	busy = true
	_intentional_leave = false
	if not await EOSManager.ensure_ready():
		busy = false
		status_changed.emit(EOSManager.last_error, true)
		return false
	await _leave_current_lobby()

	var options := EOS.Lobby.CreateLobbyOptions.new()
	options.bucket_id = BUCKET_ID
	options.max_lobby_members = 2
	options.permission_level = EOS.Lobby.LobbyPermissionLevel.PublicAdvertised if public_lobby else EOS.Lobby.LobbyPermissionLevel.InviteOnly
	options.presence_enabled = true
	options.allow_invites = true
	options.enable_join_by_id = true
	options.disable_host_migration = true
	options.enable_rtc_room = false
	var lobby: HLobby = await HLobbies.create_lobby_async(options)
	if lobby == null:
		busy = false
		status_changed.emit("Não foi possível criar o lobby no EOS.", true)
		return false

	lobby.add_attribute(GAME_ATTRIBUTE, GAME_VALUE)
	lobby.add_attribute(STATUS_ATTRIBUTE, "waiting")
	lobby.add_attribute(ROOM_CODE_ATTRIBUTE, code)
	lobby.add_attribute(PROTOCOL_ATTRIBUTE, PROTOCOL_VERSION)
	match_mode = ONLINE_MODES.normalize(requested_mode)
	lobby.add_attribute(MODE_ATTRIBUTE, String(match_mode))
	if not await lobby.update_async():
		await lobby.destroy_async()
		busy = false
		status_changed.emit("O lobby EOS foi criado, mas não pôde ser publicado.", true)
		return false

	room_code = code
	is_public = public_lobby
	_adopt_lobby(lobby)
	busy = false
	lobby_created.emit(code)
	status_changed.emit("Sala %s criada no EOS • aguardando jogador." % code, false)
	return true

func find_public_match(requested_mode: StringName = ONLINE_MODES.DEFAULT_MODE) -> bool:
	if busy:
		return false
	busy = true
	_intentional_leave = false
	if not await EOSManager.ensure_ready():
		busy = false
		status_changed.emit(EOSManager.last_error, true)
		return false
	await _leave_current_lobby()
	match_mode = ONLINE_MODES.normalize(requested_mode)
	status_changed.emit("Procurando partida pública • %s…" % ONLINE_MODES.label(match_mode), false)
	var results = await HLobbies.search_by_attribute_async([
		{"key": GAME_ATTRIBUTE, "value": GAME_VALUE},
		{"key": STATUS_ATTRIBUTE, "value": "waiting"},
		{"key": PROTOCOL_ATTRIBUTE, "value": PROTOCOL_VERSION},
		{"key": MODE_ATTRIBUTE, "value": String(match_mode)},
		{"key": EOS.Lobby.SEARCH_MINSLOTSAVAILABLE, "value": 1, "comparison": EOS.ComparisonOp.GreaterThanOrEqual},
	])
	if results is Array:
		for lobby_value in results:
			var lobby := lobby_value as HLobby
			if lobby == null or lobby.available_slots < 1 or lobby.members.size() >= 2:
				continue
			var joined: HLobby = await HLobbies.join_async(lobby)
			if joined != null:
				room_code = _attribute_string(joined, ROOM_CODE_ATTRIBUTE)
				var advertised_mode := _mode_from_lobby(lobby, match_mode)
				match_mode = _mode_from_lobby(joined, advertised_mode)
				is_public = true
				_adopt_lobby(joined)
				busy = false
				status_changed.emit("Partida encontrada • conectando ao adversário…", false)
				lobby_joined.emit(false)
				return true
	busy = false
	return false

func join_room(code: String, requested_mode: StringName = ONLINE_MODES.DEFAULT_MODE) -> bool:
	if busy:
		return false
	busy = true
	_intentional_leave = false
	if not await EOSManager.ensure_ready():
		busy = false
		status_changed.emit(EOSManager.last_error, true)
		return false
	await _leave_current_lobby()
	match_mode = ONLINE_MODES.normalize(requested_mode)
	status_changed.emit("Procurando a sala %s no EOS…" % code, false)
	var results = await HLobbies.search_by_attribute_async([
		{"key": GAME_ATTRIBUTE, "value": GAME_VALUE},
		{"key": ROOM_CODE_ATTRIBUTE, "value": code},
		{"key": STATUS_ATTRIBUTE, "value": "waiting"},
		{"key": PROTOCOL_ATTRIBUTE, "value": PROTOCOL_VERSION},
	])
	if not results is Array or results.is_empty():
		busy = false
		status_changed.emit("Sala não encontrada, cheia ou já iniciada.", true)
		return false
	for lobby_value in results:
		var lobby := lobby_value as HLobby
		if lobby == null or lobby.available_slots < 1:
			continue
		var advertised_mode := _mode_from_lobby(lobby, match_mode)
		var joined: HLobby = await HLobbies.join_async(lobby)
		if joined != null:
			room_code = code
			# Alguns retornos do EOS ainda não hidrataram os atributos no objeto
			# recém-entrado. Preserve o modo anunciado pelo resultado da busca.
			match_mode = _mode_from_lobby(joined, advertised_mode)
			is_public = true
			_adopt_lobby(joined)
			busy = false
			status_changed.emit("Sala encontrada • conectando ao anfitrião…", false)
			lobby_joined.emit(false)
			return true
	busy = false
	status_changed.emit("Não foi possível entrar na sala.", true)
	return false

func send_packet(packet: PackedByteArray, reliable: bool = true) -> bool:
	if active_lobby == null or not active_lobby.is_valid() or not _p2p_has_opponent():
		return false
	if packet.is_empty() or packet.size() > P2P_MAX_PACKET_SIZE:
		status_changed.emit("Pacote online descartado por exceder o limite do EOS.", true)
		return false
	_p2p_peer.set_transfer_mode(
		MultiplayerPeer.TRANSFER_MODE_RELIABLE
		if reliable
		else MultiplayerPeer.TRANSFER_MODE_UNRELIABLE
	)
	_p2p_peer.set_target_peer(0)
	return _p2p_peer.put_packet(packet) == OK

func disconnect_session() -> void:
	_intentional_leave = true
	_reconnect_generation += 1
	_ready_emitted = false
	_opponent_present = false
	_shutdown_p2p()
	await _leave_current_lobby()

func _leave_current_lobby() -> void:
	var lobby := active_lobby
	active_lobby = null
	room_code = ""
	is_owner = false
	match_mode = ONLINE_MODES.DEFAULT_MODE
	_cached_lobby_id = ""
	_shutdown_p2p()
	if lobby == null or not lobby.is_valid():
		return
	_disconnect_lobby_signals(lobby)
	if lobby.is_owner():
		await lobby.destroy_async()
	else:
		await lobby.leave_async()
	_release_lobby_references(lobby)

func _adopt_lobby(lobby: HLobby) -> void:
	active_lobby = lobby
	_cached_lobby_id = lobby.lobby_id
	is_owner = lobby.is_owner()
	_ready_emitted = false
	_opponent_present = lobby.members.size() >= 2
	_shutdown_p2p()
	lobby.lobby_updated.connect(_on_lobby_updated)
	lobby.kicked_from_lobby.connect(_on_kicked_from_lobby)
	lobby.lobby_owner_changed.connect(_on_lobby_owner_changed)
	_start_p2p(lobby)
	_evaluate_lobby()

func _on_lobby_updated() -> void:
	_evaluate_lobby()

func _evaluate_lobby() -> void:
	if active_lobby == null or not active_lobby.is_valid():
		return
	var opponent_now := active_lobby.members.size() >= 2
	if opponent_now != _opponent_present:
		_opponent_present = opponent_now
		opponent_connection_changed.emit(opponent_now)
		if not opponent_now and _ready_emitted:
			_begin_opponent_grace_period()
	if not opponent_now:
		return
	if not _p2p_has_opponent():
		return
	if opponent_now and not _ready_emitted:
		_ready_emitted = true
		if is_owner:
			_mark_lobby_playing()
		lobby_ready.emit(is_owner)
	elif opponent_now and _ready_emitted:
		_reconnect_generation += 1

func _start_p2p(lobby: HLobby) -> void:
	_p2p_peer = EOSGMultiplayerPeer.new()
	_p2p_peer.set_auto_accept_connection_requests(true)
	_p2p_peer.peer_connected.connect(_on_p2p_peer_connected)
	_p2p_peer.peer_disconnected.connect(_on_p2p_peer_disconnected)
	var result: int
	if lobby.is_owner():
		result = int(_p2p_peer.create_server(P2P_SOCKET_ID))
	else:
		result = int(_p2p_peer.create_client(P2P_SOCKET_ID, lobby.owner_product_user_id))
	if result != OK:
		status_changed.emit("Não foi possível iniciar o transporte P2P do EOS.", true)
		_shutdown_p2p()

func _shutdown_p2p() -> void:
	if _p2p_peer != null:
		_p2p_peer.close()
	_p2p_peer = null
	_p2p_had_opponent = false

func _p2p_has_opponent() -> bool:
	return (
		_p2p_peer != null
		and _p2p_peer.get_active_mode() != EOS.P2P.Mode.None
		and _p2p_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED
		and not _p2p_peer.get_all_peers().is_empty()
	)

func _on_p2p_peer_connected(_peer_id: int) -> void:
	_p2p_had_opponent = true
	_evaluate_lobby()

func _on_p2p_peer_disconnected(_peer_id: int) -> void:
	_p2p_had_opponent = false
	if _opponent_present and _ready_emitted:
		_begin_opponent_grace_period()

func _mark_lobby_playing() -> void:
	if _marking_playing or active_lobby == null or not is_owner:
		return
	_marking_playing = true
	active_lobby.add_attribute(STATUS_ATTRIBUTE, "playing")
	await active_lobby.update_async()
	_marking_playing = false

func _begin_opponent_grace_period() -> void:
	_reconnect_generation += 1
	var generation := _reconnect_generation
	for remaining in range(RECONNECT_GRACE_SECONDS, 0, -1):
		if generation != _reconnect_generation or _opponent_present or _intentional_leave:
			return
		reconnecting.emit(remaining)
		await get_tree().create_timer(1.0).timeout
	if generation == _reconnect_generation and not _opponent_present:
		session_expired.emit()

func _on_kicked_from_lobby() -> void:
	if _intentional_leave:
		return
	if is_owner or _cached_lobby_id.is_empty():
		session_expired.emit()
		return
	_attempt_rejoin(_cached_lobby_id)

func _attempt_rejoin(lobby_id: String) -> void:
	_reconnect_generation += 1
	var generation := _reconnect_generation
	for remaining in range(RECONNECT_GRACE_SECONDS, 0, -1):
		if generation != _reconnect_generation or _intentional_leave:
			return
		reconnecting.emit(remaining)
		var joined: HLobby = await HLobbies.join_by_id_async(lobby_id)
		if joined != null:
			_adopt_lobby(joined)
			status_changed.emit("Reconectado ao lobby EOS.", false)
			opponent_connection_changed.emit(true)
			return
		await get_tree().create_timer(1.0).timeout
	session_expired.emit()

func _on_lobby_owner_changed() -> void:
	# Physics authority is intentionally not migrated. If the original host goes
	# away permanently, accepting a promoted client would fork rules and results.
	if active_lobby != null and not is_owner and active_lobby.is_owner():
		status_changed.emit("O anfitrião saiu; a partida não pode migrar a física com segurança.", true)
		session_expired.emit()

func _disconnect_lobby_signals(lobby: HLobby) -> void:
	for signal_name in [&"lobby_updated", &"kicked_from_lobby", &"lobby_owner_changed"]:
		var callable := Callable(self, {
			&"lobby_updated": "_on_lobby_updated",
			&"kicked_from_lobby": "_on_kicked_from_lobby",
			&"lobby_owner_changed": "_on_lobby_owner_changed",
		}[signal_name])
		if lobby.is_connected(signal_name, callable):
			lobby.disconnect(signal_name, callable)

func _release_lobby_references(lobby: HLobby) -> void:
	# HLobbyMember keeps a strong reference back to its HLobby. Break that cycle
	# after leaving so both wrappers and the native details handle are released.
	for member: HLobbyMember in lobby.members:
		member._lobby = null
	lobby.members.clear()
	lobby.attributes.clear()
	lobby._attributes_to_add.clear()
	lobby._lobby_details = null

func _attribute_string(lobby: HLobby, key: String) -> String:
	var attribute: Dictionary = lobby.get_attribute(key)
	return String(attribute.get("value", ""))

func _mode_from_lobby(lobby: HLobby, fallback: StringName) -> StringName:
	if lobby == null:
		return ONLINE_MODES.normalize(fallback)
	var advertised := _attribute_string(lobby, MODE_ATTRIBUTE)
	return ONLINE_MODES.normalize(advertised) if ONLINE_MODES.is_supported(advertised) else ONLINE_MODES.normalize(fallback)
