class_name RackPreparationAnimation
extends Node2D
## Apresentação visual do rack. Não altera posições, velocidades ou regras físicas.

signal completed
signal balls_arrived

const DURATION := 2.0
const TRAVEL_DURATION := 0.95
const RELEASE_INTERVAL := 0.095
const EXIT_START := 0.84
const PATH_STEPS := 32

var _active := false
var _elapsed := 0.0
var _first_frame := false
var _started_at_usec: int = 0
var _entries: Array[Dictionary] = []
var _entry_by_number: Dictionary = {}
var _table_origin := Vector2.ZERO
var _table_scale := 1.0
var _accent := Color("#59e1d7")
var _outline_points := PackedVector2Array()

func _ready() -> void:
	z_index = 2
	process_priority = -10
	set_process(false)

func configure_layout(table_origin: Vector2, table_scale: float, accent: Color) -> void:
	_table_origin = table_origin
	_table_scale = table_scale
	_accent = accent
	if _active:
		queue_redraw()

func play(entries: Array[Dictionary], shape: StringName, pockets: Array[Vector2], ball_radius: float = 12.0) -> bool:
	cancel()
	if entries.size() < 3 or pockets.size() < 2:
		return false
	_entries = entries.duplicate(true)
	# Fill the far side first so later arrivals approach from behind the rack.
	_entries.sort_custom(func(left: Dictionary, right: Dictionary) -> bool:
		var left_position := Vector2(left.position)
		var right_position := Vector2(right.position)
		return left_position.y < right_position.y if is_equal_approx(left_position.x, right_position.x) else left_position.x < right_position.x
	)
	var right_pockets: Array[Vector2] = pockets.duplicate()
	right_pockets.sort_custom(func(left: Vector2, right: Vector2) -> bool: return left.y < right.y if is_equal_approx(left.x, right.x) else left.x > right.x)
	var upper_pocket := right_pockets[0]
	var lower_pocket := right_pockets[1]
	var center := Vector2.ZERO
	for entry: Dictionary in _entries:
		center += Vector2(entry.position)
	center /= float(_entries.size())
	var released: Array[int] = [0, 0]
	for entry: Dictionary in _entries:
		var target := Vector2(entry.position)
		var route := 0 if target.y < center.y else 1
		if is_equal_approx(target.y, center.y):
			route = 0 if released[0] <= released[1] else 1
		var start := upper_pocket if route == 0 else lower_pocket
		var vertical_sign := 1.0 if route == 0 else -1.0
		entry["start"] = start
		entry["delay"] = 0.04 + float(released[route]) * RELEASE_INTERVAL
		entry["arrived"] = false
		entry["visual_position"] = start
		entry["visual_scale"] = 0.0
		_build_roll_path(entry, start + Vector2(-85.0, 85.0 * vertical_sign), target + Vector2(65.0, -45.0 * vertical_sign), ball_radius)
		released[route] += 1
		_entry_by_number[int(entry.number)] = entry
	_outline_points = _build_outline(entries, shape)
	_elapsed = 0.0
	_started_at_usec = Time.get_ticks_usec()
	_first_frame = true
	_active = true
	visible = true
	set_process(true)
	queue_redraw()
	return true

func cancel() -> void:
	_active = false
	_elapsed = 0.0
	_first_frame = false
	_entries.clear()
	_entry_by_number.clear()
	_outline_points.clear()
	visible = false
	set_process(false)
	queue_redraw()

func is_active() -> bool:
	return _active

func normalized_progress() -> float:
	return clampf(_elapsed / DURATION, 0.0, 1.0)

func visual_position(ball_number: int, final_position: Vector2) -> Vector2:
	if not _active or not _entry_by_number.has(ball_number):
		return final_position
	return Vector2(_entry_by_number[ball_number].visual_position)

func visual_orientation(ball_number: int, final_orientation: Quaternion) -> Quaternion:
	if not _active or not _entry_by_number.has(ball_number):
		return final_orientation
	return Quaternion(_entry_by_number[ball_number].visual_orientation)

func visual_scale(ball_number: int) -> float:
	if not _active or not _entry_by_number.has(ball_number):
		return 1.0
	return float(_entry_by_number[ball_number].visual_scale)

func _build_roll_path(entry: Dictionary, first_control: Vector2, second_control: Vector2, ball_radius: float) -> void:
	# Cache curve and surface rotation once; each frame only interpolates samples.
	var start := Vector2(entry.start)
	var target := Vector2(entry.position)
	var positions := PackedVector2Array([start])
	var orientations: Array[Quaternion] = [Quaternion()]
	for step: int in range(1, PATH_STEPS + 1):
		var progress := float(step) / float(PATH_STEPS)
		var remaining := 1.0 - progress
		var point := start * remaining * remaining * remaining + first_control * 3.0 * remaining * remaining * progress + second_control * 3.0 * remaining * progress * progress + target * progress * progress * progress
		var movement := point - positions[step - 1]
		var axis := Vector3(movement.y, -movement.x, 0.0).normalized()
		orientations.append((Quaternion(axis, movement.length() / maxf(1.0, ball_radius)) * orientations.back()).normalized())
		positions.append(point)
	var final_orientation: Quaternion = entry.get("orientation", Quaternion())
	var correction: Quaternion = orientations.back().inverse() * final_orientation
	for step: int in range(orientations.size()):
		orientations[step] = (orientations[step] * correction).normalized()
	entry["path"] = positions
	entry["orientations"] = orientations
	entry["visual_orientation"] = orientations[0]

func advance_for_test(delta: float) -> void:
	_advance(delta)

func _process(delta: float) -> void:
	var active_delta := delta
	if _first_frame:
		# The frame creating the match also includes UI loading before play().
		# Count only time after activation so that loading cannot shorten it.
		active_delta = minf(delta, float(Time.get_ticks_usec() - _started_at_usec) / 1000000.0)
		_first_frame = false
	_advance(active_delta)

func _advance(delta: float) -> void:
	if not _active:
		return
	_elapsed = minf(DURATION, _elapsed + maxf(0.0, delta))
	var arrival_sound := false
	for entry: Dictionary in _entries:
		if bool(entry.arrived):
			continue
		var travel_time := _elapsed - float(entry.delay)
		if travel_time < 0.0:
			continue
		var arrival := clampf(travel_time / TRAVEL_DURATION, 0.0, 1.0)
		var eased := 1.0 - (1.0 - arrival) * (1.0 - arrival)
		var sample := eased * float(PATH_STEPS)
		var sample_index := mini(floori(sample), PATH_STEPS - 1)
		var blend := sample - float(sample_index)
		var path: PackedVector2Array = entry.path
		var orientations: Array[Quaternion] = entry.orientations
		entry.visual_position = path[sample_index].lerp(path[sample_index + 1], blend)
		entry.visual_orientation = orientations[sample_index].slerp(orientations[sample_index + 1], blend)
		entry.visual_scale = lerpf(0.25, 1.0, _smooth(travel_time / 0.07))
		if arrival >= 1.0:
			entry.arrived = true
			arrival_sound = true
	if arrival_sound:
		balls_arrived.emit()
	queue_redraw()
	if _elapsed < DURATION:
		return
	_active = false
	visible = false
	set_process(false)
	completed.emit()

func _draw() -> void:
	if not _active or _outline_points.size() < 4:
		return
	var progress := normalized_progress()
	var enter := _smooth(clampf(progress / 0.24, 0.0, 1.0))
	var exit := _smooth(clampf((progress - EXIT_START) / (1.0 - EXIT_START), 0.0, 1.0))
	var rack_offset := Vector2(lerpf(145.0, 0.0, enter), 0.0).lerp(Vector2(-34.0, -105.0), exit)
	var alpha := 1.0 - exit
	var screen_points := PackedVector2Array()
	for table_point: Vector2 in _outline_points:
		screen_points.append(_table_origin + (table_point + rack_offset) * _table_scale)
	var glow_color := Color(_accent, 0.17 * alpha)
	var wood := Color("#6f3d1f")
	var bronze := Color("#d8aa58")
	var highlight := Color("#ffe5a2")
	draw_polyline(screen_points, Color(0.0, 0.0, 0.0, 0.34 * alpha), maxf(8.0, 11.0 * _table_scale), true)
	draw_polyline(screen_points, glow_color, maxf(11.0, 15.0 * _table_scale), true)
	draw_polyline(screen_points, Color(wood, alpha), maxf(5.0, 7.5 * _table_scale), true)
	draw_polyline(screen_points, Color(bronze, 0.94 * alpha), maxf(1.5, 2.2 * _table_scale), true)
	var sheen_progress := fmod(progress * 2.25, 1.0)
	var segment_count := screen_points.size() - 1
	var sheen_index := mini(segment_count - 1, floori(sheen_progress * float(segment_count)))
	if sheen_index >= 0:
		var sheen_start := screen_points[sheen_index]
		var sheen_finish := screen_points[sheen_index + 1]
		draw_line(sheen_start.lerp(sheen_finish, 0.18), sheen_start.lerp(sheen_finish, 0.48), Color(highlight, 0.78 * alpha), maxf(1.0, 1.5 * _table_scale), true)

func _build_outline(entries: Array[Dictionary], shape: StringName) -> PackedVector2Array:
	var minimum := Vector2(INF, INF)
	var maximum := Vector2(-INF, -INF)
	for entry: Dictionary in entries:
		var target_position := Vector2(entry.position)
		minimum = minimum.min(target_position)
		maximum = maximum.max(target_position)
	var center_y := (minimum.y + maximum.y) * 0.5
	var padding := Vector2(21.0, 22.0)
	if shape == &"diamond":
		var center_x := (minimum.x + maximum.x) * 0.5
		return PackedVector2Array([
			Vector2(minimum.x - padding.x, center_y),
			Vector2(center_x, minimum.y - padding.y),
			Vector2(maximum.x + padding.x, center_y),
			Vector2(center_x, maximum.y + padding.y),
			Vector2(minimum.x - padding.x, center_y),
		])
	return PackedVector2Array([
		Vector2(minimum.x - padding.x, center_y),
		Vector2(maximum.x + padding.x, minimum.y - padding.y),
		Vector2(maximum.x + padding.x, maximum.y + padding.y),
		Vector2(minimum.x - padding.x, center_y),
	])

static func _smooth(value: float) -> float:
	var clamped := clampf(value, 0.0, 1.0)
	return clamped * clamped * (3.0 - 2.0 * clamped)
