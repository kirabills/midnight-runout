class_name ThemeFactory
extends RefCounted

const INK := Color("#f0f2f8")
const MUTED := Color("#a9a8bf")
const GREEN := Color("#36d8e8")
const GOLD := Color("#d7a84a")
const NAVY := Color("#07091a")
const CARD := Color("#17152be6")
const CARD_ALT := Color("#242044e6")

static func panel(color: Color = CARD, radius: int = 18, border_color: Color = Color("#39365d")) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = border_color
	box.set_border_width_all(1)
	box.set_corner_radius_all(radius)
	box.content_margin_left = 20
	box.content_margin_right = 20
	box.content_margin_top = 18
	box.content_margin_bottom = 18
	return box

static func button(primary := false) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = GREEN if primary else Color("#242044")
	box.border_color = Color("#78f0fb") if primary else Color("#464168")
	box.set_border_width_all(1)
	box.set_corner_radius_all(12)
	box.content_margin_top = 13
	box.content_margin_bottom = 13
	return box

static func button_hover(primary := false) -> StyleBoxFlat:
	var box := button(primary)
	box.bg_color = Color("#67e7f2") if primary else Color("#312c58")
	return box

static func button_disabled() -> StyleBoxFlat:
	var box := button(false)
	box.bg_color = Color("#151529")
	box.border_color = Color("#30304b")
	return box

static func apply_button_style(target: Button, primary := false) -> void:
	target.add_theme_stylebox_override("normal", button(primary))
	target.add_theme_stylebox_override("hover", button_hover(primary))
	target.add_theme_stylebox_override("pressed", button_hover(primary))
	target.add_theme_stylebox_override("disabled", button_disabled())
	target.add_theme_color_override("font_color", Color("#071a22") if primary else INK)
	target.add_theme_color_override("font_hover_color", Color("#071a22") if primary else INK)
	target.add_theme_color_override("font_disabled_color", Color("#68677c"))
	target.add_theme_font_size_override("font_size", 16)
