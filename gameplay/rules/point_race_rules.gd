class_name PointRaceRules
extends Resource

@export_range(1, 999, 1) var target_score: int = 61
@export var continue_turn_after_pot: bool = true
@export_range(0, 100, 1) var foul_point_penalty: int = 0
@export var show_remaining_points: bool = true

var scores: Array[int] = [0, 0]
var current_player: int = 0
var winner: int = -1
var is_finished: bool = false
var pocketed_counts: Array[int] = [0, 0]
var current_runs: Array[int] = [0, 0]
var largest_runs: Array[int] = [0, 0]
var shot_counts: Array[int] = [0, 0]

func reset() -> void:
	scores = [0, 0]
	current_player = 0
	winner = -1
	is_finished = false
	pocketed_counts = [0, 0]
	current_runs = [0, 0]
	largest_runs = [0, 0]
	shot_counts = [0, 0]

func legal_targets(balls: Array) -> Array[int]:
	var result: Array[int] = []
	for ball: Variant in balls:
		if ball == null or bool(ball.pocketed):
			continue
		var number: int = int(ball.number)
		if number >= 1 and number <= 15:
			result.append(number)
	return result

func evaluate_shot(
	first_hit: int,
	pocketed: Array[int],
	cue_scratch: bool,
	rail_or_pocket_after_contact: bool = true,
	is_break: bool = false,
	break_rail_count: int = 4,
	active_numbers: Array[int] = []
) -> Dictionary:
	if is_finished:
		return _outcome(false, false, true, &"match_finished", 0, [], winner)
	var shooter: int = current_player
	shot_counts[shooter] += 1
	var unique_balls: Array[int] = _unique_object_balls(pocketed)
	var made_object: bool = not unique_balls.is_empty()
	var correct_first_contact: bool = first_hit >= 1 and first_hit <= 15
	var foul: bool = cue_scratch or not correct_first_contact
	var reason: StringName = &"foul"
	if correct_first_contact and not made_object and not rail_or_pocket_after_contact:
		foul = true
		reason = &"no_rail_after_contact"
	if is_break and not made_object and break_rail_count < 4:
		foul = true
		reason = &"illegal_break"
	if not correct_first_contact:
		reason = &"wrong_first_ball"
	if cue_scratch:
		reason = &"scratch"

	var gained: int = 0
	var scored_balls: Array[int] = []
	var scoring_player: int = shooter
	var penalty_ball_removed: int = -1
	if cue_scratch:
		scoring_player = 1 - shooter
		scored_balls = unique_balls.duplicate()
		if scored_balls.is_empty():
			penalty_ball_removed = _highest_active_ball(active_numbers)
			if penalty_ball_removed > 0:
				scored_balls.append(penalty_ball_removed)
		for number: int in scored_balls:
			gained += number
		var previous_opponent_score: int = scores[scoring_player]
		scores[scoring_player] += gained
		pocketed_counts[scoring_player] += scored_balls.size()
		current_runs[shooter] = 0
		current_player = scoring_player
		var scratch_milestone := _milestone(previous_opponent_score, scores[scoring_player]) if gained > 0 else ""
		if scores[scoring_player] >= target_score:
			winner = scoring_player
			is_finished = true
		return _outcome(false, false, true, &"scratch_transfer", gained, scored_balls, winner, scratch_milestone, scoring_player, penalty_ball_removed)
	if not foul:
		scored_balls = unique_balls
		for number: int in scored_balls:
			gained += number
		var previous_score: int = scores[shooter]
		scores[shooter] += gained
		pocketed_counts[shooter] += scored_balls.size()
		current_runs[shooter] += scored_balls.size()
		largest_runs[shooter] = maxi(largest_runs[shooter], current_runs[shooter])
		if scores[shooter] >= target_score:
			winner = shooter
			is_finished = true
			return _outcome(true, false, false, &"point_race_win", gained, scored_balls, winner, _milestone(previous_score, scores[shooter]), shooter)
	elif foul_point_penalty > 0:
		scores[shooter] = maxi(0, scores[shooter] - foul_point_penalty)

	var continue_turn: bool = not foul and made_object and continue_turn_after_pot
	var milestone: String = ""
	if gained > 0:
		milestone = _milestone(scores[shooter] - gained, scores[shooter])
	if not continue_turn:
		current_runs[shooter] = 0
		current_player = 1 - shooter
	else:
		reason = &"continue_turn"
	if not foul and not continue_turn:
		reason = &"turn_changed"
	return _outcome(not foul, continue_turn, foul, reason, gained, scored_balls, -1, milestone, scoring_player)

func remaining(player: int) -> int:
	return maxi(target_score - scores[clampi(player, 0, 1)], 0)

func finish_draw_if_table_empty(object_balls_remaining: int) -> bool:
	if is_finished or object_balls_remaining > 0 or scores[0] != scores[1]:
		return false
	winner = -1
	is_finished = true
	return true

func result_snapshot(elapsed_seconds: float = 0.0) -> Dictionary:
	return {
		"target": target_score,
		"scores": scores.duplicate(),
		"winner": winner,
		"draw": is_finished and winner < 0,
		"pocketed_counts": pocketed_counts.duplicate(),
		"largest_runs": largest_runs.duplicate(),
		"shot_counts": shot_counts.duplicate(),
		"elapsed_seconds": maxf(elapsed_seconds, 0.0),
	}

func _unique_object_balls(pocketed: Array[int]) -> Array[int]:
	var seen: Dictionary = {}
	var result: Array[int] = []
	for number: int in pocketed:
		if number < 1 or number > 15 or seen.has(number):
			continue
		seen[number] = true
		result.append(number)
	return result

func _highest_active_ball(active_numbers: Array[int]) -> int:
	var highest := -1
	for number: int in active_numbers:
		if number >= 1 and number <= 15:
			highest = maxi(highest, number)
	return highest

func _milestone(previous_score: int, new_score: int) -> String:
	if previous_score < 50 and new_score >= 50:
		return "50 PONTOS"
	if previous_score < 30 and new_score >= 30:
		return "30 PONTOS"
	var points_left: int = maxi(target_score - new_score, 0)
	if show_remaining_points and points_left > 0 and points_left <= 5:
		return "FALTAM %d PONTOS" % points_left
	return ""

func _outcome(
	legal: bool,
	continue_turn: bool,
	foul: bool,
	reason: StringName,
	gained: int,
	scored_balls: Array[int],
	result_winner: int,
	milestone: String = "",
	scoring_player: int = -1,
	penalty_ball_removed: int = -1
) -> Dictionary:
	return {
		"legal": legal,
		"continue_turn": continue_turn,
		"foul": foul,
		"reason": reason,
		"points_gained": gained,
		"scored_balls": scored_balls.duplicate(),
		"scoring_player": scoring_player,
		"penalty_ball_removed": penalty_ball_removed,
		"winner": result_winner,
		"milestone": milestone,
		"scores": scores.duplicate(),
	}
