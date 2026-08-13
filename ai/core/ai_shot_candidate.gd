class_name AIShotCandidate
extends RefCounted

var shot_type: StringName = &"direct"
var target_number: int = -1
var object_number: int = -1
var pocket_index: int = -1
var pocket: Vector2 = Vector2.ZERO
var bank_point: Vector2 = Vector2.ZERO
var ghost: Vector2 = Vector2.ZERO
var direction: Vector2 = Vector2.RIGHT
var power: float = 0.4
var spin: Vector2 = Vector2.ZERO
var cue_distance: float = 0.0
var object_distance: float = 0.0
var cut_angle_deg: float = 0.0
var pocket_entry_quality: float = 1.0
var route_difficulty: float = 0.0
var aim_tolerance_rad: float = 0.0
var validated_power_floor: float = 0.06
var success_probability: float = 0.0
var foul_risk: float = 0.0
var scratch_risk: float = 0.0
var out_of_bounds_risk: float = 0.0
var predicted_collisions: int = 0
var predicted_cue_position: Vector2 = Vector2.ZERO
var next_shot_quality: float = 0.0
var offensive_score: float = 0.0
var defensive_score: float = 0.0
var total_score: float = -INF
var computation_cost: int = 1
var accepted: bool = true
var reason: String = ""
var simulation: Dictionary = {}

func to_dictionary() -> Dictionary:
	return {
		"type": String(shot_type),
		"target_number": target_number,
		"object_number": object_number,
		"pocket_index": pocket_index,
		"pocket": pocket,
		"bank_point": bank_point,
		"ghost": ghost,
		"direction": direction,
		"power": power,
		"spin": spin,
		"cue_distance": cue_distance,
		"object_distance": object_distance,
		"cut_angle": cut_angle_deg,
		"pocket_entry_quality": pocket_entry_quality,
		"route_difficulty": route_difficulty,
		"aim_tolerance_rad": aim_tolerance_rad,
		"validated_power_floor": validated_power_floor,
		"success_probability": success_probability,
		"foul_risk": foul_risk,
		"scratch_risk": scratch_risk,
		"out_of_bounds_risk": out_of_bounds_risk,
		"predicted_collisions": predicted_collisions,
		"predicted_cue": predicted_cue_position,
		"position_score": next_shot_quality,
		"offensive_score": offensive_score,
		"defensive_score": defensive_score,
		"score": total_score,
		"computation_cost": computation_cost,
		"accepted": accepted,
		"reason": reason,
		"simulation": simulation,
	}
