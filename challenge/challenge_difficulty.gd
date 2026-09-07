class_name ChallengeDifficulty
extends RefCounted

static func for_node(sector: int, layer: int, kind: String, seed_value: int) -> Dictionary:
	var depth: int = maxi(0, (sector - 1) * 7 + layer)
	var tier: int = maxi(1, 1 + floori(float(depth) / 4.0))
	var phase: int = posmod(hash("%d:difficulty" % seed_value), 3)
	var ball_count: int = clampi(2 + floori(float(depth + phase) / 5.0), 2, 8)
	if kind == "elite":
		ball_count = mini(8, ball_count + 1)
	elif kind == "boss":
		ball_count = mini(8, ball_count + 2)
	var blocker_count: int = clampi(1 + floori(float(depth) / 12.0), 1, 3)
	if kind == "elite":
		blocker_count = mini(3, blocker_count + 1)
	elif kind == "boss":
		blocker_count = 3
	var shot_margin: int = 2 if phase == 0 else (1 if phase == 1 else 3)
	var shot_limit: int = maxi(1, ball_count + shot_margin)
	var time_limit: int = 0
	if phase == 2 or kind == "boss":
		time_limit = maxi(28, 70 + ball_count * 8 - mini(depth, 42))
	var modifier_count: int = clampi(floori(float(depth) / 8.0), 0, 2)
	if kind == "elite":
		modifier_count = maxi(1, modifier_count)
	elif kind == "boss":
		modifier_count = 2
	var rating: float = 1.0 + depth * 0.075 + ball_count * 0.10 + modifier_count * 0.28
	if kind == "elite":
		rating *= 1.22
	elif kind == "boss":
		rating *= 1.48
	return {
		"tier":tier,
		"rating":snappedf(rating, 0.01),
		"ball_count":ball_count,
		"blocker_count":blocker_count,
		"shot_limit":shot_limit,
		"time_limit":time_limit,
		"par_shots":maxi(1, ball_count + 1),
		"perfect_shots":maxi(1, ball_count),
		"modifier_count":modifier_count,
	}
