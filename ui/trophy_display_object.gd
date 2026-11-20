class_name TrophyDisplayObject
extends Control

const ICONS := preload("res://ui/core/app_icon_library.gd")

var object_kind: StringName = &"medal"
var icon_id: StringName = &"trophy"
var unlocked := false
var accent := Color("#d7a84a")

func setup(entry: Dictionary) -> void:
	object_kind = StringName(entry.get("kind", &"medal"))
	icon_id = StringName(entry.get("icon", &"trophy"))
	unlocked = bool(entry.get("unlocked", false))
	accent = Color(String(entry.get("accent", "#d7a84a")))
	custom_minimum_size = Vector2(112, 108)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()

func _draw() -> void:
	var center := size * Vector2(0.5, 0.48)
	var unit := minf(size.x / 112.0, size.y / 108.0)
	var display_color := accent if unlocked else Color("#55596b")
	var edge_color := display_color.lightened(0.25) if unlocked else Color("#747789")
	if object_kind == &"trophy":
		_draw_trophy(center, unit, display_color, edge_color)
	else:
		_draw_medal(center, unit, display_color, edge_color)
	if not unlocked:
		_draw_lock(center + Vector2(28.0, 29.0) * unit, unit)

func _draw_medal(center: Vector2, unit: float, fill: Color, edge: Color) -> void:
	var ribbon_top := center + Vector2(0.0, -48.0) * unit
	draw_colored_polygon(PackedVector2Array([
		ribbon_top + Vector2(-20, 0) * unit,
		ribbon_top + Vector2(-3, 0) * unit,
		center + Vector2(-9, -12) * unit,
		center + Vector2(-25, -20) * unit,
	]), Color("#315a88") if unlocked else Color("#444858"))
	draw_colored_polygon(PackedVector2Array([
		ribbon_top + Vector2(3, 0) * unit,
		ribbon_top + Vector2(20, 0) * unit,
		center + Vector2(25, -20) * unit,
		center + Vector2(9, -12) * unit,
	]), Color("#563b89") if unlocked else Color("#3b3e4b"))
	draw_circle(center, 35.0 * unit, Color(0, 0, 0, 0.28), true, -1.0, true)
	draw_circle(center, 32.0 * unit, edge, true, -1.0, true)
	draw_circle(center, 26.0 * unit, fill, true, -1.0, true)
	draw_arc(center, 23.0 * unit, PI * 1.08, PI * 1.82, 24, Color(1, 1, 1, 0.38 if unlocked else 0.12), 2.2 * unit, true)
	_draw_catalog_icon(center, unit, Color("#fff4c2") if unlocked else Color("#777a87"))

func _draw_trophy(center: Vector2, unit: float, fill: Color, edge: Color) -> void:
	var cup_center := center + Vector2(0, -18) * unit
	var cup := PackedVector2Array([
		cup_center + Vector2(-30, -22) * unit,
		cup_center + Vector2(30, -22) * unit,
		cup_center + Vector2(23, 5) * unit,
		cup_center + Vector2(12, 17) * unit,
		cup_center + Vector2(-12, 17) * unit,
		cup_center + Vector2(-23, 5) * unit,
	])
	draw_colored_polygon(cup, fill)
	for point_index in range(cup.size()):
		draw_line(cup[point_index], cup[(point_index + 1) % cup.size()], edge, 2.0 * unit, true)
	draw_arc(cup_center + Vector2(-31, -7) * unit, 15.0 * unit, PI * 0.48, PI * 1.5, 16, edge, 4.0 * unit, true)
	draw_arc(cup_center + Vector2(31, -7) * unit, 15.0 * unit, -PI * 0.5, PI * 0.52, 16, edge, 4.0 * unit, true)
	draw_rect(Rect2(center + Vector2(-5, 0) * unit, Vector2(10, 28) * unit), fill, true)
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(-18, 28) * unit,
		center + Vector2(18, 28) * unit,
		center + Vector2(25, 39) * unit,
		center + Vector2(-25, 39) * unit,
	]), edge)
	draw_line(cup_center + Vector2(-18, -15) * unit, cup_center + Vector2(7, -15) * unit, Color(1, 1, 1, 0.42 if unlocked else 0.12), 3.0 * unit, true)
	_draw_catalog_icon(center + Vector2(0, -16) * unit, unit, Color("#fff4c2") if unlocked else Color("#777a87"))

func _draw_catalog_icon(center: Vector2, unit: float, icon_tint: Color) -> void:
	var icon_texture := ICONS.texture(icon_id)
	if icon_texture != null:
		var icon_size := 24.0 * unit
		draw_texture_rect(icon_texture, Rect2(center - Vector2.ONE * icon_size * 0.5, Vector2.ONE * icon_size), false, icon_tint)

func _draw_lock(lock_center: Vector2, unit: float) -> void:
	draw_circle(lock_center, 14.0 * unit, Color("#161827"), true, -1.0, true)
	draw_arc(lock_center + Vector2(0, -3) * unit, 6.0 * unit, PI, TAU, 14, Color("#c1c4d1"), 2.5 * unit, true)
	draw_rect(Rect2(lock_center + Vector2(-8, -2) * unit, Vector2(16, 12) * unit), Color("#c1c4d1"), true)
	draw_circle(lock_center + Vector2(0, 3) * unit, 2.0 * unit, Color("#303342"), true, -1.0, true)
