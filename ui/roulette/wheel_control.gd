class_name WheelControl
extends Control

signal animation_completed
signal segment_passed(speed_factor: float)

var glow_strength := 0.0
var _active_tween: Tween
var _tick_segment: int = 0

func _ready() -> void:
	custom_minimum_size = Vector2(430, 430)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	pivot_offset = size * 0.5
	resized.connect(_on_resized)

func _on_resized() -> void:
	pivot_offset = size * 0.5
	queue_redraw()

func spin_to_index(index: int) -> void:
	if _active_tween and _active_tween.is_running():
		return
	var segment_degrees := 360.0 / float(RouletteConfig.REWARDS.size())
	var target_mod := -segment_degrees * (float(index) + 0.5)
	var current := rotation_degrees
	var delta := fposmod(target_mod - fposmod(current, 360.0), 360.0)
	var final_rotation := current + 360.0 * 6.0 + delta
	var acceleration_end := current + (final_rotation - current) * 0.16
	_tick_segment = floori(current / segment_degrees)
	_active_tween = create_tween()
	_active_tween.set_trans(Tween.TRANS_QUART)
	_active_tween.set_ease(Tween.EASE_IN)
	_active_tween.tween_method(_update_spin_rotation.bind(segment_degrees), current, acceleration_end, 0.65)
	_active_tween.set_ease(Tween.EASE_OUT)
	_active_tween.tween_method(_update_spin_rotation.bind(segment_degrees), acceleration_end, final_rotation, RouletteConfig.WHEEL_DURATION_SECONDS - 0.65)
	_active_tween.tween_callback(_finish_animation)

func _update_spin_rotation(value: float, segment_degrees: float) -> void:
	var angular_step := absf(value - rotation_degrees)
	rotation_degrees = value
	var current_segment := floori(value / segment_degrees)
	if current_segment == _tick_segment:
		return
	_tick_segment = current_segment
	segment_passed.emit(clampf(angular_step / (segment_degrees * 0.8), 0.0, 1.0))

func celebrate() -> void:
	var pulse := create_tween()
	pulse.tween_property(self, "glow_strength", 1.0, 0.18)
	pulse.tween_method(queue_redraw.unbind(1), 0.0, 1.0, 0.18)
	pulse.tween_property(self, "glow_strength", 0.0, 0.7)
	pulse.tween_method(queue_redraw.unbind(1), 0.0, 1.0, 0.7)

func _finish_animation() -> void:
	rotation_degrees = fposmod(rotation_degrees, 360.0)
	celebrate()
	animation_completed.emit()

func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.44
	draw_circle(center + Vector2(0, 10), radius + 19, Color(0, 0, 0, 0.35))
	draw_circle(center, radius + 23 + glow_strength * 8.0, Color(0.26, 0.91, 0.64, 0.18 + glow_strength * 0.22))
	draw_circle(center, radius + 16, Color("#d9b24c"))
	draw_circle(center, radius + 10, Color("#173c31"))
	var count := RouletteConfig.REWARDS.size()
	var step := TAU / float(count)
	for index in count:
		var reward: Dictionary = RouletteConfig.REWARDS[index]
		var start_angle := -PI * 0.5 + float(index) * step
		var points := PackedVector2Array([center])
		for point_index in 13:
			var angle := start_angle + step * float(point_index) / 12.0
			points.append(center + Vector2(cos(angle), sin(angle)) * radius)
		draw_colored_polygon(points, reward.color)
		draw_line(center, center + Vector2(cos(start_angle), sin(start_angle)) * radius, Color("#f4e6bd80"), 2.0)
		var mid := start_angle + step * 0.5
		var label_position := center + Vector2(cos(mid), sin(mid)) * radius * 0.66
		var icon_position := center + Vector2(cos(mid), sin(mid)) * radius * 0.42
		var font := ThemeDB.fallback_font
		var label := str(reward.short_name)
		var text_width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		draw_string(font, label_position - Vector2(text_width * 0.5, -6), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color.WHITE)
		var icon := str(reward.icon)
		var icon_width := font.get_string_size(icon, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		draw_string(font, icon_position - Vector2(icon_width * 0.5, -8), icon, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("#fff3bc"))
	draw_circle(center, radius * 0.205, Color("#071b15"))
	draw_circle(center, radius * 0.165, Color("#e4ba50"))
	draw_circle(center, radius * 0.115, Color("#153b30"))
	draw_string(ThemeDB.fallback_font, center + Vector2(-18, 10), "★", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("#f8da7b"))
