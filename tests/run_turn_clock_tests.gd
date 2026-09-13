extends SceneTree

var failures: Array[String] = []

func _init() -> void:
	call_deferred(&"_run")

func _run() -> void:
	_test_limit_and_pause()
	_test_player_timeout()
	_test_ai_timeout()
	_test_ordered_mode_timeout()
	_test_online_authority_and_replication()
	_test_excluded_modes()
	if failures.is_empty():
		print("TURN CLOCK: PASS • 20–30s, pausa, jogador, IA e troca de vez")
		quit(0)
	else:
		for failure: String in failures:
			push_error(failure)
		quit(1)

func _test_limit_and_pause() -> void:
	var simulation := PoolSimulation.new()
	var updates: Array[int] = []
	simulation.turn_clock_changed.connect(func(seconds: int, _limit: int, _player: int) -> void: updates.append(seconds))
	for turn_index in range(64):
		simulation._start_turn_clock(turn_index % 2)
		_expect(simulation.turn_time_limit >= 20 and simulation.turn_time_limit <= 30, "Every turn limit must stay between 20 and 30 seconds")
	simulation._start_turn_clock(0, 25)
	var before_pause := simulation.turn_time_remaining
	simulation.paused = true
	simulation._process_turn_clock(5.0)
	_expect(is_equal_approx(simulation.turn_time_remaining, before_pause), "The turn clock must pause with the match")
	simulation.paused = false
	simulation._process_turn_clock(0.25)
	_expect(updates.back() == 25, "The HUD event must update only when the displayed second changes")
	simulation._process_turn_clock(0.80)
	_expect(updates.back() == 24, "The HUD event must report the next whole second")
	simulation.free()

func _test_player_timeout() -> void:
	var simulation := PoolSimulation.new()
	simulation.rules.current_player = 0
	var expired_players: Array[int] = []
	simulation.turn_clock_expired.connect(func(player: int) -> void: expired_players.append(player))
	simulation._start_turn_clock(0, 20)
	simulation._process_turn_clock(20.1)
	_expect(expired_players == [0], "Player timeout must emit exactly once")
	_expect(simulation.rules.current_player == 1, "Player timeout must pass the turn to the AI")
	_expect(simulation.controls_locked, "Player controls must lock after timeout")
	simulation.free()

func _test_ai_timeout() -> void:
	var simulation := PoolSimulation.new()
	simulation.rules.current_player = 1
	simulation.controls_locked = true
	simulation._start_turn_clock(1, 30)
	simulation._process_turn_clock(30.1)
	_expect(simulation.rules.current_player == 0, "AI timeout must pass the turn to the player")
	_expect(not simulation.controls_locked, "Player controls must unlock after an AI timeout")
	simulation.free()

func _test_ordered_mode_timeout() -> void:
	var simulation := PoolSimulation.new()
	simulation.configure_mode(&"nine_ball")
	simulation.nine_rules.current_player = 0
	simulation._start_turn_clock(0, 22)
	simulation._process_turn_clock(22.1)
	_expect(simulation.nine_rules.current_player == 1, "Special-mode timeout must update its own rules controller")
	simulation.free()

func _test_online_authority_and_replication() -> void:
	var host := PoolSimulation.new()
	host.configure_lan(0, true)
	host._start_turn_clock(0, 24)
	host._process_turn_clock(1.1)
	var host_state := host.get_network_state()
	_expect(int(host_state.get("turn_clock_seconds", -1)) == 23, "The online host must advance the authoritative shot clock")
	var guest := PoolSimulation.new()
	guest.configure_lan(1, false)
	guest.apply_network_state(host_state)
	var replicated_seconds := float(guest.turn_time_remaining)
	_expect(bool(guest.get_turn_clock_snapshot().active) and int(guest.get_turn_clock_snapshot().seconds) == 23, "The online guest must display the host shot clock")
	guest._process_turn_clock(5.0)
	_expect(is_equal_approx(guest.turn_time_remaining, replicated_seconds), "The online guest must not expire a turn independently")
	host.rules.current_player = 0
	host._process_turn_clock(30.0)
	_expect(host.rules.current_player == 1 and host.controls_locked, "An online host timeout must pass control to the remote player without starting AI")
	host.free()
	guest.free()

func _test_excluded_modes() -> void:
	var practice := PoolSimulation.new()
	practice.configure_mode(&"practice")
	practice._start_turn_clock(0)
	_expect(not bool(practice.get_turn_clock_snapshot().active), "Free practice must not use a competitive shot clock")
	practice.free()
	var challenge := PoolSimulation.new()
	challenge.configure_mode(&"challenge")
	challenge._start_turn_clock(0)
	_expect(not bool(challenge.get_turn_clock_snapshot().active), "Procedural challenges must retain their own objective timer")
	challenge.free()

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
