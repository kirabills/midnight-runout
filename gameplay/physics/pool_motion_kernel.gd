class_name PoolMotionKernel
extends RefCounted

static func apply_motion_decay(ball: Variant, delta: float, radius: float, profile: PhysicsProfile) -> void:
	var speed: float = ball.velocity.length()
	var planar_angular := Vector2(ball.angular_velocity.x, ball.angular_velocity.y)
	var rolling_angular := Vector2(ball.velocity.y, -ball.velocity.x) / radius
	var angular_slip: float = planar_angular.distance_to(rolling_angular)
	if speed <= profile.sleep_speed and angular_slip <= profile.sleep_angular_speed:
		ball.velocity = Vector2.ZERO
		ball.angular_velocity = Vector3.ZERO
		ball.spin = Vector2.ZERO
		ball.rolling_ratio = 1.0
		ball.motion_state = &"SLEEPING"
		return
	var surface_velocity := Vector2(-ball.angular_velocity.y, ball.angular_velocity.x) * radius
	var slip_velocity: Vector2 = ball.velocity - surface_velocity
	if slip_velocity.length() > 5.0 and speed > profile.sleep_speed:
		ball.motion_state = &"MOVING"
		ball.rolling_ratio = move_toward(ball.rolling_ratio, 0.0, profile.rolling_transition_rate * delta)
		ball.velocity = ball.velocity.move_toward(surface_velocity, profile.sliding_deceleration * 0.34 * delta)
		var transition: float = clampf(profile.rolling_transition_rate * delta, 0.0, 1.0)
		planar_angular = planar_angular.lerp(rolling_angular, transition)
		ball.angular_velocity.x = planar_angular.x
		ball.angular_velocity.y = planar_angular.y
	else:
		ball.motion_state = &"SLOWING" if speed < profile.sleep_speed * 4.0 else &"MOVING"
		ball.rolling_ratio = move_toward(ball.rolling_ratio, 1.0, profile.rolling_transition_rate * delta)
		ball.velocity = ball.velocity.move_toward(Vector2.ZERO, profile.cloth_deceleration * delta)
		if ball.velocity.length() < profile.sleep_speed * 4.0:
			ball.velocity *= exp(-profile.low_speed_damping * delta)
		ball.angular_velocity.x = ball.velocity.y / radius
		ball.angular_velocity.y = -ball.velocity.x / radius
	ball.angular_velocity.z *= exp(-profile.spin_decay * delta)
	ball.spin *= exp(-profile.spin_decay * delta)
	if ball.velocity.length() > profile.maximum_speed:
		ball.velocity = ball.velocity.limit_length(profile.maximum_speed)

static func prepare_ball_shot(ball: Variant, direction: Vector2, speed: float, english: Vector2, radius: float, profile: PhysicsProfile) -> void:
	var safe_direction: Vector2 = direction.normalized()
	if safe_direction.length_squared() < 0.5:
		safe_direction = Vector2.RIGHT
	ball.velocity = safe_direction * clampf(speed, profile.minimum_strike_speed * 0.68, profile.maximum_speed * 1.12)
	ball.spin = english.limit_length(1.0)
	var rolling_axis := Vector3(safe_direction.y, -safe_direction.x, 0.0)
	var rolling_speed: float = ball.velocity.length() / radius
	var launch_roll: float = clampf(0.12 + ball.spin.y * 1.12, -0.72, 1.48)
	ball.angular_velocity = rolling_axis * rolling_speed * launch_roll
	ball.angular_velocity.z = ball.spin.x * rolling_speed * 0.68
	ball.motion_state = &"MOVING"
	ball.rolling_ratio = 0.0

static func integrate_orientation(ball: Variant, delta: float, visual_travel_distance: float, radius: float) -> void:
	if visual_travel_distance > 0.0:
		ball.visual_rotation_angle = fposmod(ball.visual_rotation_angle + visual_travel_distance / radius, TAU)
		if ball.velocity.length_squared() > 0.0001:
			ball.visual_roll_axis_angle = ball.velocity.angle()
	if visual_travel_distance > 0.0 and ball.velocity.length_squared() > 0.0001:
		var travel_direction: Vector2 = ball.velocity.normalized()
		var world_roll_axis := Vector3(travel_direction.y, 0.0, -travel_direction.x)
		var rolling_step := Quaternion(world_roll_axis, visual_travel_distance / radius)
		ball.orientation = (rolling_step * ball.orientation).normalized()
	if absf(ball.angular_velocity.z) > 0.0001:
		var side_spin_step := Quaternion(Vector3.UP, ball.angular_velocity.z * delta)
		ball.orientation = (side_spin_step * ball.orientation).normalized()
	ball.rotation += ball.angular_velocity.z * delta
