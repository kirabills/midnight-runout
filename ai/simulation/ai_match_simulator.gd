class_name AIMatchSimulator
extends RefCounted

class SimBall extends RefCounted:
	var number: int
	var position: Vector2
	var pocketed: bool = false

	func _init(value: int, start: Vector2) -> void:
		number = value
		position = start

var rng := RandomNumberGenerator.new()

func run_matches(match_count: int = 200, seed_value: int = 90210) -> Dictionary:
	rng.seed = seed_value
	var started := Time.get_ticks_msec()
	var summary := {
		"matches": match_count,
		"wins": {"normal": 0, "hard": 0},
		"fouls": 0,
		"scratches": 0,
		"decisions": 0,
		"decision_ms_total": 0.0,
		"types": {},
		"unfinished": 0,
		"seed": seed_value,
	}
	for match_index in range(match_count):
		_run_one(match_index, summary)
	summary["elapsed_ms"] = Time.get_ticks_msec() - started
	summary["average_decision_ms"] = float(summary.decision_ms_total) / maxf(float(summary.decisions), 1.0)
	summary["foul_rate"] = float(summary.fouls) / maxf(float(summary.decisions), 1.0)
	summary["scratch_rate"] = float(summary.scratches) / maxf(float(summary.decisions), 1.0)
	return summary

func _run_one(match_index: int, summary: Dictionary) -> void:
	var mode := &"nine_ball" if match_index % 2 == 0 else &"eight_ball"
	var players := [PoolAI.new(), PoolAI.new()]
	players[0].configure(&"normal", &"strategic")
	players[1].configure(&"hard", &"technical")
	for index in range(2):
		players[index].configure_quality(&"low")
		players[index].profile.maximum_candidates = 18
		players[index].profile.maximum_simulations = 1
		players[index].profile.simulation_steps = 60
		players[index].set_deterministic_seed(match_index * 31 + index * 7001)
	var balls := _rack(mode)
	var current := match_index % 2
	var winner := -1
	for _inning in range(48):
		var legal := _legal_numbers(balls, mode, current)
		if legal.is_empty():
			winner = current
			break
		var shot: Dictionary = players[current].choose_shot(balls, legal, 12.0, {
			"mode": mode,
			"is_break": _inning == 0,
			"pockets": _pockets(),
			"table_size": Vector2(1000, 500),
			"physics": {"maximum_speed": 1250.0, "cloth_deceleration": 72.0, "ball_restitution": 0.94, "cushion_restitution": 0.82},
		})
		summary.decisions += 1
		summary.decision_ms_total += float(shot.get("decision_time_ms", 0.0))
		var shot_type := String(shot.get("type", "fallback"))
		summary.types[shot_type] = int(summary.types.get(shot_type, 0)) + 1
		if shot_type == "break":
			_scatter(balls)
		var skill_factor := 0.90 if current == 0 else 1.10
		var foul_probability := clampf(float(shot.get("foul_risk", 0.2)) / skill_factor, 0.012, 0.62)
		var scratch_probability := clampf(float(shot.get("scratch_risk", 0.04)) * 0.65 / skill_factor, 0.004, 0.45)
		var foul := rng.randf() < foul_probability
		var scratch := rng.randf() < scratch_probability
		if foul or scratch:
			summary.fouls += 1
			summary.scratches += int(scratch)
			current = 1 - current
			_evolve_positions(balls, shot, true)
			continue
		if shot_type in ["safety", "kick", "fallback"]:
			_evolve_positions(balls, shot, false)
			current = 1 - current
			continue
		var success := rng.randf() < clampf(float(shot.get("success_probability", 0.25)) * 0.88 * skill_factor, 0.05, 0.94)
		if success:
			var potted := int(shot.get("object_number", shot.get("target_number", -1)))
			var ball := _find_ball(balls, potted)
			if ball != null:
				ball.pocketed = true
			if mode == &"nine_ball" and potted == 9:
				winner = current
				break
			if mode == &"eight_ball" and potted == 8:
				winner = current if _legal_numbers(balls, mode, current).is_empty() else 1 - current
				break
		else:
			_evolve_positions(balls, shot, false)
			current = 1 - current
	if winner < 0:
		summary.unfinished += 1
	else:
		var label := "normal" if winner == 0 else "hard"
		summary.wins[label] = int(summary.wins[label]) + 1
	for player in players:
		player = null

func _rack(mode: StringName) -> Array:
	var balls: Array = [SimBall.new(0, Vector2(230, 250))]
	var maximum := 9 if mode == &"nine_ball" else 15
	for number in range(1, maximum + 1):
		var column := (number - 1) % 5
		var row := floori(float(number - 1) / 5.0)
		var jitter := Vector2(rng.randf_range(-5.0, 5.0), rng.randf_range(-5.0, 5.0))
		balls.append(SimBall.new(number, Vector2(560 + column * 53, 95 + row * 145 + (column % 2) * 34) + jitter))
	return balls

func _legal_numbers(balls: Array, mode: StringName, player: int) -> Array[int]:
	var legal: Array[int] = []
	if mode == &"nine_ball":
		for number in range(1, 10):
			var ball := _find_ball(balls, number)
			if ball != null and not ball.pocketed:
				legal.append(number)
				break
		return legal
	var start := 1 if player == 0 else 9
	var finish := 8 if player == 0 else 16
	for number in range(start, finish):
		var ball := _find_ball(balls, number)
		if ball != null and not ball.pocketed:
			legal.append(number)
	if legal.is_empty():
		var eight := _find_ball(balls, 8)
		if eight != null and not eight.pocketed:
			legal.append(8)
	return legal

func _find_ball(balls: Array, number: int) -> SimBall:
	for ball: SimBall in balls:
		if ball.number == number:
			return ball
	return null

func _scatter(balls: Array) -> void:
	var cue := _find_ball(balls, 0)
	if cue != null:
		cue.position = Vector2(180, 250)
	var positions: Array[Vector2] = []
	for index in range(balls.size() - 1):
		var column := index % 5
		var row := floori(float(index) / 5.0)
		positions.append(Vector2(360 + column * 125, 90 + row * 155 + (column % 2) * 38) + Vector2(rng.randf_range(-18.0, 18.0), rng.randf_range(-14.0, 14.0)))
	for index in range(positions.size() - 1, 0, -1):
		var other := rng.randi_range(0, index)
		var temporary := positions[index]
		positions[index] = positions[other]
		positions[other] = temporary
	var index := 0
	for ball: SimBall in balls:
		if ball.number == 0 or ball.pocketed:
			continue
		ball.position = positions[index]
		index += 1

func _evolve_positions(balls: Array, shot: Dictionary, ball_in_hand: bool) -> void:
	var cue := _find_ball(balls, 0)
	if cue != null:
		var predicted := Vector2(shot.get("predicted_cue", cue.position))
		if predicted == Vector2.ZERO or ball_in_hand:
			predicted = Vector2(rng.randf_range(140.0, 430.0), rng.randf_range(65.0, 435.0))
		cue.position = Vector2(clampf(predicted.x, 20.0, 980.0), clampf(predicted.y, 20.0, 480.0))
	var target := _find_ball(balls, int(shot.get("target_number", -1)))
	if target != null and not target.pocketed:
		var direction := Vector2(shot.get("direction", Vector2.RIGHT)).normalized()
		var travel := rng.randf_range(34.0, 110.0)
		target.position.x = clampf(target.position.x + direction.x * travel, 24.0, 976.0)
		target.position.y = clampf(target.position.y + direction.y * travel, 24.0, 476.0)

func _pockets() -> Array[Vector2]:
	return [Vector2(0, 0), Vector2(500, 0), Vector2(1000, 0), Vector2(0, 500), Vector2(500, 500), Vector2(1000, 500)]
