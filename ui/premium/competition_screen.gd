class_name PremiumCompetitionScreen
extends VBoxContainer

const SHELL := preload("res://ui/premium/premium_shell.gd")
const LEAGUE_SCREEN := preload("res://ui/premium/league_hub_screen.gd")
const MOBILE_UI := preload("res://ui/core/mobile_ui_policy.gd")
const TOUCH_SCROLL := preload("res://ui/touch_scroll_container.gd")

func build(host: Control, section: StringName = &"leagues") -> void:
	name = "PremiumCompetitionScreen"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	alignment = BoxContainer.ALIGNMENT_BEGIN
	add_theme_constant_override("separation", 7)
	var compact := MOBILE_UI.is_compact(host.get_viewport_rect().size)
	var header := SHELL.header(host, compact)
	if compact:
		header.custom_minimum_size.y = 52
		(header.get_child(0) as Control).custom_minimum_size = Vector2(40, 40)
		header.get_child(2).hide()
		header.get_child(3).hide()
		var identity := header.get_child(1) as Control
		identity.custom_minimum_size.x = 0
		identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		(header.get_child(4) as Control).custom_minimum_size.x = 112
	if compact:
		var back := SHELL.button("", Callable(host, "show_main_menu"), false, 52)
		back.name = "FixedBackButton"
		back.icon = SHELL.ICONS.texture(&"house")
		back.accessibility_name = "Voltar ao início"
		back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		header.add_child(back)
		header.move_child(back, 0)
	add_child(header)
	var tabs_data: Array[Dictionary] = [
		{"id":&"leagues", "label":"LIGAS", "action":Callable(host, "show_competition_hub").bind(&"leagues")},
		{"id":&"tournaments", "label":"TORNEIOS", "action":Callable(host, "show_competition_hub").bind(&"tournaments")},
		{"id":&"events", "label":"EVENTOS", "action":Callable(host, "show_competition_hub").bind(&"events")},
	]
	add_child(SHELL.tabs(host, tabs_data, section if section in [&"tournaments", &"events"] else &"leagues"))
	var content := HBoxContainer.new()
	content.name = "CompetitionContent"
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 10)
	add_child(content)
	match section:
		&"tournaments": _build_tournaments(host, content)
		&"events": _build_events(host, content)
		_: _build_league_section(host, content, section)
	if not compact:
		add_child(SHELL.bottom_navigation(host, &"competition"))
	MOBILE_UI.enforce_touch_targets(self)

func _build_league_section(host: Control, content: HBoxContainer, section: StringName) -> void:
	var league := LEAGUE_SCREEN.new()
	content.add_child(league)
	league.build(host, section)

func _build_tournaments(host: Control, content: HBoxContainer) -> void:
	var compact := MOBILE_UI.is_compact(host.get_viewport_rect().size)
	var scroll: ScrollContainer = TOUCH_SCROLL.new()
	scroll.name = "TournamentLandingScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(scroll)
	var body := VBoxContainer.new()
	body.name = "TournamentLandingContent"
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	scroll.add_child(body)
	_add_tournament_hero(body, compact)
	if TournamentManager.has_tournament():
		_add_active_tournament(body, host, compact)
	else:
		body.add_child(SHELL.button("ESCOLHER MODALIDADE", Callable(host, "show_tournament"), true))
		_add_tournament_modes(body, host, compact)

func _add_tournament_hero(parent: VBoxContainer, compact: bool) -> void:
	var active := TournamentManager.has_tournament()
	var complete := active and String(TournamentManager.state.get("status", "")) == "completed"
	var accent := SHELL.COLOR_GOLD if complete or not active else SHELL.COLOR_GREEN
	var hero := SHELL.panel(accent, true, 18)
	hero.name = "TournamentHero"
	hero.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(hero)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	hero.add_child(row)
	var crest := SHELL.panel(SHELL.COLOR_GOLD, true, 14)
	crest.custom_minimum_size = Vector2(70, 70) if compact else Vector2(88, 88)
	row.add_child(crest)
	var crest_icon := TextureRect.new()
	crest_icon.texture = SHELL.ICONS.texture(&"trophy")
	crest_icon.custom_minimum_size = Vector2(42, 42)
	crest_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	crest_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	crest_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	crest_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crest_icon.modulate = SHELL.COLOR_GOLD
	crest.add_child(crest_icon)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.alignment = BoxContainer.ALIGNMENT_CENTER
	copy.add_theme_constant_override("separation", 3)
	row.add_child(copy)
	var title := "TORNEIO CONCLUÍDO" if complete else ("SUA CAMPANHA" if active else "TAÇA MIDNIGHT RUNOUT")
	copy.add_child(SHELL.label(title, 21 if compact else 28, accent))
	var subtitle := "O CAMPEÃO FOI DEFINIDO" if complete else ("%s  •  %s" % [String(TournamentManager.state.get("mode_label", "TORNEIO")), TournamentManager.stage_label(String(TournamentManager.state.get("current_stage", TournamentManager.state.get("phase", "groups"))))] if active else "32 COMPETIDORES  •  UMA VAGA NO TOPO")
	copy.add_child(SHELL.label(subtitle, 10 if compact else 13, SHELL.COLOR_TEXT if complete or not active else accent))
	if active and not complete:
		var matches: Array = TournamentManager.state.get("matches", [])
		var finished_count := 0
		for match_value: Variant in matches:
			if String(Dictionary(match_value).get("status", "")) == TournamentManager.MATCH_FINISHED:
				finished_count += 1
		copy.add_child(SHELL.progress_bar(float(finished_count) / float(maxi(1, matches.size())), accent, 7))
	else:
		copy.add_child(SHELL.label("8 GRUPOS  •  16 CLASSIFICADOS  •  FINAL EM PARTIDA ÚNICA", 10 if compact else 12, SHELL.COLOR_MUTED))

func _add_active_tournament(parent: VBoxContainer, host: Control, compact: bool) -> void:
	var state: Dictionary = TournamentManager.state
	var completed := String(state.get("status", "")) == "completed"
	if compact:
		parent.add_child(SHELL.button("VER RESULTADO" if completed else "CONTINUAR TORNEIO", Callable(host, "show_tournament_hub"), true))
	var campaign := TournamentManager.player_campaign()
	var stats := HBoxContainer.new()
	stats.name = "TournamentCampaignStats"
	stats.add_theme_constant_override("separation", 8)
	parent.add_child(stats)
	stats.add_child(SHELL.metric("PARTIDAS", str(int(campaign.get("played", 0))), "◉"))
	stats.add_child(SHELL.metric("VITÓRIAS", str(int(campaign.get("wins", 0))), "✓"))
	stats.add_child(SHELL.metric("DERROTAS", str(int(campaign.get("losses", 0))), "×"))
	var fixture := TournamentManager.current_human_match()
	if not fixture.is_empty():
		var opponent := TournamentManager.opponent_for_match(fixture)
		var match_card := SHELL.panel(SHELL.COLOR_GREEN, true, 14)
		match_card.name = "TournamentNextMatch"
		match_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		parent.add_child(match_card)
		var match_box := VBoxContainer.new()
		match_box.add_theme_constant_override("separation", 7)
		match_card.add_child(match_box)
		match_box.add_child(SHELL.label("PRÓXIMA PARTIDA  •  %s" % TournamentManager.stage_label(String(fixture.get("stage", "groups"))), 12, SHELL.COLOR_GOLD))
		var versus := HBoxContainer.new()
		versus.add_theme_constant_override("separation", 12)
		match_box.add_child(versus)
		versus.add_child(host.call("_portrait", int(opponent.get("portrait", 0)), Vector2(54, 54)))
		var opponent_copy := VBoxContainer.new()
		opponent_copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		opponent_copy.alignment = BoxContainer.ALIGNMENT_CENTER
		versus.add_child(opponent_copy)
		opponent_copy.add_child(SHELL.label("VOCÊ  ×  %s" % String(opponent.get("name", "RIVAL")).to_upper(), 17 if compact else 21, SHELL.COLOR_TEXT))
		opponent_copy.add_child(SHELL.label("%s  •  IA %s" % [String(opponent.get("personality", "estratégica")).to_upper(), String(opponent.get("difficulty", "normal")).to_upper()], 10, SHELL.COLOR_MUTED))
		match_box.add_child(SHELL.button("JOGAR PRÓXIMA PARTIDA", Callable(host, "_start_tournament_match").bind(String(fixture.get("match_id", ""))), true))
	else:
		var champion := TournamentManager.participant(String(state.get("champion_id", "")))
		var finish_card := SHELL.panel(SHELL.COLOR_GOLD, true, 14)
		parent.add_child(finish_card)
		var finish_box := VBoxContainer.new()
		finish_box.alignment = BoxContainer.ALIGNMENT_CENTER
		finish_card.add_child(finish_box)
		finish_box.add_child(SHELL.label("CAMPEÃO  •  %s" % String(champion.get("name", "A definir")).to_upper(), 22, SHELL.COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
		finish_box.add_child(SHELL.label("%d vitórias  •  %d derrotas" % [int(campaign.get("wins", 0)), int(campaign.get("losses", 0))], 13, SHELL.COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	parent.add_child(actions)
	if not compact:
		actions.add_child(SHELL.button("VER RESULTADO" if completed else "CONTINUAR TORNEIO", Callable(host, "show_tournament_hub"), true))
	if not Array(state.get("bracket_rounds", [])).is_empty():
		actions.add_child(SHELL.button("VER CHAVE", Callable(host, "show_tournament_bracket"), false))

func _add_tournament_modes(parent: VBoxContainer, host: Control, compact: bool) -> void:
	var intro := SHELL.label("ESCOLHA O FORMATO. O SORTEIO, OS ADVERSÁRIOS E A CHAVE SÃO GERADOS PARA ESTA EDIÇÃO.", 12, SHELL.COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	parent.add_child(intro)
	var grid := GridContainer.new()
	grid.name = "TournamentModeCards"
	grid.columns = 1 if compact else 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	parent.add_child(grid)
	var modes: Array[Dictionary] = [
		{"id":&"eight_ball", "title":"8 BALL", "subtitle":"CLÁSSICO", "description":"Posicionamento, controle de grupo e finalização da bola 8.", "icon":&"circle-dot", "accent":SHELL.COLOR_GOLD},
		{"id":&"nine_ball", "title":"9 BALL", "subtitle":"PRECISÃO", "description":"Acertar a menor bola primeiro e fechar a sequência até a bola 9.", "icon":&"target", "accent":Color("#5fc7ff")},
		{"id":&"mode_61", "title":"61", "subtitle":"CORRIDA DE PONTOS", "description":"Cada bola vale seu número. Vence quem alcançar 61 pontos primeiro.", "icon":&"zap", "accent":Color("#c18aff")},
	]
	for mode_data: Dictionary in modes:
		var card := SHELL.panel(mode_data.accent, true, 14)
		card.name = "TournamentMode_%s" % String(mode_data.id)
		card.custom_minimum_size.y = 184 if compact else 230
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(card)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 6)
		card.add_child(box)
		var mode_icon := TextureRect.new()
		mode_icon.texture = SHELL.ICONS.texture(mode_data.icon)
		mode_icon.custom_minimum_size = Vector2(38, 38)
		mode_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		mode_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mode_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		mode_icon.modulate = mode_data.accent
		box.add_child(mode_icon)
		box.add_child(SHELL.label(String(mode_data.title), 24 if compact else 28, mode_data.accent, HORIZONTAL_ALIGNMENT_CENTER))
		box.add_child(SHELL.label(String(mode_data.subtitle), 10, SHELL.COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
		var description := SHELL.label(String(mode_data.description), 13, SHELL.COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		description.size_flags_vertical = Control.SIZE_EXPAND_FILL
		box.add_child(description)
	var structure := SHELL.panel(SHELL.COLOR_LINE, false, 12)
	structure.name = "TournamentStructureSummary"
	var structure_row := HBoxContainer.new()
	structure_row.alignment = BoxContainer.ALIGNMENT_CENTER
	structure_row.add_theme_constant_override("separation", 10)
	structure.add_child(structure_row)
	for step in ["GRUPOS", "OITAVAS", "QUARTAS", "SEMI", "FINAL"]:
		var step_copy := VBoxContainer.new()
		step_copy.add_theme_constant_override("separation", 2)
		structure_row.add_child(step_copy)
		step_copy.add_child(SHELL.label("●", 10, SHELL.COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
		step_copy.add_child(SHELL.label(step, 8, SHELL.COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	parent.add_child(structure)

func _build_events(host: Control, content: HBoxContainer) -> void:
	_add_action_card(content, "CIRCUITO INFINITO", "Rotas procedurais, riscos e recompensas permanentes.", "PARTICIPAR", Callable(host, "show_challenge_map"), SHELL.COLOR_GOLD)
	_add_action_card(content, "MISSÕES E CONQUISTAS", "Objetivos ativos alimentados pelas suas partidas reais.", "VER MISSÕES", Callable(host, "show_missions"), SHELL.COLOR_GREEN)
	_add_action_card(content, "ROLETA PREMIADA", "Giros diários e recompensas controladas pela economia do jogo.", "ABRIR ROLETA", Callable(host, "show_roulette"), Color("#b681ff"))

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
