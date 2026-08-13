class_name EightBallRules
extends RefCounted

enum Group { OPEN, SOLIDS, STRIPES }

var groups: Array[int] = [Group.OPEN, Group.OPEN]
var current_player: int = 0
var winner: int = -1
var is_finished: bool = false

func reset() -> void:
	groups = [Group.OPEN, Group.OPEN]
	current_player = 0
	winner = -1
	is_finished = false

func group_for_ball(number: int) -> int:
	if number >= 1 and number <= 7:
		return Group.SOLIDS
	if number >= 9 and number <= 15:
		return Group.STRIPES
	return Group.OPEN

func legal_targets(balls: Array) -> Array[int]:
	var result: Array[int] = []
	var own_group := groups[current_player]
	var own_remaining := 0
	for ball: Variant in balls:
		if ball.pocketed or ball.number == 0:
			continue
		if group_for_ball(ball.number) == own_group:
			own_remaining += 1
	if own_group == Group.OPEN:
		for ball: Variant in balls:
			if not ball.pocketed and ball.number != 0 and ball.number != 8:
				result.append(ball.number)
	elif own_remaining == 0:
		result.append(8)
	else:
		for ball: Variant in balls:
			if not ball.pocketed and group_for_ball(ball.number) == own_group:
				result.append(ball.number)
	return result

func evaluate_shot(first_hit: int, pocketed: Array[int], cue_scratch: bool, balls: Array, rail_or_pocket_after_contact: bool = true, is_break: bool = false, break_rail_count: int = 4) -> Dictionary:
	var shooter := current_player
	var legal := not cue_scratch
	var reason := &"turn_changed"
	var pocketed_object := false
	for number in pocketed:
		if number > 0 and number != 8:
			pocketed_object = true
			break
	if is_break:
		if not pocketed_object and break_rail_count < 4:
			legal = false
			reason = &"illegal_break"
		var spot_eight := pocketed.has(8)
		if not legal:
			current_player = 1 - current_player
			return {"legal":false, "continue_turn":false, "foul":true, "reason":reason, "winner":-1, "spot_eight":spot_eight}
		var continue_break := pocketed_object
		if not continue_break:
			current_player = 1 - current_player
		return {"legal":true, "continue_turn":continue_break, "foul":false, "reason":(&"continue_turn" if continue_break else &"turn_changed"), "winner":-1, "spot_eight":spot_eight}
	var own_group := groups[shooter]
	var valid_first_hit := false
	if own_group == Group.OPEN:
		valid_first_hit = first_hit > 0 and first_hit != 8
	elif first_hit == 8:
		valid_first_hit = _remaining_in_group(balls, own_group) == 0
	else:
		valid_first_hit = group_for_ball(first_hit) == own_group
	if not valid_first_hit:
		legal = false
		reason = &"wrong_first_ball"
	elif not pocketed_object and not pocketed.has(8) and not rail_or_pocket_after_contact:
		legal = false
		reason = &"no_rail_after_contact"

	if pocketed.has(8):
		var cleared_group := groups[shooter] != Group.OPEN and _remaining_in_group(balls, groups[shooter]) == 0
		if legal and cleared_group and first_hit == 8:
			winner = shooter
			reason = &"eight_ball_win"
		else:
			winner = 1 - shooter
			reason = &"early_eight_ball"
		is_finished = true
		return {"legal": legal, "continue_turn": false, "foul": not legal, "reason": reason, "winner": winner, "spot_eight":false}

	if groups[shooter] == Group.OPEN and legal:
		for number in pocketed:
			var assigned := group_for_ball(number)
			if assigned != Group.OPEN:
				groups[shooter] = assigned
				groups[1 - shooter] = Group.STRIPES if assigned == Group.SOLIDS else Group.SOLIDS
				break

	var scored_own := false
	for number in pocketed:
		if groups[shooter] == Group.OPEN or group_for_ball(number) == groups[shooter]:
			scored_own = number != 0
			if scored_own:
				break
	var continue_turn := legal and scored_own
	if not legal and reason == &"turn_changed":
		reason = &"foul"
	if not continue_turn:
		current_player = 1 - current_player
	return {"legal": legal, "continue_turn": continue_turn, "foul": not legal, "reason": reason, "winner": -1, "spot_eight":false}

func _remaining_in_group(balls: Array, group: int) -> int:
	var count := 0
	for ball: Variant in balls:
		if not ball.pocketed and group_for_ball(ball.number) == group:
			count += 1
	return count

func group_label(player: int) -> StringName:
	match groups[player]:
		Group.SOLIDS: return &"group_solids"
		Group.STRIPES: return &"group_stripes"
		_: return &"group_open"
