extends SceneTree

const PHYSICS_STEPS := 360
const AI_RUNS := 3

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var report := {
		"physics": _profile_physics(),
		"challenge_obstacles": _profile_challenge_obstacles(),
		"online_client": _profile_online_client(),
		"ball_sprite_frames": _profile_ball_sprite_frames(),
		"ai": await _profile_ai(),
		"ai_incremental": await _profile_ai_incremental(),
		"ai_incremental_mobile_budget": await _profile_ai_incremental_mobile_budget(),
	}
	print("PERFORMANCE_PROFILE=", JSON.stringify(report))
	quit()

func _profile_online_client() -> Dictionary:
	var host := PoolSimulation.new()
	host.configure_mode(&"eight_ball")
	host.configure_lan(0, true)
	host.new_match()
	var client := PoolSimulation.new()
	client.configure_mode(&"eight_ball")
	client.configure_lan(1, false)
	client.new_match()
	var moving_state := host.get_network_state()
	moving_state.shot_active = true
	var moving_samples: Array[float] = []
	for frame_index in range(600):
		if frame_index % 6 == 0:
			for ball_value: Variant in moving_state.balls:
				var moving_ball: Dictionary = ball_value
				if not bool(moving_ball.pocketed):
					moving_ball.position = Vector2(moving_ball.position) + Vector2(1.8, 0.45)
					moving_ball.velocity = Vector2(108.0, 27.0)
			client.apply_network_state(moving_state)
		var started := Time.get_ticks_usec()
		client._process(1.0 / 60.0)
		moving_samples.append(float(Time.get_ticks_usec() - started) / 1000.0)
	var settled_state := moving_state.duplicate(true)
	settled_state.shot_active = false
	for settled_ball_value: Variant in settled_state.balls:
		var settled_ball: Dictionary = settled_ball_value
		settled_ball.velocity = Vector2.ZERO
	client.apply_network_state(settled_state)
	var idle_samples: Array[float] = []
	for _frame_index in range(600):
		var started := Time.get_ticks_usec()
		client._process(1.0 / 60.0)
		idle_samples.append(float(Time.get_ticks_usec() - started) / 1000.0)
	var result := {
		"moving": _sample_summary(moving_samples),
		"idle": _sample_summary(idle_samples),
		"snapshot_hz": 10,
		"balls": client.balls.size(),
	}
	host.free()
	client.free()
	return result

func _profile_challenge_obstacles() -> Dictionary:
	var simulation := PoolSimulation.new()
	var challenge: Dictionary = ProceduralChallengeGenerator.generate(97531, 12, 5, "challenge", [], {"family_id":"precision", "route_id":"pressure", "role":"preparação", "sector_rule":"steady_line"})
	simulation.configure_challenge(challenge)
	simulation.new_match()
	var cue: PoolSimulation.BallState = simulation._ball_by_number(0)
	var target: PoolSimulation.BallState = simulation._ball_by_number(int(Array(challenge.target_numbers)[0]))
	simulation._prepare_ball_shot(cue, cue.position.direction_to(target.position), 980.0, Vector2.ZERO)
	simulation._shot_active = true
	simulation.challenge_shot.begin(Array(challenge.target_numbers), Vector2.ZERO)
	var samples: Array[float] = []
	for _step in range(PHYSICS_STEPS):
		var started := Time.get_ticks_usec()
		simulation._step_simulation(PoolSimulation.FIXED_STEP)
		samples.append(float(Time.get_ticks_usec() - started) / 1000.0)
	var result := _sample_summary(samples)
	result["obstacles"] = simulation.challenge_obstacles.size()
	result["balls"] = simulation.balls.size()
	simulation.free()
	return result

func _profile_ball_sprite_frames() -> Dictionary:
	var samples: Array[float] = []
	var checksum := 0.0
	for batch in range(200):
		var started := Time.get_ticks_usec()
		for number in range(16):
			for frame in range(BallSpriteSheet.FRAME_COUNT):
				var angle := (float(frame) + float(batch) * 0.03125) * TAU / float(BallSpriteSheet.FRAME_COUNT)
				var selected_frame := BallSpriteSheet.frame_for_angle(angle)
				var region := BallSpriteSheet.frame_region(number, selected_frame)
				checksum += region.position.x + region.position.y
		samples.append(float(Time.get_ticks_usec() - started) / 1000.0)
	var result := _sample_summary(samples)
	result["selections_per_sample"] = 16 * BallSpriteSheet.FRAME_COUNT
	result["checksum"] = checksum
	return result

func _profile_physics() -> Dictionary:
	var simulation := PoolSimulation.new()
	simulation.configure_mode(&"eight_ball")
	simulation.new_match()
	var cue: PoolSimulation.BallState = simulation._ball_by_number(0)
	var rack_target: PoolSimulation.BallState = simulation._ball_by_number(1)
	simulation._prepare_ball_shot(cue, cue.position.direction_to(rack_target.position), 1120.0, Vector2(0.18, 0.12))
	simulation._shot_active = true
	var samples: Array[float] = []
	var active_steps := 0
	for _step in range(PHYSICS_STEPS):
		var started := Time.get_ticks_usec()
		simulation._step_simulation(PoolSimulation.FIXED_STEP)
		samples.append(float(Time.get_ticks_usec() - started) / 1000.0)
		if not simulation._all_stopped():
			active_steps += 1
	var result := _sample_summary(samples)
	result["active_steps"] = active_steps
	simulation.free()
	return result

func _profile_ai() -> Dictionary:
	return await _profile_ai_common(false, false)

func _profile_ai_incremental() -> Dictionary:
	return await _profile_ai_common(true, false)

func _profile_ai_incremental_mobile_budget() -> Dictionary:
	return await _profile_ai_common(true, true)

func _profile_ai_common(incremental: bool, mobile_budget: bool) -> Dictionary:
	var balls: Array = []
	balls.append(PoolSimulation.BallState.new(0, Vector2(250.0, 250.0)))
	balls.append(PoolSimulation.BallState.new(1, Vector2(720.0, 80.0)))
	balls.append(PoolSimulation.BallState.new(2, Vector2(690.0, 420.0)))
	balls.append(PoolSimulation.BallState.new(3, Vector2(820.0, 245.0)))
	var legal: Array[int] = [1, 2, 3]
	var context := {
		"mode": &"eight_ball",
		"is_break": false,
		"pockets": [Vector2.ZERO, Vector2(500, 0), Vector2(1000, 0), Vector2(0, 500), Vector2(500, 500), Vector2(1000, 500)],
		"table_size": PoolSimulation.TABLE_SIZE,
		"physics": {},
	}
	var samples: Array[float] = []
	var simulations_run := 0
	var candidates_considered := 0
	var peak_slice_ms := 0.0
	var yielded_frames := 0
	for run_index in range(AI_RUNS):
		var ai := PoolAI.new()
		ai.configure(&"hard", &"technical")
		ai.configure_quality(&"high")
		if mobile_budget:
			ai.quality = &"balanced"
			ai.profile = AIDifficultyProfile.for_id(&"hard")
			ai.profile.apply_quality(&"balanced")
		ai.set_deterministic_seed(1200 + run_index)
		var started := Time.get_ticks_usec()
		var shot: Dictionary
		if incremental:
			shot = await ai.choose_shot_incremental(balls, legal, PoolSimulation.BALL_RADIUS, context, self)
			peak_slice_ms = maxf(peak_slice_ms, ai.planner.last_peak_slice_ms)
			yielded_frames += ai.planner.last_yield_count
		else:
			shot = ai.choose_shot(balls, legal, PoolSimulation.BALL_RADIUS, context)
		samples.append(float(Time.get_ticks_usec() - started) / 1000.0)
		simulations_run += int(shot.get("simulations_run", 0))
		candidates_considered += int(shot.get("candidates_considered", 0))
	var result := _sample_summary(samples)
	result["average_simulations"] = float(simulations_run) / float(AI_RUNS)
	result["average_candidates"] = float(candidates_considered) / float(AI_RUNS)
	result["peak_slice_ms"] = peak_slice_ms
	result["average_yielded_frames"] = float(yielded_frames) / float(AI_RUNS)
	return result

func _sample_summary(samples: Array[float]) -> Dictionary:
	if samples.is_empty():
		return {"average_ms": 0.0, "p95_ms": 0.0, "maximum_ms": 0.0}
	var ordered := samples.duplicate()
	ordered.sort()
	var total := 0.0
	for sample in samples:
		total += sample
	var p95_index := clampi(ceili(float(ordered.size()) * 0.95) - 1, 0, ordered.size() - 1)
	return {
		"average_ms": total / float(samples.size()),
		"p95_ms": ordered[p95_index],
		"maximum_ms": ordered[-1],
		"samples": samples.size(),
	}
