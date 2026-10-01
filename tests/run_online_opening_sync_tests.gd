extends SceneTree

const TEST_TIMEOUT_SECONDS := 4.5

var _sequence := 0
var _relayed_states: Array[Dictionary] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var eight_ball := await _exercise_opening(&"eight_ball")
	if not bool(eight_ball.get("passed", false)):
		_fail("Bola 8 não concluiu a abertura: %s" % JSON.stringify(eight_ball))
		return
	var mode_61 := await _exercise_opening(&"mode_61")
	if not bool(mode_61.get("passed", false)):
		_fail("Modo 61 divergiu do Bola 8: %s" % JSON.stringify(mode_61))
		return
	print("ONLINE OPENING SYNC PASS: Bola 8 e Modo 61 encerraram o sorteio no host e no cliente • bola8=%s • modo61=%s" % [JSON.stringify(eight_ball), JSON.stringify(mode_61)])
	quit(0)

func _exercise_opening(mode: StringName) -> Dictionary:
	_sequence = 0
	_relayed_states.clear()
	var guest := PoolSimulation.new()
	guest.name = "Guest_%s" % mode
	guest.configure_mode(mode)
	guest.configure_lan(1, false)
	root.add_child(guest)
	var host := PoolSimulation.new()
	host.name = "Host_%s" % mode
	host.configure_mode(mode)
	host.configure_lan(0, true)
	host.network_state_ready.connect(func(state: Dictionary) -> void:
		_sequence += 1
		var packet := PoolStateCodec.encode_state(state, _sequence)
		var decoded := PoolStateCodec.decode(packet)
		var relayed_state: Dictionary = decoded.get("state", {})
		_relayed_states.append(relayed_state.duplicate(true))
		guest.apply_network_state(relayed_state)
	)
	root.add_child(host)
	var started_msec := Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started_msec) / 1000.0 < TEST_TIMEOUT_SECONDS and (host._opening_draw_visible or guest._opening_draw_visible):
		await process_frame
	var elapsed := float(Time.get_ticks_msec() - started_msec) / 1000.0
	var final_state := host.get_network_state()
	var result := {
		"passed": (
			not host._opening_draw_visible
			and not guest._opening_draw_visible
			and guest.opening_player == host.opening_player
			and guest.ball_in_hand == host.ball_in_hand
			and guest.controls_locked == (host.opening_player != guest.local_player)
		),
		"mode": String(mode),
		"states": _relayed_states.size(),
		"host_visible": host._opening_draw_visible,
		"guest_visible": guest._opening_draw_visible,
		"host_player": host.opening_player,
		"guest_player": guest.opening_player,
		"host_ball_in_hand": host.ball_in_hand,
		"guest_ball_in_hand": guest.ball_in_hand,
		"final_status": String(final_state.get("status", "")),
		"elapsed": elapsed,
	}
	host.queue_free()
	guest.queue_free()
	await process_frame
	return result

func _fail(message: String) -> void:
	push_error("ONLINE OPENING SYNC FAIL: %s" % message)
	quit(1)
