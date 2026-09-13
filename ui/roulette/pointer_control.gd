class_name PointerControl
extends Control

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var center_x := size.x * 0.5
	var points := PackedVector2Array([
		Vector2(center_x - 25, 5),
		Vector2(center_x + 25, 5),
		Vector2(center_x, 58)
	])
	draw_colored_polygon(points, Color("#ffd96d"))
	draw_polyline(PackedVector2Array([points[0], points[1], points[2], points[0]]), Color("#fff4be"), 3.0)
	draw_circle(Vector2(center_x, 6), 10, Color("#fff1ae"))

