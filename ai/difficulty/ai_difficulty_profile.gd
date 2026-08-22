class_name AIDifficultyProfile
extends Resource

@export var id: StringName = &"normal"
@export var display_name: String = "Médio"
@export_range(0.0, 0.2, 0.001) var aim_sigma: float = 0.035
@export_range(0.0, 0.3, 0.001) var power_sigma: float = 0.07
@export_range(0.0, 0.3, 0.001) var spin_sigma: float = 0.04
@export_range(40.0, 88.0, 1.0) var maximum_cut_angle: float = 76.0
@export_range(0.0, 8.0, 0.25) var corridor_margin: float = 2.0
@export_range(6, 96, 1) var maximum_candidates: int = 32
@export_range(0, 20, 1) var maximum_simulations: int = 6
@export_range(30, 360, 1) var simulation_steps: int = 150
@export_range(0, 3, 1) var planning_depth: int = 1
@export_range(0.0, 1.0, 0.01) var minimum_success: float = 0.38
@export_range(0.0, 2.0, 0.01) var offense_weight: float = 1.0
@export_range(0.0, 2.0, 0.01) var position_weight: float = 0.65
@export_range(0.0, 2.0, 0.01) var safety_weight: float = 0.45
@export_range(0.0, 3.0, 0.01) var risk_weight: float = 1.0
@export_range(0.0, 1.0, 0.01) var bank_frequency: float = 0.12
@export_range(0.0, 1.0, 0.01) var combination_frequency: float = 0.08
@export_range(0.0, 1.0, 0.01) var selection_temperature: float = 0.12
@export_range(0.0, 3.0, 0.05) var minimum_think_time: float = 0.35
@export_range(0.1, 4.0, 0.05) var maximum_think_time: float = 1.35

static func for_id(value: StringName) -> AIDifficultyProfile:
	var normalized := value
	if normalized == &"medium":
		normalized = &"normal"
	var path := "res://ai/resources/difficulties/%s.tres" % String(normalized)
	var loaded := ResourceLoader.load(path) as AIDifficultyProfile
	if loaded != null:
		return loaded.duplicate() as AIDifficultyProfile
	return ResourceLoader.load("res://ai/resources/difficulties/normal.tres").duplicate() as AIDifficultyProfile

func apply_quality(quality: StringName) -> void:
	match quality:
		&"low":
			maximum_candidates = maxi(8, roundi(maximum_candidates * 0.55))
			maximum_simulations = maxi(2, roundi(maximum_simulations * 0.45))
			simulation_steps = maxi(60, roundi(simulation_steps * 0.6))
		&"balanced":
			maximum_candidates = maxi(8, roundi(maximum_candidates * 0.8))
			maximum_simulations = maxi(2, roundi(maximum_simulations * 0.75))
			simulation_steps = maxi(60, roundi(simulation_steps * 0.8))
		&"high":
			maximum_candidates = roundi(maximum_candidates * 1.25)
			maximum_simulations = roundi(maximum_simulations * 1.35)
			simulation_steps = roundi(simulation_steps * 1.2)
		_:
			pass
