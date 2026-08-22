## Mede saídas completas usando a física real, sem renderização.
extends SceneTree

const DIFFICULTIES: Array[StringName] = [
	&"beginner", &"easy", &"normal", &"hard", &"professional", &"master",
]
const POWERS: Array[float] = [0.84, 0.90, 0.92, 0.94, 0.97]
const TRIALS_PER_POWER := 10
const MAX_PHYSICS_STEPS := 3600


func _init() -> void:
	var results := {}
	for difficulty in DIFFICULTIES:
		var difficulty_result := {}
		for planned_power in POWERS:
			var legal := 0
			var pots := 0
			var rails := 0
			var scratches := 0
			for trial in range(TRIALS_PER_POWER):
				var outcome := _run_break(difficulty, planned_power, trial)
				legal += int(outcome.legal)
				pots += int(outcome.pots)
				rails += int(outcome.rails)
				scratches += int(outcome.scratch)
			difficulty_result["%.2f" % planned_power] = {
				"legal": legal,
				"legal_rate": float(legal) / TRIALS_PER_POWER,
				"average_pots": float(pots) / TRIALS_PER_POWER,
				"average_rails": float(rails) / TRIALS_PER_POWER,
				"scratches": scratches,
			}
		results[String(difficulty)] = difficulty_result
	print("BREAK_PROFILE_RESULT=" + JSON.stringify(results))
	quit(0)


func _run_break(difficulty: StringName, planned_power: float, trial: int) -> Dictionary:
	var simulation := PoolSimulation.new()
	simulation.configure_mode(&"eight_ball")
	simulation._opening_player_override = 1
	simulation.new_match()
	var controller := PoolAIController.new()
	controller.quality = &"balanced"
	controller.configure(difficulty, &"strategic")
	controller.set_deterministic_seed(912367 + trial * 7919)
	var legal_numbers: Array[int] = simulation.rules.legal_targets(simulation.balls)
	var cue := simulation._ball_by_number(0)
	cue.position = controller.choose_ball_in_hand_position(
		simulation.balls,
		legal_numbers,
		PoolSimulation.BALL_RADIUS,
		simulation._ai_context()
	)
	cue.previous_position = cue.position
	simulation._ai_has_ball_in_hand = false
	var shot := controller.choose_shot(
		simulation.balls,
		legal_numbers,
		PoolSimulation.BALL_RADIUS,
		simulation._ai_context()
	)
	# Preserva o erro de força próprio do nível em torno do novo valor avaliado.
	var actual_power := clampf(planned_power + float(shot.power) - 0.92, 0.08, 1.0)
	simulation._opening_placement_active = false
	simulation._shot_active = true
	simulation._first_hit = -1
	simulation._pocketed_this_shot.clear()
	simulation._rail_after_contact = false
	simulation._rail_balls.clear()
	simulation._still_time = 0.0
	simulation._prepare_ball_shot(
		cue,
		Vector2(shot.direction),
		simulation.profile.shot_speed(actual_power),
		Vector2(shot.spin)
	)
	for _step in range(MAX_PHYSICS_STEPS):
		simulation._step_simulation(PoolSimulation.FIXED_STEP)
		if simulation._all_stopped():
			break
	var object_pots := 0
	for number in simulation._pocketed_this_shot:
		if number > 0 and number != 8:
			object_pots += 1
	var rail_count := simulation._rail_balls.size()
	var result := {
		"legal": object_pots > 0 or rail_count >= 4,
		"pots": object_pots,
		"rails": rail_count,
		"scratch": simulation._pocketed_this_shot.has(0),
	}
	simulation.free()
	return result
