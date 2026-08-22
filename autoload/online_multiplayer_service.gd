class_name OnlineMultiplayerService
extends Node

signal status_changed(message: String, is_error: bool)
signal room_created(code: String)
signal match_started(local_player: int)
signal opponent_disconnected()
signal state_received(state: Dictionary)
signal remote_shot_received(angle: float, power: float, spin: Vector2, cue_id: String)
signal remote_cue_placement_received(placement_position: Vector2)

const RELAY_URL_SETTING := "network/versus_relay_url"
const ROOM_CODE_LENGTH := 6
const ROOM_ALPHABET := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const MAX_MESSAGE_BYTES := 262144

var is_host: bool = false
var local_player: int = 0
var active: bool = false
var room_code: String = ""

var _socket: WebSocketPeer
var _intentional_disconnect: bool = false
var _was_open: bool = false
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()
	set_process(false)

func create_room() -> Error:
	var code := _generate_room_code()
	var result := _connect_to_room(code, true)
	if result == OK:
		room_code = code
		room_created.emit(room_code)
		status_changed.emit("Criando sala %s no servidor…" % room_code, false)
	return result

func join_room(code: String) -> Error:
	var normalized := normalize_room_code(code)
	if normalized.length() != ROOM_CODE_LENGTH:
		status_changed.emit("Digite o código de 6 caracteres enviado pelo anfitrião.", true)
		return ERR_INVALID_PARAMETER
	var result := _connect_to_room(normalized, false)
	if result == OK:
		room_code = normalized
		status_changed.emit("Entrando na sala %s…" % room_code, false)
	return result

func _connect_to_room(code: String, host: bool) -> Error:
	disconnect_session()
	var relay_url := configured_relay_url()
	if relay_url.is_empty():
		status_changed.emit("O servidor online ainda não foi publicado. Configure network/versus_relay_url.", true)
		return ERR_UNCONFIGURED
	_intentional_disconnect = false
	is_host = host
	local_player = 0 if host else 1
	room_code = code
	_socket = WebSocketPeer.new()
	_socket.handshake_headers = PackedStringArray(["Origin: https://midnight-runout.game"])
	var role := "host" if host else "guest"
	var result := _socket.connect_to_url("%s/room/%s?role=%s" % [relay_url, code, role])
	if result != OK:
		_socket = null
		status_changed.emit("Não foi possível iniciar a conexão com o servidor online.", true)
		return result
	active = true
	_was_open = false
	set_process(true)
	return OK

func disconnect_session() -> void:
	_intentional_disconnect = true
	active = false
	_was_open = false
	room_code = ""
	if _socket != null:
		_socket.close(1000, "leaving")
		_socket.poll()
	_socket = null
	set_process(false)

func _process(_delta: float) -> void:
	if _socket == null:
		return
	_socket.poll()
	var state := _socket.get_ready_state()
	if state == WebSocketPeer.STATE_OPEN:
		_was_open = true
		while _socket.get_available_packet_count() > 0:
			var packet := _socket.get_packet()
			if packet.size() > MAX_MESSAGE_BYTES:
				status_changed.emit("O servidor enviou um pacote inválido.", true)
				continue
			_handle_message(packet.get_string_from_utf8())
	elif state == WebSocketPeer.STATE_CLOSED:
		var close_code := _socket.get_close_code()
		var close_reason := _socket.get_close_reason()
		_socket = null
		active = false
		set_process(false)
		if not _intentional_disconnect:
			var reason := close_reason if not close_reason.is_empty() else "conexão encerrada"
			status_changed.emit("Servidor desconectado (%d): %s." % [close_code, reason], true)
			if _was_open:
				opponent_disconnected.emit()

func send_state(state: Dictionary) -> void:
	if active and is_host:
		_send({"type": "state", "payload": Marshalls.variant_to_base64(state, false)})

func send_shot(angle: float, power: float, spin: Vector2, cue_id: String = "aurora") -> void:
	if not active:
		return
	if is_host:
		remote_shot_received.emit(angle, power, spin, cue_id)
	else:
		_send({"type": "shot", "angle": angle, "power": power, "spin_x": spin.x, "spin_y": spin.y, "cue_id": cue_id})

func send_cue_placement(placement_position: Vector2) -> void:
	if not active:
		return
	if is_host:
		remote_cue_placement_received.emit(placement_position)
	else:
		_send({"type": "placement", "x": placement_position.x, "y": placement_position.y})

func _send(message: Dictionary) -> void:
	if _socket == null or _socket.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return
	_socket.send_text(JSON.stringify(message))

func _handle_message(text: String) -> void:
	var parsed: Variant = JSON.parse_string(text)
	if not parsed is Dictionary:
		return
	var message: Dictionary = parsed
	match String(message.get("type", "")):
		"waiting":
			status_changed.emit("Sala %s criada • envie este código ao outro jogador." % room_code, false)
		"paired":
			var player := clampi(int(message.get("player", local_player)), 0, 1)
			local_player = player
			status_changed.emit("Jogador conectado • iniciando a partida…", false)
			match_started.emit(player)
		"state":
			if not is_host:
				var decoded: Variant = Marshalls.base64_to_variant(String(message.get("payload", "")), false)
				if decoded is Dictionary:
					state_received.emit(decoded)
		"shot":
			if is_host:
				remote_shot_received.emit(
					float(message.get("angle", 0.0)),
					clampf(float(message.get("power", 0.0)), 0.0, 1.0),
					Vector2(float(message.get("spin_x", 0.0)), float(message.get("spin_y", 0.0))).limit_length(1.0),
					String(message.get("cue_id", "aurora"))
				)
		"placement":
			if is_host:
				remote_cue_placement_received.emit(Vector2(float(message.get("x", 0.0)), float(message.get("y", 0.0))))
		"opponent_left":
			status_changed.emit("O outro jogador saiu da partida.", true)
			opponent_disconnected.emit()
		"error":
			status_changed.emit(String(message.get("message", "Não foi possível entrar na sala.")), true)

func _generate_room_code() -> String:
	var code := ""
	for _index in range(ROOM_CODE_LENGTH):
		code += ROOM_ALPHABET[_rng.randi_range(0, ROOM_ALPHABET.length() - 1)]
	return code

static func normalize_room_code(value: String) -> String:
	var normalized := value.strip_edges().to_upper().replace("-", "").replace(" ", "")
	var result := ""
	for index in range(normalized.length()):
		var character := normalized.substr(index, 1)
		if ROOM_ALPHABET.contains(character):
			result += character
		if result.length() == ROOM_CODE_LENGTH:
			break
	return result

static func configured_relay_url() -> String:
	var configured := String(ProjectSettings.get_setting(RELAY_URL_SETTING, "")).strip_edges().trim_suffix("/")
	if configured.begins_with("https://"):
		return "wss://" + configured.trim_prefix("https://")
	if configured.begins_with("http://"):
		return "ws://" + configured.trim_prefix("http://")
	if configured.begins_with("wss://") or configured.begins_with("ws://"):
		return configured
	return ""
