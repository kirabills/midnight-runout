extends SceneTree

var failures: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func _run() -> void:
	var simulation := PoolSimulation.new()
	root.add_child(simulation)
	simulation.set_process(false)
	simulation.balls.append(PoolSimulation.BallState.new(0, Vector2(240.0, 250.0)))
	simulation.balls.append(PoolSimulation.BallState.new(3, Vector2(680.0, 210.0)))
	var states: Array[StringName] = []
	simulation.ai_preparation_state_changed.connect(func(state: StringName) -> void: states.append(state))
	var direction := Vector2(0.91, -0.37).normalized()
	var power := 0.82
	var started_usec := Time.get_ticks_usec()
	simulation._set_ai_preparation_state(PoolSimulation.AI_THINKING, false)
	var completed := await simulation._animate_ai_cue(direction, power, &"master", 0.78)
	var animation_ms := float(Time.get_ticks_usec() - started_usec) / 1000.0
	_expect(completed, "The visual preparation sequence must complete")
	_expect(absf(Vector2.RIGHT.rotated(simulation.aim_angle).angle_to(direction)) < 0.00001, "The final visual aim must exactly match the cached physical direction")
	_expect(is_zero_approx(simulation.cue_pull), "The cue tip must reach the ball at the end of the visual strike")
	_expect(simulation._ai_cue_visible and simulation._ai_preparation_state == PoolSimulation.AI_SHOOTING, "The cue must remain visible through the physical impact handoff")
	_expect(animation_ms < 1400.0, "Preparation must remain brief and non-blocking")

	var cue: PoolSimulation.BallState = simulation._ball_by_number(0)
	simulation._prepare_ball_shot(cue, direction, simulation.profile.shot_speed(power), Vector2.ZERO)
	simulation._complete_ai_cue_visual()
	_expect(cue.velocity.normalized().dot(direction) > 0.99999, "The physical launch must use the same direction shown by the cue")
	_expect(simulation._ai_preparation_state == PoolSimulation.AI_WAITING and not simulation._ai_cue_visible, "The visual must hand off to AI_WAITING only after physics starts")
	simulation._reset_ai_cue_visual()

	var expected: Array[StringName] = [
		PoolSimulation.AI_THINKING,
		PoolSimulation.AI_PREPARING,
		PoolSimulation.AI_AIMING,
		PoolSimulation.AI_ADJUSTING,
		PoolSimulation.AI_PULLING,
		PoolSimulation.AI_SHOOTING,
		PoolSimulation.AI_WAITING,
		PoolSimulation.AI_IDLE,
	]
	_expect(states == expected, "AI visual states must follow the explicit preparation contract in order")
	simulation.queue_free()
	if failures.is_empty():
		print("AI_PREPARATION_ANIMATION=PASS duration_ms=%.2f states=%s" % [animation_ms, states])
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)
