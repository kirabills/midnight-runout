class_name RackPreparationAnimation
extends Node2D
## Apresentação visual do rack. Não altera posições, velocidades ou regras físicas.

signal completed

const DURATION := 2.0
const ARRIVAL_END := 0.66
const EXIT_START := 0.72

var _active := false
var _elapsed := 0.0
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

func play(entries: Array[Dictionary], shape: StringName) -> bool:
	cancel()
	if entries.size() < 3:
		return false
	_entries = entries.duplicate(true)
	_entry_by_number.clear()
	var center := Vector2.ZERO
	for entry: Dictionary in _entries:
		center += Vector2(entry.position)
	center /= float(_entries.size())
	for index: int in range(_entries.size()):
		var entry: Dictionary = _entries[index]
		var target := Vector2(entry.position)
		var vertical_lane := sin(float(index + 1) * 2.17) * (52.0 + float(index % 3) * 8.0)
		var start := target + Vector2(118.0 + float(index % 4) * 15.0, vertical_lane)
		var path_bend := clampf((target.y - center.y) * -0.22, -18.0, 18.0)
		entry["start"] = start
		entry["delay"] = float(index) / float(maxi(1, _entries.size() - 1)) * 0.18
		entry["bend"] = path_bend
		_entries[index] = entry
		_entry_by_number[int(entry.number)] = entry
	_outline_points = _build_outline(entries, shape)
	_elapsed = 0.0
	_active = true
	visible = true
	set_process(true)
	queue_redraw()
	return true

func cancel() -> void:
	_active = false
	_elapsed = 0.0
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
	var entry: Dictionary = _entry_by_number[ball_number]
	var delay := float(entry.delay)
	var arrival := clampf((normalized_progress() - delay) / maxf(0.01, ARRIVAL_END - delay), 0.0, 1.0)
	var eased := _smooth(arrival)
	var target_position := Vector2(entry.start).lerp(final_position, eased)
	target_position.y += sin(eased * PI) * float(entry.bend)
	if arrival > 0.82 and arrival < 1.0:
		target_position.x += sin((arrival - 0.82) / 0.18 * PI) * 1.8
	return target_position

func advance_for_test(delta: float) -> void:
	_advance(delta)

func _process(delta: float) -> void:
	_advance(delta)

func _advance(delta: float) -> void:
	if not _active:
		return
	_elapsed = minf(DURATION, _elapsed + maxf(0.0, delta))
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
