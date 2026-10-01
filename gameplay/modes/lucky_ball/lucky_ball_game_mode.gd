class_name LuckyBallGameMode
extends Node
## Estado e regras exclusivas do modo Bola da Sorte.
## Não conhece mesa, HUD, física ou IA: recebe apenas resultados já consolidados.

signal roulette_started(candidates: Array[int], duration: float, final_ball: bool)
signal roulette_step(ball_number: int)
signal target_selected(ball_number: int)
signal correct_ball_pocketed(ball_number: int)
signal wrong_ball_pocketed(ball_number: int)
signal score_changed(scores: Array[int], scoring_player: int, points: int)
signal state_changed(state: StringName)
signal feedback_requested(kind: StringName, ball_number: int, message: String)
signal audio_hook_requested(event_name: StringName)
signal aiming_ready(player: int, target_ball: int)
signal match_finished(winner: int)

enum State {
	WAITING_TURN,
	SPINNING_ROULETTE,
	SHOWING_TARGET,
	AIMING,
	SHOT_IN_PROGRESS,
	RESOLVING_SHOT,
	TURN_END,
	MATCH_END,
}

@export_group("Pontuação")
@export_range(1, 10, 1) var points_per_target: int = 1
@export_range(1, 20, 1) var final_ball_points: int = 2
@export var wrong_ball_penalty: bool = true
@export var continue_after_success: bool = true
@export var final_ball_instant_win: bool = false
@export_group("Apresentação")
@export_range(0.6, 1.5, 0.05) var roulette_duration: float = 1.2
@export var debug_enabled: bool = false
@export_group("")

var state: State = State.WAITING_TURN
var current_player: int = 0
var target_ball: int = -1
var scores: Array[int] = [0, 0]
var winner: int = -1
var is_finished: bool = false
var is_tiebreak: bool = false
var tiebreak_round: int = 0
var remaining_count: int = 0

var _target_was_final := false
var _sequence_token := 0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()

func reset(opening_player: int = 0) -> void:
	_sequence_token += 1
	current_player = clampi(opening_player, 0, 1)
	target_ball = -1
	scores = [0, 0]
	winner = -1
	is_finished = false
	is_tiebreak = false
	tiebreak_round = 0
	_target_was_final = false
	remaining_count = 0
	_set_state(State.WAITING_TURN)
	score_changed.emit(scores.duplicate(), -1, 0)

func begin_turn(remaining_numbers: Array[int], player: int) -> void:
	if is_finished or remaining_numbers.is_empty():
		return
	_sequence_token += 1
	var token := _sequence_token
	current_player = clampi(player, 0, 1)
	target_ball = -1
	_target_was_final = remaining_numbers.size() == 1
	var candidates := remaining_numbers.duplicate()
	candidates.sort()
	remaining_count = candidates.size()
	var selected_index := _rng.randi_range(0, candidates.size() - 1)
	var selected_ball: int = candidates[selected_index]
	var duration := minf(roulette_duration, 0.72) if _target_was_final else roulette_duration
	_set_state(State.SPINNING_ROULETTE)
	roulette_started.emit(candidates, duration, _target_was_final)
	audio_hook_requested.emit(&"roulette_start")
	if not is_inside_tree():
		_reveal_target(selected_ball, token)
		return
	_run_roulette(candidates, selected_ball, duration, token)

func _run_roulette(candidates: Array[int], selected_ball: int, duration: float, token: int) -> void:
	var elapsed := 0.0
	var step_elapsed := 1.0
	var step_index := 0
	while elapsed < duration:
		await get_tree().process_frame
		if token != _sequence_token or is_finished:
			return
		if get_tree().paused:
			continue
		var delta := minf(get_process_delta_time(), 0.05)
		elapsed += delta
		step_elapsed += delta
		var progress := clampf(elapsed / maxf(duration, 0.01), 0.0, 1.0)
		var interval := lerpf(0.055, 0.18, progress * progress)
		if step_elapsed >= interval:
			step_elapsed = 0.0
			var shown_ball := candidates[step_index % candidates.size()]
			step_index += 1
			roulette_step.emit(shown_ball)
			audio_hook_requested.emit(&"roulette_tick")
	_reveal_target(selected_ball, token)

func _reveal_target(selected_ball: int, token: int) -> void:
	if token != _sequence_token or is_finished:
		return
	target_ball = selected_ball
	_set_state(State.SHOWING_TARGET)
	roulette_step.emit(selected_ball)
	target_selected.emit(selected_ball)
	audio_hook_requested.emit(&"roulette_confirm")
	if _target_was_final:
		audio_hook_requested.emit(&"final_ball")
	if is_inside_tree():
		var reveal_elapsed := 0.0
		while reveal_elapsed < 0.28:
			await get_tree().process_frame
			if token != _sequence_token or is_finished:
				return
			if not get_tree().paused:
				reveal_elapsed += minf(get_process_delta_time(), 0.05)
	_set_state(State.AIMING)
	_debug_snapshot()
	aiming_ready.emit(current_player, target_ball)

func mark_shot_started() -> bool:
	if state != State.AIMING or target_ball < 1 or is_finished:
		return false
	_set_state(State.SHOT_IN_PROGRESS)
	return true

func begin_resolution() -> void:
	if not is_finished:
		_set_state(State.RESOLVING_SHOT)

func resolve_shot(pocketed_numbers: Array[int], scratch: bool, first_contact_ball: int = -1) -> Dictionary:
	if is_finished or state != State.RESOLVING_SHOT:
		return {}
	var shooter := current_player
	var resolved_target := target_ball
	var object_balls: Array[int] = []
	var other_ball_pocketed := false
	for number: int in pocketed_numbers:
		if number > 0 and not object_balls.has(number):
			object_balls.append(number)
			other_ball_pocketed = other_ball_pocketed or number != target_ball
	var correct := object_balls.has(target_ball) and not scratch
	var target_first_carom := first_contact_ball == target_ball and other_ball_pocketed
	var target_pocketed_carom := correct and first_contact_ball > 0 and first_contact_ball != target_ball
	var successful_carom := not scratch and (target_first_carom or target_pocketed_carom)
	var respot: Array[int] = []
	for number: int in object_balls:
		if number != target_ball or scratch:
			respot.append(number)
			if not successful_carom:
				wrong_ball_pocketed.emit(number)
	if correct:
		correct_ball_pocketed.emit(target_ball)
	var points := 0
	if correct:
		points = final_ball_points if _target_was_final else points_per_target
		scores[shooter] += points
		score_changed.emit(scores.duplicate(), shooter, points)
		audio_hook_requested.emit(&"correct_ball")
		audio_hook_requested.emit(&"point")
	elif successful_carom:
		audio_hook_requested.emit(&"correct_ball")
	else:
		audio_hook_requested.emit(&"wrong_ball" if not object_balls.is_empty() else &"miss")
	if successful_carom:
		feedback_requested.emit(&"carom", target_ball, "CARAMBOLA VÁLIDA • CONTINUA")
	else:
		for number: int in respot:
			feedback_requested.emit(&"wrong_ball", number, "BOLA ERRADA")

	var ended := false
	var tiebreak_requested := false
	if correct and _target_was_final:
		if is_tiebreak or final_ball_instant_win:
			_finish(shooter)
			ended = true
		elif scores[0] != scores[1]:
			_finish(0 if scores[0] > scores[1] else 1)
			ended = true
		else:
			tiebreak_requested = true
			start_tiebreak()

	var penalized := wrong_ball_penalty and not respot.is_empty()
	var legal := not scratch and (successful_carom or (correct and not penalized))
	var continues := (correct or successful_carom) and continue_after_success and (not penalized or successful_carom) and not scratch and not ended and not tiebreak_requested
	if not ended and not tiebreak_requested:
		current_player = shooter if continues else 1 - shooter
		_set_state(State.TURN_END)
	target_ball = -1
	_target_was_final = false
	_debug_snapshot()
	return {
		"shooter": shooter,
		"target_ball": resolved_target,
		"correct": correct,
		"legal": legal,
		"points": points,
		"respot": respot,
		"scratch": scratch,
		"successful_carom": successful_carom,
		"continue_turn": continues,
		"next_player": current_player,
		"match_finished": ended,
		"winner": winner,
		"tiebreak_started": tiebreak_requested,
	}

func start_tiebreak() -> void:
	_sequence_token += 1
	is_tiebreak = true
	tiebreak_round += 1
	current_player = posmod(tiebreak_round - 1, 2)
	target_ball = -1
	_target_was_final = false
	_set_state(State.WAITING_TURN)
	feedback_requested.emit(&"tiebreak", 8, "DESEMPATE • BOLA 8")
	audio_hook_requested.emit(&"tiebreak")

func expire_turn(player: int) -> int:
	if is_finished:
		return current_player
	_sequence_token += 1
	target_ball = -1
	current_player = 1 - clampi(player, 0, 1)
	_set_state(State.TURN_END)
	return current_player

func can_shoot() -> bool:
	return state == State.AIMING and target_ball > 0 and not is_finished

func state_name() -> StringName:
	return State.keys()[state]

func snapshot() -> Dictionary:
	return {
		"state": state_name(),
		"turn": current_player,
		"target": target_ball,
		"scores": scores.duplicate(),
		"winner": winner,
		"finished": is_finished,
		"tiebreak": is_tiebreak,
		"remaining": remaining_count,
	}

func _finish(winning_player: int) -> void:
	winner = clampi(winning_player, 0, 1)
	is_finished = true
	_set_state(State.MATCH_END)
	audio_hook_requested.emit(&"victory")
	match_finished.emit(winner)

func _set_state(next_state: State) -> void:
	if state == next_state:
		return
	state = next_state
	state_changed.emit(state_name())

func _debug_snapshot() -> void:
	if not debug_enabled:
		return
	print("[LuckyBall]\nTurn: %s\nTarget: Ball_%d\nRemaining: %d\nPlayer Score: %d\nAI Score: %d\nState: %s" % [
		"PLAYER" if current_player == 0 else "AI",
		target_ball,
		remaining_count,
		scores[0],
		scores[1],
		state_name(),
	])
