class_name PremiumCompetitionScreen
extends VBoxContainer

const SHELL := preload("res://ui/premium/premium_shell.gd")
const MOBILE_UI := preload("res://ui/core/mobile_ui_policy.gd")

func build(host: Control, section: StringName = &"leagues") -> void:
	name = "PremiumCompetitionScreen"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	alignment = BoxContainer.ALIGNMENT_BEGIN
	add_theme_constant_override("separation", 7)
	add_child(SHELL.header(host, MOBILE_UI.is_compact(host.get_viewport_rect().size)))
	var tabs_data: Array[Dictionary] = [
		{"id":&"leagues", "label":"LIGAS", "action":Callable(host, "show_competition_hub").bind(&"leagues")},
		{"id":&"tournaments", "label":"TORNEIOS", "action":Callable(host, "show_competition_hub").bind(&"tournaments")},
		{"id":&"events", "label":"EVENTOS", "action":Callable(host, "show_competition_hub").bind(&"events")},
		{"id":&"ranking", "label":"RANKING", "action":Callable(host, "show_competition_hub").bind(&"ranking")},
		{"id":&"calendar", "label":"CALENDÁRIO", "action":Callable(host, "show_competition_hub").bind(&"calendar")},
	]
	add_child(SHELL.tabs(host, tabs_data, section))
	var content := HBoxContainer.new()
	content.name = "CompetitionContent"
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 10)
	add_child(content)
	match section:
		&"tournaments": _build_tournaments(host, content)
		&"events": _build_events(host, content)
		&"ranking": _build_ranking(host, content)
		&"calendar": _build_calendar(host, content)
		_: _build_leagues(host, content)
	add_child(SHELL.bottom_navigation(host, &"competition"))
	MOBILE_UI.enforce_touch_targets(self)

func _build_leagues(host: Control, content: HBoxContainer) -> void:
	if not CareerManager.has_career():
		var welcome := SHELL.panel(SHELL.COLOR_GOLD, true)
		welcome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		welcome.size_flags_vertical = Control.SIZE_EXPAND_FILL
		content.add_child(welcome)
		var box := VBoxContainer.new()
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_theme_constant_override("separation", 13)
		welcome.add_child(box)
		box.add_child(SHELL.label("🏆", 48, SHELL.COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
		box.add_child(SHELL.label("SUA LIGA COMEÇA AQUI", 30, SHELL.COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
		var copy := SHELL.label("Dispute uma temporada individual contra jogadores controlados pelo jogo. Cada rodada simula os demais confrontos e atualiza classificação, promoção e rebaixamento.", 14, SHELL.COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
		copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(copy)
		box.add_child(SHELL.button("INICIAR NA LIGA", Callable(host, "_create_default_career"), true, 280))
		return
	var summary: Dictionary = CareerManager.summary()
	var season: Dictionary = summary.get("season", {})
	var division: Dictionary = summary.get("division", {})
	var standings: Array[Dictionary] = CareerSeasonManager.standings(season)
	var table_panel := SHELL.panel(SHELL.COLOR_GOLD, true)
	table_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	table_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(table_panel)
	var table_box := VBoxContainer.new()
	table_box.add_theme_constant_override("separation", 3)
	table_panel.add_child(table_box)
	table_box.add_child(SHELL.label(String(division.get("name", "Liga")).to_upper(), 21, SHELL.COLOR_TEXT))
	table_box.add_child(SHELL.label("TEMPORADA %d  •  RODADA %d/%d" % [int(season.get("number", 1)), int(season.get("current_round", 1)), CareerSeasonManager.league_round_count()], 10, SHELL.COLOR_MUTED))
	table_box.add_child(_table_header())
	for index in range(mini(8, standings.size())):
		table_box.add_child(_standing_row(standings[index]))
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 315
	side.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 9)
	content.add_child(side)
	var next_card := SHELL.panel(SHELL.COLOR_GREEN, true)
	next_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(next_card)
	var next_box := VBoxContainer.new()
	next_box.alignment = BoxContainer.ALIGNMENT_CENTER
	next_box.add_theme_constant_override("separation", 7)
	next_card.add_child(next_box)
	next_box.add_child(SHELL.label("PRÓXIMA RODADA", 13, SHELL.COLOR_GREEN, HORIZONTAL_ALIGNMENT_CENTER))
	var next_match: Dictionary = summary.get("match", {})
	if next_match.is_empty():
		next_box.add_child(SHELL.label("TEMPORADA CONCLUÍDA", 22, SHELL.COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
		next_box.add_child(SHELL.button("VER RESULTADO", Callable(host, "show_career_hub"), true))
	else:
		next_box.add_child(SHELL.label("VOCÊ", 17, SHELL.COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
		next_box.add_child(SHELL.label("×", 20, SHELL.COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
		next_box.add_child(SHELL.label(String(next_match.get("opponent_name", "Adversário")).to_upper(), 20, SHELL.COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
		next_box.add_child(SHELL.label("%s  •  %s" % [String(next_match.get("stage", "Rodada")), String(next_match.get("venue", "CASA"))], 11, SHELL.COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
		next_box.add_child(SHELL.button("VER CONFRONTO", Callable(host, "show_career_pre_match"), true))
	var legend := SHELL.panel()
	side.add_child(legend)
	var legend_box := VBoxContainer.new()
	legend.add_child(legend_box)
	legend_box.add_child(SHELL.label("●  CLASSIFICAÇÃO", 11, SHELL.COLOR_GREEN))
	legend_box.add_child(SHELL.label("●  PLAYOFFS", 11, SHELL.COLOR_GOLD))
	legend_box.add_child(SHELL.label("●  REBAIXAMENTO", 11, SHELL.COLOR_DANGER))

func _table_header() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 30
	row.add_child(_cell("POS.", 48, SHELL.COLOR_MUTED))
	var player := _cell("JOGADOR", 0, SHELL.COLOR_MUTED)
	player.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(player)
	for title_text in ["PTS", "J", "V", "D", "SALDO"]:
		row.add_child(_cell(title_text, 58, SHELL.COLOR_MUTED))
	return row

func _standing_row(data: Dictionary) -> PanelContainer:
	var zone := String(data.get("zone", "neutral"))
	var accent := SHELL.COLOR_GREEN if zone == "promotion" else (SHELL.COLOR_GOLD if zone == "playoff" else (SHELL.COLOR_DANGER if zone == "relegation" else SHELL.COLOR_LINE))
	var row_panel := SHELL.panel(accent, bool(data.get("player", false)), 7)
	row_panel.custom_minimum_size.y = 37
	var row := HBoxContainer.new()
	row_panel.add_child(row)
	row.add_child(_cell(str(int(data.get("position", 0))), 48, accent))
	var player_name := _cell(("★  " if bool(data.get("player", false)) else "") + String(data.get("name", "Jogador")), 0, SHELL.COLOR_TEXT)
	player_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(player_name)
	for value: int in [int(data.get("points", 0)), int(data.get("played", 0)), int(data.get("wins", 0)), int(data.get("losses", 0)), int(data.get("frame_difference", 0))]:
		row.add_child(_cell(("+" if value > 0 else "") + str(value), 58, SHELL.COLOR_TEXT))
	return row_panel

func _cell(text_value: String, width: float, color: Color) -> Label:
	var result := SHELL.label(text_value, 11, color, HORIZONTAL_ALIGNMENT_CENTER)
	result.custom_minimum_size.x = width
	return result

func _build_tournaments(host: Control, content: HBoxContainer) -> void:
	var hero := SHELL.panel(SHELL.COLOR_GOLD, true)
	hero.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(hero)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 11)
	hero.add_child(box)
	box.add_child(SHELL.label("TORNEIOS PROFISSIONAIS", 28, SHELL.COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	if TournamentManager.has_tournament():
		var state: Dictionary = TournamentManager.state
		box.add_child(SHELL.label(String(state.get("mode_label", "Torneio")).to_upper(), 22, SHELL.COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
		box.add_child(SHELL.label("ETAPA ATUAL  •  %s" % TournamentManager.stage_label(String(state.get("current_stage", state.get("phase", "groups")))), 13, SHELL.COLOR_GREEN, HORIZONTAL_ALIGNMENT_CENTER))
		box.add_child(SHELL.button("CONTINUAR TORNEIO", Callable(host, "show_tournament_hub"), true, 300))
	else:
		box.add_child(SHELL.label("Escolha a regra, acompanhe o chaveamento e avance da fase de grupos até a final.", 14, SHELL.COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
		box.add_child(SHELL.button("ESCOLHER TORNEIO", Callable(host, "show_tournament"), true, 300))
	_add_competition_features(content, ["32 participantes", "Fase de grupos", "Mata-mata", "Premiação por progresso"])

func _build_events(host: Control, content: HBoxContainer) -> void:
	_add_action_card(content, "CIRCUITO INFINITO", "Rotas procedurais, riscos e recompensas permanentes.", "PARTICIPAR", Callable(host, "show_challenge_map"), SHELL.COLOR_GOLD)
	_add_action_card(content, "MISSÕES E CONQUISTAS", "Objetivos ativos alimentados pelas suas partidas reais.", "VER MISSÕES", Callable(host, "show_missions"), SHELL.COLOR_GREEN)
	_add_action_card(content, "ROLETA PREMIADA", "Giros diários e recompensas controladas pela economia do jogo.", "ABRIR ROLETA", Callable(host, "show_roulette"), Color("#b681ff"))

func _build_ranking(host: Control, content: HBoxContainer) -> void:
	if not CareerManager.has_career():
		_build_leagues(host, content)
		return
	var panel_value := SHELL.panel(SHELL.COLOR_GOLD, true)
	panel_value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel_value.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(panel_value)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel_value.add_child(box)
	var ranking: Dictionary = CareerManager.state.get("ranking", {})
	box.add_child(SHELL.label("RANKING INDIVIDUAL  •  SUA POSIÇÃO #%d  •  %d PONTOS" % [int(ranking.get("position", 0)), int(ranking.get("points", 0))], 18, SHELL.COLOR_GOLD))
	var season: Dictionary = CareerManager.state.get("season", {})
	var rows: Array[Dictionary] = CareerRankingManager.ranking_scope(season)
	for index in range(mini(9, rows.size())):
		var competitor: Dictionary = rows[index]
		var is_player := String(competitor.get("id", "")) == CareerSeasonManager.PLAYER_ID
		var row := SHELL.panel(SHELL.COLOR_GREEN if is_player else SHELL.COLOR_LINE, is_player, 7)
		row.custom_minimum_size.y = 38
		var row_box := HBoxContainer.new()
		row.add_child(row_box)
		row_box.add_child(_cell("#%d" % int(competitor.get("ranking_position", index + 1)), 60, SHELL.COLOR_GOLD if is_player else SHELL.COLOR_MUTED))
		var name_label := _cell(String(competitor.get("name", "Jogador")), 0, SHELL.COLOR_TEXT)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		row_box.add_child(name_label)
		row_box.add_child(_cell("%d PTS" % int(competitor.get("ranking_points", 0)), 100, SHELL.COLOR_TEXT))
		row_box.add_child(_cell("%dV / %dD" % [int(competitor.get("wins", 0)), int(competitor.get("losses", 0))], 100, SHELL.COLOR_MUTED))
		box.add_child(row)

func _build_calendar(host: Control, content: HBoxContainer) -> void:
	if not CareerManager.has_career():
		_build_leagues(host, content)
		return
	var summary: Dictionary = CareerManager.summary()
	var season: Dictionary = summary.get("season", {})
	var current_round: int = int(season.get("current_round", 1))
	var calendar_panel := SHELL.panel(SHELL.COLOR_GREEN, true)
	calendar_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	calendar_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(calendar_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	calendar_panel.add_child(box)
	box.add_child(SHELL.label("CALENDÁRIO DA TEMPORADA", 23, SHELL.COLOR_TEXT))
	for round_index in range(1, CareerSeasonManager.league_round_count() + 1):
		var state_text := "CONCLUÍDA" if round_index < current_round else ("PRÓXIMA" if round_index == current_round else "AGENDADA")
		var color := SHELL.COLOR_GREEN if round_index < current_round else (SHELL.COLOR_GOLD if round_index == current_round else SHELL.COLOR_MUTED)
		var row := SHELL.panel(color, round_index == current_round, 7)
		row.custom_minimum_size.y = 36
		var row_box := HBoxContainer.new()
		row.add_child(row_box)
		row_box.add_child(SHELL.label("RODADA %02d" % round_index, 12, SHELL.COLOR_TEXT))
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_box.add_child(spacer)
		row_box.add_child(SHELL.label(state_text, 11, color, HORIZONTAL_ALIGNMENT_RIGHT))
		box.add_child(row)
		if round_index >= current_round + 6:
			break
	var next_match: Dictionary = summary.get("match", {})
	if not next_match.is_empty():
		_add_action_card(content, "PRÓXIMA PARTIDA", "Você × %s\n%s  •  %s" % [String(next_match.get("opponent_name", "Adversário")), String(next_match.get("stage", "Rodada")), String(next_match.get("venue", "CASA"))], "VER CONFRONTO", Callable(host, "show_career_pre_match"), SHELL.COLOR_GOLD)

func _add_action_card(parent: HBoxContainer, title_text: String, body_text: String, action_text: String, action: Callable, accent: Color) -> void:
	var card := SHELL.panel(accent, true)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(card)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 10)
	card.add_child(box)
	box.add_child(SHELL.label(title_text, 21, accent, HORIZONTAL_ALIGNMENT_CENTER))
	var body := SHELL.label(body_text, 13, SHELL.COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(body)
	box.add_child(SHELL.button(action_text, action, true))

func _add_competition_features(parent: HBoxContainer, entries: Array[String]) -> void:
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 330
	side.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 8)
	parent.add_child(side)
	for entry: String in entries:
		var feature := SHELL.panel()
		feature.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var feature_label := SHELL.label("✓  %s" % entry, 14, SHELL.COLOR_TEXT)
		feature.add_child(feature_label)
		side.add_child(feature)
