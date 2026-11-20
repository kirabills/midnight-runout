class_name PremiumShell
extends RefCounted

const ICONS := preload("res://ui/core/app_icon_library.gd")
const MOBILE_UI := preload("res://ui/core/mobile_ui_policy.gd")
const UI_TRANSLATIONS := preload("res://ui/core/ui_translations.gd")
const LIVE_CURRENCY_BINDING := preload("res://ui/core/live_currency_binding.gd")

const COLOR_SURFACE := Color("#07141a")
const COLOR_SURFACE_LIGHT := Color("#10252a")
const COLOR_GREEN := Color("#18df78")
const COLOR_GREEN_DARK := Color("#08723f")
const COLOR_GOLD := Color("#f1c55b")
const COLOR_TEXT := Color("#f4f7f5")
const COLOR_MUTED := Color("#aebbb9")
const COLOR_LINE := Color("#35525a")
const COLOR_DANGER := Color("#ef5158")

static func label(text_value: String, font_size: int, color: Color = COLOR_TEXT, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var result := Label.new()
	UI_TRANSLATIONS.bind_text(result, text_value)
	result.horizontal_alignment = alignment
	result.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	result.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	MOBILE_UI.bind_font(result, font_size, SaveService.data.settings, color, COLOR_MUTED)
	return result

static func panel(accent: Color = COLOR_LINE, strong: bool = false, radius: int = 14) -> PanelContainer:
	var result := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(COLOR_SURFACE_LIGHT if strong else COLOR_SURFACE, 0.94 if strong else 0.88)
	style.border_color = Color(accent, 0.88 if strong else 0.62)
	style.set_border_width_all(2 if strong else 1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 11
	style.content_margin_bottom = 11
	style.shadow_color = Color(0, 0, 0, 0.42)
	style.shadow_size = 8
	style.shadow_offset = Vector2(0, 4)
	MOBILE_UI.bind_panel(result, style, SaveService.data.settings)
	return result

static func button(text_value: String, action: Callable, primary: bool = false, minimum_width: float = 0.0, danger: bool = false) -> Button:
	var result := Button.new()
	UI_TRANSLATIONS.bind_text(result, text_value)
	result.custom_minimum_size = Vector2(minimum_width, MOBILE_UI.MINIMUM_TOUCH_TARGET)
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result.focus_mode = Control.FOCUS_ALL
	result.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	MOBILE_UI.bind_font(result, 16, SaveService.data.settings, COLOR_TEXT, COLOR_MUTED)
	result.add_theme_color_override("font_color", COLOR_TEXT)
	result.add_theme_color_override("font_hover_color", Color.WHITE)
	var normal := StyleBoxFlat.new()
	normal.bg_color = COLOR_DANGER.darkened(0.38) if danger else (COLOR_GREEN_DARK if primary else Color("#101c24"))
	normal.border_color = COLOR_DANGER if danger else (COLOR_GREEN if primary else COLOR_LINE)
	normal.set_border_width_all(2 if primary or danger else 1)
	normal.set_corner_radius_all(12)
	normal.content_margin_left = 16
	normal.content_margin_right = 16
	normal.content_margin_top = 9
	normal.content_margin_bottom = 9
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = normal.bg_color.lightened(0.12)
	hover.border_color = COLOR_GOLD if primary else COLOR_GREEN
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = normal.bg_color.darkened(0.16)
	var focus := normal.duplicate() as StyleBoxFlat
	focus.border_color = COLOR_GOLD
	focus.set_border_width_all(3)
	result.add_theme_stylebox_override("normal", normal)
	result.add_theme_stylebox_override("hover", hover)
	result.add_theme_stylebox_override("pressed", pressed)
	result.add_theme_stylebox_override("focus", focus)
	var icon_id: StringName = ICONS.icon_id_for_text(text_value)
	if icon_id != &"":
		result.icon = ICONS.texture(icon_id)
		result.expand_icon = false
		result.add_theme_constant_override("icon_max_width", 24)
	result.accessibility_name = ICONS.accessibility_label(text_value)
	result.pressed.connect(func() -> void:
		AudioService.play_ui()
		action.call()
	)
	return result

static func progress_bar(value: float, color: Color = COLOR_GREEN, height: float = 8.0) -> ProgressBar:
	var result := ProgressBar.new()
	result.min_value = 0.0
	result.max_value = 1.0
	result.value = clampf(value, 0.0, 1.0)
	result.show_percentage = false
	result.custom_minimum_size = Vector2(80, height)
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var background := StyleBoxFlat.new()
	background.bg_color = Color("#17252b")
	background.set_corner_radius_all(roundi(height * 0.5))
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.set_corner_radius_all(roundi(height * 0.5))
	result.add_theme_stylebox_override("background", background)
	result.add_theme_stylebox_override("fill", fill)
	return result

static func section_title(title_text: String, subtitle_text: String = "") -> VBoxContainer:
	var copy := VBoxContainer.new()
	copy.add_theme_constant_override("separation", 0)
	copy.add_child(label(title_text, 24, COLOR_TEXT))
	if not subtitle_text.is_empty():
		copy.add_child(label(subtitle_text, 11, COLOR_GREEN))
	return copy

static func header(host: Control, compact: bool = false) -> HBoxContainer:
	var result := HBoxContainer.new()
	result.name = "MainMenuTopBar"
	result.custom_minimum_size.y = 68 if compact else 76
	result.add_theme_constant_override("separation", 10)
	var profile: Dictionary = SaveService.player_profile()
	var progression: Dictionary = ProgressionManager.snapshot()
	var portrait_value: Variant = host.call("_portrait", int(profile.get("avatar", 0)), Vector2(54, 54) if compact else Vector2(62, 62))
	var portrait := portrait_value as TextureRect
	if portrait != null:
		portrait.custom_minimum_size.x = portrait.custom_minimum_size.y
		result.add_child(portrait)
	var identity := VBoxContainer.new()
	identity.custom_minimum_size.x = 190 if compact else 245
	identity.add_theme_constant_override("separation", 1)
	result.add_child(identity)
	identity.add_child(label(String(profile.get("name", "Jogador")).to_upper(), 18 if compact else 21, COLOR_TEXT))
	var level: int = int(progression.get("level", 1))
	var xp_required: int = int(progression.get("xp_required", 0))
	var xp_current: int = int(progression.get("current_xp", 0))
	identity.add_child(label("Nível %d   •   %s / %s XP" % [level, format_number(xp_current), format_number(xp_required)], 10, COLOR_MUTED))
	identity.add_child(progress_bar(float(progression.get("progress_ratio", 0.0)), Color("#20c9f4"), 7))
	var rank_panel := panel(COLOR_GOLD)
	rank_panel.custom_minimum_size = Vector2(150 if compact else 190, 58)
	result.add_child(rank_panel)
	var rank_box := VBoxContainer.new()
	rank_box.alignment = BoxContainer.ALIGNMENT_CENTER
	rank_panel.add_child(rank_box)
	var rank_label := "SEM DIVISÃO"
	var rank_detail := "Inicie uma liga"
	if CareerManager.has_career():
		var summary: Dictionary = CareerManager.summary()
		rank_label = String(Dictionary(summary.get("division", {})).get("name", "Liga")).to_upper()
		rank_detail = "Ranking #%d" % int(Dictionary(summary.get("ranking", {})).get("position", 0))
	rank_box.add_child(label(rank_label, 13, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	rank_box.add_child(label(rank_detail, 10, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	var brand := VBoxContainer.new()
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brand.alignment = BoxContainer.ALIGNMENT_CENTER
	brand.add_child(label("MIDNIGHT RUNOUT", 18, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	brand.add_child(label("SINUCA COMPETITIVA", 9, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	result.add_child(brand)
	var coins := button("%s   +" % format_number(int(SaveService.data.get("coins", 0))), Callable(host, "show_coin_store"), false, 160)
	coins.name = "HeaderCurrencyButton"
	coins.icon = ICONS.texture(&"coins")
	coins.add_theme_color_override("font_color", COLOR_GOLD)
	coins.accessibility_name = "%s moedas. Abrir cofre de moedas" % format_number(int(SaveService.data.get("coins", 0)))
	coins.size_flags_horizontal = Control.SIZE_SHRINK_END
	result.add_child(coins)
	var currency_binding := LIVE_CURRENCY_BINDING.new()
	coins.add_child(currency_binding)
	currency_binding.configure(coins, "%s   +", true, "%s moedas. Abrir cofre de moedas")
	var settings := button("", Callable(host, "show_settings"), false, 58)
	settings.icon = ICONS.texture(&"settings")
	settings.accessibility_name = "Configurações"
	settings.size_flags_horizontal = Control.SIZE_SHRINK_END
	result.add_child(settings)
	return result

static func bottom_navigation(host: Control, active: StringName) -> GridContainer:
	var result := GridContainer.new()
	result.name = "MainMenuNavigation"
	result.columns = 7
	result.custom_minimum_size.y = 66
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result.add_theme_constant_override("h_separation", 7)
	var destinations: Array[Dictionary] = [
		{"id":&"home", "label":"INÍCIO", "action":Callable(host, "show_main_menu")},
		{"id":&"competition", "label":"COMPETIR", "action":Callable(host, "show_competition_hub")},
		{"id":&"missions", "label":"MISSÕES", "action":Callable(host, "show_missions")},
		{"id":&"inventory", "label":"INVENTÁRIO", "action":Callable(host, "show_inventory")},
		{"id":&"shop", "label":"LOJA", "action":Callable(host, "show_shop")},
		{"id":&"roulette", "label":"ROLETA", "action":Callable(host, "show_roulette")},
		{"id":&"profile", "label":"PERFIL", "action":Callable(host, "show_progression")},
	]
	for destination: Dictionary in destinations:
		var nav_button := button(String(destination.label), destination.action, StringName(destination.id) == active)
		if StringName(destination.id) == &"home" and active != &"home":
			nav_button.name = "FixedBackButton"
		nav_button.custom_minimum_size.y = 66
		MOBILE_UI.bind_font(nav_button, 11, SaveService.data.settings, COLOR_TEXT, COLOR_MUTED)
		result.add_child(nav_button)
	return result

static func tabs(_host: Control, entries: Array[Dictionary], active: StringName) -> GridContainer:
	var result := GridContainer.new()
	result.columns = entries.size()
	result.custom_minimum_size.y = 50
	result.add_theme_constant_override("h_separation", 6)
	for entry: Dictionary in entries:
		var tab := button(String(entry.label), entry.action, StringName(entry.id) == active)
		tab.custom_minimum_size.y = 50
		MOBILE_UI.bind_font(tab, 13, SaveService.data.settings, COLOR_TEXT, COLOR_MUTED)
		result.add_child(tab)
	return result

static func metric(title_text: String, value_text: String, icon_text: String = "") -> PanelContainer:
	var result := panel(COLOR_LINE)
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 2)
	result.add_child(box)
	var icon := TextureRect.new()
	icon.texture = ICONS.texture(_metric_icon_id(title_text, value_text, icon_text))
	icon.custom_minimum_size = Vector2(23, 23)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.modulate = COLOR_GOLD
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.accessibility_description = title_text
	box.add_child(icon)
	box.add_child(label(title_text, 10, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(label(value_text, 22, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	return result

static func _metric_icon_id(title_text: String, value_text: String, supplied_icon: String) -> StringName:
	var title := title_text.to_upper()
	if "MOEDA" in title:
		return &"coins"
	if "EXPERIÊNCIA" in title or " XP" in title:
		return &"sparkles"
	if "NÍVEL" in title:
		return &"graduation-cap"
	if "RANKING" in title or "PONTOS" in title or "APROVEITAMENTO" in title:
		return &"chart-no-axes-column-increasing"
	if "BOLA" in title:
		return &"circle-dot"
	if "PARTIDA" in title or "JOGO" in title:
		return &"calendar-days"
	if "VITÓRIA" in title or "VENCEU" in title:
		return &"check"
	if "DERROTA" in title or "PERDEU" in title:
		return &"x"
	if "TÍTULO" in title or "ETAPA" in title:
		return &"trophy"
	if "SEQUÊNCIA" in title:
		return &"history"
	if "DESAFIO" in title or "TENTATIVA" in title or "FÔLEGO" in title:
		return &"target"
	if title == "RESULTADO":
		if "VENCEU" in value_text or "VITÓRIA" in value_text:
			return &"check"
		if "PERDEU" in value_text or "DERROTA" in value_text:
			return &"x"
		return &"badge-info"
	var candidate := StringName(supplied_icon)
	if not supplied_icon.is_empty() and ResourceLoader.exists(ICONS.ICON_ROOT + supplied_icon + ".svg"):
		return candidate
	var title_icon := ICONS.icon_id_for_text(title_text)
	return title_icon if title_icon != &"" else &"badge-info"

static func format_number(value: int) -> String:
	var source := str(absi(value))
	var chunks: Array[String] = []
	while source.length() > 3:
		chunks.push_front(source.right(3))
		source = source.left(source.length() - 3)
	chunks.push_front(source)
	var rendered := ".".join(PackedStringArray(chunks))
	return "-%s" % rendered if value < 0 else rendered
