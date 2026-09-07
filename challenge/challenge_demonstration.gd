class_name ChallengeDemonstration
extends RefCounted

const SLICE_USEC := 1200
const MAX_CANDIDATES := 96
const MAX_STEPS := 2400

# Explicit training aid, never part of normal aim/touch processing. Every proposed
# shot is checked with the real physics and challenge ledger before presentation.
static func find_first_shot(config: Dictionary, cue_attributes: Dictionary, tree: SceneTree, cancelled: Callable) -> Dictionary:
	var layout: Dictionary = config.get("layout", {})
	var cue := ChallengeValidator._position(layout.get("cue", []))
	var targets: Array = config.get("target_numbers", []).duplicate()
	targets.sort()
	var modifiers: Array = config.get("modifiers", [])
	if modifiers.has("order_required") and targets.size() > 1:
		targets.resize(1)
	var english := Vector2(0, -0.5) if modifiers.has("spin_required") else Vector2.ZERO
	var count := 0
	var slice_start := Time.get_ticks_usec()
	var demo_balls: Array = Array(layout.get("balls", [])).duplicate()
	if targets.has(0):
		var cue_goal: Vector2 = ChallengeValidator.POCKETS[clampi(int(config.get("required_pocket", 4)), 0, 5)]
		demo_balls.append({"number":0, "position":[cue_goal.x, cue_goal.y]})
	for target_value: Variant in demo_balls:
		var target_ball: Dictionary = target_value
		var number: int = int(target_ball.number)
		if not targets.has(number):
			continue
		var target := ChallengeValidator._position(target_ball.position)
		for pocket_index in range(6):
			var required_pocket: int = int(config.get("required_pocket", -1))
			if required_pocket >= 0 and pocket_index != required_pocket:
				continue
			var pocket: Vector2 = ChallengeValidator.POCKETS[pocket_index]
			var destinations: Array[Vector2] = [pocket]
			if modifiers.has("bank_required"):
				destinations = [Vector2(pocket.x, 60.0 - pocket.y), Vector2(pocket.x, 940.0 - pocket.y), Vector2(60.0 - pocket.x, pocket.y), Vector2(1940.0 - pocket.x, pocket.y)]
			for destination: Vector2 in destinations:
				var direction: Vector2 = target.direction_to(destination)
				var ghost := target - direction * PoolSimulation.BALL_RADIUS * 2.0
				if cue.direction_to(ghost).dot(direction) < 0.15:
					continue
				for power: float in [0.24, 0.32, 0.42, 0.56]:
					if cancelled.call() or count >= MAX_CANDIDATES:
						return {}
					count += 1
					var probe := PoolSimulation.new()
					probe.configure_challenge(config)
					probe._assign_cue_attributes(cue_attributes)
					probe.new_match()
					var angle: float = cue.direction_to(ghost).angle()
					probe._execute_shot(angle, power, english)
					for _step in range(MAX_STEPS):
						probe._step_simulation(PoolSimulation.FIXED_STEP)
						if probe._all_stopped():
							break
						if Time.get_ticks_usec() - slice_start >= SLICE_USEC:
							await tree.process_frame
							if cancelled.call():
								probe.free()
								return {}
							slice_start = Time.get_ticks_usec()
					var ledger: ChallengeShotRules = probe.challenge_shot
					var legal := probe._all_stopped() and ledger.finish(probe._pocketed_this_shot.has(0)).is_empty() and not ledger.pocketed_targets.is_empty()
					legal = legal and (not modifiers.has("bank_required") or ledger.bank_pot)
					legal = legal and (not modifiers.has("spin_required") or ledger.spin_pot)
					probe.free()
					if legal:
						return {"angle":angle, "power":power, "spin":english}
					if Time.get_ticks_usec() - slice_start >= SLICE_USEC:
						await tree.process_frame
						slice_start = Time.get_ticks_usec()
	return {}
