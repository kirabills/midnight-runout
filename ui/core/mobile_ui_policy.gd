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
