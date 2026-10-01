class_name OnlineRoomSetupScreen
extends VBoxContainer

signal back_requested()
signal quick_match_requested()
signal create_room_requested()
signal join_room_requested(code: String)
signal room_code_changed(value: String)

const ONLINE_MODES := preload("res://network/online_mode_catalog.gd")
const SHELL := preload("res://ui/premium/premium_shell.gd")
const TOUCH_SCROLL := preload("res://ui/touch_scroll_container.gd")
const MOBILE_UI := preload("res://ui/core/mobile_ui_policy.gd")

var room_code_label: Label
var join_input: LineEdit
var status_label: Label

var _host: Control
var _mode: StringName
var _private_content: VBoxContainer
var _create_tab: Button
var _join_tab: Button
var _active_tab := &"create"
var _compact := false

func build(host: Control, selected_mode: StringName, saved_join_code: String) -> void:
	name = "OnlineRoomSetupScreen"
	_host = host
	_mode = ONLINE_MODES.normalize(selected_mode)
	_compact = bool(host.call("_is_compact_layout")) or host.get_viewport_rect().size.x < 920.0
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 10)
	add_child(_header())
	var scroll := TOUCH_SCROLL.new() as ScrollContainer
	scroll.name = "OnlineRoomSetupScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.call("set_scrollbars_hidden", true)
	add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 12)
	scroll.add_child(content)
	content.add_child(_mode_banner())
	content.add_child(_quick_match_card())
	content.add_child(_private_room_card(saved_join_code))
	status_label = SHELL.label("PRONTO • escolha partida rápida ou jogue com um amigo", 12, SHELL.COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	status_label.name = "OnlineStatusLabel"
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.custom_minimum_size.y = 28
	content.add_child(_status_panel(status_label))
	content.add_child(SHELL.label("EOS P2P  •  SEM ABRIR PORTAS  •  FÍSICA AUTORITATIVA", 9, Color(SHELL.COLOR_MUTED, 0.78), HORIZONTAL_ALIGNMENT_CENTER))
	MOBILE_UI.enforce_touch_targets(self)

func set_room_code(code: String) -> void:
	_show_private_tab(&"create")
	if room_code_label != null and is_instance_valid(room_code_label):
		room_code_label.text = "  ".join(code.split("")) if not code.is_empty() else "—  —  —  —  —  —"

func set_status(message: String, is_error: bool) -> void:
	if status_label != null and is_instance_valid(status_label):
		status_label.text = message
		status_label.add_theme_color_override("font_color", SHELL.COLOR_DANGER if is_error else SHELL.COLOR_GREEN)

func set_join_code(value: String) -> void:
	if join_input != null and is_instance_valid(join_input) and join_input.text != value:
		join_input.text = value
		join_input.caret_column = value.length()

func _header() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 58
	row.add_theme_constant_override("separation", 12)
	var back := SHELL.button("MODOS", func() -> void: back_requested.emit(), false, 126)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	row.add_child(back)
	var title := SHELL.label("SALA MULTIPLAYER", 27, SHELL.COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	var online := SHELL.panel(SHELL.COLOR_GREEN, false, 12)
	online.custom_minimum_size = Vector2(126, 48)
	online.add_child(SHELL.label("●  EOS ONLINE", 10, SHELL.COLOR_GREEN, HORIZONTAL_ALIGNMENT_CENTER))
	row.add_child(online)
	return row

func _mode_banner() -> PanelContainer:
	var accent := Color(ONLINE_MODES.card_data(_mode).accent)
	var panel := SHELL.panel(accent, true, 16)
	panel.name = "OnlineSelectedModeBanner"
	panel.custom_minimum_size.y = 68
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	panel.add_child(row)
	var badge := SHELL.label("61" if _mode == &"mode_61" else "8", 28, accent, HORIZONTAL_ALIGNMENT_CENTER)
	badge.custom_minimum_size.x = 54
	row.add_child(badge)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation", 0)
	row.add_child(copy)
	copy.add_child(SHELL.label(ONLINE_MODES.label(_mode), 18, SHELL.COLOR_TEXT))
	copy.add_child(SHELL.label(ONLINE_MODES.description(_mode), 11, SHELL.COLOR_MUTED))
	var change := SHELL.button("TROCAR MODO", func() -> void: back_requested.emit(), false, 180)
	change.size_flags_horizontal = Control.SIZE_SHRINK_END
	row.add_child(change)
	return panel

func _quick_match_card() -> PanelContainer:
	var panel := SHELL.panel(SHELL.COLOR_GREEN, true, 18)
	panel.name = "OnlineQuickMatchCard"
	panel.custom_minimum_size.y = 112
	var row: BoxContainer
	if _compact:
		row = VBoxContainer.new()
	else:
		row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	panel.add_child(row)
	var icon := SHELL.label("⚡", 31, SHELL.COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	icon.custom_minimum_size.x = 56
	row.add_child(icon)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.alignment = BoxContainer.ALIGNMENT_CENTER
	copy.add_theme_constant_override("separation", 1)
	row.add_child(copy)
	copy.add_child(SHELL.label("PARTIDA RÁPIDA", 21, SHELL.COLOR_TEXT))
	copy.add_child(SHELL.label("Encontre automaticamente um adversário em %s." % ONLINE_MODES.label(_mode), 11, SHELL.COLOR_MUTED))
	var action := SHELL.button("BUSCAR ADVERSÁRIO", func() -> void: quick_match_requested.emit(), true, 300)
	action.name = "OnlineMatchmakingButton"
	action.custom_minimum_size.y = 64
	action.size_flags_horizontal = Control.SIZE_EXPAND_FILL if _compact else Control.SIZE_SHRINK_END
	row.add_child(action)
	return panel

func _private_room_card(saved_join_code: String) -> PanelContainer:
	var panel := SHELL.panel(SHELL.COLOR_GOLD, true, 18)
	panel.name = "OnlinePrivateRoomCard"
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	box.add_child(SHELL.label("JOGAR COM AMIGO", 18, SHELL.COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(SHELL.label("Crie um convite ou use o código recebido. Apenas uma opção por vez.", 11, SHELL.COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	box.add_child(tabs)
	_create_tab = SHELL.button("CRIAR SALA", func() -> void: _show_private_tab(&"create"), true)
	_create_tab.name = "OnlineCreateTab"
	_join_tab = SHELL.button("ENTRAR COM CÓDIGO", func() -> void: _show_private_tab(&"join"), false)
	_join_tab.name = "OnlineJoinTab"
	_create_tab.toggle_mode = true
	_join_tab.toggle_mode = true
	tabs.add_child(_create_tab)
	tabs.add_child(_join_tab)
	_private_content = VBoxContainer.new()
	_private_content.name = "OnlinePrivateTabContent"
	_private_content.add_theme_constant_override("separation", 10)
	box.add_child(_private_content)
	_show_private_tab(&"create", saved_join_code)
	return panel

func _show_private_tab(tab: StringName, saved_join_code: String = "") -> void:
	_active_tab = tab if tab in [&"create", &"join"] else &"create"
	if _private_content == null:
		return
	room_code_label = null
	join_input = null
	for child: Node in _private_content.get_children():
		_private_content.remove_child(child)
		child.queue_free()
	_set_tab_selected(_create_tab, _active_tab == &"create")
	_set_tab_selected(_join_tab, _active_tab == &"join")
	if _active_tab == &"create":
		_build_create_content()
	else:
		_build_join_content(saved_join_code if not saved_join_code.is_empty() else String(_host.get("lan_address_text")))

func _build_create_content() -> void:
	var row: BoxContainer
	if _compact:
		row = VBoxContainer.new()
	else:
		row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	_private_content.add_child(row)
	row.add_child(_player_slot())
	var code_box := VBoxContainer.new()
	code_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	code_box.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(code_box)
	code_box.add_child(SHELL.label("CÓDIGO DO CONVITE", 10, SHELL.COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	room_code_label = SHELL.label("—  —  —  —  —  —", 28, SHELL.COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	room_code_label.name = "OnlineRoomCodeLabel"
	room_code_label.accessibility_name = "Código da sala ainda não criado"
	code_box.add_child(room_code_label)
	code_box.add_child(SHELL.label("O código aparece após criar a sala", 10, SHELL.COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	var waiting := SHELL.panel(SHELL.COLOR_LINE, false, 14)
	waiting.custom_minimum_size = Vector2(190, 72)
	waiting.add_child(SHELL.label("＋\nAGUARDANDO RIVAL", 11, SHELL.COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	row.add_child(waiting)
	var create := SHELL.button("CRIAR SALA PRIVADA", func() -> void: create_room_requested.emit(), true)
	create.name = "OnlineCreateRoomButton"
	create.custom_minimum_size.y = 60
	_private_content.add_child(create)

func _player_slot() -> PanelContainer:
	var panel := SHELL.panel(SHELL.COLOR_GREEN, false, 14)
	panel.custom_minimum_size = Vector2(190, 72)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	panel.add_child(row)
	var profile: Dictionary = SaveService.player_profile()
	var portrait := _host.call("_portrait", int(profile.get("avatar", 0)), Vector2(48, 48)) as TextureRect
	if portrait != null:
		row.add_child(portrait)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(copy)
	copy.add_child(SHELL.label(String(profile.get("name", "Jogador")).to_upper(), 13, SHELL.COLOR_TEXT))
	copy.add_child(SHELL.label("ANFITRIÃO • VOCÊ", 9, SHELL.COLOR_GREEN))
	return panel

func _build_join_content(saved_join_code: String) -> void:
	var row: BoxContainer
	if _compact:
		row = VBoxContainer.new()
	else:
		row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_private_content.add_child(row)
	join_input = _host.call("_android_text_input") as LineEdit
	join_input.name = "OnlineRoomCodeInput"
	join_input.placeholder_text = "CÓDIGO DE 6 CARACTERES"
	join_input.max_length = 6
	join_input.text = saved_join_code
	join_input.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_DEFAULT
	join_input.clear_button_enabled = true
	join_input.focus_mode = Control.FOCUS_ALL
	join_input.custom_minimum_size.y = 60
	join_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	join_input.add_theme_font_size_override("font_size", 21)
	join_input.add_theme_color_override("font_color", SHELL.COLOR_TEXT)
	join_input.add_theme_color_override("font_placeholder_color", Color(SHELL.COLOR_MUTED, 0.74))
	join_input.add_theme_color_override("caret_color", SHELL.COLOR_GREEN)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#0b121b")
	normal.border_color = Color(SHELL.COLOR_LINE, 0.86)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(12)
	normal.content_margin_left = 18
	normal.content_margin_right = 18
	join_input.add_theme_stylebox_override("normal", normal)
	var focus := normal.duplicate() as StyleBoxFlat
	focus.border_color = SHELL.COLOR_GREEN
	join_input.add_theme_stylebox_override("focus", focus)
	join_input.text_changed.connect(_on_join_text_changed)
	join_input.text_submitted.connect(func(_value: String) -> void: _submit_join())
	row.add_child(join_input)
	var join := SHELL.button("ENTRAR NA SALA", _submit_join, true, 300)
	join.name = "OnlineJoinRoomButton"
	join.custom_minimum_size.y = 60
	join.size_flags_horizontal = Control.SIZE_EXPAND_FILL if _compact else Control.SIZE_SHRINK_END
	row.add_child(join)
	_private_content.add_child(SHELL.label("Peça o código ao anfitrião. Letras ambíguas são removidas automaticamente.", 10, SHELL.COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))

func _on_join_text_changed(value: String) -> void:
	room_code_changed.emit(value)

func _submit_join() -> void:
	join_room_requested.emit(join_input.text if join_input != null else "")

func _status_panel(label: Label) -> PanelContainer:
	var panel := SHELL.panel(SHELL.COLOR_LINE, false, 12)
	panel.custom_minimum_size.y = 44
	panel.add_child(label)
	return panel

func _set_tab_selected(button: Button, selected: bool) -> void:
	if button == null:
		return
	button.set_pressed_no_signal(selected)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#123528") if selected else Color("#101c24")
	normal.border_color = SHELL.COLOR_GREEN if selected else Color(SHELL.COLOR_LINE, 0.86)
	normal.set_border_width_all(2 if selected else 1)
	normal.set_corner_radius_all(11)
	normal.content_margin_left = 14
	normal.content_margin_right = 14
	normal.content_margin_top = 10
	normal.content_margin_bottom = 10
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("pressed", normal)
	button.add_theme_stylebox_override("focus", normal)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = normal.bg_color.lightened(0.08)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_color_override("font_color", SHELL.COLOR_GREEN if selected else SHELL.COLOR_MUTED)
	button.add_theme_color_override("font_pressed_color", SHELL.COLOR_GREEN if selected else SHELL.COLOR_MUTED)
	button.add_theme_color_override("font_hover_color", SHELL.COLOR_TEXT)
