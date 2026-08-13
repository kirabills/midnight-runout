class_name AIPowerCalculator
extends RefCounted

func calculate(cue_distance: float, object_distance: float, cut_angle_deg: float, shot_type: StringName, physics: Dictionary = {}) -> float:
	var cloth_deceleration := float(physics.get("cloth_deceleration", 66.0))
	var sliding_deceleration := float(physics.get("sliding_deceleration", 128.0)) * 0.34
	var effective_deceleration := maxf(cloth_deceleration, sliding_deceleration)
	var minimum_speed := float(physics.get("minimum_strike_speed", 145.0))
	var maximum_speed := float(physics.get("maximum_speed", 1220.0))
	var curve_exponent := float(physics.get("power_curve_exponent", 1.3))
	var restitution := float(physics.get("ball_restitution", 0.925))
	var cushion_restitution := float(physics.get("cushion_restitution", 0.79))
	var cut_transfer := maxf(cos(deg_to_rad(cut_angle_deg)), 0.16)
	var collision_transfer := maxf((1.0 + restitution) * 0.5 * cut_transfer, 0.14)
	# Não mira no limite em que a bola quase para na boca. A velocidade residual
	# dá margem real para quinas, funil da caçapa e pequena dispersão de execução.
	var terminal_speed := 110.0
	if shot_type == &"bank":
		terminal_speed = 140.0
		collision_transfer *= cushion_restitution
	elif shot_type == &"combination":
		terminal_speed = 125.0
		collision_transfer *= maxf((1.0 + restitution) * 0.5, 0.8)
	elif shot_type == &"kick":
		terminal_speed = 145.0
		collision_transfer *= cushion_restitution
	elif shot_type == &"safety":
		terminal_speed = 35.0
	var object_speed_at_contact := sqrt(maxf(terminal_speed * terminal_speed + 2.0 * effective_deceleration * object_distance * 1.12, 0.0))
	var cue_speed_at_contact := object_speed_at_contact / collision_transfer
	var required_strike_speed := sqrt(maxf(cue_speed_at_contact * cue_speed_at_contact + 2.0 * effective_deceleration * cue_distance * 1.05, 0.0))
	# Converte a velocidade necessária pela inversa exata de PhysicsProfile.shot_speed().
	var normalized_speed := clampf((required_strike_speed - minimum_speed) / maxf(maximum_speed - minimum_speed, 1.0), 0.0, 1.0)
	var power := pow(normalized_speed, 1.0 / maxf(curve_exponent, 0.1))
	if shot_type == &"safety":
		power = minf(power, 0.4)
	return clampf(power, 0.06, 0.94)
