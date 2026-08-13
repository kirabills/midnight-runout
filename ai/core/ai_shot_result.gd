class_name AIShotResult
extends RefCounted

var selected: AIShotCandidate
var candidates_considered: int = 0
var candidates_rejected: int = 0
var simulations_run: int = 0
var elapsed_ms: float = 0.0
var complexity: float = 0.0
var state: StringName = &"idle"
var reason: String = ""

func to_dictionary() -> Dictionary:
	var result := selected.to_dictionary() if selected != null else {
		"type": "default",
		"direction": Vector2.RIGHT,
		"power": 0.4,
		"spin": Vector2.ZERO,
		"target_number": -1,
		"score": -INF,
	}
	result["candidates_considered"] = candidates_considered
	result["candidates_rejected"] = candidates_rejected
	result["simulations_run"] = simulations_run
	result["decision_time_ms"] = elapsed_ms
	result["complexity"] = complexity
	result["planner_state"] = String(state)
	result["decision_reason"] = reason
	return result
