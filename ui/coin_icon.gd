class_name CoinIcon
extends Control

func _ready() -> void:
	custom_minimum_size = Vector2(34, 34)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()

func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.43
	draw_circle(center + Vector2(1.5, 2.0), radius, Color(0, 0, 0, 0.35))
	draw_circle(center, radius, Color("#8f5b14"))
	draw_circle(center, radius * 0.84, Color("#f4c451"))
	draw_arc(center, radius * 0.66, 0, TAU, 30, Color("#fff1a6"), 2.0)
	var font: Font = ThemeDB.fallback_font
	var glyph := "N"
	var font_size := maxi(12, roundi(radius * 1.05))
	var text_size: Vector2 = font.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	draw_string(font, center - Vector2(text_size.x * 0.5, -text_size.y * 0.34), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("#72430d"))
