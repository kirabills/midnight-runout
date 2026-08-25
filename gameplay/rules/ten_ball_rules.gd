class_name TenBallRules
extends RefCounted

const TARGET_VALID: StringName = &"VALID_TARGET"
const TARGET_FINAL: StringName = &"FINAL_BALL"
const TARGET_NOT_AVAILABLE: StringName = &"NOT_AVAILABLE"
const TARGET_SPECIAL: StringName = &"SPECIAL_STATE"

var current_player: int = 0
var consecutive_fouls: Array[int] = [0, 0]
var winner: int = -1
var is_finished: bool = false

func reset() -> void:
	current_player = 0
	consecutive_fouls = [0, 0]
	winner = -1
	is_finished = false

func target_state(number: int, lowest_ball: int) -> StringName:
	if is_finished or number <= 0 or lowest_ball <= 0:
		return TARGET_SPECIAL
	if number != lowest_ball:
		return TARGET_NOT_AVAILABLE
	return TARGET_FINAL if number == 10 else TARGET_VALID

func evaluate_shot(
	first_hit: int,
	pocketed: Array[int],
	cue_scratch: bool,
	rail_or_pocket_after_contact: bool,
	lowest_ball: int,
	is_break: bool = false,
	break_rail_count: int = 4
) -> Dictionary:
	var shooter := current_player
	var correct_first_ball := target_state(first_hit, lowest_ball) in [TARGET_VALID, TARGET_FINAL]
	var scored_non_ten := pocketed.any(func(number: int) -> bool: return number > 0 and number != 10)
	var pocketed_object := pocketed.any(func(number: int) -> bool: return number > 0)
	var foul := cue_scratch or not correct_first_ball
	if correct_first_ball and not pocketed_object and not rail_or_pocket_after_contact:
		foul = true
	if is_break and not pocketed_object and break_rail_count < 4:
		foul = true
	var ten_is_final := lowest_ball == 10
	var spot_ten := pocketed.has(10) and (foul or not ten_is_final or is_break)
	if foul:
		consecutive_fouls[shooter] += 1
		if consecutive_fouls[shooter] >= 3:
			winner = 1 - shooter
			is_finished = true
			return {"legal":false, "foul":true, "continue_turn":false, "spot_ten":spot_ten, "winner":winner, "reason":&"three_fouls"}
		current_player = 1 - shooter
		return {"legal":false, "foul":true, "continue_turn":false, "spot_ten":spot_ten, "winner":-1, "reason":&"foul"}
	consecutive_fouls[shooter] = 0
	if pocketed.has(10) and ten_is_final and not is_break:
		winner = shooter
		is_finished = true
		return {"legal":true, "foul":false, "continue_turn":false, "spot_ten":false, "winner":winner, "reason":&"ten_ball_win"}
	var continue_turn := scored_non_ten
	if not continue_turn:
		current_player = 1 - shooter
	return {"legal":true, "foul":false, "continue_turn":continue_turn, "spot_ten":spot_ten, "winner":-1, "reason":(&"continue_turn" if continue_turn else &"turn_changed")}
