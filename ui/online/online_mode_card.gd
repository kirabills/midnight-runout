class_name OnlineModeCard
extends PanelContainer

signal mode_selected(mode: StringName)

const ONLINE_MODES := preload("res://network/online_mode_catalog.gd")
const BALL_ATLAS := preload("res://assets/balls/pool_ball_drawer_atlas.png")
const BALL_FRAME_SIZE := 128.0
const BALL_COLUMNS := 4
const COLOR_TEXT := Color("#f4f8f6")
const COLOR_MUTED := Color("#a9b8b4")

var mode_id: StringName = ONLINE_MODES.DEFAULT_MODE
var action_button: Button
var _selection_label: Label
var _accent := Color("#24df82")

func configure(requested_mode: StringName, compact: bool = false) -> void:
	mode_id = ONLINE_MODES.normalize(requested_mode)
	var data := ONLINE_MODES.card_data(mode_id)
	_accent = Color(data.accent)
	custom_minimum_size = Vector2(0.0, 134.0 if compact else 140.0)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tooltip_text = String(data.description)
	accessibility_name = "%s. %s" % [String(data.title), String(data.description)]
	_build_content(data, compact)
	set_selected(false)

func set_selected(selected: bool) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#0b1d21") if selected else Color("#091419")
	style.border_color = _accent if selected else Color(0.30, 0.43, 0.47, 0.58)
	style.set_border_width_all(2 if selected else 1)
	style.set_corner_radius_all(18)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 11
	style.content_margin_bottom = 11
	style.shadow_color = Color(0, 0, 0, 0.34)
	style.shadow_size = 10 if selected else 6
	style.shadow_offset = Vector2(0, 4)
	add_theme_stylebox_override("panel", style)
	if _selection_label != null:
		_selection_label.text = "✓  SELECIONADO" if selected else "TOQUE PARA ESCOLHER"
		_selection_label.add_theme_color_override("font_color", _accent if selected else COLOR_MUTED)
	if action_button != null:
		action_button.button_pressed = selected
	queue_redraw()

func _build_content(data: Dictionary, compact: bool) -> void:
	var layout := HBoxContainer.new()
	layout.add_theme_constant_override("separation", 14 if compact else 18)
	add_child(layout)

	var preview := _build_preview(data, compact)
	layout.add_child(preview)

	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation", 4)
	layout.add_child(copy)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	copy.add_child(header)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", 0)
	header.add_child(titles)
	titles.add_child(_label(String(data.eyebrow), 11, _accent))
	titles.add_child(_label(String(data.title), 23 if compact else 25, COLOR_TEXT))
	_selection_label = _label("TOQUE PARA ESCOLHER", 10, COLOR_MUTED)
	_selection_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_selection_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(_selection_label)

	var description := _label(String(data.description), 13 if compact else 14, COLOR_MUTED)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.size_flags_vertical = Control.SIZE_EXPAND_FILL
	copy.add_child(description)

	var facts := HBoxContainer.new()
	facts.add_theme_constant_override("separation", 6)
	copy.add_child(facts)
	for fact_value: Variant in Array(data.facts):
		facts.add_child(_fact(String(fact_value)))

	action_button = Button.new()
	action_button.name = "OnlineMode61Button" if mode_id == &"mode_61" else "OnlineModeEightBallButton"
	action_button.toggle_mode = true
	action_button.custom_minimum_size.y = 56.0
	action_button.focus_mode = Control.FOCUS_ALL
	action_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	action_button.accessibility_name = "Selecionar %s" % String(data.title)
	action_button.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var transparent := StyleBoxFlat.new()
	transparent.bg_color = Color.TRANSPARENT
	transparent.set_corner_radius_all(18)
	var hover := transparent.duplicate() as StyleBoxFlat
	hover.bg_color = Color(_accent, 0.055)
	var pressed := transparent.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(_accent, 0.11)
	var focus := transparent.duplicate() as StyleBoxFlat
	focus.border_color = Color(_accent, 0.88)
	focus.set_border_width_all(3)
	action_button.add_theme_stylebox_override("normal", transparent)
	action_button.add_theme_stylebox_override("hover", hover)
	action_button.add_theme_stylebox_override("pressed", pressed)
	action_button.add_theme_stylebox_override("focus", focus)
	action_button.pressed.connect(_on_pressed)
	add_child(action_button)

func _build_preview(data: Dictionary, compact: bool) -> PanelContainer:
	var preview := PanelContainer.new()
	preview.custom_minimum_size = Vector2(126.0 if compact else 142.0, 0.0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#071013")
	style.border_color = Color(_accent, 0.32)
	style.set_border_width_all(1)
	style.set_corner_radius_all(14)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 12
	style.content_margin_bottom = 10
	preview.add_theme_stylebox_override("panel", style)
	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 7)
	preview.add_child(stack)
	var balls := HBoxContainer.new()
	balls.alignment = BoxContainer.ALIGNMENT_CENTER
	balls.add_theme_constant_override("separation", -5)
	stack.add_child(balls)
	for ball_value: Variant in Array(data.preview_balls):
		balls.add_child(_ball_texture(int(ball_value), 38.0 if compact else 42.0))
	var caption := _label(String(data.preview_caption), 9, Color(_accent, 0.92))
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(caption)
	return preview

func _ball_texture(number: int, diameter: float) -> TextureRect:
	var atlas := AtlasTexture.new()
	atlas.atlas = BALL_ATLAS
	var safe_number := clampi(number, 0, 15)
	atlas.region = Rect2(
		Vector2(float(safe_number % BALL_COLUMNS), floorf(float(safe_number) / float(BALL_COLUMNS))) * BALL_FRAME_SIZE,
		Vector2.ONE * BALL_FRAME_SIZE,
	)
	atlas.filter_clip = true
	var texture := TextureRect.new()
	texture.texture = atlas
	texture.custom_minimum_size = Vector2.ONE * diameter
	texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	texture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return texture

func _fact(value: String) -> PanelContainer:
	var badge := PanelContainer.new()
	badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = Color(_accent, 0.09)
	style.border_color = Color(_accent, 0.22)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 6
	style.content_margin_right = 6
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	badge.add_theme_stylebox_override("panel", style)
	var label := _label(value, 9, Color(_accent, 0.94))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	badge.add_child(label)
	return badge

func _label(value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _on_pressed() -> void:
	var audio_service := get_node_or_null("/root/AudioService")
	if audio_service != null:
		audio_service.call("play_ui")
	mode_selected.emit(mode_id)
