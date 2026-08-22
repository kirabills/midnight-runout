extends SceneTree

var _host_started := false
var _guest_started := false
var _guest_state: Dictionary = {}
var _host_shot: Dictionary = {}
var _failed := false

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var host := OnlineMultiplayerService.new()
	var guest := OnlineMultiplayerService.new()
	root.add_child(host)
	root.add_child(guest)
	host.match_started.connect(func(_player: int) -> void: _host_started = true)
	guest.match_started.connect(func(_player: int) -> void: _guest_started = true)
	guest.state_received.connect(func(state: Dictionary) -> void: _guest_state = state)
	host.remote_shot_received.connect(func(angle: float, power: float, spin: Vector2, cue_id: String) -> void:
		_host_shot = {"angle": angle, "power": power, "spin": spin, "cue_id": cue_id}
	)
	host.status_changed.connect(_on_status.bind("host"))
	guest.status_changed.connect(_on_status.bind("guest"))

	if host.create_room() != OK:
		_fail("Host could not start")
		return
	if not await _wait_for(func() -> bool: return host._was_open, 10.0):
		_fail("Host WebSocket did not open")
		return
	if guest.join_room(host.room_code) != OK:
		_fail("Guest could not join")
		return
	if not await _wait_for(func() -> bool: return _host_started and _guest_started, 10.0):
		_fail("Players were not paired")
		return

	var simulation := PoolSimulation.new()
	simulation.configure_mode(&"eight_ball")
	simulation.new_match()
	var full_match_state := simulation.get_network_state()
	host.send_state(full_match_state)
	if not await _wait_for(func() -> bool: return not _guest_state.is_empty(), 10.0):
		_fail("Godot snapshot did not reach the guest")
		return
	var balls: Array = _guest_state.get("balls", [])
	if balls.size() != 16 or Vector2(balls[0].get("position", Vector2.ZERO)).distance_to(Vector2(230.0, 250.0)) > 0.01:
		_fail("Godot Variant snapshot changed in transit")
		return
	simulation.free()

	guest.send_shot(0.42, 0.63, Vector2(-0.2, 0.35), "aurora")
	if not await _wait_for(func() -> bool: return not _host_shot.is_empty(), 10.0):
		_fail("Guest shot did not reach the host")
		return
	if not is_equal_approx(float(_host_shot.power), 0.63) or Vector2(_host_shot.spin).distance_to(Vector2(-0.2, 0.35)) > 0.001:
		_fail("Shot values changed in transit")
		return

	host.disconnect_session()
	guest.disconnect_session()
	print("GODOT ONLINE RELAY SMOKE: PASS • room code, snapshot and shot")
	quit(0)

func _wait_for(predicate: Callable, timeout_seconds: float) -> bool:
	var deadline := Time.get_ticks_msec() + int(timeout_seconds * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if predicate.call():
			return true
		await process_frame
	return false

func _on_status(message: String, is_error: bool, side: String) -> void:
	if is_error:
		push_warning("%s relay status: %s" % [side, message])

func _fail(message: String) -> void:
	_failed = true
	push_error("GODOT ONLINE RELAY SMOKE: FAIL • %s" % message)
	quit(1)
