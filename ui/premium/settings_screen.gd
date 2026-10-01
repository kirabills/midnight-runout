class_name PremiumSettingsScreen
extends Control

signal finished(saved: bool)
signal credits_requested
signal quit_requested

const ICONS := preload("res://ui/core/app_icon_library.gd")
const MOBILE_UI := preload("res://ui/core/mobile_ui_policy.gd")
const UI_TRANSLATIONS := preload("res://ui/core/ui_translations.gd")
const TOUCH_SCROLL := preload("res://ui/touch_scroll_container.gd")
const TOUCH_HSLIDER := preload("res://ui/touch_h_slider.gd")

const COLOR_BG := Color("#061317")
const COLOR_SURFACE := Color("#091b20")
const COLOR_CARD := Color("#0b2025")
const COLOR_GREEN := Color("#22e692")
const COLOR_GREEN_DARK := Color("#087c4b")
const COLOR_CYAN := Color("#53d9dd")
const COLOR_LINE := Color("#28484f")
const COLOR_TEXT := Color("#f2f7f5")
const COLOR_MUTED := Color("#9bb0b0")
const COLOR_GOLD := Color("#e9bb4b")
const COLOR_DANGER := Color("#ef5f68")

const TABS: Array[Dictionary] = [
	{"id":&"general", "title":"GERAL", "subtitle":"Idioma e preferências", "icon":&"settings"},
	{"id":&"controls", "title":"CONTROLES", "subtitle":"Jogabilidade e vibração", "icon":&"gamepad-2"},
	{"id":&"graphics", "title":"GRÁFICOS", "subtitle":"Qualidade e desempenho", "icon":&"monitor"},
	{"id":&"audio", "title":"ÁUDIO", "subtitle":"Música e efeitos", "icon":&"volume-2"},
	{"id":&"interface", "title":"INTERFACE", "subtitle":"Mira e texto", "icon":&"eye"},
	{"id":&"about", "title":"SOBRE", "subtitle":"Créditos e informações", "icon":&"badge-info"},
]

var _host: Control
var _was_playing: bool = false
var _original: Dictionary = {}
var _draft: Dictionary = {}
var _active_tab: StringName = &"general"
var _navigation: VBoxContainer
var _content_header: VBoxContainer
var _content: VBoxContainer
var _confirmation_layer: Control
var _compact: bool = false

func build(host_control: Control, match_was_playing: bool) -> void:
	_host = host_control
	_was_playing = match_was_playing
	_original = Dictionary(SaveService.data.settings).duplicate(true)
	_draft = _original.duplicate(true)
	_fill_missing_defaults(_draft)
	var viewport_size := get_viewport_rect().size
	_compact = viewport_size.y < 620.0 or viewport_size.x < 1050.0
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(minf(1180.0, viewport_size.x - 32.0), minf(630.0, viewport_size.y - 32.0))
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_build_shell()
	_render_navigation()
	_render_content()
	PlayerProfileManager.identity_state_changed.connect(_on_identity_changed)

func _on_identity_changed() -> void:
	if _active_tab == &"general":
		_render_content()

func _cloud_settings_available() -> bool:
	return PlayerProfileManager.auth_mode() in ["GOOGLE", "EPIC"] and PlayerProfileManager.can_synchronize_identity() and EOSManager.is_ready()

func _fill_missing_defaults(settings_data: Dictionary) -> void:
	var defaults_data: Dictionary = Dictionary(SaveService.defaults().settings)
	for setting_key: Variant in defaults_data:
		if not settings_data.has(setting_key):
			settings_data[setting_key] = defaults_data[setting_key]

func _build_shell() -> void:
	var root_box := VBoxContainer.new()
	root_box.name = "SettingsLayout"
	root_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_theme_constant_override("separation", 0)
	add_child(root_box)

	var header_margin := MarginContainer.new()
	header_margin.custom_minimum_size.y = 62.0 if _compact else 84.0
	_set_margins(header_margin, 14 if _compact else 22, 12 if _compact else 20, 6 if _compact else 16, 4 if _compact else 12)
	root_box.add_child(header_margin)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	header_margin.add_child(header)
	header.add_child(_icon(&"settings", 43 if _compact else 50, COLOR_GREEN))
	var heading := VBoxContainer.new()
	heading.alignment = BoxContainer.ALIGNMENT_CENTER
	heading.add_theme_constant_override("separation", -2)
	header.add_child(heading)
	heading.add_child(_label("CONFIGURAÇÕES", 25 if _compact else 29, COLOR_TEXT))
	var subtitle := _label("PERSONALIZE SUA EXPERIÊNCIA", 10, COLOR_CYAN)
	subtitle.add_theme_constant_override("outline_size", 2)
	subtitle.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.45))
	heading.add_child(subtitle)
	var heading_spacer := Control.new()
	heading_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading_spacer)
	var motto := _label("╱   JOGUE DO SEU JEITO", 10, COLOR_MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
	motto.custom_minimum_size.x = 210.0
	header.add_child(motto)
	var close_button := _button("", _request_close, false, 50.0)
	close_button.name = "SettingsCloseButton"
	close_button.icon = ICONS.texture(&"x")
	close_button.accessibility_name = "Fechar configurações"
	close_button.custom_minimum_size = Vector2(50, 50)
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	header.add_child(close_button)
	root_box.add_child(_divider())

	var body := HBoxContainer.new()
	body.name = "SettingsBody"
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 0)
	root_box.add_child(body)
	var navigation_margin := MarginContainer.new()
	navigation_margin.custom_minimum_size.x = 190.0 if _compact else 260.0
	_set_margins(navigation_margin, 7 if _compact else 14, 7 if _compact else 13, 4 if _compact else 14, 4 if _compact else 13)
	body.add_child(navigation_margin)
	_navigation = VBoxContainer.new()
	_navigation.name = "SettingsTabs"
	_navigation.add_theme_constant_override("separation", 3 if _compact else 9)
	navigation_margin.add_child(_navigation)
	var vertical_divider := ColorRect.new()
	vertical_divider.color = Color(COLOR_LINE, 0.75)
	vertical_divider.custom_minimum_size.x = 1.0
	body.add_child(vertical_divider)

	var content_margin := MarginContainer.new()
	content_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_set_margins(content_margin, 9 if _compact else 16, 9 if _compact else 16, 6 if _compact else 13, 6 if _compact else 13)
	body.add_child(content_margin)
	var content_stack := VBoxContainer.new()
	content_stack.add_theme_constant_override("separation", 10)
	content_margin.add_child(content_stack)
	_content_header = VBoxContainer.new()
	_content_header.name = "SettingsSectionHeader"
	_content_header.add_theme_constant_override("separation", 2)
	content_stack.add_child(_content_header)
	var scroll := TOUCH_SCROLL.new() as ScrollContainer
	scroll.name = "SettingsContentScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.set_scrollbars_hidden(false)
	content_stack.add_child(scroll)
	_content = VBoxContainer.new()
	_content.name = "SettingsContent"
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 8 if _compact else 10)
	scroll.add_child(_content)

	root_box.add_child(_divider())
	var footer_margin := MarginContainer.new()
	footer_margin.custom_minimum_size.y = 66.0 if _compact else 88.0
	_set_margins(footer_margin, 9 if _compact else 16, 9 if _compact else 16, 7 if _compact else 10, 7 if _compact else 10)
	root_box.add_child(footer_margin)
	var footer := HBoxContainer.new()
	footer.name = "SettingsFooter"
	footer.add_theme_constant_override("separation", 16)
	footer_margin.add_child(footer)
	var restore := _button("RESTAURAR PADRÃO\nVoltar às configurações originais", _request_restore, false)
	restore.name = "SettingsRestoreButton"
	restore.icon = ICONS.texture(&"rotate-restore")
	restore.size_flags_stretch_ratio = 1.0
	footer.add_child(restore)
	var save := _button("SALVAR E FECHAR     ›", _save_and_close, true)
	save.name = "SettingsSaveButton"
	save.icon = ICONS.texture(&"check")
	save.size_flags_stretch_ratio = 0.82
	footer.add_child(save)

func _render_navigation() -> void:
	_clear_children(_navigation)
	for tab_data: Dictionary in TABS:
		var tab_id := StringName(tab_data.id)
		var active := tab_id == _active_tab
		var button := Button.new()
		button.name = "SettingsTab%s" % String(tab_id).to_pascal_case()
		button.custom_minimum_size = Vector2(0, 49 if _compact else 62)
		button.add_theme_stylebox_override("normal", _button_style(active, false))
		button.add_theme_stylebox_override("hover", _button_style(true, false))
		button.add_theme_stylebox_override("pressed", _button_style(true, false, true))
		button.add_theme_stylebox_override("focus", _button_style(active, false))
		button.tooltip_text = String(tab_data.subtitle)
		button.accessibility_name = "%s. %s" % [String(tab_data.title), String(tab_data.subtitle)]
		button.pressed.connect(_on_tab_pressed.bind(tab_id))
		_navigation.add_child(button)
		var tab_content := HBoxContainer.new()
		tab_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tab_content.offset_left = 13
		tab_content.offset_right = -10
		tab_content.add_theme_constant_override("separation", 12)
		tab_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(tab_content)
		tab_content.add_child(_icon(StringName(tab_data.icon), 27, Color.WHITE if active else Color("#d0dadd")))
		var tab_copy := VBoxContainer.new()
		tab_copy.alignment = BoxContainer.ALIGNMENT_CENTER
		tab_copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab_copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tab_content.add_child(tab_copy)
		tab_copy.add_child(_label(String(tab_data.title), 12 if _compact else 13, COLOR_TEXT))
		tab_copy.add_child(_label(String(tab_data.subtitle), 9 if _compact else 10, Color("#a9babb")))

func _on_tab_pressed(tab_id: StringName) -> void:
	if tab_id == _active_tab:
		return
	AudioService.play_ui()
	_active_tab = tab_id
	_render_navigation()
	_render_content()

func show_tab(tab_id: StringName) -> void:
	if _tab_data(tab_id).is_empty():
		return
	_active_tab = tab_id
	_render_navigation()
	_render_content()

func _render_content() -> void:
	_clear_children(_content_header)
	_clear_children(_content)
	var tab_data := _tab_data(_active_tab)
	var section_row := HBoxContainer.new()
	section_row.add_theme_constant_override("separation", 12)
	_content_header.add_child(section_row)
	section_row.add_child(_icon(StringName(tab_data.icon), 36 if _compact else 40, Color("#dbe9eb")))
	var section_copy := VBoxContainer.new()
	section_copy.add_theme_constant_override("separation", -2)
	section_row.add_child(section_copy)
	section_copy.add_child(_label(String(tab_data.title), 22 if _compact else 25, COLOR_TEXT))
	section_copy.add_child(_label(_section_description(_active_tab), 11 if _compact else 12, COLOR_MUTED))
	var accent := ColorRect.new()
	accent.color = COLOR_GREEN
	accent.custom_minimum_size = Vector2(46, 3)
	accent.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_content_header.add_child(accent)
	match _active_tab:
		&"general": _build_general()
		&"controls": _build_controls()
		&"graphics": _build_graphics()
		&"audio": _build_audio()
		&"interface": _build_interface()
		&"about": _build_about()

func _build_general() -> void:
	_add_option_card(&"globe", "IDIOMA", "Selecione o idioma do jogo", &"language", [
		{"label":"Português", "value":"pt_BR", "icon":&"flag-br"},
		{"label":"English", "value":"en", "icon":&"flag-us"},
		{"label":"Español", "value":"es", "icon":&"flag-es"},
	])
	_add_option_card(&"gamepad-2", "ESQUEMA DE CONTROLE", "Escolha o estilo de controle", &"control_scheme", [
		{"label":"Simplificado\nMais fácil e intuitivo", "value":"simplified"},
		{"label":"Avançado\nMais precisão e controle", "value":"advanced"},
	])
	_add_option_card(&"smartphone", "VIBRAÇÃO", "Feedback tátil no dispositivo", &"vibration", [
		{"label":"Reduzida", "value":"reduced"},
		{"label":"Ativada", "value":"on"},
		{"label":"Desativada", "value":"off"},
	])
	_add_switch_card(&"bell", "NOTIFICAÇÕES DO JOGO", "Avisos dentro do jogo de missões, conquistas e eventos", &"notifications_enabled")
	var connected := _cloud_settings_available()
	_add_switch_card(&"cloud", "SALVAR CONFIGURAÇÕES NA NUVEM", "Sincroniza preferências entre aparelhos; o progresso sempre é salvo" if connected else "Conecte uma conta Google ou Epic para sincronizar preferências", &"cloud_settings_enabled", connected)

func _build_controls() -> void:
	_add_option_card(&"gamepad-2", "ESQUEMA DE CONTROLE", "Simplificado prioriza resposta rápida; avançado amplia o ajuste fino", &"control_scheme", [
		{"label":"Simplificado\nMais fácil e intuitivo", "value":"simplified"},
		{"label":"Avançado\nMais precisão e controle", "value":"advanced"},
	])
	_add_option_card(&"crosshair", "SENSIBILIDADE DA MIRA", "Ajuste a velocidade do arrasto horizontal", &"sensitivity", [
		{"label":"Precisa", "value":0.8},
		{"label":"Equilibrada", "value":1.0},
		{"label":"Rápida", "value":1.2},
	])
	_add_switch_card(&"target", "ASSISTÊNCIA DE MIRA", "Mostra contato, trajetória e desvio previstos", &"aim_assist")
	_add_option_card(&"smartphone", "VIBRAÇÃO", "Feedback tátil no dispositivo", &"vibration", [
		{"label":"Reduzida", "value":"reduced"},
		{"label":"Ativada", "value":"on"},
		{"label":"Desativada", "value":"off"},
	])

func _build_graphics() -> void:
	_add_option_card(&"monitor", "QUALIDADE GRÁFICA", "Ajusta efeitos, partículas e acabamento visual sem reduzir a precisão", &"graphics", [
		{"label":"Automático", "value":"auto"},
		{"label":"Baixo", "value":"low"},
		{"label":"Médio", "value":"medium"},
		{"label":"Alto", "value":"high"},
	])
	var actual_quality := String(_draft.get("graphics", "auto"))
	var detail := "No Android, Automático prioriza estabilidade e frame time; no PC, usa o perfil médio. A física, o touch e a mira mantêm a mesma precisão em todos os níveis."
	if actual_quality != "auto":
		detail = "Perfil %s selecionado. Sombras decorativas, partículas e efeitos secundários são escalados; controles e física não mudam." % _graphics_label(actual_quality)
	_add_information_card(&"sparkles", "DESEMPENHO ADAPTATIVO", detail, COLOR_CYAN)

func _build_audio() -> void:
	_add_switch_card(&"volume-2", "MÚSICA", "Liga ou desliga a trilha musical", &"music_enabled")
	_add_slider_card(&"volume-2", "VOLUME DA MÚSICA", "Controle independente da trilha", &"music_volume", "MusicVolumeSlider", &"music_enabled")
	_add_switch_card(&"circle-dot", "EFEITOS SONOROS", "Tacadas, colisões, caçapas e alertas da partida", &"effects_enabled")
	_add_slider_card(&"circle-dot", "VOLUME DOS EFEITOS", "Intensidade dos sons da mesa", &"effects_volume", "EffectsVolumeSlider", &"effects_enabled")
	_add_slider_card(&"settings", "VOLUME DA INTERFACE", "Botões e respostas de navegação", &"ui_volume", "InterfaceVolumeSlider")

func _build_interface() -> void:
	_add_option_card(&"type", "TAMANHO DO TEXTO", "Ajusta a legibilidade de toda a interface", &"text_scale", [
		{"label":"Compacto", "value":0.9},
		{"label":"Padrão", "value":1.0},
		{"label":"Grande", "value":1.15},
	])
	_add_switch_card(&"eye", "ALTO CONTRASTE", "Reforça textos secundários e contornos dos painéis", &"high_contrast")
	_add_switch_card(&"target", "ELEMENTOS DE MIRA", "Exibe a previsão de contato e trajetória durante a tacada", &"aim_assist")
	_add_switch_card(&"sparkles", "PREPARAÇÃO DO TRIÂNGULO", "Anima a montagem das bolas antes da primeira tacada", &"rack_preparation_animation")

func _build_about() -> void:
	_add_information_card(&"badge-info", "MIDNIGHT RUNOUT", "Versão %s\nSinuca original para Android e PC, construída com Godot Engine." % _project_version(), COLOR_GOLD)
	_add_information_card(&"user-round", "DESENVOLVIMENTO", "Equipe Midnight Runout\nInterface, gameplay, física e identidade visual originais.", COLOR_CYAN)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	_content.add_child(actions)
	var credits := _button("CRÉDITOS", _request_credits)
	credits.name = "SettingsCreditsButton"
	credits.icon = ICONS.texture(&"badge-info")
	actions.add_child(credits)
	var quit := _button("SAIR DO JOGO", _request_quit, false, 0, true)
	quit.name = "SettingsQuitButton"
	quit.icon = ICONS.texture(&"x")
	actions.add_child(quit)
	if _host != null and bool(_host.call("_editor_admin_available")):
		_add_editor_tools()

func _add_editor_tools() -> void:
	var card := _card()
	_content.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	card.add_child(box)
	box.add_child(_label("FERRAMENTAS DO EDITOR", 14, COLOR_GOLD))
	box.add_child(_label("Libera os distritos somente nesta sessão, sem alterar moedas, vitórias ou o save.", 11, COLOR_MUTED))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	var input_value := _host.call("_android_text_input") as LineEdit
	input_value.name = "AdminCodeInput"
	input_value.placeholder_text = "Código administrativo"
	input_value.secret = true
	input_value.custom_minimum_size.y = 50
	input_value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(input_value)
	var feedback := _label("Disponível somente ao executar pelo editor Godot.", 10, COLOR_CYAN)
	box.add_child(feedback)
	var unlock := _button("DESBLOQUEAR", func() -> void: _host.call("_apply_editor_admin_code", input_value.text, feedback), true, 160)
	unlock.size_flags_horizontal = Control.SIZE_SHRINK_END
	row.add_child(unlock)

func _add_option_card(icon_id: StringName, title_text: String, description_text: String, setting_key: StringName, options: Array[Dictionary]) -> void:
	var card := _card()
	if _compact:
		card.custom_minimum_size.y = 108
	_content.add_child(card)
	var layout: BoxContainer
	if _compact:
		layout = VBoxContainer.new()
	else:
		layout = HBoxContainer.new()
	layout.add_theme_constant_override("separation", 7 if _compact else 13)
	card.add_child(layout)
	var info_host: Container = layout
	if _compact:
		var info_row := HBoxContainer.new()
		info_row.add_theme_constant_override("separation", 11)
		layout.add_child(info_row)
		info_host = info_row
	info_host.add_child(_icon(icon_id, 25 if _compact else 27, Color("#d8e7e9")))
	var copy := _option_copy(title_text, description_text)
	copy.custom_minimum_size.x = 0.0 if _compact else 255.0
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL if _compact else Control.SIZE_FILL
	info_host.add_child(copy)
	var choices := GridContainer.new()
	choices.columns = options.size()
	choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choices.add_theme_constant_override("h_separation", 8)
	layout.add_child(choices)
	var selected_value: Variant = _draft.get(String(setting_key))
	for option_data: Dictionary in options:
		var option_value: Variant = option_data.value
		var selected := _values_equal(selected_value, option_value)
		var option_button := Button.new()
		option_button.toggle_mode = true
		option_button.button_pressed = selected
		option_button.custom_minimum_size = Vector2(104 if _compact else 120, 50 if _compact else 54)
		option_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		option_button.add_theme_font_size_override("font_size", _font_size(11 if _compact else 12))
		option_button.add_theme_color_override("font_color", COLOR_TEXT)
		option_button.add_theme_stylebox_override("normal", _button_style(selected, false))
		option_button.add_theme_stylebox_override("hover", _button_style(true, false))
		option_button.add_theme_stylebox_override("pressed", _button_style(true, false, true))
		option_button.add_theme_stylebox_override("focus", _button_style(selected, false))
		option_button.accessibility_name = String(option_data.label).replace("\n", ". ")
		option_button.pressed.connect(_on_option_pressed.bind(setting_key, option_value))
		choices.add_child(option_button)
		var choice_content := HBoxContainer.new()
		choice_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		choice_content.offset_left = 7
		choice_content.offset_right = -7
		choice_content.alignment = BoxContainer.ALIGNMENT_CENTER
		choice_content.add_theme_constant_override("separation", 7)
		choice_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
		option_button.add_child(choice_content)
		if option_data.has("icon"):
			choice_content.add_child(_icon(StringName(option_data.icon), 22, Color.WHITE))
		var choice_copy := VBoxContainer.new()
		choice_copy.alignment = BoxContainer.ALIGNMENT_CENTER
		choice_copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		choice_copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
		choice_content.add_child(choice_copy)
		var lines := String(option_data.label).split("\n", false, 1)
		choice_copy.add_child(_label(lines[0], 11 if _compact else 12, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
		if lines.size() > 1:
			choice_copy.add_child(_label(lines[1], 9 if _compact else 10, Color("#b7c8c8"), HORIZONTAL_ALIGNMENT_CENTER))

func _add_switch_card(icon_id: StringName, title_text: String, description_text: String, setting_key: StringName, enabled: bool = true) -> void:
	var card := _card()
	_content.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 13)
	card.add_child(row)
	row.add_child(_icon(icon_id, 27, Color("#d8e7e9") if enabled else Color("#65797d")))
	var copy := _option_copy(title_text, description_text)
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(copy)
	var toggle := CheckButton.new()
	toggle.name = "%sToggle" % String(setting_key).to_pascal_case()
	toggle.button_pressed = bool(_draft.get(String(setting_key), false))
	toggle.disabled = not enabled
	toggle.custom_minimum_size = Vector2(74, 52)
	toggle.accessibility_name = title_text
	_style_switch(toggle)
	toggle.toggled.connect(_on_switch_toggled.bind(setting_key))
	row.add_child(toggle)

func _add_slider_card(icon_id: StringName, title_text: String, description_text: String, setting_key: StringName, node_name: String, enabled_key: StringName = &"") -> void:
	var card := _card()
	if _compact:
		card.custom_minimum_size.y = 102
	_content.add_child(card)
	var layout: BoxContainer
	if _compact:
		layout = VBoxContainer.new()
	else:
		layout = HBoxContainer.new()
	layout.add_theme_constant_override("separation", 5 if _compact else 13)
	card.add_child(layout)
	var info_host: Container = layout
	if _compact:
		var info_row := HBoxContainer.new()
		info_row.add_theme_constant_override("separation", 11)
		layout.add_child(info_row)
		info_host = info_row
	info_host.add_child(_icon(icon_id, 25 if _compact else 27, Color("#d8e7e9")))
	var copy := _option_copy(title_text, description_text)
	copy.custom_minimum_size.x = 0.0 if _compact else 255.0
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL if _compact else Control.SIZE_FILL
	info_host.add_child(copy)
	var controls_host: Container = layout
	if _compact:
		var control_row := HBoxContainer.new()
		control_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		control_row.add_theme_constant_override("separation", 10)
		layout.add_child(control_row)
		controls_host = control_row
	var slider := TOUCH_HSLIDER.new() as HSlider
	slider.name = node_name
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 1.0
	slider.value = clampf(float(_draft.get(String(setting_key), 1.0)), 0.0, 1.0) * 100.0
	slider.editable = enabled_key == &"" or bool(_draft.get(String(enabled_key), true))
	slider.custom_minimum_size = Vector2(190 if _compact else 245, 52)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.accessibility_name = title_text
	_style_slider(slider)
	slider.modulate = Color.WHITE if slider.editable else Color(0.48, 0.56, 0.58, 0.72)
	controls_host.add_child(slider)
	var percentage := _label("%d%%" % roundi(slider.value), 13, COLOR_GREEN, HORIZONTAL_ALIGNMENT_RIGHT)
	percentage.name = "%sValue" % node_name
	percentage.custom_minimum_size.x = 52.0
	controls_host.add_child(percentage)
	slider.value_changed.connect(_on_slider_changed.bind(setting_key, percentage))

func _add_information_card(icon_id: StringName, title_text: String, description_text: String, accent_color: Color) -> void:
	var card := _card(accent_color)
	_content.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 13)
	card.add_child(row)
	row.add_child(_icon(icon_id, 28, accent_color))
	var copy := _option_copy(title_text, description_text)
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(copy)

func _option_copy(title_text: String, description_text: String) -> VBoxContainer:
	var copy := VBoxContainer.new()
	copy.alignment = BoxContainer.ALIGNMENT_CENTER
	copy.add_theme_constant_override("separation", -1)
	copy.add_child(_label(title_text, 13 if _compact else 14, COLOR_TEXT))
	var description := _label(description_text, 10 if _compact else 11, COLOR_MUTED)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	copy.add_child(description)
	return copy

func _on_option_pressed(setting_key: StringName, option_value: Variant) -> void:
	AudioService.play_ui()
	_draft[String(setting_key)] = option_value
	_render_content()

func _on_switch_toggled(pressed: bool, setting_key: StringName) -> void:
	_draft[String(setting_key)] = pressed
	AudioService.play_ui()
	_preview_audio()
	if setting_key in [&"music_enabled", &"effects_enabled", &"high_contrast"]:
		_render_content.call_deferred()

func _on_slider_changed(slider_value: float, setting_key: StringName, percentage: Label) -> void:
	_draft[String(setting_key)] = clampf(slider_value / 100.0, 0.0, 1.0)
	percentage.text = "%d%%" % roundi(slider_value)
	_preview_audio()

func _preview_audio() -> void:
	AudioService.apply_audio_settings(_draft)

func _request_close() -> void:
	if _is_dirty():
		_show_confirmation("DESCARTAR ALTERAÇÕES?", "As mudanças feitas nesta janela ainda não foram salvas.", "DESCARTAR", _discard_and_close)
	else:
		_discard_and_close()

func request_close() -> void:
	if _confirmation_layer != null and is_instance_valid(_confirmation_layer):
		_close_confirmation()
	else:
		_request_close()

func _request_restore() -> void:
	_show_confirmation("RESTAURAR CONFIGURAÇÕES?", "Todas as preferências voltarão aos valores originais. Você ainda precisará salvar.", "RESTAURAR", _restore_defaults)

func _restore_defaults() -> void:
	_draft = Dictionary(SaveService.defaults().settings).duplicate(true)
	_preview_audio()
	_render_navigation()
	_render_content()

func _save_and_close() -> void:
	for setting_key: Variant in _draft:
		SaveService.data.settings[setting_key] = _draft[setting_key]
	if not SaveService.save_now():
		SaveService.data.settings = _original.duplicate(true)
		_show_confirmation("NÃO FOI POSSÍVEL SALVAR", "Tente novamente. Suas alterações continuam nesta janela.", "OK", func() -> void: pass)
		return
	TranslationServer.set_locale(String(_draft.get("language", "pt_BR")))
	AudioService.apply_audio_settings(SaveService.data.settings)
	finished.emit(true)

func _discard_and_close() -> void:
	AudioService.apply_audio_settings(_original)
	TranslationServer.set_locale(String(_original.get("language", "pt_BR")))
	finished.emit(false)

func _request_credits() -> void:
	if _is_dirty():
		_show_confirmation("DESCARTAR ALTERAÇÕES?", "Salve antes de abrir os créditos ou descarte as mudanças atuais.", "DESCARTAR", _emit_credits)
	else:
		_emit_credits()

func _emit_credits() -> void:
	AudioService.apply_audio_settings(_original)
	TranslationServer.set_locale(String(_original.get("language", "pt_BR")))
	credits_requested.emit()

func _request_quit() -> void:
	if _is_dirty():
		_show_confirmation("DESCARTAR ALTERAÇÕES?", "As mudanças não salvas serão perdidas antes da confirmação de saída.", "DESCARTAR", _emit_quit)
	else:
		_emit_quit()

func _emit_quit() -> void:
	AudioService.apply_audio_settings(_original)
	TranslationServer.set_locale(String(_original.get("language", "pt_BR")))
	quit_requested.emit()

func _show_confirmation(title_text: String, description_text: String, confirm_text: String, confirm_action: Callable) -> void:
	if _confirmation_layer != null and is_instance_valid(_confirmation_layer):
		_confirmation_layer.queue_free()
	_confirmation_layer = Control.new()
	_confirmation_layer.name = "SettingsConfirmation"
	_confirmation_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_confirmation_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	_confirmation_layer.z_index = 20
	add_child(_confirmation_layer)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.76)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_confirmation_layer.add_child(shade)
	var dialog := PanelContainer.new()
	dialog.set_anchors_preset(Control.PRESET_CENTER)
	dialog.offset_left = -230
	dialog.offset_right = 230
	dialog.offset_top = -115
	dialog.offset_bottom = 115
	dialog.add_theme_stylebox_override("panel", _panel_style(COLOR_CYAN, true, 14))
	_confirmation_layer.add_child(dialog)
	var margin := MarginContainer.new()
	_set_margins(margin, 22, 22, 20, 20)
	dialog.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	margin.add_child(box)
	box.add_child(_label(title_text, 21, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	var description := _label(description_text, 12, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(description)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	box.add_child(actions)
	actions.add_child(_button("CANCELAR", _close_confirmation))
	actions.add_child(_button(confirm_text, func() -> void: _close_confirmation(); confirm_action.call(), true))

func _close_confirmation() -> void:
	if _confirmation_layer == null or not is_instance_valid(_confirmation_layer):
		return
	_confirmation_layer.queue_free()
	_confirmation_layer = null

func _is_dirty() -> bool:
	return _draft != _original

func _tab_data(tab_id: StringName) -> Dictionary:
	for tab_data: Dictionary in TABS:
		if StringName(tab_data.id) == tab_id:
			return tab_data
	return Dictionary(TABS[0])

func _section_description(tab_id: StringName) -> String:
	match tab_id:
		&"general": return "Idioma e preferências básicas do jogo"
		&"controls": return "Resposta, precisão e feedback dos controles"
		&"graphics": return "Qualidade visual equilibrada para seu aparelho"
		&"audio": return "Música, mesa e respostas da interface"
		&"interface": return "Legibilidade, mira e feedback visual"
		&"about": return "Créditos, versão e informações do jogo"
	return ""

func _graphics_label(graphics_id: String) -> String:
	match graphics_id:
		"low": return "Baixo"
		"medium": return "Médio"
		"high": return "Alto"
	return "Automático"

func _project_version() -> String:
	return String(ProjectSettings.get_setting("application/config/version", "0.2.1"))

func _values_equal(left_value: Variant, right_value: Variant) -> bool:
	if left_value is float or right_value is float:
		return is_equal_approx(float(left_value), float(right_value))
	return left_value == right_value

func _card(accent: Color = COLOR_LINE) -> PanelContainer:
	var result := PanelContainer.new()
	result.custom_minimum_size.y = 66 if _compact else 76
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result.add_theme_stylebox_override("panel", _panel_style(accent, false, 10))
	return result

func _panel_style(accent: Color, strong: bool, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(COLOR_CARD if strong else COLOR_SURFACE, 0.97 if strong else 0.91)
	style.border_color = Color(accent, 0.9 if strong else 0.58)
	style.set_border_width_all(2 if strong else 1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 9
	style.content_margin_bottom = 9
	if strong:
		style.shadow_color = Color(accent, 0.18)
		style.shadow_size = 8
	return MOBILE_UI.contrast_style(style, _draft)

func _button(text_value: String, action: Callable, primary: bool = false, minimum_width: float = 0.0, danger: bool = false) -> Button:
	var result := Button.new()
	UI_TRANSLATIONS.bind_text(result, text_value)
	result.custom_minimum_size = Vector2(minimum_width, 52)
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result.add_theme_font_size_override("font_size", _font_size(14))
	result.add_theme_color_override("font_color", COLOR_TEXT)
	result.add_theme_stylebox_override("normal", _button_style(primary, danger))
	result.add_theme_stylebox_override("hover", _button_style(true, danger))
	result.add_theme_stylebox_override("pressed", _button_style(primary, danger, true))
	result.add_theme_stylebox_override("focus", _button_style(primary, danger))
	result.add_theme_constant_override("icon_max_width", 25)
	result.pressed.connect(func() -> void: AudioService.play_ui(); action.call())
	return result

func _button_style(primary: bool, danger: bool, pressed: bool = false) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	if danger:
		style.bg_color = Color("#591f29")
		style.border_color = COLOR_DANGER
	elif primary:
		style.bg_color = COLOR_GREEN_DARK.darkened(0.13 if pressed else 0.0)
		style.border_color = COLOR_GREEN
	else:
		style.bg_color = Color("#0b1b23")
		style.border_color = COLOR_LINE
	style.set_border_width_all(2 if primary or danger else 1)
	style.set_corner_radius_all(10)
	style.content_margin_left = 13
	style.content_margin_right = 13
	style.content_margin_top = 7
	style.content_margin_bottom = 7
	if primary:
		style.shadow_color = Color(COLOR_GREEN, 0.20)
		style.shadow_size = 7
	return style

func _style_switch(toggle: CheckButton) -> void:
	var checked_icon := _switch_texture(true)
	var unchecked_icon := _switch_texture(false)
	toggle.add_theme_icon_override("checked", checked_icon)
	toggle.add_theme_icon_override("checked_disabled", checked_icon)
	toggle.add_theme_icon_override("unchecked", unchecked_icon)
	toggle.add_theme_icon_override("unchecked_disabled", unchecked_icon)
	toggle.add_theme_icon_override("checked_hover", checked_icon)
	toggle.add_theme_icon_override("unchecked_hover", unchecked_icon)
	toggle.add_theme_icon_override("checked_pressed", checked_icon)
	toggle.add_theme_icon_override("unchecked_pressed", unchecked_icon)

func _switch_texture(on: bool) -> Texture2D:
	return ICONS.texture(&"switch-on" if on else &"switch-off")

func _style_slider(slider: HSlider) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = Color("#162a30")
	track.set_corner_radius_all(5)
	track.content_margin_top = 5
	track.content_margin_bottom = 5
	var fill := track.duplicate() as StyleBoxFlat
	fill.bg_color = COLOR_GREEN
	var fill_highlight := fill.duplicate() as StyleBoxFlat
	fill_highlight.bg_color = Color("#59f1b1")
	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill_highlight)
	var knob := ICONS.texture(&"slider-knob")
	slider.add_theme_icon_override("grabber", knob)
	slider.add_theme_icon_override("grabber_highlight", knob)

func _icon(icon_id: StringName, edge: int, tint: Color) -> TextureRect:
	var result := TextureRect.new()
	result.texture = ICONS.texture(icon_id)
	result.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	result.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	result.custom_minimum_size = Vector2(edge, edge)
	result.modulate = tint
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return result

func _label(text_value: String, base_size: int, color: Color, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var result := Label.new()
	UI_TRANSLATIONS.bind_text(result, text_value)
	result.horizontal_alignment = alignment
	result.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	MOBILE_UI.bind_font(result, base_size, _draft, color, COLOR_MUTED)
	return result

func _font_size(base_size: int) -> int:
	return MOBILE_UI.font_size(base_size, _draft)

func _divider() -> ColorRect:
	var result := ColorRect.new()
	result.color = Color(COLOR_LINE, 0.82)
	result.custom_minimum_size.y = 1.0
	return result

func _set_margins(container: MarginContainer, left: int, right: int, top: int, bottom: int) -> void:
	container.add_theme_constant_override("margin_left", left)
	container.add_theme_constant_override("margin_right", right)
	container.add_theme_constant_override("margin_top", top)
	container.add_theme_constant_override("margin_bottom", bottom)

func _clear_children(parent_node: Node) -> void:
	for child: Node in parent_node.get_children():
		parent_node.remove_child(child)
		child.queue_free()
