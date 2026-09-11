class_name ChallengeDifficulty
extends RefCounted

static func for_node(sector: int, layer: int, kind: String, seed_value: int, route_id: String = "control", family_id: String = "precision") -> Dictionary:
	var cycle: int = maxi(0, floori(float(sector - 1) / 4.0))
	var cycle_step: int = posmod(sector - 1, 4)
	var phase: int = posmod(hash("%d:difficulty" % seed_value), 3)
	var route_add: int = 0 if route_id == "control" else (1 if route_id == "technique" else 2)
	var kind_add: int = 2 if kind == "boss" else (1 if kind == "elite" else 0)
	var execution: int = clampi(1 + floori(float(cycle) / 2.0) + floori(float(layer) / 3.0) + route_add + kind_add, 1, 5)
	var planning: int = clampi(1 + floori(float(cycle_step + layer) / 2.0) + (1 if family_id in ["sequence", "cue_control"] else 0) + kind_add, 1, 5)
	var pressure: int = clampi(1 + floori(float(cycle_step) / 2.0) + (2 if route_id == "pressure" else 0) + (1 if family_id == "time_control" else 0) + kind_add, 1, 5)
	var restrictions: int = clampi(1 + floori(float(cycle) / 3.0) + route_add + kind_add, 1, 5)
	var tier: int = maxi(1, ceili(float(execution + planning + pressure + restrictions) / 4.0))
	var ball_count: int = clampi(2 + floori(float(planning + layer + phase) / 3.0), 2, 6)
	if family_id in ["precision", "bank"]:
		ball_count = mini(ball_count, 4)
	if kind == "boss":
		ball_count = mini(6, ball_count + 1)
	var obstacle_count: int = clampi(floori(float(restrictions + 1) / 2.0), 1, 3)
	if route_id == "control":
		obstacle_count = mini(obstacle_count, 2)
	var shot_margin: int = 3 if route_id == "control" else (2 if route_id == "technique" else 1)
	var shot_limit: int = maxi(1, ball_count + shot_margin)
	var time_limit: int = 0
	if family_id == "time_control" or route_id == "pressure":
		time_limit = maxi(32, 72 + ball_count * 7 - pressure * 6)
	var modifier_count: int = clampi(floori(float(restrictions - 1) / 2.0), 0, 2)
	if kind == "boss":
		modifier_count = mini(2, maxi(1, modifier_count))
	var rating: float = clampf(0.35 + float(execution + planning + pressure + restrictions) * 0.27, 1.0, 5.0)
	return {
		"tier":tier,
		"rating":snappedf(rating, 0.01),
		"execution":execution,
		"planning":planning,
		"pressure":pressure,
		"restrictions":restrictions,
		"ball_count":ball_count,
		"obstacle_count":obstacle_count,
		"shot_limit":shot_limit,
		"time_limit":time_limit,
		"par_shots":maxi(1, ball_count + (1 if route_id == "control" else 0)),
		"perfect_shots":maxi(1, ball_count),
		"modifier_count":modifier_count,
	}
