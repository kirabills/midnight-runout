class_name PremiumHomeScreen
extends VBoxContainer

const SHELL := preload("res://ui/premium/premium_shell.gd")
const MOBILE_UI := preload("res://ui/core/mobile_ui_policy.gd")

func build(host: Control) -> void:
	name = "PremiumHomeScreen"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	alignment = BoxContainer.ALIGNMENT_BEGIN
	var compact := MOBILE_UI.is_compact(host.get_viewport_rect().size)
	(get_node("HeaderSlot") as Control).add_child(SHELL.header(host, compact))
	var content := get_node("Content") as HBoxContainer
	if host.get_viewport_rect().size.x >= 1040.0:
		content.add_child(_competition_card(host))
	content.add_child(_play_column(host, compact))
	if host.get_viewport_rect().size.x >= 1040.0:
		content.add_child(_event_card(host))
	(get_node("BottomNavigationSlot") as Control).add_child(SHELL.bottom_navigation(host, &"home"))
	MOBILE_UI.enforce_touch_targets(self)

func _competition_card(host: Control) -> PanelContainer:
	var card := SHELL.panel(SHELL.COLOR_GOLD, true)
	card.name = "CurrentCompetitionCard"
	card.custom_minimum_size.x = 245
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	card.add_child(box)
	box.add_child(SHELL.label("🏆  COMPETIÇÃO ATUAL", 15, SHELL.COLOR_GOLD))
	if not CareerManager.has_career():
		box.add_child(SHELL.label("LIGA INDIVIDUAL", 22, SHELL.COLOR_TEXT))
		var empty_copy := SHELL.label("Comece sua temporada e dispute posição contra adversários controlados pelo jogo.", 12, SHELL.COLOR_MUTED)
		empty_copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_copy.size_flags_vertical = Control.SIZE_EXPAND_FILL
		box.add_child(empty_copy)
		box.add_child(SHELL.button("INICIAR LIGA", Callable(host, "show_competition_hub"), true))
		return card
	var summary: Dictionary = CareerManager.summary()
	var standing: Dictionary = summary.get("standing", {})
	var season: Dictionary = summary.get("season", {})
	box.add_child(SHELL.label(String(Dictionary(summary.get("division", {})).get("name", "Liga")).to_upper(), 22, SHELL.COLOR_TEXT))
	box.add_child(SHELL.label("Temporada %d  •  Rodada %d/%d" % [int(season.get("number", 1)), int(season.get("current_round", 1)), CareerSeasonManager.league_round_count()], 11, SHELL.COLOR_MUTED))
	box.add_child(SHELL.label("%dº COLOCADO" % int(standing.get("position", 0)), 24, SHELL.COLOR_GREEN))
	box.add_child(SHELL.label("%d pts  •  %dV  %dD" % [int(standing.get("points", 0)), int(standing.get("wins", 0)), int(standing.get("losses", 0))], 13, SHELL.COLOR_TEXT))
	var next_match: Dictionary = summary.get("match", {})
	if not next_match.is_empty():
		box.add_child(SHELL.label("PRÓXIMA RODADA", 10, SHELL.COLOR_MUTED))
		box.add_child(SHELL.label("vs. %s" % String(next_match.get("opponent_name", "Adversário")), 16, SHELL.COLOR_TEXT))
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(spacer)
	box.add_child(SHELL.button("VER CLASSIFICAÇÃO", Callable(host, "show_competition_hub"), false))
	return card

func _play_column(host: Control, compact: bool) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.name = "HomePlayColumn"
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 9)
	var region_value: Variant = host.get("current_region")
	var region: Dictionary = region_value if region_value is Dictionary else {}
	var play := SHELL.button("JOGAR", Callable(host, "show_play_mode_selection"), true)
	play.name = "MainPlayButton"
	play.custom_minimum_size.y = 112 if compact else 132
	MOBILE_UI.bind_font(play, 36 if compact else 42, SaveService.data.settings, SHELL.COLOR_TEXT, SHELL.COLOR_MUTED)
	play.icon = preload("res://assets/ui/icons/play.svg")
	play.add_theme_constant_override("icon_max_width", 52)
	column.add_child(play)
	var story := SHELL.button("HISTÓRIA PRINCIPAL  •  A ÚLTIMA TACADA", Callable(host, "show_story_entry"), false)
	story.name = "MainStoryButton"
	story.custom_minimum_size.y = 58
	story.icon = preload("res://assets/ui/icons/book-open.svg")
	story.add_theme_constant_override("icon_max_width", 26)
	column.add_child(story)
	var grid := GridContainer.new()
	grid.name = "MainMenuGrid"
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 9)
	grid.add_theme_constant_override("v_separation", 9)
	column.add_child(grid)
	var actions: Array[Dictionary] = [
		{"label":"1x1 ONLINE\nMatchmaking e salas", "action":Callable(host, "show_lan_lobby")},
		{"label":"TORNEIOS\nGrupos, mata-mata e final", "action":Callable(host, "show_tournament")},
		{"label":"TREINO\nMira, força, efeito e controle", "action":Callable(host, "_start_region_match").bind(region, true)},
		{"label":"MODOS ESPECIAIS\nOito regras competitivas", "action":Callable(host, "show_modes")},
	]
	for action_data: Dictionary in actions:
		var action_button := SHELL.button(String(action_data.label), action_data.action)
		action_button.custom_minimum_size.y = 76
		action_button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		grid.add_child(action_button)
	return column

func _event_card(host: Control) -> PanelContainer:
	var definitions := EventManager.get_active_events()
	if definitions.is_empty():
		definitions = EventManager.get_all_events()
	var definition: EventDefinition = definitions[0] if not definitions.is_empty() else null
	var accent := Color(String(definition.theme.get("accent", "#c23842"))) if definition != null else Color("#c23842")
	var card := SHELL.panel(accent, true)
	card.name = "FeaturedEventCard"
	card.custom_minimum_size.x = 245
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	box.add_child(SHELL.label("EVENTO EM DESTAQUE", 15, accent, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(SHELL.label(definition.name.to_upper() if definition != null else "NENHUM EVENTO", 22, SHELL.COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	var description := String(definition.description) if definition != null else "Novos eventos aparecerão aqui."
	var description_label := SHELL.label(description, 12, SHELL.COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(description_label)
	if definition != null:
		var state := EventManager.state_for(definition.event_id)
		var progress: Dictionary = EventManager.get_event_progress(definition.event_id)
		var values: Dictionary = progress.get("challenge_progress", {})
		var completed := 0
		for challenge: EventChallenge in definition.challenges:
			completed += 1 if int(values.get(challenge.challenge_id, 0)) >= challenge.target else 0
		var status := "ATIVO" if state == EventManager.STATE_ACTIVE else ("EM BREVE" if state == EventManager.STATE_UPCOMING else "ENCERRADO")
		box.add_child(SHELL.metric(status, "%d/%d DESAFIOS" % [completed, definition.challenges.size()], String(definition.theme.get("symbol", "✦"))))
	var rewards := SHELL.label("MOEDAS  •  CAIXAS  •  TACOS", 11, SHELL.COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	rewards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(rewards)
	var event_button := SHELL.button("VER EVENTO", Callable(host, "show_events"), definition != null, 0.0, true)
	event_button.disabled = definition == null
	box.add_child(event_button)
	return card
