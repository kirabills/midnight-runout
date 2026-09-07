class_name ChallengeValidator
extends RefCounted

const TABLE_SIZE := Vector2(1000.0, 500.0)
const BALL_RADIUS := 12.0
const SAFE_MARGIN := 34.0
const MIN_DISTANCE := BALL_RADIUS * 2.35
const POCKETS: Array[Vector2] = [Vector2.ZERO, Vector2(500.0, 0.0), Vector2(1000.0, 0.0), Vector2(0.0, 500.0), Vector2(500.0, 500.0), Vector2(1000.0, 500.0)]

static func validate(challenge: Dictionary) -> Dictionary:
	var errors: Array[String] = []
	var layout: Dictionary = challenge.get("layout", {})
	var cue: Vector2 = _position(layout.get("cue", []))
	var balls: Array = layout.get("balls", [])
	var target_numbers: Array[int] = []
	for target_number_value: Variant in challenge.get("target_numbers", []):
		target_numbers.append(int(target_number_value))
	if not _inside(cue):
		errors.append("cue_out_of_bounds")
	if balls.is_empty() and not target_numbers.has(0):
		errors.append("missing_targets")
	if target_numbers.is_empty():
		errors.append("missing_target_numbers")
	var positions: Array[Vector2] = [cue]
	var numbers: Dictionary = {0:true}
	for ball_value: Variant in balls:
		if not ball_value is Dictionary:
			errors.append("invalid_ball")
			continue
		var ball: Dictionary = ball_value
		var number: int = int(ball.get("number", 0))
		var position: Vector2 = _position(ball.get("position", []))
		if number < 1 or number > 15 or numbers.has(number):
			errors.append("invalid_ball_number")
		numbers[number] = true
		if not _inside(position):
			errors.append("ball_out_of_bounds")
		for other: Vector2 in positions:
			if position.distance_to(other) < MIN_DISTANCE:
				errors.append("overlap")
				break
		positions.append(position)
	for target_number_check: int in target_numbers:
		if not numbers.has(target_number_check):
			errors.append("missing_target_ball")
	if int(challenge.get("shot_limit", 0)) < 1:
		errors.append("invalid_shot_limit")
	if String(challenge.get("type", "")) == "one_shot" and target_numbers.size() > 1:
		errors.append("impossible_one_shot")
	var modifiers: Array = challenge.get("modifiers", [])
	if modifiers.has("bank_required") and balls.is_empty() and not target_numbers.has(0):
		errors.append("bank_without_target")
	if modifiers.has("bank_required") and modifiers.has("no_rails"):
		errors.append("conflicting_cushion_rules")
	var required_pocket: int = int(challenge.get("required_pocket", -1))
	if required_pocket < -1 or required_pocket > 5:
		errors.append("invalid_required_pocket")
	var accessible_targets: Array[int] = target_numbers.duplicate()
	if modifiers.has("order_required") and not accessible_targets.is_empty():
		accessible_targets.sort()
		accessible_targets.resize(1)
	if errors.is_empty() and not _has_accessible_target(cue, balls, accessible_targets, required_pocket):
		errors.append("no_accessible_target")
	return {"valid":errors.is_empty(), "errors":errors}

static func _inside(position: Vector2) -> bool:
	return position.x >= SAFE_MARGIN and position.x <= TABLE_SIZE.x - SAFE_MARGIN and position.y >= SAFE_MARGIN and position.y <= TABLE_SIZE.y - SAFE_MARGIN

static func _position(value: Variant) -> Vector2:
	if value is Array and value.size() >= 2:
		return Vector2(float(value[0]), float(value[1]))
	return Vector2(-9999.0, -9999.0)

static func _has_accessible_target(cue: Vector2, balls: Array, target_numbers: Array, required_pocket: int = -1) -> bool:
	if target_numbers.has(0):
		return required_pocket >= 0 and _segment_clear(cue, POCKETS[required_pocket], balls, -1)
	for ball_value: Variant in balls:
		if not ball_value is Dictionary:
			continue
		if not target_numbers.has(int(Dictionary(ball_value).get("number", 0))):
			continue
		var target: Vector2 = _position(Dictionary(ball_value).get("position", []))
		if not _segment_clear(cue, target, balls, int(Dictionary(ball_value).get("number", 0))):
			continue
		for pocket_index in range(POCKETS.size()):
			if required_pocket >= 0 and pocket_index != required_pocket:
				continue
			var pocket: Vector2 = POCKETS[pocket_index]
			var ghost: Vector2 = target - target.direction_to(pocket) * BALL_RADIUS * 2.0
			if not _inside(ghost) or cue.direction_to(ghost).dot(target.direction_to(pocket)) < 0.15:
				continue
			var number: int = int(Dictionary(ball_value).get("number", 0))
			if _segment_clear(cue, ghost, balls, number) and _segment_clear(target, pocket, balls, number):
				return true
	return false

static func _segment_clear(start: Vector2, finish: Vector2, balls: Array, ignored_number: int) -> bool:
	var segment: Vector2 = finish - start
	var length_squared: float = segment.length_squared()
	if length_squared < 1.0:
		return false
	for ball_value: Variant in balls:
		if not ball_value is Dictionary or int(Dictionary(ball_value).get("number", 0)) == ignored_number:
			continue
		var blocker: Vector2 = _position(Dictionary(ball_value).get("position", []))
		var ratio: float = clampf((blocker - start).dot(segment) / length_squared, 0.0, 1.0)
		if blocker.distance_to(start + segment * ratio) < MIN_DISTANCE:
			return false
	return true
