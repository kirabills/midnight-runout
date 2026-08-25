class_name OddEvenRules
extends RefCounted

enum Group { OPEN, EVEN, ODD }

const TARGET_VALID: StringName = &"VALID_TARGET"
const TARGET_OPPONENT: StringName = &"OPPONENT_BALL"
const TARGET_FINAL: StringName = &"FINAL_BALL"
const TARGET_NOT_AVAILABLE: StringName = &"NOT_AVAILABLE"
const TARGET_SPECIAL: StringName = &"SPECIAL_STATE"

var groups: Array[int] = [Group.OPEN, Group.OPEN]
var current_player: int = 0
var winner: int = -1
var is_finished: bool = false

func reset() -> void:
	groups = [Group.OPEN, Group.OPEN]
	current_player = 0
	winner = -1
	is_finished = false

static func group_for_number(number: int) -> int:
	if number >= 2 and number <= 14 and number % 2 == 0:
		return Group.EVEN
	if number >= 3 and number <= 15 and number % 2 == 1:
		return Group.ODD
	return Group.OPEN

func group_for_ball(number: int) -> int:
	return group_for_number(number)

func target_state(number: int, balls: Array, player: int = -1) -> StringName:
	if is_finished or number <= 0:
		return TARGET_SPECIAL
	var target_player := current_player if player < 0 else clampi(player, 0, 1)
	var own_group := groups[target_player]
	if own_group == Group.OPEN:
		return TARGET_NOT_AVAILABLE if number == 1 else (TARGET_VALID if group_for_number(number) != Group.OPEN else TARGET_SPECIAL)
	var remaining := _remaining_in_group(balls, own_group)
	if number == 1:
		return TARGET_FINAL if remaining == 0 else TARGET_NOT_AVAILABLE
	return TARGET_VALID if group_for_number(number) == own_group else TARGET_OPPONENT

func legal_targets(balls: Array) -> Array[int]:
	var result: Array[int] = []
	for ball: Variant in balls:
		if ball.pocketed:
			continue
		if target_state(int(ball.number), balls) in [TARGET_VALID, TARGET_FINAL]:
			result.append(int(ball.number))
	return result

func evaluate_shot(
	first_hit: int,
	pocketed: Array[int],
	cue_scratch: bool,
	balls: Array,
	rail_or_pocket_after_contact: bool = true,
	is_break: bool = false,
	break_rail_count: int = 4
) -> Dictionary:
	var shooter := current_player
	var group_before := groups[shooter]
	var even_pocketed: Array[int] = []
	var odd_pocketed: Array[int] = []
	for number in pocketed:
		if group_for_number(number) == Group.EVEN:
			even_pocketed.append(number)
		elif group_for_number(number) == Group.ODD:
			odd_pocketed.append(number)
	var pocketed_object := not even_pocketed.is_empty() or not odd_pocketed.is_empty() or pocketed.has(1)
	var valid_first_hit := first_hit > 1 if group_before == Group.OPEN else target_state(first_hit, balls, shooter) in [TARGET_VALID, TARGET_FINAL]
	var foul := cue_scratch or not valid_first_hit
	if valid_first_hit and not pocketed_object and not rail_or_pocket_after_contact:
		foul = true
	if is_break and not pocketed_object and break_rail_count < 4:
		foul = true

	if groups[shooter] == Group.OPEN and not foul:
		var assigned: int = Group.OPEN
		if is_break:
			if even_pocketed.size() > odd_pocketed.size():
				assigned = Group.EVEN
			elif odd_pocketed.size() > even_pocketed.size():
				assigned = Group.ODD
		else:
			for number in pocketed:
				assigned = group_for_number(number)
				if assigned != Group.OPEN:
					break
		if assigned != Group.OPEN:
			groups[shooter] = assigned
			groups[1 - shooter] = Group.ODD if assigned == Group.EVEN else Group.EVEN

	var own_group := groups[shooter]
	var own_pocketed: Array[int] = even_pocketed if own_group == Group.EVEN else odd_pocketed
	var opponent_pocketed: Array[int] = odd_pocketed if own_group == Group.EVEN else even_pocketed
	if not is_break and own_group != Group.OPEN and not opponent_pocketed.is_empty():
		foul = true

	if pocketed.has(1):
		var castigo_was_available := own_group != Group.OPEN and _remaining_in_group(balls, own_group) == 0 and own_pocketed.is_empty()
		if not foul and first_hit == 1 and castigo_was_available:
			winner = shooter
		else:
			winner = 1 - shooter
		is_finished = true
		return {"legal":not foul, "foul":foul, "continue_turn":false, "winner":winner, "reason":(&"castigo_win" if winner == shooter else &"early_castigo"), "penalty_balls_removed":[]}

	var penalties: Array[int] = []
	if foul and own_group != Group.OPEN:
		var penalty_count := 2 if group_for_number(first_hit) == groups[1 - shooter] else 1
		penalties = _smallest_active_in_group(balls, groups[1 - shooter], penalty_count)
	var mixed_break := is_break and not even_pocketed.is_empty() and not odd_pocketed.is_empty()
	var continue_turn := not foul and not mixed_break and own_group != Group.OPEN and not own_pocketed.is_empty()
	if not continue_turn:
		current_player = 1 - shooter
	return {"legal":not foul, "foul":foul, "continue_turn":continue_turn, "winner":-1, "reason":(&"foul" if foul else (&"continue_turn" if continue_turn else &"turn_changed")), "penalty_balls_removed":penalties}

func _remaining_in_group(balls: Array, group: int) -> int:
	var count := 0
	for ball: Variant in balls:
		if not ball.pocketed and group_for_number(int(ball.number)) == group:
			count += 1
	return count

func _smallest_active_in_group(balls: Array, group: int, limit: int) -> Array[int]:
	var numbers: Array[int] = []
	for ball: Variant in balls:
		if not ball.pocketed and group_for_number(int(ball.number)) == group:
			numbers.append(int(ball.number))
	numbers.sort()
	return numbers.slice(0, mini(limit, numbers.size()))

func group_label(player: int) -> StringName:
	match groups[player]:
		Group.EVEN: return &"group_even"
		Group.ODD: return &"group_odd"
		_: return &"group_open"
