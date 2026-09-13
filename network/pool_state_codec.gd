class_name PoolStateCodec
extends RefCounted

## Binary protocol kept deliberately small enough for the EOS RTC data-channel
## hard limit (1,170 bytes). Physics stays authoritative on the host; clients
## only need visual transforms plus the rule state required by the HUD.

const MAGIC_A := 0x4D # M
const MAGIC_B := 0x52 # R
const VERSION := 3
const MAX_PACKET_BYTES := 1170
const MAX_STATUS_BYTES := 160
const ROOM_CODE_LENGTH := 6
const ROOM_ALPHABET := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"

enum PacketType {
	STATE = 1,
	SHOT = 2,
	CUE_PLACEMENT = 3,
	CUE_POSE = 4,
	SYNC_REQUEST = 5,
	STATE_ACK = 6,
	PING = 7,
	PONG = 8,
}

enum CuePhase {
	PREPARE = 0,
	AIM = 1,
	POWER = 2,
	STRIKE = 3,
	END = 4,
}

static func encode_state(state: Dictionary, sequence: int) -> PackedByteArray:
	var buffer := _new_buffer(PacketType.STATE)
	buffer.put_u32(sequence & 0xFFFFFFFF)
	buffer.put_u32(Time.get_ticks_msec() & 0xFFFFFFFF)
	var flags := 0
	if bool(state.get("shot_active", false)):
		flags |= 1
	if bool(state.get("ball_in_hand", false)):
		flags |= 2
	if bool(state.get("finished", false)):
		flags |= 4
	if bool(state.get("opening_placement_active", false)):
		flags |= 8
	if bool(state.get("opening_draw_visible", false)):
		flags |= 16
	if bool(state.get("opening_draw_result_revealed", false)):
		flags |= 32
	if bool(state.get("turn_clock_active", false)):
		flags |= 64
	buffer.put_u8(flags)
	buffer.put_u8(clampi(int(state.get("current_player", 0)), 0, 1))
	var groups: Array = state.get("groups", [0, 0])
	buffer.put_u8(clampi(int(groups[0]) if groups.size() > 0 else 0, 0, 255))
	buffer.put_u8(clampi(int(groups[1]) if groups.size() > 1 else 0, 0, 255))
	var winner := clampi(int(state.get("winner", -1)), -1, 1)
	buffer.put_u8(255 if winner < 0 else winner)
	buffer.put_u16(clampi(int(state.get("rack_shot_number", 0)), 0, 65535))
	buffer.put_u8(clampi(int(state.get("opening_player", 0)), 0, 1))
	buffer.put_float(float(state.get("opening_draw_phase", 0.0)))
	buffer.put_float(float(state.get("aim_angle", 0.0)))
	buffer.put_float(clampf(float(state.get("cue_pull", 0.0)), 0.0, 1.0))
	buffer.put_u8(clampi(int(state.get("turn_clock_seconds", 0)), 0, 255))
	buffer.put_u8(clampi(int(state.get("turn_clock_limit", 0)), 0, 255))
	buffer.put_u8(clampi(int(state.get("turn_clock_player", 0)), 0, 1))
	buffer.put_u16(clampi(int(state.get("pocketed_count", 0)), 0, 65535))
	_put_short_string(buffer, String(state.get("status", "")), MAX_STATUS_BYTES)

	var balls: Array = state.get("balls", [])
	buffer.put_u8(mini(balls.size(), 16))
	for index in range(mini(balls.size(), 16)):
		var ball: Dictionary = balls[index]
		buffer.put_u8(clampi(int(ball.get("number", index)), 0, 255))
		buffer.put_u8(1 if bool(ball.get("pocketed", false)) else 0)
		var position := Vector2(ball.get("position", Vector2.ZERO))
		buffer.put_float(position.x)
		buffer.put_float(position.y)
		buffer.put_float(float(ball.get("rotation", 0.0)))
		var orientation := Quaternion(ball.get("orientation", Quaternion())).normalized()
		buffer.put_float(orientation.x)
		buffer.put_float(orientation.y)
		buffer.put_float(orientation.z)
		buffer.put_float(orientation.w)
		buffer.put_float(float(ball.get("visual_rotation_angle", 0.0)))
		buffer.put_float(float(ball.get("visual_roll_axis_angle", 0.0)))
	return _finish_packet(buffer)

static func encode_shot(shot_id: int, angle: float, power: float, spin: Vector2, cue_id: String, authoritative: bool) -> PackedByteArray:
	var buffer := _new_buffer(PacketType.SHOT)
	buffer.put_u32(shot_id & 0xFFFFFFFF)
	buffer.put_u32(Time.get_ticks_msec() & 0xFFFFFFFF)
	buffer.put_u8(1 if authoritative else 0)
	buffer.put_float(angle)
	buffer.put_float(clampf(power, 0.0, 1.0))
	buffer.put_float(spin.x)
	buffer.put_float(spin.y)
	_put_short_string(buffer, cue_id, 64)
	return _finish_packet(buffer)

static func encode_cue_placement(request_id: int, position: Vector2, committed: bool = true) -> PackedByteArray:
	var buffer := _new_buffer(PacketType.CUE_PLACEMENT)
	buffer.put_u32(request_id & 0xFFFFFFFF)
	buffer.put_float(position.x)
	buffer.put_float(position.y)
	buffer.put_u8(1 if committed else 0)
	return _finish_packet(buffer)

static func encode_cue_pose(sequence: int, angle: float, power: float, spin: Vector2, phase: int, cosmetic_cue_id: String = "") -> PackedByteArray:
	var buffer := _new_buffer(PacketType.CUE_POSE)
	buffer.put_u32(sequence & 0xFFFFFFFF)
	buffer.put_u8(clampi(phase, CuePhase.PREPARE, CuePhase.END))
	buffer.put_float(angle)
	buffer.put_float(clampf(power, 0.0, 1.0))
	buffer.put_float(spin.x)
	buffer.put_float(spin.y)
	_put_short_string(buffer, cosmetic_cue_id, 48)
	return _finish_packet(buffer)

static func encode_sync_request(last_sequence: int) -> PackedByteArray:
	var buffer := _new_buffer(PacketType.SYNC_REQUEST)
	buffer.put_u32(last_sequence & 0xFFFFFFFF)
	return _finish_packet(buffer)

static func encode_state_ack(sequence: int, state_hash: int) -> PackedByteArray:
	var buffer := _new_buffer(PacketType.STATE_ACK)
	buffer.put_u32(sequence & 0xFFFFFFFF)
	buffer.put_u32(state_hash & 0xFFFFFFFF)
	return _finish_packet(buffer)

static func encode_latency_probe(packet_type: int, probe_id: int) -> PackedByteArray:
	var buffer := _new_buffer(packet_type)
	buffer.put_u32(probe_id & 0xFFFFFFFF)
	return _finish_packet(buffer)

static func decode(packet: PackedByteArray) -> Dictionary:
	if packet.size() < 8 or packet.size() > MAX_PACKET_BYTES:
		return {}
	var expected_hash := _read_u32_at_end(packet)
	var payload := packet.slice(0, packet.size() - 4)
	if _hash_bytes(payload) != expected_hash:
		return {}
	var buffer := StreamPeerBuffer.new()
	buffer.big_endian = false
	buffer.data_array = payload
	if buffer.get_u8() != MAGIC_A or buffer.get_u8() != MAGIC_B or buffer.get_u8() != VERSION:
		return {}
	var packet_type := buffer.get_u8()
	var decoded := {"type": packet_type, "hash": expected_hash}
	match packet_type:
		PacketType.STATE:
			decoded.merge(_decode_state(buffer), true)
		PacketType.SHOT:
			decoded["shot_id"] = buffer.get_u32()
			decoded["timestamp"] = buffer.get_u32()
			decoded["authoritative"] = buffer.get_u8() == 1
			decoded["angle"] = buffer.get_float()
			decoded["power"] = buffer.get_float()
			decoded["spin"] = Vector2(buffer.get_float(), buffer.get_float())
			decoded["cue_id"] = _get_short_string(buffer, 64)
		PacketType.CUE_PLACEMENT:
			decoded["request_id"] = buffer.get_u32()
			decoded["position"] = Vector2(buffer.get_float(), buffer.get_float())
			decoded["committed"] = buffer.get_u8() == 1
		PacketType.CUE_POSE:
			decoded["sequence"] = buffer.get_u32()
			decoded["phase"] = buffer.get_u8()
			decoded["angle"] = buffer.get_float()
			decoded["power"] = buffer.get_float()
			decoded["spin"] = Vector2(buffer.get_float(), buffer.get_float())
			decoded["cosmetic_cue_id"] = _get_short_string(buffer, 48)
		PacketType.SYNC_REQUEST:
			decoded["last_sequence"] = buffer.get_u32()
		PacketType.STATE_ACK:
			decoded["sequence"] = buffer.get_u32()
			decoded["state_hash"] = buffer.get_u32()
		PacketType.PING, PacketType.PONG:
			decoded["probe_id"] = buffer.get_u32()
		_:
			return {}
	return decoded

static func packet_hash(packet: PackedByteArray) -> int:
	if packet.size() < 4:
		return 0
	return _read_u32_at_end(packet)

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

static func _decode_state(buffer: StreamPeerBuffer) -> Dictionary:
	var sequence := buffer.get_u32()
	var timestamp := buffer.get_u32()
	var flags := buffer.get_u8()
	var current_player := buffer.get_u8()
	var groups := [buffer.get_u8(), buffer.get_u8()]
	var winner_encoded := buffer.get_u8()
	var rack_shot_number := buffer.get_u16()
	var opening_player := buffer.get_u8()
	var opening_draw_phase := buffer.get_float()
	var aim_angle := buffer.get_float()
	var cue_pull := buffer.get_float()
	var turn_clock_seconds := buffer.get_u8()
	var turn_clock_limit := buffer.get_u8()
	var turn_clock_player := buffer.get_u8()
	var pocketed_count := buffer.get_u16()
	var status := _get_short_string(buffer, MAX_STATUS_BYTES)
	var ball_count := mini(buffer.get_u8(), 16)
	var balls: Array[Dictionary] = []
	for _index in range(ball_count):
		var number := buffer.get_u8()
		var ball_flags := buffer.get_u8()
		var position := Vector2(buffer.get_float(), buffer.get_float())
		var rotation := buffer.get_float()
		var orientation := Quaternion(buffer.get_float(), buffer.get_float(), buffer.get_float(), buffer.get_float()).normalized()
		balls.append({
			"number": number,
			"position": position,
			"velocity": Vector2.ZERO,
			"spin": Vector2.ZERO,
			"angular_velocity": Vector3.ZERO,
			"orientation": orientation,
			"visual_rotation_angle": buffer.get_float(),
			"visual_roll_axis_angle": buffer.get_float(),
			"motion_state": &"MOVING" if (flags & 1) != 0 else &"SLEEPING",
			"rotation": rotation,
			"pocketed": (ball_flags & 1) != 0,
		})
	return {
		"sequence": sequence,
		"timestamp": timestamp,
		"state": {
			"balls": balls,
			"current_player": current_player,
			"groups": groups,
			"winner": -1 if winner_encoded == 255 else winner_encoded,
			"finished": (flags & 4) != 0,
			"shot_active": (flags & 1) != 0,
			"ball_in_hand": (flags & 2) != 0,
			"rack_shot_number": rack_shot_number,
			"opening_player": opening_player,
			"opening_placement_active": (flags & 8) != 0,
			"opening_draw_visible": (flags & 16) != 0,
			"opening_draw_result_revealed": (flags & 32) != 0,
			"opening_draw_phase": opening_draw_phase,
			"aim_angle": aim_angle,
			"cue_pull": cue_pull,
			"turn_clock_active": (flags & 64) != 0,
			"turn_clock_seconds": turn_clock_seconds if (flags & 64) != 0 else -1,
			"turn_clock_limit": turn_clock_limit,
			"turn_clock_player": turn_clock_player,
			"status": status,
			"pocketed_count": pocketed_count,
		},
	}

static func _new_buffer(packet_type: int) -> StreamPeerBuffer:
	var buffer := StreamPeerBuffer.new()
	buffer.big_endian = false
	buffer.put_u8(MAGIC_A)
	buffer.put_u8(MAGIC_B)
	buffer.put_u8(VERSION)
	buffer.put_u8(packet_type)
	return buffer

static func _finish_packet(buffer: StreamPeerBuffer) -> PackedByteArray:
	var payload := buffer.data_array
	buffer.seek(buffer.get_size())
	buffer.put_u32(_hash_bytes(payload))
	return buffer.data_array

static func _put_short_string(buffer: StreamPeerBuffer, value: String, maximum_bytes: int) -> void:
	var bytes := value.to_utf8_buffer()
	if bytes.size() > maximum_bytes:
		bytes = bytes.slice(0, maximum_bytes)
	buffer.put_u8(bytes.size())
	for byte in bytes:
		buffer.put_u8(byte)

static func _get_short_string(buffer: StreamPeerBuffer, maximum_bytes: int) -> String:
	var length := mini(buffer.get_u8(), maximum_bytes)
	var bytes := PackedByteArray()
	bytes.resize(length)
	for index in range(length):
		bytes[index] = buffer.get_u8()
	return bytes.get_string_from_utf8()

static func _read_u32_at_end(packet: PackedByteArray) -> int:
	var size := packet.size()
	return packet.decode_u32(size - 4)

static func _hash_bytes(bytes: PackedByteArray) -> int:
	var value := 2166136261
	for byte in bytes:
		value = ((value ^ int(byte)) * 16777619) & 0xFFFFFFFF
	return value
