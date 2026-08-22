extends SceneTree

const TEST_PORT := 17358

var _service: Node
var _finished: bool = false

func _init() -> void:
	call_deferred("_start")

func _start() -> void:
	_service = root.get_node_or_null("LanMultiplayer")
	if _service == null:
		_fail("LAN autoload was not created")
		return
	var args := OS.get_cmdline_args() + OS.get_cmdline_user_args()
	if args.has("network-smoke-host") or args.has("--network-smoke-host"):
		_service.remote_shot_received.connect(_on_host_received_shot)
		if _service.host_game(TEST_PORT) != OK:
			_fail("host could not bind the smoke-test port")
			return
	else:
		_service.match_started.connect(_on_client_match_started)
		if _service.join_game("127.0.0.1:%d" % TEST_PORT) != OK:
			_fail("client could not start")
			return
	await create_timer(8.0).timeout
	if not _finished:
		_fail("network smoke test timed out")

func _on_client_match_started(player: int) -> void:
	if player != 1:
		_fail("client received the wrong player index")
		return
	_service.send_shot(0.25, 0.5, Vector2(0.1, -0.2), "cue_64")
	await create_timer(0.3).timeout
	_pass("client connected and sent a reliable shot RPC")

func _on_host_received_shot(angle: float, power: float, spin: Vector2, cue_id: String) -> void:
	if not is_equal_approx(angle, 0.25) or not is_equal_approx(power, 0.5) or not spin.is_equal_approx(Vector2(0.1, -0.2)) or cue_id != "cue_64":
		_fail("host received altered shot data")
		return
	_pass("host accepted the connected client's shot RPC")

func _pass(message: String) -> void:
	if _finished:
		return
	_finished = true
	print("NETWORK SMOKE PASS: %s" % message)
	_service.disconnect_session()
	quit(0)

func _fail(message: String) -> void:
	if _finished:
		return
	_finished = true
	push_error("NETWORK SMOKE FAIL: %s" % message)
	if _service != null:
		_service.disconnect_session()
	quit(1)
