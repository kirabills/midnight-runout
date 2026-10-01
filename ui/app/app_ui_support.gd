class_name AppUiSupport
extends RefCounted

const LIVE_CURRENCY_BINDING := preload("res://ui/core/live_currency_binding.gd")

const MOBILE_UI_POLICY := preload("res://ui/core/mobile_ui_policy.gd")
const APP_ICON_LIBRARY := preload("res://ui/core/app_icon_library.gd")
const APP_UI_FACTORY := preload("res://ui/core/app_ui_factory.gd")

const COLOR_PANEL := Color("#08171c")
const COLOR_CYAN := Color("#19dc7b")
const COLOR_GOLD := Color("#e5b94f")
const COLOR_TEXT := Color("#f3f6f4")
const COLOR_MUTED := Color("#aab7b4")

var _app_root: Control


func _init(app_root: Control) -> void:
	_app_root = app_root


func android_text_input() -> LineEdit:
	var text_input := LineEdit.new()
	text_input.virtual_keyboard_enabled = true
	text_input.focus_mode = Control.FOCUS_ALL
	text_input.set_meta("android_keyboard_configured", true)
	text_input.focus_entered.connect(request_android_text_keyboard.bind(text_input))
	text_input.gui_input.connect(on_android_text_input_gui_input.bind(text_input))
	return text_input


func panel() -> PanelContainer:
	var result := APP_UI_FACTORY.panel(COLOR_PANEL)
	MOBILE_UI_POLICY.bind_panel(result, result.get_theme_stylebox("panel") as StyleBoxFlat, SaveService.data.settings)
	return result


func button(text_value: String, action: Callable, primary: bool = false, minimum_width: float = 150.0) -> Button:
	var result: Button = APP_UI_FACTORY.button(APP_ICON_LIBRARY.clean_button_label(text_value), action, primary, minimum_width, COLOR_TEXT, COLOR_CYAN, COLOR_GOLD)
	var icon_id: StringName = APP_ICON_LIBRARY.icon_id_for_text(text_value)
	if icon_id != &"":
		result.icon = APP_ICON_LIBRARY.texture(icon_id)
		result.expand_icon = false
		result.add_theme_constant_override("icon_max_width", 26)
		result.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER if result.text.is_empty() else HORIZONTAL_ALIGNMENT_LEFT
	result.accessibility_name = APP_ICON_LIBRARY.accessibility_label(text_value)
	MOBILE_UI_POLICY.bind_font(result, 17, SaveService.data.settings, COLOR_TEXT, COLOR_MUTED)
	return result


func label(text_value: String, font_size: int, color: Color, text_alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var result := APP_UI_FACTORY.label(text_value, font_size, color, text_alignment)
	MOBILE_UI_POLICY.bind_font(result, font_size, SaveService.data.settings, color, COLOR_MUTED)
	return result


func selector_button(text_value: String, minimum_width: float) -> Button:
	var result := Button.new()
	result.text = text_value
	result.custom_minimum_size = Vector2(minimum_width, maxf(54.0, MOBILE_UI_POLICY.MINIMUM_TOUCH_TARGET))
	result.focus_mode = Control.FOCUS_ALL
	MOBILE_UI_POLICY.bind_font(result, 15, SaveService.data.settings, COLOR_MUTED, COLOR_MUTED)
	result.add_theme_color_override("font_color", COLOR_MUTED)
	result.add_theme_color_override("font_hover_color", COLOR_TEXT)
	result.add_theme_color_override("font_pressed_color", Color.WHITE)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#11132a")
	normal.border_color = Color("#3d4161")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(13)
	normal.content_margin_left = 13
	normal.content_margin_right = 13
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#1d2542")
	hover.border_color = COLOR_CYAN
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color("#126a77")
	pressed.border_color = COLOR_GOLD
	pressed.set_border_width_all(2)
	var focus := pressed.duplicate() as StyleBoxFlat
	focus.border_color = COLOR_CYAN
	focus.set_border_width_all(3)
	result.add_theme_stylebox_override("normal", normal)
	result.add_theme_stylebox_override("hover", hover)
	result.add_theme_stylebox_override("pressed", pressed)
	result.add_theme_stylebox_override("focus", focus)
	return result


func difficulty_selector_panel(title_text: String, subtitle_text: String, difficulties: Array) -> PanelContainer:
	var result := panel()
	var compact_layout := bool(_app_root.call("_is_compact_layout"))
	result.custom_minimum_size.y = 210 if compact_layout else 188
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 9)
	result.add_child(root)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	root.add_child(row)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation", 1)
	row.add_child(copy)
	copy.add_child(label(title_text, 14, COLOR_GOLD))
	var subtitle := label(subtitle_text, 12, COLOR_MUTED)
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	copy.add_child(subtitle)
	var selected_difficulty := StringName(_app_root.get("selected_match_difficulty"))
	var selected_label := label(
		String(_app_root.call("_match_difficulty_label", selected_difficulty)).to_upper(),
		15,
		COLOR_CYAN,
		HORIZONTAL_ALIGNMENT_RIGHT,
	)
	selected_label.custom_minimum_size.x = 130
	selected_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(selected_label)
	var choices := GridContainer.new()
	choices.name = "MatchDifficultySelectorGrid"
	choices.columns = int(_app_root.call("_responsive_menu_columns"))
	choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choices.add_theme_constant_override("h_separation", 8)
	choices.add_theme_constant_override("v_separation", 8)
	root.add_child(choices)
	var group := ButtonGroup.new()
	group.allow_unpress = false
	for difficulty_data: Dictionary in difficulties:
		var difficulty_id := StringName(difficulty_data.id)
		var choice := selector_button(String(difficulty_data.label), 0.0)
		if compact_layout:
			choice.custom_minimum_size.y = MOBILE_UI_POLICY.MINIMUM_TOUCH_TARGET
		choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		choice.toggle_mode = true
		choice.button_group = group
		choice.button_pressed = difficulty_id == selected_difficulty
		choice.pressed.connect(func() -> void:
			AudioService.play_ui()
			_app_root.call("_set_match_difficulty", difficulty_id)
			selected_label.text = String(_app_root.call("_match_difficulty_label", difficulty_id)).to_upper()
		)
		choices.add_child(choice)
	return result


func option_row(parent: VBoxContainer, label_key: StringName, items: Array, values: Array, selected_value: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 58
	row.add_theme_constant_override("separation", 10)
	row.set_meta("selected_value", selected_value)
	parent.add_child(row)
	var title := label(_app_root.tr(label_key), 18, COLOR_MUTED)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(title)
	var choices := HBoxContainer.new()
	choices.add_theme_constant_override("separation", 6)
	choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(choices)
	var group := ButtonGroup.new()
	group.allow_unpress = false
	var buttons: Array[Button] = []
	for index in range(items.size()):
		var choice_value := String(values[index])
		var compact_width := 68.0 if items.size() > 3 else 76.0
		var choice := selector_button(String(items[index]), compact_width if bool(_app_root.call("_is_compact_layout")) else 86.0)
		choice.toggle_mode = true
		choice.button_group = group
		choice.button_pressed = choice_value == selected_value
		choice.pressed.connect(func() -> void:
			AudioService.play_ui()
			row.set_meta("selected_value", choice_value)
		)
		buttons.append(choice)
		choices.add_child(choice)
	if not buttons.is_empty() and group.get_pressed_button() == null:
		buttons[0].button_pressed = true
		row.set_meta("selected_value", String(values[0]))
	return row


func segmented_value_selector(items: Array, values: Array, selected_value: String, columns: int = 2) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = maxi(1, columns)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 7)
	grid.add_theme_constant_override("v_separation", 7)
	grid.set_meta("selected_value", selected_value)
	var group := ButtonGroup.new()
	group.allow_unpress = false
	for index in range(mini(items.size(), values.size())):
		var choice_value := String(values[index])
		var choice := selector_button(String(items[index]), 0.0)
		choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		choice.toggle_mode = true
		choice.button_group = group
		choice.button_pressed = choice_value == selected_value
		choice.pressed.connect(func() -> void:
			AudioService.play_ui()
			grid.set_meta("selected_value", choice_value)
		)
		grid.add_child(choice)
	if grid.get_child_count() > 0 and group.get_pressed_button() == null:
		var first_button := grid.get_child(0) as Button
		first_button.button_pressed = true
		grid.set_meta("selected_value", String(values[0]))
	return grid


func currency_chip(clickable: bool = true) -> PanelContainer:
	var result := panel()
	result.custom_minimum_size = Vector2(170, 52)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	result.add_child(row)
	row.add_child(CoinIcon.new())
	var amount_label := label("%d" % int(SaveService.data.coins), 20, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	amount_label.name = "LegacyCurrencyAmountLabel"
	row.add_child(amount_label)
	var currency_binding := LIVE_CURRENCY_BINDING.new()
	amount_label.add_child(currency_binding)
	currency_binding.configure(amount_label)
	if clickable:
		row.add_child(label("+", 22, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
		var open_store := Button.new()
		open_store.flat = true
		open_store.text = ""
		open_store.tooltip_text = "Abrir cofre de moedas"
		open_store.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		open_store.add_theme_color_override("font_color", COLOR_CYAN)
		open_store.pressed.connect(Callable(_app_root, "show_coin_store"))
		result.add_child(open_store)
	return result


func level_chip(compact: bool = false) -> PanelContainer:
	var progression: Dictionary = ProgressionManager.snapshot()
	var result := panel()
	result.custom_minimum_size = Vector2(112 if compact else 140, 52)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 2)
	result.add_child(box)
	box.add_child(label("LV. %d" % int(progression.get("level", 1)), 15, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(xp_progress_bar(int(progression.get("current_xp", 0)), int(progression.get("xp_required", 0)), 7))
	var open_progression := Button.new()
	open_progression.flat = true
	open_progression.text = ""
	open_progression.tooltip_text = "Abrir progressão do jogador"
	open_progression.accessibility_name = "Progressão do jogador, nível %d" % int(progression.get("level", 1))
	open_progression.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	open_progression.pressed.connect(Callable(_app_root, "show_progression"))
	result.add_child(open_progression)
	return result


func xp_progress_bar(current_xp: int, required_xp: int, height: float = 14.0) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.name = "XPProgressBar"
	bar.custom_minimum_size = Vector2(90, height)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.show_percentage = false
	bar.min_value = 0.0
	bar.max_value = float(required_xp) if required_xp > 0 else 100.0
	bar.value = float(current_xp) if required_xp > 0 else 100.0
	var background := StyleBoxFlat.new()
	background.bg_color = Color("#0b1022")
	background.border_color = Color(0.34, 0.45, 0.68, 0.55)
	background.set_border_width_all(1)
	background.set_corner_radius_all(roundi(height * 0.5))
	var fill := StyleBoxFlat.new()
	fill.bg_color = COLOR_CYAN
	fill.border_color = Color("#91f5ff")
	fill.set_border_width_all(1)
	fill.set_corner_radius_all(roundi(height * 0.5))
	bar.add_theme_stylebox_override("background", background)
	bar.add_theme_stylebox_override("fill", fill)
	return bar


func portrait(index: int, minimum_size: Vector2) -> TextureRect:
	var result := TextureRect.new()
	result.texture = portrait_texture(index)
	result.custom_minimum_size = minimum_size
	result.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	result.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	result.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return result


func portrait_texture(index: int) -> Texture2D:
	var atlas := AtlasTexture.new()
	var source: Texture2D
	index = clampi(index, 0, SaveService.PLAYER_AVATAR_COUNT - 1)
	if index < 15:
		source = _app_root.get("NPC_ATLAS_A") as Texture2D
	elif index < 30:
		source = _app_root.get("NPC_ATLAS_B") as Texture2D
	elif index < 45:
		source = _app_root.get("NPC_ATLAS_C") as Texture2D
	else:
		source = _app_root.get("NPC_ATLAS_D") as Texture2D
	var local_index := index % 15
	atlas.atlas = source
	var cell := Vector2(source.get_size().x / 5.0, source.get_size().y / 3.0)
	atlas.region = Rect2(Vector2(local_index % 5, floori(float(local_index) / 5.0)) * cell, cell)
	return atlas


func cue_preview(cue_data: Dictionary, minimum_size: Vector2) -> Control:
	var cue_texture: Texture2D
	var texture_path := String(cue_data.get("texture_path", ""))
	if not texture_path.is_empty() and ResourceLoader.exists(texture_path):
		cue_texture = ResourceLoader.load(texture_path) as Texture2D
	else:
		var atlas := AtlasTexture.new()
		var cue_index := int(cue_data.sprite_index)
		var source: Texture2D = (_app_root.get("CUE_ATLAS") if cue_index < 35 else _app_root.get("CUE_ATLAS_PRO_2")) as Texture2D
		var local_index := cue_index if cue_index < 35 else cue_index - 35
		var rows := 7 if cue_index < 35 else 6
		var cell := Vector2(source.get_size().x / 5.0, source.get_size().y / float(rows))
		atlas.atlas = source
		atlas.region = Rect2(Vector2(local_index % 5, floori(float(local_index) / 5.0)) * cell + Vector2(5, 5), cell - Vector2(10, 10))
		atlas.filter_clip = true
		cue_texture = atlas
	var preview := TextureRect.new()
	preview.texture = cue_texture
	preview.custom_minimum_size = minimum_size
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return preview


func attribute_row(title: String, value: float) -> VBoxContainer:
	var box := VBoxContainer.new()
	var normalized := clampf((value - 0.75) / 0.5, 0.0, 1.0)
	var header := HBoxContainer.new()
	box.add_child(header)
	var name_label := label(title, 13, COLOR_MUTED)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(name_label)
	header.add_child(label("%d / 100" % roundi(normalized * 100.0), 13, COLOR_TEXT))
	box.add_child(stat_bar("", normalized))
	return box


func stat_bar(title: String, value: float) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.add_child(label(title, 11, COLOR_MUTED))
	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 1.0
	bar.value = clampf(value, 0.0, 1.0)
	bar.show_percentage = false
	bar.custom_minimum_size.y = 8
	box.add_child(bar)
	return box


func on_android_text_input_gui_input(event: InputEvent, text_input: LineEdit) -> void:
	var pressed := (
		event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed
	) or (
		event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT
	)
	if pressed:
		request_android_text_keyboard(text_input)


func request_android_text_keyboard(text_input: LineEdit) -> void:
	if not is_instance_valid(text_input) or not text_input.editable:
		return
	if bool(text_input.get_meta("android_keyboard_request_pending", false)):
		return
	text_input.set_meta("android_keyboard_request_pending", true)
	show_android_text_keyboard.call_deferred(text_input)


func show_android_text_keyboard(text_input: LineEdit) -> void:
	if not is_instance_valid(text_input):
		return
	text_input.set_meta("android_keyboard_request_pending", false)
	if not text_input.is_visible_in_tree() or not text_input.editable:
		return
	text_input.grab_focus()
	text_input.caret_column = text_input.text.length()
	if OS.has_feature("android") or OS.has_feature("mobile"):
		var caret := text_input.caret_column
		var keyboard_type := display_keyboard_type_for(text_input)
		var keyboard_max_length := text_input.max_length if text_input.max_length > 0 else -1
		DisplayServer.virtual_keyboard_show(
			text_input.text,
			text_input.get_global_rect(),
			keyboard_type,
			keyboard_max_length,
			caret,
			caret
		)


func display_keyboard_type_for(text_input: LineEdit) -> DisplayServer.VirtualKeyboardType:
	if text_input.secret:
		return DisplayServer.KEYBOARD_TYPE_PASSWORD
	match text_input.virtual_keyboard_type:
		LineEdit.KEYBOARD_TYPE_MULTILINE:
			return DisplayServer.KEYBOARD_TYPE_MULTILINE
		LineEdit.KEYBOARD_TYPE_NUMBER:
			return DisplayServer.KEYBOARD_TYPE_NUMBER
		LineEdit.KEYBOARD_TYPE_NUMBER_DECIMAL:
			return DisplayServer.KEYBOARD_TYPE_NUMBER_DECIMAL
		LineEdit.KEYBOARD_TYPE_PHONE:
			return DisplayServer.KEYBOARD_TYPE_PHONE
		LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS:
			return DisplayServer.KEYBOARD_TYPE_EMAIL_ADDRESS
		LineEdit.KEYBOARD_TYPE_PASSWORD:
			return DisplayServer.KEYBOARD_TYPE_PASSWORD
		LineEdit.KEYBOARD_TYPE_URL:
			return DisplayServer.KEYBOARD_TYPE_URL
		_:
			return DisplayServer.KEYBOARD_TYPE_DEFAULT
