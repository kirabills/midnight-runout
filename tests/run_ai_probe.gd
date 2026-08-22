extends SceneTree

func _init() -> void:
	var simulation := PoolSimulation.new()
	simulation.configure_mode(&"eight_ball")
	simulation.new_match()
	var ai := PoolAI.new()
	ai.configure(&"hard", &"technical")
	ai.configure_quality(&"low")
	ai.set_deterministic_seed(12)
	var legal: Array[int] = []
	for number in range(1, 8):
		legal.append(number)
	var shot := ai.choose_shot(simulation.balls, legal, PoolSimulation.BALL_RADIUS, {
		"mode": &"eight_ball",
		"pockets": simulation._pocket_positions(),
		"table_size": PoolSimulation.TABLE_SIZE,
		"physics": {"maximum_speed": 1250.0, "cloth_deceleration": 72.0, "ball_restitution": 0.94, "cushion_restitution": 0.82},
	})
	print("selected=", JSON.stringify(shot))
	for candidate in ai.planner.last_candidates.slice(0, mini(12, ai.planner.last_candidates.size())):
		print(JSON.stringify(candidate.to_dictionary()))
	simulation.free()
	quit()
