class_name PhysicsProfile
extends Resource

@export var profile_name: StringName = &"balanced"
@export_range(0.1, 2.0) var ball_mass: float = 1.0
@export_range(0.7, 1.0) var ball_restitution: float = 0.925
# O perfil principal privilegia leitura rápida no celular sem transformar a
# tabela em borracha: força média cruza a mesa, enquanto força máxima ainda
# permite uma defesa de três tabelas, mas não fica ricocheteando por tempo demais.
@export_range(0.5, 1.0) var cushion_restitution: float = 0.72
@export_range(20.0, 200.0) var cloth_deceleration: float = 78.0
@export_range(20.0, 300.0) var sliding_deceleration: float = 128.0
@export_range(0.1, 30.0) var rolling_transition_rate: float = 9.0
@export_range(0.0, 5.0) var spin_decay: float = 0.72
@export_range(0.0, 1.0) var side_spin_cushion_factor: float = 0.18
@export_range(0.0, 0.2) var ball_tangent_friction: float = 0.032
@export_range(0.0, 0.2) var cushion_tangent_friction: float = 0.045
@export_range(0.0, 1.0) var top_spin_collision_factor: float = 0.30
@export_range(0.0, 1.0) var back_spin_collision_factor: float = 0.38
@export_range(0.5, 1.5) var pocket_assist_radius: float = 1.16
@export_range(0.0, 300.0) var pocket_funnel_acceleration: float = 92.0
@export_range(0.8, 2.0) var power_curve_exponent: float = 1.30
@export_range(40.0, 400.0) var minimum_strike_speed: float = 145.0
@export_range(0.1, 8.0) var sleep_speed: float = 2.6
@export_range(0.1, 4.0) var sleep_angular_speed: float = 0.24
@export_range(1.0, 20.0) var low_speed_damping: float = 7.5
@export_range(1, 12) var maximum_substeps: int = 5
@export_range(100.0, 2000.0) var maximum_speed: float = 1220.0

func shot_speed(normalized_power: float, multiplier: float = 1.0) -> float:
	var shaped_power: float = pow(clampf(normalized_power, 0.0, 1.0), power_curve_exponent)
	return lerpf(minimum_strike_speed, maximum_speed * multiplier, shaped_power)

static func balanced() -> PhysicsProfile:
	var profile := PhysicsProfile.new()
	profile.profile_name = &"balanced"
	return profile

static func arcade() -> PhysicsProfile:
	var profile := PhysicsProfile.new()
	profile.profile_name = &"arcade"
	profile.ball_restitution = 0.97
	profile.cushion_restitution = 0.88
	profile.cloth_deceleration = 56.0
	profile.sliding_deceleration = 112.0
	profile.power_curve_exponent = 1.22
	return profile

static func realistic() -> PhysicsProfile:
	var profile := PhysicsProfile.new()
	profile.profile_name = &"realistic"
	profile.ball_restitution = 0.90
	profile.cushion_restitution = 0.68
	profile.cloth_deceleration = 88.0
	profile.sliding_deceleration = 146.0
	profile.side_spin_cushion_factor = 0.24
	profile.power_curve_exponent = 1.36
	return profile
