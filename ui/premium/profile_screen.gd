class_name PremiumProfileScreen
extends VBoxContainer

const SHELL := preload("res://ui/premium/premium_shell.gd")
const MOBILE_UI := preload("res://ui/core/mobile_ui_policy.gd")
const TROPHY_ROOM := preload("res://ui/screens/trophy_room_screen.gd")

func build(host: Control) -> void:
	name = "PremiumProfileScreen"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	alignment = BoxContainer.ALIGNMENT_BEGIN
	add_theme_constant_override("separation", 7)
	add_child(SHELL.header(host, MOBILE_UI.is_compact(host.get_viewport_rect().size)))
	add_child(SHELL.section_title("PERFIL", "SUA JORNADA NAS MESAS"))
	var content := HBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 10)
	add_child(content)
	content.add_child(_identity_card(host))
	content.add_child(_statistics_card())
	content.add_child(_history_and_trophies(host))
	add_child(SHELL.bottom_navigation(host, &"profile"))
	MOBILE_UI.enforce_touch_targets(self)

func _identity_card(host: Control) -> PanelContainer:
	var card := SHELL.panel(SHELL.COLOR_GOLD, true)
	card.custom_minimum_size.x = 270
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	var profile: Dictionary = SaveService.player_profile()
	var portrait_value: Variant = host.call("_portrait", int(profile.get("avatar", 0)), Vector2(126, 126))
	var portrait := portrait_value as TextureRect
	if portrait != null:
		box.add_child(portrait)
	box.add_child(SHELL.label(String(profile.get("name", "Jogador")).to_upper(), 24, SHELL.COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	var progression: Dictionary = ProgressionManager.snapshot()
	box.add_child(SHELL.label("NÍVEL %d" % int(progression.get("level", 1)), 15, SHELL.COLOR_GREEN, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(SHELL.progress_bar(float(progression.get("progress_ratio", 0.0)), Color("#20c9f4"), 9))
	box.add_child(SHELL.label("%s / %s XP" % [SHELL.format_number(int(progression.get("current_xp", 0))), SHELL.format_number(int(progression.get("xp_required", 0)))], 11, SHELL.COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	if CareerManager.has_career():
		var summary: Dictionary = CareerManager.summary()
		box.add_child(SHELL.label(String(Dictionary(summary.get("division", {})).get("name", "Liga")).to_upper(), 17, SHELL.COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
		box.add_child(SHELL.label("RANKING #%d" % int(Dictionary(summary.get("ranking", {})).get("position", 0)), 12, SHELL.COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	else:
		box.add_child(SHELL.label("SEM DIVISÃO", 16, SHELL.COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(spacer)
	box.add_child(SHELL.button("EDITAR PERFIL", Callable(host, "show_profile_editor")))
	return card

func _statistics_card() -> PanelContainer:
	var card := SHELL.panel(SHELL.COLOR_GREEN, true)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	card.add_child(box)
	box.add_child(SHELL.label("ESTATÍSTICAS", 18, SHELL.COLOR_TEXT))
	var wins: int = int(SaveService.data.get("wins", 0))
	var losses: int = int(SaveService.data.get("losses", 0))
	var matches: int = wins + losses
	var win_rate: float = float(wins) / float(matches) * 100.0 if matches > 0 else 0.0
	var progression: Dictionary = ProgressionManager.snapshot()
	var grid := GridContainer.new()
	grid.name = "ProfileStatisticsGrid"
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 7)
	grid.add_theme_constant_override("v_separation", 7)
	box.add_child(grid)
	var metrics: Array[Dictionary] = [
		{"title":"PARTIDAS", "value":SHELL.format_number(matches), "icon":"⚔"},
		{"title":"VITÓRIAS", "value":SHELL.format_number(wins), "icon":"🏆"},
		{"title":"DERROTAS", "value":SHELL.format_number(losses), "icon":"×"},
		{"title":"APROVEITAMENTO", "value":"%.1f%%" % win_rate, "icon":"◔"},
		{"title":"SEQUÊNCIA ATUAL", "value":str(int(progression.get("win_streak", 0))), "icon":"◆"},
		{"title":"BOLAS ENCAÇAPADAS", "value":SHELL.format_number(int(SaveService.data.get("balls_pocketed", 0))), "icon":"●"},
		{"title":"TÍTULOS DE LIGA", "value":str(int(progression.get("league_titles", 0))), "icon":"♛"},
		{"title":"TÍTULOS DE TORNEIO", "value":str(int(progression.get("tournament_titles", 0))), "icon":"♜"},
		{"title":"DESAFIOS VENCIDOS", "value":str(int(SaveService.data.get("challenge_wins", 0))), "icon":"◎"},
	]
	for metric_data: Dictionary in metrics:
		grid.add_child(SHELL.metric(String(metric_data.title), String(metric_data.value), String(metric_data.icon)))
	return card

func _history_and_trophies(host: Control) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 330
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 9)
	var history := SHELL.panel()
	history.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(history)
	var history_box := VBoxContainer.new()
	history_box.add_theme_constant_override("separation", 5)
	history.add_child(history_box)
	history_box.add_child(SHELL.label("HISTÓRICO RECENTE", 16, SHELL.COLOR_TEXT))
	var recent: Array = ProgressionManager.snapshot().get("recent_xp", [])
	if recent.is_empty():
		history_box.add_child(SHELL.label("Suas próximas partidas aparecerão aqui.", 12, SHELL.COLOR_MUTED))
	else:
		for index in range(mini(4, recent.size())):
			var entry: Dictionary = recent[index]
			var row := HBoxContainer.new()
			row.add_child(SHELL.label(String(entry.get("source", "Atividade")), 11, SHELL.COLOR_TEXT))
			var spacer := Control.new()
			spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(spacer)
			row.add_child(SHELL.label("+%d XP" % int(entry.get("xp", 0)), 11, SHELL.COLOR_GREEN, HORIZONTAL_ALIGNMENT_RIGHT))
			history_box.add_child(row)
	var trophies := SHELL.panel(SHELL.COLOR_GOLD, true)
	trophies.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(trophies)
	var trophy_box := VBoxContainer.new()
	trophy_box.add_theme_constant_override("separation", 7)
	trophies.add_child(trophy_box)
	var summary: Dictionary = TROPHY_ROOM.collection_summary()
	trophy_box.add_child(SHELL.label("VITRINE DE CONQUISTAS", 16, SHELL.COLOR_GOLD))
	var icons := HBoxContainer.new()
	icons.alignment = BoxContainer.ALIGNMENT_CENTER
	icons.add_theme_constant_override("separation", 16)
	trophy_box.add_child(icons)
	for icon_text in ["🏆", "♛", "◆", "◎"]:
		icons.add_child(SHELL.label(icon_text, 27, SHELL.COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	trophy_box.add_child(SHELL.label("%d DE %d CONQUISTADOS" % [int(summary.get("unlocked", 0)), int(summary.get("total", 0))], 12, SHELL.COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	var trophy_button := SHELL.button("VER TROFÉUS E MEDALHAS", Callable(host, "show_trophy_room"), true)
	trophy_button.name = "TrophyRoomButton"
	trophy_box.add_child(trophy_button)
	return column
