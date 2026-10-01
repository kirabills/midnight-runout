class_name LuckyBallAIAdapter
extends RefCounted
## Restringe a IA ao alvo sorteado sem alterar dificuldade ou erro humano.

static func legal_targets(target_ball: int, active_numbers: Array[int]) -> Array[int]:
	if target_ball > 0 and active_numbers.has(target_ball):
		return [target_ball]
	return []

static func augment_context(base_context: Dictionary, target_ball: int) -> Dictionary:
	var result := base_context.duplicate(true)
	result["lucky_target"] = target_ball
	result["avoid_wrong_pockets"] = true
	return result
