class_name RackLayoutVariation
extends RefCounted
## Varia somente a montagem inicial. Não adiciona ruído à mira nem à física da tacada.

const LUCKY_OFFSET := Vector2(30.0, 20.0)
const LUCKY_SAFE_MARGIN := Vector2(52.0, 52.0)

static func standard_numbers(rng: RandomNumberGenerator) -> Array[int]:
	var solids: Array[int] = [2, 3, 4, 5, 6, 7]
	var stripes: Array[int] = [9, 10, 11, 12, 13, 14, 15]
	_shuffle(solids, rng)
	_shuffle(stripes, rng)
	var corners: Array[int] = [solids.pop_back(), stripes.pop_back()]
	if rng.randi_range(0, 1) == 1:
		corners.reverse()
	var remaining: Array[int] = solids + stripes
	_shuffle(remaining, rng)
	var result: Array[int] = []
	result.resize(15)
	result[0] = 1
	result[4] = 8
	result[10] = corners[0]
	result[14] = corners[1]
	var remaining_index := 0
	for index: int in range(result.size()):
		if index in [0, 4, 10, 14]:
			continue
		result[index] = remaining[remaining_index]
		remaining_index += 1
	return result

static func nine_ball_numbers(rng: RandomNumberGenerator) -> Array[int]:
	return _numbered_rack(9, 9, rng)

static func ten_ball_numbers(rng: RandomNumberGenerator) -> Array[int]:
	return _numbered_rack(10, 10, rng)

static func lucky_ball_numbers(rng: RandomNumberGenerator) -> Array[int]:
	var result: Array[int] = []
	for number: int in range(1, 16):
		result.append(number)
	_shuffle(result, rng)
	return result

static func tight_positions(base_positions: Array[Vector2], _rng: RandomNumberGenerator) -> Array[Vector2]:
	# Nos modos regulamentares a geometria deve continuar fechada. A variedade
	# vem da ordem legal das bolas e da própria tacada, nunca de folgas ocultas.
	return base_positions.duplicate()

static func lucky_positions(
	base_positions: Array[Vector2],
	rng: RandomNumberGenerator,
	table_size: Vector2,
	ball_radius: float
) -> Array[Vector2]:
	var result: Array[Vector2] = []
	var minimum_distance := ball_radius * 2.0 + 5.0
	for base_position: Vector2 in base_positions:
		var selected := base_position
		for _attempt: int in range(12):
			var candidate := base_position + Vector2(
				rng.randf_range(-LUCKY_OFFSET.x, LUCKY_OFFSET.x),
				rng.randf_range(-LUCKY_OFFSET.y, LUCKY_OFFSET.y)
			)
			candidate.x = clampf(candidate.x, LUCKY_SAFE_MARGIN.x, table_size.x - LUCKY_SAFE_MARGIN.x)
			candidate.y = clampf(candidate.y, LUCKY_SAFE_MARGIN.y, table_size.y - LUCKY_SAFE_MARGIN.y)
			var overlaps := false
			for accepted_position: Vector2 in result:
				if candidate.distance_to(accepted_position) < minimum_distance:
					overlaps = true
					break
			if not overlaps:
				selected = candidate
				break
		result.append(selected)
	return result

static func _numbered_rack(ball_count: int, center_ball: int, rng: RandomNumberGenerator) -> Array[int]:
	var remaining: Array[int] = []
	for number: int in range(2, ball_count + 1):
		if number != center_ball:
			remaining.append(number)
	_shuffle(remaining, rng)
	var result: Array[int] = []
	result.resize(ball_count)
	result[0] = 1
	result[4] = center_ball
	var remaining_index := 0
	for index: int in range(result.size()):
		if index in [0, 4]:
			continue
		result[index] = remaining[remaining_index]
		remaining_index += 1
	return result

static func _shuffle(values: Array[int], rng: RandomNumberGenerator) -> void:
	for index: int in range(values.size() - 1, 0, -1):
		var other_index := rng.randi_range(0, index)
		var temporary := values[index]
		values[index] = values[other_index]
		values[other_index] = temporary
