extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var service := root.get_node_or_null("MultiplayerManager")
	if service == null:
		_fail("MultiplayerManager autoload was not created")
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
	service._initial_sync_accumulator = 0.0
	service._process(service.INITIAL_SYNC_RETRY_SECONDS)
	if not is_zero_approx(service._initial_sync_accumulator):
		_fail("initial state request did not retry on schedule")
		return
	service._handle_state_packet(decoded)
	if service._awaiting_initial_state:
		_fail("initial state retry remained active after snapshot confirmation")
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
	service.active = false
	service._reset_protocol_state()
	print("NETWORK SMOKE PASS: EOS protocol • snapshot=%d bytes, shot=%d bytes, cue=%d bytes, placement=%d bytes" % [packet.size(), shot_packet.size(), cue_packet.size(), placement_packet.size()])
	quit(0)

func _fail(message: String) -> void:
	push_error("NETWORK SMOKE FAIL: %s" % message)
	quit(1)
