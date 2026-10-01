class_name AIPhysicsSimulator
extends RefCounted

const DEFAULT_CUSHION_DEPTH := 17.0
const DEFAULT_CORNER_MOUTH_GAP := 34.0
const DEFAULT_MIDDLE_MOUTH_GAP := 33.5
const DEFAULT_CORNER_JAW_BEVEL := 15.0
const DEFAULT_MIDDLE_JAW_BEVEL := 10.0
const DEFAULT_JAW_FACE_THICKNESS := 1.8

var last_peak_slice_ms := 0.0
var last_yield_count := 0

func simulate(candidate: AIShotCandidate, table: Dictionary, difficulty: AIDifficultyProfile, physics: Dictionary = {}) -> Dictionary:
	var job := _create_simulation_job(candidate, table, difficulty, physics)
	while not bool(job.done):
		_advance_simulation_job(job, 32)
	return Dictionary(job.result)

func simulate_incremental(candidate: AIShotCandidate, table: Dictionary, difficulty: AIDifficultyProfile, physics: Dictionary, tree: SceneTree, slice_usec: int = 1800) -> Dictionary:
	last_peak_slice_ms = 0.0
	last_yield_count = 0
	var job := _create_simulation_job(candidate, table, difficulty, physics)
	while not bool(job.done):
		var slice_started := Time.get_ticks_usec()
		while not bool(job.done) and Time.get_ticks_usec() - slice_started < slice_usec:
			_advance_simulation_job(job, 1)
		last_peak_slice_ms = maxf(last_peak_slice_ms, float(Time.get_ticks_usec() - slice_started) / 1000.0)
		if not bool(job.done):
			last_yield_count += 1
			await tree.process_frame
	return Dictionary(job.result)

func _create_simulation_job(candidate: AIShotCandidate, table: Dictionary, difficulty: AIDifficultyProfile, physics: Dictionary) -> Dictionary:
	var states: Array[Dictionary] = []
	for source_value: Variant in Array(table.get("balls", [])):
		var source: Dictionary = source_value
		states.append({
			"number": int(source.number),
			"position": Vector2(source.position),
			"velocity": Vector2.ZERO,
			"angular_velocity": Vector2.ZERO,
			"spin": Vector2.ZERO,
			"rolling_ratio": 1.0,
			"pocketed": bool(source.pocketed),
		})
	var cue := _find(states, 0)
	if cue.is_empty():
		return {"done": true, "result": {"valid": false, "reason": "cue_missing"}}
	var maximum_speed := float(physics.get("maximum_speed", 1250.0))
	var minimum_speed := float(physics.get("minimum_strike_speed", 145.0))
	var power_curve := float(physics.get("power_curve_exponent", 1.3))
	var radius := float(table.get("radius", 12.0))
	var table_size := Vector2(table.get("table_size", Vector2(1000, 500)))
	var pockets: Array = table.get("pockets", [])
	var cushion_segments := _cushion_collision_segments(table_size, physics)
	var launch_speed := lerpf(minimum_speed, maximum_speed, pow(clampf(candidate.power, 0.0, 1.0), power_curve))
	var safe_direction := candidate.direction.normalized()
	if safe_direction.length_squared() < 0.5:
		safe_direction = Vector2.RIGHT
	cue.velocity = safe_direction * launch_speed
	cue.spin = Vector2(candidate.spin)
	var launch_roll := clampf(0.12 + float(cue.spin.y) * 1.12, -0.72, 1.48)
	cue.angular_velocity = Vector2(safe_direction.y, -safe_direction.x) * launch_speed / radius * launch_roll
	cue.rolling_ratio = 0.0
	return {
		"candidate": candidate,
		"states": states,
		"cue": cue,
		"physics": physics,
		"maximum_speed": maximum_speed,
		"radius": radius,
		"table_size": table_size,
		"pockets": pockets,
		"cushion_segments": cushion_segments,
		"first_hit": -1,
		"collision_count": 0,
		"pocketed_numbers": [] as Array[int],
		"pocket_speeds": {},
		"pocket_alignments": {},
		"captured_pockets": {},
		"dt": 1.0 / 120.0,
		"sleep_speed": float(physics.get("sleep_speed", 2.6)),
		"maximum_substeps": int(physics.get("maximum_substeps", 4)),
		"intended_number": candidate.object_number if candidate.object_number >= 0 else candidate.target_number,
		"intended_has_moved": false,
		"target_capture_step": -1,
		"step_index": 0,
		"maximum_steps": maxi(difficulty.simulation_steps, 60),
		"done": false,
		"result": {},
	}

func _advance_simulation_job(job: Dictionary, step_budget: int) -> void:
	if bool(job.done):
		return
	var candidate: AIShotCandidate = job.candidate
	var states: Array[Dictionary] = job.states
	var physics: Dictionary = job.physics
	var maximum_speed := float(job.maximum_speed)
	var radius := float(job.radius)
	var table_size := Vector2(job.table_size)
	var pockets: Array = job.pockets
	var cushion_segments: Array[PackedVector2Array] = job.cushion_segments
	var pocketed_numbers: Array[int] = job.pocketed_numbers
	var pocket_speeds: Dictionary = job.pocket_speeds
	var pocket_alignments: Dictionary = job.pocket_alignments
	var captured_pockets: Dictionary = job.captured_pockets
	var dt := float(job.dt)
	var sleep_speed := float(job.sleep_speed)
	var maximum_substeps := int(job.maximum_substeps)
	var intended_number := int(job.intended_number)
	var steps_processed := 0
	while steps_processed < step_budget and not bool(job.done):
		var step_index := int(job.step_index)
		if step_index >= int(job.maximum_steps):
			_finish_simulation_job(job)
			break
		var moving := false
		var maximum_velocity := 0.0
		for ball in states:
			if bool(ball.pocketed):
				continue
			var speed := Vector2(ball.velocity).length()
			if speed > sleep_speed:
				moving = true
				maximum_velocity = maxf(maximum_velocity, speed)
		if not moving:
			_finish_simulation_job(job)
			break
		var substeps := clampi(ceili(maximum_velocity * dt / (radius * 0.55)), 1, maximum_substeps)
		var sub_delta := dt / float(substeps)
		for _substep in range(substeps):
			for ball in states:
				if bool(ball.pocketed):
					continue
				ball.position = Vector2(ball.position) + Vector2(ball.velocity) * sub_delta
				_apply_motion_decay(ball, sub_delta, radius, maximum_speed, physics)
				_check_pocket_or_cushion(ball, sub_delta, radius, table_size, pockets, cushion_segments, candidate, physics, pocketed_numbers, pocket_speeds, pocket_alignments, captured_pockets)
			for first in range(states.size()):
				if bool(states[first].pocketed):
					continue
				for second in range(first + 1, states.size()):
					if bool(states[second].pocketed):
						continue
					var delta := Vector2(states[second].position) - Vector2(states[first].position)
					if delta.length_squared() >= radius * radius * 4.0 or delta.length_squared() < 0.0001:
						continue
					var normal := delta.normalized()
					var overlap := radius * 2.0 - delta.length()
					states[first].position = Vector2(states[first].position) - normal * overlap * 0.5
					states[second].position = Vector2(states[second].position) + normal * overlap * 0.5
					var relative_speed := (Vector2(states[second].velocity) - Vector2(states[first].velocity)).dot(normal)
					if relative_speed >= 0.0:
						continue
					var impact_speed := -relative_speed
					var restitution := lerpf(0.82, float(physics.get("ball_restitution", 0.94)), clampf(impact_speed / 320.0, 0.0, 1.0))
					var impulse := -(1.0 + restitution) * relative_speed * 0.5
					states[first].velocity = Vector2(states[first].velocity) - normal * impulse
					states[second].velocity = Vector2(states[second].velocity) + normal * impulse
					var tangent := normal.orthogonal()
					var relative_tangent := (Vector2(states[second].velocity) - Vector2(states[first].velocity)).dot(tangent)
					var spin_transfer := (float(Vector2(states[first].spin).x) - float(Vector2(states[second].spin).x)) * impact_speed * 0.018
					var tangent_friction := float(physics.get("ball_tangent_friction", 0.032))
					var tangent_impulse := clampf(-relative_tangent * tangent_friction + spin_transfer, -absf(impulse) * 0.075, absf(impulse) * 0.075)
					states[first].velocity = Vector2(states[first].velocity) - tangent * tangent_impulse
					states[second].velocity = Vector2(states[second].velocity) + tangent * tangent_impulse
					var cue_state: Dictionary = states[first] if int(states[first].number) == 0 else (states[second] if int(states[second].number) == 0 else {})
					if not cue_state.is_empty() and absf(float(Vector2(cue_state.spin).y)) > 0.02:
						var cue_is_first := cue_state == states[first]
						var follow_direction := normal if cue_is_first else -normal
						var follow_factor := float(physics.get("top_spin_collision_factor", 0.30)) if float(Vector2(cue_state.spin).y) > 0.0 else float(physics.get("back_spin_collision_factor", 0.38))
						cue_state.velocity = Vector2(cue_state.velocity) + follow_direction * impact_speed * float(Vector2(cue_state.spin).y) * follow_factor
						cue_state.spin = Vector2(Vector2(cue_state.spin).x, float(Vector2(cue_state.spin).y) * 0.46)
					states[first].spin = Vector2(Vector2(states[first].spin).x * 0.82, Vector2(states[first].spin).y)
					states[second].spin = Vector2(Vector2(states[second].spin).x * 0.82, Vector2(states[second].spin).y)
					job.collision_count = int(job.collision_count) + 1
					if int(job.first_hit) < 0:
						if int(states[first].number) == 0:
							job.first_hit = int(states[second].number)
						elif int(states[second].number) == 0:
							job.first_hit = int(states[first].number)
		var intended_state := _find(states, intended_number)
		if not intended_state.is_empty():
			job.intended_has_moved = bool(job.intended_has_moved) or Vector2(intended_state.velocity).length() > sleep_speed
			if bool(intended_state.pocketed) and int(job.target_capture_step) < 0:
				job.target_capture_step = step_index
			if int(job.target_capture_step) >= 0 and step_index - int(job.target_capture_step) >= 90:
				_finish_simulation_job(job)
				break
			if candidate.shot_type in [&"direct", &"bank"] and bool(job.intended_has_moved) and not bool(intended_state.pocketed) and Vector2(intended_state.velocity).length() <= sleep_speed:
				_finish_simulation_job(job)
				break
		job.step_index = step_index + 1
		steps_processed += 1
		if int(job.step_index) >= int(job.maximum_steps):
			_finish_simulation_job(job)

func _finish_simulation_job(job: Dictionary) -> void:
	if bool(job.done):
		return
	var candidate: AIShotCandidate = job.candidate
	var states: Array[Dictionary] = job.states
	var cue: Dictionary = job.cue
	var intended_number := int(job.intended_number)
	var pocketed_numbers: Array[int] = job.pocketed_numbers
	var pocket_speeds: Dictionary = job.pocket_speeds
	var pocket_alignments: Dictionary = job.pocket_alignments
	var captured_pockets: Dictionary = job.captured_pockets
	var target_pocketed := pocketed_numbers.has(intended_number)
	var cue_pocketed := pocketed_numbers.has(0)
	var cue_velocity := Vector2(cue.velocity)
	var projected_cue_scratch := not cue_pocketed and _projects_into_pocket(Vector2(cue.position), cue_velocity, Vector2(job.table_size), Array(job.pockets), float(job.radius), Dictionary(job.physics))
	var legal_first_hit := int(job.first_hit) == candidate.target_number
	var final_cue := Vector2(cue.position)
	var intended_ball := _find(states, intended_number)
	var target_final := Vector2(intended_ball.get("position", candidate.pocket))
	var actual_pocket := Vector2(captured_pockets.get(intended_number, Vector2(INF, INF)))
	var intended_pocket_matched := target_pocketed and actual_pocket.distance_to(candidate.pocket) <= 1.0
	job.result = {
		"valid": legal_first_hit and not cue_pocketed,
		"first_hit": int(job.first_hit),
		"target_pocketed": target_pocketed,
		"intended_pocket_matched": intended_pocket_matched,
		"cue_pocketed": cue_pocketed,
		"projected_cue_scratch": projected_cue_scratch,
		"pocketed": pocketed_numbers,
		"final_cue": final_cue,
		"final_cue_velocity": cue_velocity,
		"target_final": target_final,
		"target_pocket_distance": target_final.distance_to(candidate.pocket),
		"target_pocket_speed": float(pocket_speeds.get(intended_number, 0.0)),
		"target_pocket_alignment": float(pocket_alignments.get(intended_number, 0.0)),
		"collisions": int(job.collision_count),
	}
	job.done = true

func _projects_into_pocket(position: Vector2, velocity: Vector2, table_size: Vector2, pockets: Array, radius: float, physics: Dictionary) -> bool:
	var speed := velocity.length()
	if speed <= float(physics.get("sleep_speed", 2.6)):
		return false
	var direction := velocity / speed
	var rolling_deceleration := float(physics.get("cloth_deceleration", 78.0))
	var sliding_deceleration := float(physics.get("sliding_deceleration", 128.0)) * 0.34
	var conservative_deceleration := maxf(minf(rolling_deceleration, sliding_deceleration), 1.0)
	var stopping_distance := speed * speed / (2.0 * conservative_deceleration)
	var edge_distance := INF
	if direction.x > 0.0001:
		edge_distance = minf(edge_distance, (table_size.x - position.x) / direction.x)
	elif direction.x < -0.0001:
		edge_distance = minf(edge_distance, -position.x / direction.x)
	if direction.y > 0.0001:
		edge_distance = minf(edge_distance, (table_size.y - position.y) / direction.y)
	elif direction.y < -0.0001:
		edge_distance = minf(edge_distance, -position.y / direction.y)
	var finish := position + direction * minf(stopping_distance, maxf(edge_distance, 0.0) + radius)
	for pocket_value: Variant in pockets:
		var pocket := Vector2(pocket_value)
		var capture_radius := 21.5 if absf(pocket.x - table_size.x * 0.5) <= 1.0 else 22.5
		var closest := Geometry2D.get_closest_point_to_segment(pocket, position, finish)
		if closest.distance_to(pocket) <= capture_radius:
			return true
	return false

func _apply_motion_decay(ball: Dictionary, delta: float, radius: float, maximum_speed: float, physics: Dictionary) -> void:
	var velocity := Vector2(ball.velocity)
	var speed := velocity.length()
	var angular_velocity := Vector2(ball.angular_velocity)
	var rolling_angular := Vector2(velocity.y, -velocity.x) / radius
	var sleep_speed := float(physics.get("sleep_speed", 2.6))
	var sleep_angular_speed := float(physics.get("sleep_angular_speed", 0.24))
	if speed <= sleep_speed and angular_velocity.distance_to(rolling_angular) <= sleep_angular_speed:
		ball.velocity = Vector2.ZERO
		ball.spin = Vector2(ball.spin).move_toward(Vector2.ZERO, float(physics.get("spin_decay", 0.72)) * delta)
		ball.rolling_ratio = 1.0
		return
	var surface_velocity := Vector2(-angular_velocity.y, angular_velocity.x) * radius
	var slip_velocity := velocity - surface_velocity
	if slip_velocity.length() > 5.0 and speed > sleep_speed:
		ball.rolling_ratio = move_toward(float(ball.rolling_ratio), 0.0, float(physics.get("rolling_transition_rate", 9.0)) * delta)
		ball.velocity = velocity.move_toward(surface_velocity, float(physics.get("sliding_deceleration", 128.0)) * 0.34 * delta)
		var transition := clampf(float(physics.get("rolling_transition_rate", 9.0)) * delta, 0.0, 1.0)
		ball.angular_velocity = angular_velocity.lerp(rolling_angular, transition)
	else:
		ball.rolling_ratio = move_toward(float(ball.rolling_ratio), 1.0, float(physics.get("rolling_transition_rate", 9.0)) * delta)
		ball.velocity = velocity.move_toward(Vector2.ZERO, float(physics.get("cloth_deceleration", 78.0)) * delta)
		if Vector2(ball.velocity).length() < sleep_speed * 4.0:
			ball.velocity = Vector2(ball.velocity) * exp(-float(physics.get("low_speed_damping", 7.5)) * delta)
		ball.angular_velocity = Vector2(Vector2(ball.velocity).y, -Vector2(ball.velocity).x) / radius
	ball.spin = Vector2(ball.spin) * exp(-float(physics.get("spin_decay", 0.72)) * delta)
	if Vector2(ball.velocity).length() > maximum_speed:
		ball.velocity = Vector2(ball.velocity).limit_length(maximum_speed)

func _check_pocket_or_cushion(ball: Dictionary, delta: float, radius: float, table_size: Vector2, pockets: Array, cushion_segments: Array[PackedVector2Array], candidate: AIShotCandidate, physics: Dictionary, pocketed_numbers: Array[int], pocket_speeds: Dictionary, pocket_alignments: Dictionary, captured_pockets: Dictionary) -> void:
	for pocket_value: Variant in pockets:
		var pocket := Vector2(pocket_value)
		var capture_radius := 21.5 if absf(pocket.x - table_size.x * 0.5) <= 1.0 else 22.5
		var pocket_distance := Vector2(ball.position).distance_to(pocket)
		var assist_radius := capture_radius * float(physics.get("pocket_assist_radius", 1.16))
		if pocket_distance < assist_radius and pocket_distance > capture_radius and pocket_distance > 0.001:
			var inward := Vector2(ball.position).direction_to(pocket)
			var capture_strength := 1.0 - pocket_distance / assist_radius
			var escaping_speed := -Vector2(ball.velocity).dot(inward)
			if escaping_speed < Vector2(ball.velocity).length() * 0.62:
				ball.velocity = Vector2(ball.velocity) + inward * capture_strength * float(physics.get("pocket_funnel_acceleration", 92.0)) * delta
		if pocket_distance <= capture_radius:
			var pocket_speed := Vector2(ball.velocity).length()
			var inward_at_capture := Vector2(ball.position).direction_to(pocket)
			pocket_speeds[int(ball.number)] = pocket_speed
			pocket_alignments[int(ball.number)] = Vector2(ball.velocity).normalized().dot(inward_at_capture) if pocket_speed > 0.01 else 0.0
			captured_pockets[int(ball.number)] = pocket
			ball.pocketed = true
			ball.velocity = Vector2.ZERO
			ball.angular_velocity = Vector2.ZERO
			pocketed_numbers.append(int(ball.number))
			return
	var bounced := _resolve_cushion_collision(ball, radius, table_size, cushion_segments, candidate, physics)
	if float(Vector2(ball.position).x) < radius:
		ball.position = Vector2(radius, Vector2(ball.position).y)
		bounced = _apply_cushion_response(ball, Vector2.RIGHT, radius, candidate, physics) or bounced
	elif float(Vector2(ball.position).x) > table_size.x - radius:
		ball.position = Vector2(table_size.x - radius, Vector2(ball.position).y)
		bounced = _apply_cushion_response(ball, Vector2.LEFT, radius, candidate, physics) or bounced
	if float(Vector2(ball.position).y) < radius:
		ball.position = Vector2(Vector2(ball.position).x, radius)
		bounced = _apply_cushion_response(ball, Vector2.DOWN, radius, candidate, physics) or bounced
	elif float(Vector2(ball.position).y) > table_size.y - radius:
		ball.position = Vector2(Vector2(ball.position).x, table_size.y - radius)
		bounced = _apply_cushion_response(ball, Vector2.UP, radius, candidate, physics) or bounced

func _resolve_cushion_collision(ball: Dictionary, radius: float, table_size: Vector2, segments: Array[PackedVector2Array], candidate: AIShotCandidate, physics: Dictionary) -> bool:
	var collision_radius := radius + float(physics.get("jaw_face_thickness", DEFAULT_JAW_FACE_THICKNESS))
	var depth := float(physics.get("cushion_depth", DEFAULT_CUSHION_DEPTH)) + collision_radius
	var position := Vector2(ball.position)
	if position.x > depth and position.x < table_size.x - depth and position.y > depth and position.y < table_size.y - depth:
		return false
	for segment in segments:
		var start: Vector2 = segment[0]
		var finish: Vector2 = segment[1]
		var edge := finish - start
		if edge.length_squared() <= 0.001:
			continue
		var along := clampf((Vector2(ball.position) - start).dot(edge) / edge.length_squared(), 0.0, 1.0)
		var closest := start + edge * along
		var delta := Vector2(ball.position) - closest
		var distance := delta.length()
		if distance >= collision_radius:
			continue
		var normal := delta / distance if distance > 0.001 else -Vector2(ball.velocity).normalized()
		if normal.length_squared() < 0.5:
			normal = edge.orthogonal().normalized()
		ball.position = closest + normal * collision_radius
		return _apply_cushion_response(ball, normal, radius, candidate, physics)
	return false

func _apply_cushion_response(ball: Dictionary, normal: Vector2, radius: float, _candidate: AIShotCandidate, physics: Dictionary) -> bool:
	var incoming_speed := Vector2(ball.velocity).dot(normal)
	if incoming_speed >= 0.0:
		return false
	var tangent := normal.orthogonal()
	var tangent_speed := Vector2(ball.velocity).dot(tangent)
	var normal_speed := -incoming_speed * float(physics.get("cushion_restitution", 0.72))
	var retained_tangent := tangent_speed * (1.0 - float(physics.get("cushion_tangent_friction", 0.045)))
	var side_kick := float(Vector2(ball.spin).x) * absf(incoming_speed) * float(physics.get("side_spin_cushion_factor", 0.18))
	ball.velocity = normal * normal_speed + tangent * (retained_tangent + side_kick)
	ball.spin = Vector2(float(Vector2(ball.spin).x) * 0.58, Vector2(ball.spin).y)
	# Replica a retomada de rolamento aplicada pela mesa real depois da tabela.
	# Sem isto a IA previa uma bola ainda deslizando, com distância e ângulo de
	# parada diferentes dos que seriam executados no jogo.
	var angular_velocity := Vector2(ball.angular_velocity)
	angular_velocity.x = lerpf(angular_velocity.x, float(Vector2(ball.velocity).y) / radius, 0.42)
	angular_velocity.y = lerpf(angular_velocity.y, -float(Vector2(ball.velocity).x) / radius, 0.42)
	ball.angular_velocity = angular_velocity
	return true

func _cushion_collision_segments(table_size: Vector2, physics: Dictionary) -> Array[PackedVector2Array]:
	var width := table_size.x
	var height := table_size.y
	var center_x := width * 0.5
	var depth := float(physics.get("cushion_depth", DEFAULT_CUSHION_DEPTH))
	var corner_gap := float(physics.get("corner_mouth_gap", DEFAULT_CORNER_MOUTH_GAP))
	var middle_gap := float(physics.get("middle_mouth_gap", DEFAULT_MIDDLE_MOUTH_GAP))
	var corner_bevel := float(physics.get("corner_jaw_bevel", DEFAULT_CORNER_JAW_BEVEL))
	var middle_bevel := float(physics.get("middle_jaw_bevel", DEFAULT_MIDDLE_JAW_BEVEL))
	var corner_inner := corner_gap + corner_bevel
	var middle_inner := middle_gap + middle_bevel
	return [
		PackedVector2Array([Vector2(corner_gap, 0), Vector2(corner_inner, depth)]),
		PackedVector2Array([Vector2(center_x - middle_gap, 0), Vector2(center_x - middle_inner, depth)]),
		PackedVector2Array([Vector2(center_x + middle_gap, 0), Vector2(center_x + middle_inner, depth)]),
		PackedVector2Array([Vector2(width - corner_gap, 0), Vector2(width - corner_inner, depth)]),
		PackedVector2Array([Vector2(corner_gap, height), Vector2(corner_inner, height - depth)]),
		PackedVector2Array([Vector2(center_x - middle_gap, height), Vector2(center_x - middle_inner, height - depth)]),
		PackedVector2Array([Vector2(center_x + middle_gap, height), Vector2(center_x + middle_inner, height - depth)]),
		PackedVector2Array([Vector2(width - corner_gap, height), Vector2(width - corner_inner, height - depth)]),
		PackedVector2Array([Vector2(0, corner_gap), Vector2(depth, corner_inner)]),
		PackedVector2Array([Vector2(0, height - corner_gap), Vector2(depth, height - corner_inner)]),
		PackedVector2Array([Vector2(width, corner_gap), Vector2(width - depth, corner_inner)]),
		PackedVector2Array([Vector2(width, height - corner_gap), Vector2(width - depth, height - corner_inner)]),
		PackedVector2Array([Vector2(corner_inner, depth), Vector2(center_x - middle_inner, depth)]),
		PackedVector2Array([Vector2(center_x + middle_inner, depth), Vector2(width - corner_inner, depth)]),
		PackedVector2Array([Vector2(corner_inner, height - depth), Vector2(center_x - middle_inner, height - depth)]),
		PackedVector2Array([Vector2(center_x + middle_inner, height - depth), Vector2(width - corner_inner, height - depth)]),
		PackedVector2Array([Vector2(depth, corner_inner), Vector2(depth, height - corner_inner)]),
		PackedVector2Array([Vector2(width - depth, corner_inner), Vector2(width - depth, height - corner_inner)]),
	]

func _find(states: Array[Dictionary], number: int) -> Dictionary:
	for state in states:
		if int(state.number) == number:
			return state
	return {}
