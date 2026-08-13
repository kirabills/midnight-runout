class_name LanMultiplayerService
extends Node

signal status_changed(message: String, is_error: bool)
signal match_started(local_player: int)
signal opponent_disconnected()
signal state_received(state: Dictionary)
signal remote_shot_received(angle: float, power: float, spin: Vector2, cue_id: String)
signal remote_cue_placement_received(position: Vector2)

const DEFAULT_PORT := 7358
const SERVER_PEER_ID := 1

var is_host: bool = false
var local_player: int = 0
var remote_peer_id: int = 0
var active: bool = false
var external_address: String = ""
var _peer: ENetMultiplayerPeer
var _intentional_disconnect: bool = false
var _upnp: UPNP
var _upnp_thread: Thread
var _upnp_generation: int = 0
var _mapped_port: int = 0

func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

func host_game(port: int = DEFAULT_PORT) -> Error:
	disconnect_session()
	_intentional_disconnect = false
	is_host = true
	local_player = 0
	_peer = ENetMultiplayerPeer.new()
	var result := _peer.create_server(port, 1)
	if result != OK:
		_peer = null
		status_changed.emit("Não foi possível abrir a sala na porta %d." % port, true)
		return result
	multiplayer.multiplayer_peer = _peer
	active = true
	status_changed.emit("Sala aberta em %s:%d • aguardando o segundo jogador…" % [get_local_address(), port], false)
	return OK

func host_internet_game(port: int = DEFAULT_PORT) -> Error:
	var result := host_game(port)
	if result == OK:
		request_public_endpoint(port)
	return result

func join_game(address: String, port: int = DEFAULT_PORT) -> Error:
	var endpoint := parse_endpoint(address, port)
	if endpoint.is_empty():
		status_changed.emit("Digite um IP ou domínio válido, opcionalmente com :porta.", true)
		return ERR_INVALID_PARAMETER
	var normalized := String(endpoint.address)
	port = int(endpoint.port)
	disconnect_session()
	_intentional_disconnect = false
	is_host = false
	local_player = 1
	_peer = ENetMultiplayerPeer.new()
	var result := _peer.create_client(normalized, port)
	if result != OK:
		_peer = null
		status_changed.emit("Não foi possível iniciar a conexão com %s:%d." % [normalized, port], true)
		return result
	multiplayer.multiplayer_peer = _peer
	active = true
	status_changed.emit("Conectando a %s:%d…" % [normalized, port], false)
	return OK

func disconnect_session() -> void:
	_intentional_disconnect = true
	_upnp_generation += 1
	active = false
	remote_peer_id = 0
	external_address = ""
	if _peer != null:
		_peer.close()
	_peer = null
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_remove_port_mapping()

func request_public_endpoint(port: int = DEFAULT_PORT) -> void:
	if not active or not is_host:
		status_changed.emit("Abra uma sala antes de solicitar acesso pela internet.", true)
		return
	if _upnp_thread != null and _upnp_thread.is_started():
		status_changed.emit("O roteador ainda está sendo consultado…", false)
		return
	_upnp_generation += 1
	var generation := _upnp_generation
	status_changed.emit("Abrindo a porta UDP %d no roteador…" % port, false)
	_upnp_thread = Thread.new()
	var thread_error := _upnp_thread.start(_setup_upnp.bind(port, generation))
	if thread_error != OK:
		_upnp_thread = null
		status_changed.emit("Não foi possível iniciar a configuração automática do roteador.", true)

func _setup_upnp(port: int, generation: int) -> void:
	var candidate := UPNP.new()
	var discover_result := candidate.discover(2500, 2, "InternetGatewayDevice")
	var mapping_result := -1
	var public_address := ""
	if discover_result == UPNP.UPNP_RESULT_SUCCESS and candidate.get_gateway() != null and candidate.get_gateway().is_valid_gateway():
		mapping_result = candidate.add_port_mapping(port, port, "Midnight Runout", "UDP")
		if mapping_result == UPNP.UPNP_RESULT_SUCCESS:
			public_address = candidate.query_external_address()
	if generation != _upnp_generation:
		if mapping_result == UPNP.UPNP_RESULT_SUCCESS:
			candidate.delete_port_mapping(port, "UDP")
		call_deferred("_finish_cancelled_upnp")
		return
	call_deferred("_finish_upnp", generation, candidate, port, discover_result, mapping_result, public_address)

func _finish_cancelled_upnp() -> void:
	if _upnp_thread != null:
		_upnp_thread.wait_to_finish()
		_upnp_thread = null

func _finish_upnp(generation: int, candidate: UPNP, port: int, discover_result: int, mapping_result: int, public_address: String) -> void:
	if _upnp_thread != null:
		_upnp_thread.wait_to_finish()
		_upnp_thread = null
	if generation != _upnp_generation or not active or not is_host:
		if mapping_result == UPNP.UPNP_RESULT_SUCCESS:
			candidate.delete_port_mapping(port, "UDP")
		return
	if discover_result != UPNP.UPNP_RESULT_SUCCESS or mapping_result != UPNP.UPNP_RESULT_SUCCESS or public_address.is_empty():
		status_changed.emit("Sala local ativa. O roteador não aceitou UPnP; para jogar à distância, encaminhe UDP %d manualmente ou use uma VPN em malha." % port, true)
		return
	_upnp = candidate
	_mapped_port = port
	external_address = public_address
	status_changed.emit("Sala online: %s:%d • envie este endereço ao convidado." % [external_address, port], false)

func _remove_port_mapping() -> void:
	if _upnp != null and _mapped_port > 0:
		_upnp.delete_port_mapping(_mapped_port, "UDP")
	_upnp = null
	_mapped_port = 0

func _exit_tree() -> void:
	_upnp_generation += 1
	if _upnp_thread != null and _upnp_thread.is_started():
		_upnp_thread.wait_to_finish()
	_remove_port_mapping()

func send_state(state: Dictionary) -> void:
	if active and is_host and remote_peer_id != 0:
		_receive_state.rpc_id(remote_peer_id, state)

func send_shot(angle: float, power: float, spin: Vector2, cue_id: String = "aurora") -> void:
	if not active:
		return
	if is_host:
		remote_shot_received.emit(angle, power, spin, cue_id)
	else:
		_request_shot.rpc_id(SERVER_PEER_ID, angle, power, spin, cue_id)

func send_cue_placement(position: Vector2) -> void:
	if not active:
		return
	if is_host:
		remote_cue_placement_received.emit(position)
	else:
		_request_cue_placement.rpc_id(SERVER_PEER_ID, position)

func get_local_address() -> String:
	var fallback := "127.0.0.1"
	for address in IP.get_local_addresses():
		var candidate := String(address)
		if not is_private_ipv4(candidate):
			continue
		if candidate.begins_with("192.168."):
			return candidate
		fallback = candidate
	return fallback

static func normalize_address(value: String) -> String:
	var endpoint := parse_endpoint(value, DEFAULT_PORT)
	return "" if endpoint.is_empty() else String(endpoint.address)

static func parse_endpoint(value: String, default_port: int = DEFAULT_PORT) -> Dictionary:
	var endpoint := value.strip_edges()
	if endpoint.is_empty() or endpoint.contains(" ") or endpoint.contains("/"):
		return {}
	var address := endpoint
	var port := default_port
	if endpoint.begins_with("["):
		var closing := endpoint.find("]")
		if closing <= 1:
			return {}
		address = endpoint.substr(1, closing - 1)
		if closing + 1 < endpoint.length():
			if endpoint.substr(closing + 1, 1) != ":":
				return {}
			var port_text := endpoint.substr(closing + 2)
			if not port_text.is_valid_int():
				return {}
			port = int(port_text)
	elif endpoint.count(":") == 1:
		var separator := endpoint.rfind(":")
		var port_text := endpoint.substr(separator + 1)
		if port_text.is_valid_int():
			address = endpoint.substr(0, separator)
			port = int(port_text)
	if port < 1 or port > 65535 or address.is_empty():
		return {}
	if not address.is_valid_ip_address() and not _is_valid_hostname(address):
		return {}
	return {"address": address, "port": port}

static func _is_valid_hostname(hostname: String) -> bool:
	if hostname.length() > 253 or hostname.begins_with(".") or hostname.ends_with(".") or hostname.contains(".."):
		return false
	for index in range(hostname.length()):
		var code := hostname.unicode_at(index)
		var valid_character := (code >= 48 and code <= 57) or (code >= 65 and code <= 90) or (code >= 97 and code <= 122) or code == 45 or code == 46
		if not valid_character:
			return false
	return true

static func is_private_ipv4(address: String) -> bool:
	var parts := address.split(".")
	if parts.size() != 4:
		return false
	for part in parts:
		if not String(part).is_valid_int() or int(part) < 0 or int(part) > 255:
			return false
	var first := int(parts[0])
	var second := int(parts[1])
	return first == 10 or (first == 100 and second >= 64 and second <= 127) or (first == 172 and second >= 16 and second <= 31) or (first == 192 and second == 168)

func _on_peer_connected(peer_id: int) -> void:
	if not is_host or remote_peer_id != 0:
		return
	remote_peer_id = peer_id
	status_changed.emit("Jogador conectado • iniciando a partida…", false)
	_begin_match.rpc_id(peer_id)
	match_started.emit(0)

func _on_peer_disconnected(peer_id: int) -> void:
	if peer_id != remote_peer_id:
		return
	remote_peer_id = 0
	if not _intentional_disconnect:
		status_changed.emit("O outro jogador saiu da partida.", true)
		opponent_disconnected.emit()

func _on_connected_to_server() -> void:
	remote_peer_id = SERVER_PEER_ID
	status_changed.emit("Conectado • aguardando o anfitrião iniciar…", false)

func _on_connection_failed() -> void:
	active = false
	remote_peer_id = 0
	if _peer != null:
		_peer.close()
	_peer = null
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	status_changed.emit("Conexão recusada ou tempo esgotado. Confirme o endereço, a porta UDP e o firewall do anfitrião.", true)

func _on_server_disconnected() -> void:
	active = false
	remote_peer_id = 0
	_peer = null
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	if not _intentional_disconnect:
		status_changed.emit("A sala foi encerrada pelo anfitrião.", true)
		opponent_disconnected.emit()

@rpc("authority", "call_remote", "reliable")
func _begin_match() -> void:
	match_started.emit(1)

@rpc("authority", "call_remote", "unreliable_ordered", 1)
func _receive_state(state: Dictionary) -> void:
	if not is_host:
		state_received.emit(state)

@rpc("any_peer", "call_remote", "reliable")
func _request_shot(angle: float, power: float, spin: Vector2, cue_id: String = "aurora") -> void:
	if is_host and multiplayer.get_remote_sender_id() == remote_peer_id:
		remote_shot_received.emit(angle, power, spin, cue_id)

@rpc("any_peer", "call_remote", "reliable")
func _request_cue_placement(position: Vector2) -> void:
	if is_host and multiplayer.get_remote_sender_id() == remote_peer_id:
		remote_cue_placement_received.emit(position)
