extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var service := root.get_node_or_null("MultiplayerManager")
	if service == null:
		_fail("MultiplayerManager autoload was not created")
		return
	service.select_mode(&"mode_61")
	if service.selected_mode != &"mode_61":
		_fail("online service rejected Mode 61 selection")
		return
	service.select_mode(&"eight_ball")
	var profile_packet := PoolStateCodec.encode_profile("Rival Real", 12, 27)
	var profile_message := PoolStateCodec.decode(profile_packet)
	if profile_packet.size() > 64 or String(profile_message.get("player_name", "")) != "Rival Real" or int(profile_message.get("avatar", -1)) != 12 or int(profile_message.get("level", 0)) != 27:
		_fail("compact online profile did not survive the protocol round-trip")
		return
	var received_profiles: Array[Dictionary] = []
	service.remote_profile_received.connect(func(profile: Dictionary) -> void: received_profiles.append(profile))
	service._handle_profile_packet(profile_message)
	if received_profiles.size() != 1 or String(received_profiles[0].get("name", "")) != "Rival Real":
		_fail("remote profile was not published to the match HUD")
		return
	var chat_packet := PoolStateCodec.encode_quick_chat(3, 36)
	var chat_message := PoolStateCodec.decode(chat_packet)
	if int(chat_message.get("sequence", 0)) != 3 or int(chat_message.get("message_id", -1)) != 36 or not OnlineSocialCatalog.is_valid(36):
		_fail("quick phrase/emoji packet did not survive the compact protocol round-trip")
		return
	var received_chat: Array[int] = []
	service.quick_chat_received.connect(func(message_id: int) -> void: received_chat.append(message_id))
	service._handle_quick_chat_packet(chat_message)
	service._handle_quick_chat_packet(chat_message)
	if received_chat != [36]:
		_fail("quick chat did not reject a duplicated network packet")
		return
	var rematch_request := PoolStateCodec.decode(PoolStateCodec.encode_rematch(4, PoolStateCodec.RematchAction.REQUEST))
	var rematch_start := PoolStateCodec.decode(PoolStateCodec.encode_rematch(5, PoolStateCodec.RematchAction.START))
	if int(rematch_request.get("action", 0)) != PoolStateCodec.RematchAction.REQUEST or int(rematch_start.get("action", 0)) != PoolStateCodec.RematchAction.START:
		_fail("rematch request/start actions did not survive the protocol round-trip")
		return
	var rematch_started_count: Array[int] = [0]
	service.rematch_started.connect(func() -> void: rematch_started_count[0] += 1)
	service.active = true
	service.is_host = false
	service._handle_rematch_packet(rematch_request)
	if not bool(service.rematch_snapshot().get("remote_requested", false)):
		_fail("remote rematch intent was not retained for the result screen")
		return
	service._handle_rematch_packet(rematch_start)
	service._handle_rematch_packet(rematch_start)
	if rematch_started_count[0] != 1 or bool(service.rematch_snapshot().get("remote_requested", true)):
		_fail("rematch start was not applied exactly once or did not clear old votes")
		return
	service.active = false
	service._reset_protocol_state()
	var ping_packet := PoolStateCodec.encode_latency_probe(PoolStateCodec.PacketType.PING, 77)
	var ping_message := PoolStateCodec.decode(ping_packet)
	if int(ping_message.get("type", 0)) != PoolStateCodec.PacketType.PING or int(ping_message.get("probe_id", 0)) != 77:
		_fail("latency probe did not survive the compact protocol round-trip")
		return
	var latency_samples: Array[int] = []
	service.latency_updated.connect(func(milliseconds: int) -> void: latency_samples.append(milliseconds))
	service._pending_ping_id = 77
	service._pending_ping_started = Time.get_ticks_msec() - 48
	service._handle_latency_pong({"probe_id": 77})
	if latency_samples.size() != 1 or latency_samples[0] < 40 or service.latency_milliseconds != latency_samples[0]:
		_fail("matching PONG did not publish and retain the measured RTT")
		return
	service._pending_ping_id = 78
	service._pending_ping_started = Time.get_ticks_msec() - 300
	service._handle_latency_pong({"probe_id": 77})
	if latency_samples.size() != 1:
		_fail("stale PONG changed the visible latency")
		return
	service._reset_protocol_state()
	if service.latency_milliseconds != -1:
		_fail("latency leaked into the next online session")
		return
	var delivery_peer: EOSGMultiplayerPeer = EOSGMultiplayerPeer.new()
	delivery_peer.set_transfer_mode(MultiplayerPeer.TRANSFER_MODE_UNRELIABLE)
	delivery_peer.close()
	delivery_peer = null
	var host := PoolSimulation.new()
	host.configure_mode(&"eight_ball")
	host.configure_lan(0, true)
	host.new_match()
	host._start_turn_clock(0, 25)
	var packet := PoolStateCodec.encode_state(host.get_network_state(), 42)
	var decoded := PoolStateCodec.decode(packet)
	host.free()
	if packet.size() > PoolStateCodec.MAX_PACKET_BYTES:
		_fail("compact snapshot exceeded EOS RTC packet limit")
		return
	if int(decoded.get("sequence", 0)) != 42:
		_fail("snapshot sequence changed during codec round-trip")
		return
	var state: Dictionary = decoded.get("state", {})
	if Array(state.get("balls", [])).size() != 16:
		_fail("snapshot lost balls during codec round-trip")
		return
	if not bool(state.get("turn_clock_active", false)) or int(state.get("turn_clock_seconds", -1)) != 25 or int(state.get("turn_clock_player", -1)) != 0:
		_fail("snapshot lost the authoritative online shot clock")
		return
	var guest := PoolSimulation.new()
	guest.configure_mode(&"eight_ball")
	guest.configure_lan(1, false)
	guest.new_match()
	guest.apply_network_state(state)
	var guest_clock_before := float(guest.turn_time_remaining)
	guest._process_turn_clock(3.0)
	if not is_equal_approx(guest.turn_time_remaining, guest_clock_before):
		guest.free()
		_fail("guest advanced the host-authoritative shot clock locally")
		return
	guest.free()
	var point_host := PoolSimulation.new()
	point_host.configure_mode(&"mode_61")
	point_host.configure_lan(0, true)
	point_host.new_match()
	point_host.point_rules.scores = [37, 52]
	point_host.point_rules.largest_runs = [3, 5]
	point_host.point_rules.pocketed_counts = [4, 6]
	point_host.point_rules.shot_counts = [7, 8]
	point_host.point_rules.current_player = 1
	var point_packet := PoolStateCodec.encode_state(point_host.get_network_state(), 43)
	var maximum_state := point_host.get_network_state()
	maximum_state["status"] = "S".repeat(PoolStateCodec.MAX_STATUS_BYTES)
	var maximum_state_packet := PoolStateCodec.encode_state(maximum_state, 44)
	var point_state: Dictionary = Dictionary(PoolStateCodec.decode(point_packet).get("state", {}))
	point_host.free()
	if maximum_state_packet.size() > PoolStateCodec.MAX_STATE_PACKET_BYTES:
		_fail("worst-case Mode 61 snapshot exceeded the safe 900-byte budget")
		return
	if StringName(point_state.get("game_mode", &"")) != &"mode_61" or Array(point_state.get("point_scores", [])) != [37, 52]:
		_fail("Mode 61 score and rules were lost in the EOS snapshot")
		return
	var point_guest := PoolSimulation.new()
	point_guest.configure_mode(&"mode_61")
	point_guest.configure_lan(1, false)
	point_guest.new_match()
	point_guest.apply_network_state(point_state)
	if point_guest.point_rules.scores != [37, 52] or point_guest.point_rules.current_player != 1 or not point_guest._is_local_turn():
		point_guest.free()
		_fail("Mode 61 guest did not reproduce the authoritative score and turn")
		return
	var resync_requests: Array[int] = [0]
	point_guest.network_resync_requested.connect(func() -> void: resync_requests[0] += 1)
	point_guest._opening_draw_visible = true
	point_guest._opening_draw_phase = 2.8
	point_guest._process(1.0)
	if resync_requests[0] != 1:
		point_guest.free()
		_fail("stalled guest opening draw did not request a fresh authoritative state")
		return
	var opening_finished_state := point_state.duplicate(true)
	opening_finished_state["opening_draw_visible"] = false
	opening_finished_state["opening_draw_result_revealed"] = true
	point_guest.apply_network_state(opening_finished_state)
	if point_guest._opening_draw_visible:
		point_guest.free()
		_fail("authoritative opening completion did not release the guest overlay")
		return
	point_guest.free()
	var point_authority := PoolSimulation.new()
	point_authority.configure_mode(&"mode_61")
	point_authority.configure_lan(0, true)
	point_authority.new_match()
	point_authority.point_rules.scores = [58, 0]
	point_authority.point_rules.current_player = 0
	point_authority._rack_shot_number = 1
	point_authority._first_hit = 3
	point_authority._rail_after_contact = true
	point_authority._pocketed_this_shot = [3]
	point_authority._finish_point_race_network_shot(false)
	if not point_authority.point_rules.is_finished or point_authority.point_rules.winner != 0 or not bool(point_authority.get_network_state().get("finished", false)):
		point_authority.free()
		_fail("authoritative online Mode 61 shot did not finish at 61 points")
		return
	point_authority.free()
	var draw_authority := PoolSimulation.new()
	draw_authority.configure_mode(&"mode_61")
	draw_authority.configure_lan(0, true)
	draw_authority.new_match()
	draw_authority.point_rules.scores = [60, 59]
	draw_authority.point_rules.current_player = 1
	for draw_ball: Variant in draw_authority.balls:
		if draw_ball.number > 1:
			draw_ball.pocketed = true
	draw_authority._ball_by_number(1).pocketed = true
	draw_authority._first_hit = 1
	draw_authority._pocketed_this_shot = [1]
	draw_authority._rail_after_contact = true
	draw_authority._finish_point_race_network_shot(false)
	var draw_state := draw_authority.get_network_state()
	if not bool(draw_state.get("finished", false)) or int(draw_state.get("winner", 0)) != -1 or draw_authority._object_balls_remaining() != 0:
		draw_authority.free()
		_fail("online Mode 61 did not preserve the final 60-60 draw without reracking")
		return
	draw_authority.free()
	var shot_packet := PoolStateCodec.encode_shot(7, 0.42, 0.63, Vector2(-0.2, 0.35), "aurora", false)
	var shot := PoolStateCodec.decode(shot_packet)
	if int(shot.get("shot_id", 0)) != 7 or not is_equal_approx(float(shot.get("power", 0.0)), 0.63):
		_fail("shot event changed during codec round-trip")
		return
	var placement_packet := PoolStateCodec.encode_cue_placement(8, Vector2(245.0, 232.0), false)
	var placement_message := PoolStateCodec.decode(placement_packet)
	if int(placement_message.get("request_id", 0)) != 8 or bool(placement_message.get("committed", true)):
		_fail("cue-ball placement preview lost its commit phase")
		return
	var received_placements: Array[Dictionary] = []
	service.remote_cue_placement_received.connect(func(placement_position: Vector2, committed: bool) -> void:
		received_placements.append({"position": placement_position, "committed": committed})
	)
	service._handle_placement_packet(placement_message)
	if received_placements.size() != 1 or bool(received_placements[0].committed):
		_fail("cue-ball placement preview was not accepted in both online roles")
		return
	var cue_packet := PoolStateCodec.encode_cue_pose(9, -0.25, 0.7, Vector2(0.1, -0.2), PoolStateCodec.CuePhase.POWER, "cue_28")
	var cue_message := PoolStateCodec.decode(cue_packet)
	if int(cue_message.get("sequence", 0)) != 9 or String(cue_message.get("cosmetic_cue_id", "")) != "cue_28":
		_fail("cue preparation event lost its sequence")
		return
	if service.state_requires_reliable_delivery({"shot_active": true}) or not service.state_requires_reliable_delivery({"shot_active": false}):
		_fail("moving snapshots must avoid reliable head-of-line blocking while settled states stay reliable")
		return
	if service.cue_pose_requires_reliable_delivery(PoolStateCodec.CuePhase.POWER) or not service.cue_pose_requires_reliable_delivery(PoolStateCodec.CuePhase.END):
		_fail("continuous cue power updates must not delay the reliable release event")
		return
	service.active = true
	service.is_host = false
	service._awaiting_initial_state = true
	service._state_receiver_ready = false
	service._initial_sync_accumulator = 0.0
	service._process(service.INITIAL_SYNC_RETRY_SECONDS)
	if not is_zero_approx(service._initial_sync_accumulator):
		_fail("initial state request did not retry on schedule")
		return
	service._handle_state_packet(decoded)
	if not service._awaiting_initial_state or service._pending_received_state.is_empty():
		_fail("snapshot received before table readiness was not retained for replay")
		return
	var replayed_states: Array[Dictionary] = []
	service.state_received.connect(func(replayed_state: Dictionary) -> void: replayed_states.append(replayed_state))
	service.notify_state_receiver_ready()
	if service._awaiting_initial_state or replayed_states.size() != 1:
		_fail("table readiness did not replay the retained authoritative snapshot")
		return
	service.is_host = true
	service.send_state(state)
	if not service._awaiting_state_ack:
		_fail("authoritative snapshot was not retained until acknowledgment")
		return
	service._handle_state_ack({"sequence": service._state_sequence, "state_hash": service._last_state_hash})
	if service._awaiting_state_ack:
		_fail("snapshot retry remained active after a matching acknowledgment")
		return
	service.active = true
	service._last_received_state_sequence = 900
	service._on_session_expired()
	if service._last_received_state_sequence != 0 or not service.remote_profile.is_empty():
		_fail("expired match state leaked into the next online session")
		return
	service.active = true
	service.is_host = false
	service._state_receiver_ready = true
	service._handle_state_packet(decoded)
	if service._last_received_state_sequence != 42:
		_fail("new session rejected its first snapshot as if it belonged to the expired match")
		return
	service.active = false
	service._reset_protocol_state()
	print("NETWORK SMOKE PASS: EOS protocol • Bola 8 + Modo 61 • ping=%d bytes • chat=%d bytes • revanche=%d bytes • snapshot=%d bytes, mode61=%d bytes, worst=%d/900 bytes, profile=%d bytes, shot=%d bytes, cue=%d bytes, placement=%d bytes" % [ping_packet.size(), chat_packet.size(), PoolStateCodec.encode_rematch(1, PoolStateCodec.RematchAction.REQUEST).size(), packet.size(), point_packet.size(), maximum_state_packet.size(), profile_packet.size(), shot_packet.size(), cue_packet.size(), placement_packet.size()])
	quit(0)

func _fail(message: String) -> void:
	push_error("NETWORK SMOKE FAIL: %s" % message)
	quit(1)
