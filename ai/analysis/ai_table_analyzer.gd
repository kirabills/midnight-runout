class_name AITableAnalyzer
extends RefCounted

# Cache simples de cluster_pairs: evita recomputar O(n²) entre turnos
# quando as bolas não se moveram (hash das posições ativas)
var _cluster_cache_key: int = -1
var _cluster_cache_value: int = 0

func analyze(balls: Array, legal_numbers: Array[int], pockets: Array[Vector2], radius: float, table_size: Vector2, context: Dictionary = {}) -> Dictionary:
	var snapshot: Array[Dictionary] = []
	var active_objects := 0
	for source: Variant in balls:
		if source == null:
			continue
		var entry := {
			"number": int(source.number),
			"position": Vector2(source.position),
			"pocketed": bool(source.pocketed),
		}
		snapshot.append(entry)
		if int(source.number) != 0 and not bool(source.pocketed):
			active_objects += 1

	# Gera chave de cache baseada em hash das posições e contagem de bolas ativas
	var cache_key := active_objects * 100003
	for entry: Dictionary in snapshot:
		if not bool(entry.pocketed) and int(entry.number) != 0:
			var pos := Vector2(entry.position)
			cache_key ^= hash(Vector2i(roundi(pos.x), roundi(pos.y)))

	var cluster_pairs: int
	if cache_key == _cluster_cache_key:
		cluster_pairs = _cluster_cache_value
	else:
		cluster_pairs = 0
		var cluster_radius_sq := radius * radius * 3.15 * 3.15
		for first in range(snapshot.size()):
			if bool(snapshot[first].pocketed) or int(snapshot[first].number) == 0:
				continue
			for second in range(first + 1, snapshot.size()):
				if bool(snapshot[second].pocketed) or int(snapshot[second].number) == 0:
					continue
				# Usa distance_squared para evitar sqrt() — mais rápido
				if Vector2(snapshot[first].position).distance_squared_to(Vector2(snapshot[second].position)) < cluster_radius_sq:
					cluster_pairs += 1
		_cluster_cache_key = cache_key
		_cluster_cache_value = cluster_pairs

	var cue := find_ball({"balls": snapshot}, 0)
	var complexity := clampf((float(active_objects) + float(cluster_pairs) * 1.7 + float(legal_numbers.size()) * 0.5) / 24.0, 0.0, 1.0)
	return {
		"balls": snapshot,
		"cue": cue,
		"legal_numbers": legal_numbers.duplicate(),
		"pockets": pockets.duplicate(),
		"radius": radius,
		"table_size": table_size,
		"active_objects": active_objects,
		"cluster_pairs": cluster_pairs,
		"complexity": complexity,
		"mode": StringName(context.get("mode", &"eight_ball")),
		"current_player": int(context.get("current_player", 1)),
		"groups": Array(context.get("groups", [])),
		"is_break": bool(context.get("is_break", false)),
		"point_scores": Array(context.get("point_scores", [0, 0])).duplicate(),
		"target_score": int(context.get("target_score", 61)),
		"lucky_target": int(context.get("lucky_target", -1)),
		"avoid_wrong_pockets": bool(context.get("avoid_wrong_pockets", false)),
	}

func find_ball(table: Dictionary, number: int) -> Dictionary:
	for ball_value: Variant in Array(table.get("balls", [])):
		var ball: Dictionary = ball_value
		if int(ball.get("number", -1)) == number:
			return ball
	return {}

func is_path_clear(start: Vector2, finish: Vector2, table: Dictionary, ignored: Array[int], clearance: float) -> bool:
	return path_min_clearance(start, finish, table, ignored) >= clearance

func path_min_clearance(start: Vector2, finish: Vector2, table: Dictionary, ignored: Array[int]) -> float:
	var segment := finish - start
	var length_squared := segment.length_squared()
	if length_squared < 0.001:
		return INF
	var minimum := INF
	for ball_value: Variant in Array(table.get("balls", [])):
		var ball: Dictionary = ball_value
		if bool(ball.get("pocketed", false)) or ignored.has(int(ball.get("number", -1))):
			continue
		var position := Vector2(ball.position)
		var projection := (position - start).dot(segment) / length_squared
		if projection <= 0.0 or projection >= 1.0:
			continue
		minimum = minf(minimum, position.distance_to(start + segment * projection))
	return minimum

func distance_to_nearest_pocket(position: Vector2, table: Dictionary) -> float:
	var nearest := INF
	for pocket: Vector2 in Array(table.get("pockets", [])):
		nearest = minf(nearest, position.distance_to(pocket))
	return nearest

func distance_to_nearest_rail(position: Vector2, table: Dictionary) -> float:
	var size := Vector2(table.get("table_size", Vector2(1000, 500)))
	return minf(minf(position.x, size.x - position.x), minf(position.y, size.y - position.y))

func in_playable_bounds(position: Vector2, table: Dictionary, margin: float = 0.0) -> bool:
	var radius := float(table.get("radius", 12.0)) + margin
	var size := Vector2(table.get("table_size", Vector2(1000, 500)))
	return position.x >= radius and position.x <= size.x - radius and position.y >= radius and position.y <= size.y - radius

func next_shot_quality(cue_position: Vector2, table: Dictionary, removed_numbers: Array[int] = []) -> float:
	var best := 0.0
	var radius := float(table.get("radius", 12.0))
	for ball_value: Variant in Array(table.get("balls", [])):
		var ball: Dictionary = ball_value
		var number := int(ball.number)
		if number == 0 or removed_numbers.has(number) or bool(ball.pocketed):
			continue
		for pocket: Vector2 in Array(table.get("pockets", [])):
			var target_position := Vector2(ball.position)
			var target_to_pocket := pocket - target_position
			if target_to_pocket.length_squared() < 1.0:
				continue
			var ghost := target_position - target_to_pocket.normalized() * radius * 2.0
			var ignored: Array[int] = [0, number]
			for removed_number in removed_numbers:
				if not ignored.has(removed_number):
					ignored.append(removed_number)
			if not is_path_clear(cue_position, ghost, table, ignored, radius * 2.0):
				continue
			if not is_path_clear(target_position, pocket, table, ignored, radius * 2.0):
				continue
			var distance_quality := 1.0 - clampf(cue_position.distance_to(ghost) / 1050.0, 0.0, 1.0)
			var angle := rad_to_deg(acos(clampf(cue_position.direction_to(ghost).dot(target_to_pocket.normalized()), -1.0, 1.0)))
			best = maxf(best, distance_quality * 0.45 + (1.0 - clampf(angle / 82.0, 0.0, 1.0)) * 0.55)
	return best

func ball_in_hand_opportunity(cue_position: Vector2, table: Dictionary) -> Dictionary:
	var routes: Array[Dictionary] = []
	var radius := float(table.get("radius", 12.0))
	var legal_numbers: Array = table.get("legal_numbers", [])
	var mode := StringName(table.get("mode", &"eight_ball"))
	for ball_value: Variant in Array(table.get("balls", [])):
		var ball: Dictionary = ball_value
		var number := int(ball.number)
		if number == 0 or bool(ball.pocketed) or (not legal_numbers.is_empty() and not legal_numbers.has(number)):
			continue
		var target_position := Vector2(ball.position)
		for pocket: Vector2 in Array(table.get("pockets", [])):
			var target_to_pocket := pocket - target_position
			if target_to_pocket.length_squared() < 1.0:
				continue
			var object_direction := target_to_pocket.normalized()
			var ghost := target_position - object_direction * radius * 2.0
			if not in_playable_bounds(ghost, table, 0.5):
				continue
			if not is_path_clear(cue_position, ghost, table, [0, number], radius * 2.03):
				continue
			if not is_path_clear(target_position, pocket, table, [0, number], radius * 2.03):
				continue
			var cue_distance := cue_position.distance_to(ghost)
			var object_distance := target_position.distance_to(pocket)
			var cut_angle := rad_to_deg(acos(clampf(cue_position.direction_to(ghost).dot(object_direction), -1.0, 1.0)))
			if cut_angle > 86.0:
				continue
			var distance_quality := exp(-(cue_distance / 760.0 + object_distance / 980.0))
			var angle_quality := pow(clampf(cos(deg_to_rad(cut_angle)), 0.0, 1.0), 1.35)
			var cue_clearance := path_min_clearance(cue_position, ghost, table, [0, number])
			var object_clearance := path_min_clearance(target_position, pocket, table, [0, number])
			var clearance_quality := clampf(minf(cue_clearance, object_clearance) / (radius * 4.5), 0.45, 1.0)
			var route_quality := distance_quality * 0.34 + angle_quality * 0.52 + clearance_quality * 0.14
			if mode == &"mode_61":
				route_quality *= lerpf(0.82, 1.18, float(number) / 15.0)
			routes.append({"score": route_quality, "number": number, "pocket": pocket})
	if routes.is_empty():
		return {"score": 0.0, "best": 0.0, "second": 0.0, "options": 0}
	routes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.score) > float(b.score))
	var best := float(routes[0].score)
	var second := float(routes[1].score) if routes.size() > 1 else best * 0.35
	var viable_options := 0
	for route: Dictionary in routes:
		if float(route.score) >= 0.48:
			viable_options += 1
	var option_quality := clampf(float(viable_options - 1) / 5.0, 0.0, 1.0)
	return {
		"score": best * 0.68 + second * 0.20 + option_quality * 0.12,
		"best": best,
		"second": second,
		"options": viable_options,
		"target_number": int(routes[0].number),
		"pocket": Vector2(routes[0].pocket),
	}

func legal_contact_available(table: Dictionary, legal_numbers: Array[int], margin: float) -> bool:
	var cue: Dictionary = table.get("cue", {})
	if cue.is_empty():
		return false
	var radius := float(table.get("radius", 12.0))
	for number in legal_numbers:
		var target := find_ball(table, number)
		if not target.is_empty() and not bool(target.pocketed) and is_path_clear(Vector2(cue.position), Vector2(target.position), table, [0, number], radius * 2.0 + margin):
			return true
	return false
