class_name CosmeticPreview
extends Control

var item_data: Dictionary = {}

func _ready() -> void:
	custom_minimum_size = Vector2(240, 150)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func configure(value: Dictionary) -> void:
	item_data = value
	queue_redraw()

func _draw() -> void:
	var rect := Rect2(Vector2(8, 8), size - Vector2(16, 16))
	draw_rect(rect, Color("#090d1c"), true)
	draw_rect(rect, Color("#3b4562"), false, 1.0, true)
	if item_data.is_empty():
		return
	var category := String(item_data.get("category", ""))
	var visual: Dictionary = item_data.get("visual", {})
	match category:
		"cue": _draw_cue_preview(rect, visual)
		"table", "cloth": _draw_table_preview(rect, category, visual)
		"balls": _draw_balls_preview(rect, visual)
		_: _draw_effect_preview(rect, visual)

func _draw_cue_preview(rect: Rect2, visual: Dictionary) -> void:
	var color := Color(String(visual.get("color", "#b67b3d")))
	var accent := Color(String(visual.get("accent", "#54e4ef")))
	var start := rect.position + Vector2(rect.size.x * 0.16, rect.size.y * 0.72)
	var finish := rect.position + Vector2(rect.size.x * 0.84, rect.size.y * 0.28)
	draw_line(start + Vector2(3, 4), finish + Vector2(3, 4), Color(0, 0, 0, 0.5), 14.0, true)
	draw_line(start, finish, color, 11.0, true)
	draw_line(start, start.lerp(finish, 0.28), accent, 7.0, true)
	draw_circle(finish, 3.5, Color("#d8f5f4"))
	_draw_sparkles(rect, accent, String(visual.get("effect", "none")))

func _draw_table_preview(rect: Rect2, category: String, visual: Dictionary) -> void:
	var rail := Color(String(visual.get("rail", "#5b3427")))
	var felt := Color(String(visual.get("felt", "#16715b")))
	if category == "cloth":
		rail = Color("#3c2b24")
	var table := rect.grow(-22.0)
	draw_rect(table.grow(10.0), rail, true)
	draw_rect(table, felt, true)
	for corner in [table.position, Vector2(table.end.x, table.position.y), Vector2(table.position.x, table.end.y), table.end]:
		draw_circle(corner, 7.0, Color("#010207"))
	draw_circle(table.get_center(), 2.0, Color(1, 1, 1, 0.35))

func _draw_balls_preview(rect: Rect2, visual: Dictionary) -> void:
	var tint := Color(String(visual.get("tint", "#ffffff")))
	var emission := float(visual.get("emission", 0.0))
	for index in range(5):
		var center := rect.get_center() + Vector2((index - 2) * 31.0, sin(float(index) * 1.7) * 12.0)
		if emission > 0.0:
			draw_circle(center, 15.0, Color(tint, emission * 0.25))
		draw_circle(center, 11.0, [Color("#f7d047"), Color("#2b70d6"), Color("#dc3d44"), Color("#7f43c8"), Color("#161a25")][index].lerp(tint, float(visual.get("tint_strength", 0.0))))
		draw_circle(center - Vector2(3, 3), 2.5, Color(1, 1, 1, 0.72))

func _draw_effect_preview(rect: Rect2, visual: Dictionary) -> void:
	var color := Color(String(visual.get("color", visual.get("glow", "#75f2ff"))))
	var center := rect.get_center()
	draw_circle(center, 17.0, Color("#f6f7fb"))
	for index in range(10):
		var direction := Vector2.RIGHT.rotated(float(index) * TAU / 10.0)
		draw_line(center + direction * 24.0, center + direction * (36.0 + float(index % 3) * 5.0), Color(color, 0.75), 2.0, true)
	draw_arc(center, 48.0, 0, TAU, 40, Color(color, 0.62), 2.0, true)

func _draw_sparkles(rect: Rect2, color: Color, effect: String) -> void:
	if effect == "none":
		return
	for index in range(7):
		var sparkle_position := rect.position + Vector2(32.0 + fmod(float(index * 47), rect.size.x - 64.0), 28.0 + fmod(float(index * 31), rect.size.y - 56.0))
		draw_circle(sparkle_position, 1.5 + float(index % 2), Color(color, 0.72))
