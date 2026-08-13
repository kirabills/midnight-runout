class_name AITargetSelector
extends RefCounted

var point_race_strategy := AI61Strategy.new()

func select_targets(table: Dictionary, analyzer: AITableAnalyzer, limit: int, profile: AIDifficultyProfile = null) -> Array[int]:
	var scored: Array[Dictionary] = []
	var cue: Dictionary = table.get("cue", {})
	if cue.is_empty():
		return []
	for number: int in Array(table.get("legal_numbers", [])):
		var ball := analyzer.find_ball(table, number)
		if ball.is_empty() or bool(ball.pocketed):
			continue
		var nearest_pocket := analyzer.distance_to_nearest_pocket(Vector2(ball.position), table)
		var cue_distance := Vector2(cue.position).distance_to(Vector2(ball.position))
		var ease_score: float = -cue_distance * 0.35 - nearest_pocket * 0.55
		var strategic_score: float = ease_score + (180.0 if number in [8, 9] else 0.0)
		if StringName(table.get("mode", &"")) == &"mode_61" and profile != null:
			strategic_score = point_race_strategy.target_priority(number, ease_score, table, profile)
		scored.append({"number": number, "score": strategic_score})
	scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.score) > float(b.score))
	var result: Array[int] = []
	for item in scored.slice(0, mini(limit, scored.size())):
		result.append(int(item.number))
	return result
