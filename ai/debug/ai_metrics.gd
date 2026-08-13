class_name AIMetrics
extends RefCounted

var decisions: int = 0
var total_decision_ms: float = 0.0
var candidates: int = 0
var simulations: int = 0
var shot_types: Dictionary = {}
var fouls: int = 0
var scratches: int = 0
var successful_pots: int = 0

func record_decision(result: AIShotResult) -> void:
	decisions += 1
	total_decision_ms += result.elapsed_ms
	candidates += result.candidates_considered
	simulations += result.simulations_run
	if result.selected != null:
		var key := String(result.selected.shot_type)
		shot_types[key] = int(shot_types.get(key, 0)) + 1

func record_outcome(foul: bool, scratch: bool, potted: bool) -> void:
	fouls += int(foul)
	scratches += int(scratch)
	successful_pots += int(potted)

func snapshot() -> Dictionary:
	return {
		"decisions": decisions,
		"average_decision_ms": total_decision_ms / maxf(float(decisions), 1.0),
		"average_candidates": float(candidates) / maxf(float(decisions), 1.0),
		"simulations": simulations,
		"shot_types": shot_types.duplicate(true),
		"fouls": fouls,
		"scratches": scratches,
		"successful_pots": successful_pots,
	}

func to_csv() -> String:
	var data := snapshot()
	return "decisions,average_decision_ms,average_candidates,simulations,fouls,scratches,successful_pots\n%d,%.3f,%.3f,%d,%d,%d,%d\n" % [data.decisions, data.average_decision_ms, data.average_candidates, data.simulations, data.fouls, data.scratches, data.successful_pots]
