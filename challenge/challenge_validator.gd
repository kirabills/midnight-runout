class_name ChallengeValidator
extends RefCounted

const FAMILY_CATALOG := preload("res://challenge/challenge_family_catalog.gd")

const TABLE_SIZE := Vector2(1000.0, 500.0)
const BALL_RADIUS := 12.0
const SAFE_MARGIN := 34.0
const MIN_DISTANCE := BALL_RADIUS * 2.35
const MIN_OBSTACLE_RADIUS := 16.0
const MAX_OBSTACLE_RADIUS := 26.0
const POCKETS: Array[Vector2] = [Vector2.ZERO, Vector2(500.0, 0.0), Vector2(1000.0, 0.0), Vector2(0.0, 500.0), Vector2(500.0, 500.0), Vector2(1000.0, 500.0)]

static func validate(challenge: Dictionary) -> Dictionary:
	var errors: Array[String] = []
	var layout: Dictionary = challenge.get("layout", {})
	var cue: Vector2 = _position(layout.get("cue", []))
	var balls: Array = layout.get("balls", [])
	var obstacles: Array = layout.get("obstacles", [])
	var rules_version: int = int(challenge.get("rules_version", 0))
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
		if rules_version >= 5 and not target_numbers.has(number):
			errors.append("unexpected_non_target_ball")
		numbers[number] = true
		if not _inside(position):
			errors.append("ball_out_of_bounds")
		for other: Vector2 in positions:
			if position.distance_to(other) < MIN_DISTANCE:
				errors.append("overlap")
				break
		positions.append(position)
	var obstacle_ids: Dictionary = {}
	var obstacle_shapes: Array[Dictionary] = []
	for obstacle_value: Variant in obstacles:
		if not obstacle_value is Dictionary:
			errors.append("invalid_obstacle")
			continue
		var obstacle: Dictionary = obstacle_value
		var obstacle_id: String = String(obstacle.get("id", ""))
		var obstacle_position: Vector2 = _position(obstacle.get("position", []))
		var obstacle_radius: float = float(obstacle.get("radius", 0.0))
		if obstacle_id.is_empty() or obstacle_ids.has(obstacle_id):
			errors.append("invalid_obstacle_id")
		obstacle_ids[obstacle_id] = true
		if String(obstacle.get("type", "")) != "static_bumper":
			errors.append("invalid_obstacle_type")
		if obstacle_radius < MIN_OBSTACLE_RADIUS or obstacle_radius > MAX_OBSTACLE_RADIUS:
			errors.append("invalid_obstacle_radius")
		if not _inside_with_margin(obstacle_position, obstacle_radius + BALL_RADIUS):
			errors.append("obstacle_out_of_bounds")
		for ball_position: Vector2 in positions:
			if obstacle_position.distance_to(ball_position) < obstacle_radius + BALL_RADIUS + 3.0:
				errors.append("obstacle_ball_overlap")
				break
		for other_obstacle: Dictionary in obstacle_shapes:
			if obstacle_position.distance_to(Vector2(other_obstacle.position)) < obstacle_radius + float(other_obstacle.radius) + 4.0:
				errors.append("obstacle_overlap")
				break
		obstacle_shapes.append({"position":obstacle_position, "radius":obstacle_radius})
	if rules_version >= 5 and int(challenge.get("obstacle_count", obstacles.size())) != obstacles.size():
		errors.append("obstacle_count_mismatch")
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
	var family_id: String = String(challenge.get("family_id", challenge.get("type", "")))
	if rules_version >= 4 and family_id not in FAMILY_CATALOG.FAMILY_IDS:
		errors.append("invalid_family")
	var target_zone: Dictionary = challenge.get("target_zone", {})
	if family_id in ["cue_control", "spin_control"] or bool(challenge.get("require_target_zone", false)):
		if target_zone.is_empty():
			errors.append("missing_target_zone")
		else:
			var zone_center: Vector2 = _position(target_zone.get("center", []))
			var zone_radius: float = float(target_zone.get("radius", 0.0))
			if not _inside(zone_center):
				errors.append("zone_out_of_bounds")
			if zone_radius < 54.0 or zone_radius > 125.0:
				errors.append("invalid_zone_radius")
	if family_id == "time_control":
		if int(challenge.get("time_limit", 0)) <= 0:
			errors.append("missing_time_limit")
		if float(challenge.get("time_bonus_per_pot", 0.0)) <= 0.0:
			errors.append("missing_time_bonus")
	var bonus_zone: Dictionary = challenge.get("bonus_zone", {})
	if not bonus_zone.is_empty():
		var bonus_center: Vector2 = _position(bonus_zone.get("center", []))
		var bonus_radius: float = float(bonus_zone.get("radius", 0.0))
		if not _inside(bonus_center) or bonus_radius < 54.0 or bonus_radius > 125.0:
			errors.append("invalid_bonus_zone")
	if rules_version >= 4 and Array(challenge.get("star_criteria", [])).size() != 3:
		errors.append("invalid_star_criteria")
	var accessible_targets: Array[int] = target_numbers.duplicate()
	if modifiers.has("order_required") and not accessible_targets.is_empty():
		accessible_targets.sort()
		accessible_targets.resize(1)
	if errors.is_empty() and not _has_accessible_target(cue, balls, obstacles, accessible_targets, required_pocket):
		errors.append("no_accessible_target")
	return {"valid":errors.is_empty(), "errors":errors}

static func _inside(position: Vector2) -> bool:
	return position.x >= SAFE_MARGIN and position.x <= TABLE_SIZE.x - SAFE_MARGIN and position.y >= SAFE_MARGIN and position.y <= TABLE_SIZE.y - SAFE_MARGIN

static func _inside_with_margin(position: Vector2, margin: float) -> bool:
	return position.x >= margin and position.x <= TABLE_SIZE.x - margin and position.y >= margin and position.y <= TABLE_SIZE.y - margin

static func _position(value: Variant) -> Vector2:
	if value is Array and value.size() >= 2:
		return Vector2(float(value[0]), float(value[1]))
	return Vector2(-9999.0, -9999.0)

static func _has_accessible_target(cue: Vector2, balls: Array, obstacles: Array, target_numbers: Array, required_pocket: int = -1) -> bool:
	if target_numbers.has(0):
		return required_pocket >= 0 and _segment_clear(cue, POCKETS[required_pocket], balls, obstacles, -1)
	for ball_value: Variant in balls:
		if not ball_value is Dictionary:
			continue
		if not target_numbers.has(int(Dictionary(ball_value).get("number", 0))):
			continue
		var target: Vector2 = _position(Dictionary(ball_value).get("position", []))
		if not _segment_clear(cue, target, balls, obstacles, int(Dictionary(ball_value).get("number", 0))):
			continue
		for pocket_index in range(POCKETS.size()):
			if required_pocket >= 0 and pocket_index != required_pocket:
				continue
			var pocket: Vector2 = POCKETS[pocket_index]
			var ghost: Vector2 = target - target.direction_to(pocket) * BALL_RADIUS * 2.0
			if not _inside(ghost) or cue.direction_to(ghost).dot(target.direction_to(pocket)) < 0.15:
				continue
			var number: int = int(Dictionary(ball_value).get("number", 0))
			if _segment_clear(cue, ghost, balls, obstacles, number) and _segment_clear(target, pocket, balls, obstacles, number):
				return true
	return false

static func _segment_clear(start: Vector2, finish: Vector2, balls: Array, obstacles: Array, ignored_number: int) -> bool:
	var segment: Vector2 = finish - start
	var length_squared: float = segment.length_squared()
	if length_squared < 1.0:
		return false
	for ball_value: Variant in balls:
		if not ball_value is Dictionary or int(Dictionary(ball_value).get("number", 0)) == ignored_number:
			continue
		var other_ball: Vector2 = _position(Dictionary(ball_value).get("position", []))
		var ratio: float = clampf((other_ball - start).dot(segment) / length_squared, 0.0, 1.0)
		if other_ball.distance_to(start + segment * ratio) < MIN_DISTANCE:
			return false
	for obstacle_value: Variant in obstacles:
		if not obstacle_value is Dictionary:
			continue
		var obstacle_position: Vector2 = _position(Dictionary(obstacle_value).get("position", []))
		var obstacle_radius: float = float(Dictionary(obstacle_value).get("radius", 18.0))
		var ratio: float = clampf((obstacle_position - start).dot(segment) / length_squared, 0.0, 1.0)
		if obstacle_position.distance_to(start + segment * ratio) < obstacle_radius + BALL_RADIUS:
			return false
	return true
