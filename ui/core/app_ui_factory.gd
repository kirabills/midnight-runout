class_name AppUIFactory
extends RefCounted

static func panel(panel_color: Color, high_contrast: bool = false) -> PanelContainer:
	var result := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(panel_color, 0.96 if high_contrast else 0.91)
	style.border_color = Color("#91f5ff") if high_contrast else Color(0.32, 0.42, 0.62, 0.34)
	style.set_border_width_all(2 if high_contrast else 1)
	style.set_corner_radius_all(18)
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 16
	style.content_margin_bottom = 16
	style.shadow_color = Color(0, 0, 0, 0.32)
	style.shadow_size = 10
	style.shadow_offset = Vector2(0, 5)
	result.add_theme_stylebox_override("panel", style)
	return result

static func label(text_value: String, font_size: int, color: Color, alignment: HorizontalAlignment) -> Label:
	var result := Label.new()
	result.text = text_value
	result.add_theme_font_size_override("font_size", font_size)
	result.add_theme_color_override("font_color", color)
	result.horizontal_alignment = alignment
	return result

static func button(text_value: String, action: Callable, primary: bool, minimum_width: float, text_color: Color, cyan: Color, gold: Color) -> Button:
	var result := Button.new()
	result.text = text_value
	result.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	result.custom_minimum_size = Vector2(minimum_width, 54)
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result.focus_mode = Control.FOCUS_ALL
	result.add_theme_font_size_override("font_size", 17)
	result.add_theme_color_override("font_color", text_color)
	result.add_theme_color_override("font_hover_color", Color.WHITE)
	result.add_theme_color_override("font_pressed_color", text_color)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#126a77") if primary else Color("#211e3d")
	normal.border_color = Color("#55e7ee") if primary else Color("#4b4966")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(14)
	normal.content_margin_left = 18
	normal.content_margin_right = 18
	normal.content_margin_top = 10
	normal.content_margin_bottom = 10
	normal.shadow_color = Color(0, 0, 0, 0.28)
	normal.shadow_size = 6
	normal.shadow_offset = Vector2(0, 3)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#168594") if primary else Color("#312d53")
	hover.border_color = gold if primary else cyan
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color("#0e535f") if primary else Color("#17152b")
	var focus := normal.duplicate() as StyleBoxFlat
	focus.border_color = gold
	focus.set_border_width_all(3)
	result.add_theme_stylebox_override("normal", normal)
	result.add_theme_stylebox_override("hover", hover)
	result.add_theme_stylebox_override("pressed", pressed)
	result.add_theme_stylebox_override("focus", focus)
	result.pressed.connect(func() -> void:
		AudioService.play_ui()
		action.call()
	)
	return result
