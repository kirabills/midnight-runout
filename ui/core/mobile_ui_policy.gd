class_name MobileUIPolicy
extends RefCounted

const MINIMUM_TOUCH_TARGET := 52.0
const COMPACT_WIDTH := 1100.0
const COMPACT_HEIGHT := 680.0
const VISUAL_SCALE := 1.06

static func is_compact(viewport_size: Vector2) -> bool:
	return viewport_size.x < COMPACT_WIDTH or viewport_size.y < COMPACT_HEIGHT

static func menu_columns(window_size: Vector2i) -> int:
	return 2 if window_size.x < 1000 or window_size.x < window_size.y else 3

static func display_safe_margins(viewport_size: Vector2, window_size: Vector2, safe_area: Rect2, headless: bool) -> Vector4:
	if headless or window_size.x <= 0.0 or window_size.y <= 0.0 or safe_area.size.x <= 0.0 or safe_area.size.y <= 0.0:
		return Vector4.ZERO
	var factor := viewport_size / window_size
	return Vector4(
		maxf(0.0, safe_area.position.x * factor.x),
		maxf(0.0, safe_area.position.y * factor.y),
		maxf(0.0, (window_size.x - safe_area.end.x) * factor.x),
		maxf(0.0, (window_size.y - safe_area.end.y) * factor.y)
	)

static func font_size(base_size: int, settings: Dictionary) -> int:
	var scale := clampf(float(settings.get("text_scale", 1.0)), 0.9, 1.2)
	return maxi(10, roundi(float(base_size) * scale * VISUAL_SCALE))

static func text_color(requested: Color, muted_color: Color, settings: Dictionary) -> Color:
	if bool(settings.get("high_contrast", false)) and requested.is_equal_approx(muted_color):
		return Color("#e8ebf5")
	return requested

static func enforce_touch_targets(root: Node) -> void:
	for child in root.get_children():
		if child is BaseButton or child is LineEdit or child is Slider:
			var control := child as Control
			control.custom_minimum_size.y = maxf(control.custom_minimum_size.y, MINIMUM_TOUCH_TARGET)
			control.focus_mode = Control.FOCUS_ALL
		enforce_touch_targets(child)

static func bind_font(control: Control, base_size: int, settings: Dictionary, requested: Color, muted: Color) -> void:
	control.set_meta("ui_font_at_scale_one", float(base_size) * VISUAL_SCALE)
	control.set_meta("ui_original_font_color", requested)
	control.set_meta("ui_muted_font", requested.is_equal_approx(muted))
	control.add_theme_font_size_override("font_size", font_size(base_size, settings))
	control.add_theme_color_override("font_color", text_color(requested, muted, settings))

static func bind_panel(panel: PanelContainer, style: StyleBoxFlat, settings: Dictionary) -> void:
	panel.set_meta("ui_original_panel_style", style.duplicate())
	panel.add_theme_stylebox_override("panel", contrast_style(style, settings))

static func contrast_style(original: StyleBoxFlat, settings: Dictionary) -> StyleBoxFlat:
	var result := original.duplicate() as StyleBoxFlat
	if bool(settings.get("high_contrast", false)):
		result.bg_color.a = maxf(result.bg_color.a, 0.98)
		result.border_color = Color(result.border_color.lightened(0.35), 1.0)
		result.set_border_width_all(maxi(2, result.border_width_left))
	return result

## Executed on preference changes only; never traverses UI during gameplay frames.
static func refresh_tree(root: Node, previous: Dictionary, settings: Dictionary) -> void:
	if root is Control:
		var control := root as Control
		if control.has_theme_font_size_override("font_size") and not bool(control.get_meta("ui_fixed_font", false)):
			if not control.has_meta("ui_font_at_scale_one"):
				control.set_meta("ui_font_at_scale_one", float(control.get_theme_font_size("font_size")) / clampf(float(previous.get("text_scale", 1.0)), 0.9, 1.2))
			var size := float(control.get_meta("ui_font_at_scale_one")) * clampf(float(settings.get("text_scale", 1.0)), 0.9, 1.2)
			control.add_theme_font_size_override("font_size", maxi(10, roundi(size)))
		if control.has_meta("ui_original_font_color"):
			var original: Color = control.get_meta("ui_original_font_color")
			control.add_theme_color_override("font_color", Color("#e8ebf5") if bool(settings.get("high_contrast", false)) and bool(control.get_meta("ui_muted_font", false)) else original)
		if control is PanelContainer and control.has_theme_stylebox_override("panel"):
			if not control.has_meta("ui_original_panel_style"):
				control.set_meta("ui_original_panel_style", control.get_theme_stylebox("panel").duplicate())
			var original_style := control.get_meta("ui_original_panel_style") as StyleBoxFlat
			if original_style != null:
				control.add_theme_stylebox_override("panel", contrast_style(original_style, settings))
	for child: Node in root.get_children():
		refresh_tree(child, previous, settings)
