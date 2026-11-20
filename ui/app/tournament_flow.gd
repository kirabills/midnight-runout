class_name TournamentFlow
extends RefCounted
## Ciclo de entrada e continuidade das partidas de torneio.

const TOUCH_SCROLL := preload("res://ui/touch_scroll_container.gd")
const PREMIUM_SHELL := preload("res://ui/premium/premium_shell.gd")
const COLOR_GOLD := Color("#e5b94f")
const COLOR_CYAN := Color("#19dc7b")
const COLOR_TEXT := Color("#f3f6f4")
const COLOR_MUTED := Color("#aab7b4")

var _app_root: Control

func _init(app_root: Control) -> void:
	_app_root = app_root

func start_match(match_id: String) -> void:
	var match_data := TournamentManager.match_by_id(match_id)
	if match_data.is_empty() or not TournamentManager.begin_human_match(match_id):
		return
	var opponent := TournamentManager.opponent_for_match(match_data)
	_app_root.set("current_npc", GameContent.npc(String(opponent.get("npc_id", opponent.get("id", "n00")))))
	_app_root.set("current_region", GameContent.region(String(opponent.get("region_id", "velvet"))))
	_app_root.set("current_mode", StringName(TournamentManager.state.mode))
	_app_root.set("story_match_active", false)
	_app_root.set("tournament_match_active", true)
	_app_root.set("_selected_difficulty_active", false)
	_app_root.call("show_match")

func continue_after_match() -> void:
	_app_root.call("_close_modal")
	_app_root.call("show_tournament_hub")

func start_new() -> void:
	TournamentManager.delete_tournament()
	_app_root.call("show_tournament_mode_selection")

func complete_match(player_won: bool, pocketed_count: int) -> Dictionary:
	var finished_match: Dictionary = TournamentManager.current_human_match().duplicate(true)
	if finished_match.is_empty():
		_app_root.set("tournament_match_active", false)
		return {}
	var human_score := 1 if player_won else 0
	var opponent_score := 0 if player_won else 1
	var game := _app_root.get("game") as PoolSimulation
	if _app_root.get("current_mode") == &"mode_61" and game != null:
		var point_result: Dictionary = game.get_point_race_result()
		var scores: Array = point_result.get("scores", [human_score, opponent_score])
		human_score = int(scores[0])
		opponent_score = int(scores[1])
	var xp_result: Dictionary = {}
	if not bool(_app_root.get("tournament_automated_test")):
		var progression_context: Dictionary = _app_root.call(
			"_match_progression_context",
			player_won,
			pocketed_count,
		)
		progression_context["activity_id"] = "tournament_match"
		progression_context["stage"] = String(finished_match.get("stage", "groups"))
		progression_context["champion"] = player_won and String(finished_match.get("stage", "")) == "final"
		SaveService.record_match(player_won, pocketed_count, 0, false, {
			"event_id":"tournament:%s" % String(finished_match.get("match_id", "")),
			"mode_id":"tournament_match",
			"mode_label":TournamentManager.stage_label(String(finished_match.get("stage", "groups"))),
			"opponent":String(_app_root.get("current_npc").get("name", "Adversário")),
			"player_score":human_score,
			"opponent_score":opponent_score,
		})
		xp_result = ProgressionManager.award_activity(
			"tournament_match",
			progression_context,
			"tournament:%s" % String(finished_match.get("match_id", "")),
			false,
		)
	TournamentManager.record_human_result(player_won, human_score, opponent_score)
	_app_root.set("tournament_match_active", false)
	return {
		"finished_match": finished_match,
		"human_score": human_score,
		"opponent_score": opponent_score,
		"xp_result": xp_result,
	}

func finish_match(player_won: bool, pocketed_count: int) -> void:
	var completion := complete_match(player_won, pocketed_count)
	if completion.is_empty():
		return
	var finished_match: Dictionary = completion.finished_match
	var human_score := int(completion.human_score)
	var opponent_score := int(completion.opponent_score)
	var continuation := "Você segue vivo na competição." if player_won else ("A classificação ainda depende das partidas restantes." if String(finished_match.stage) == "groups" else "Sua campanha terminou, mas o torneio continuou até definir o campeão.")
	_app_root.call("_show_premium_match_result", player_won, pocketed_count, 0, completion.xp_result, {
		"mode":TournamentManager.stage_label(String(finished_match.stage)),
		"note":continuation,
		"score":[human_score, opponent_score],
		"stats":[
			{"label":"BOLAS ENCAÇAPADAS", "value":str(pocketed_count), "icon":"circle-dot"},
			{"label":"RESULTADO", "value":"VENCEU" if player_won else "PERDEU", "icon":"check" if player_won else "x"},
			{"label":"ETAPA", "value":String(finished_match.stage).to_upper(), "icon":"trophy"},
		],
		"replay_label":"MENU PRINCIPAL", "replay_action":Callable(_app_root, "_return_to_menu"),
		"continue_label":"CONTINUAR TORNEIO", "continue_action":Callable(_app_root, "_continue_tournament_after_match"),
	})

func show_tournament() -> void:
	TournamentManager.recover_interrupted_match()
	if TournamentManager.has_tournament():
		show_tournament_resume()
	else:
		show_tournament_mode_selection()

func show_tournament_mode_selection() -> void:
	var root_box := _tournament_screen_root("NOVO TORNEIO", show_main_menu)
	var intro_panel := PREMIUM_SHELL.panel(PREMIUM_SHELL.COLOR_GOLD, true, 16)
	if _is_compact_layout():
		var intro_style := intro_panel.get_theme_stylebox("panel") as StyleBoxFlat
		if intro_style != null:
			intro_style.content_margin_top = 6.0
			intro_style.content_margin_bottom = 6.0
	root_box.add_child(intro_panel)
	var intro := VBoxContainer.new()
	intro.alignment = BoxContainer.ALIGNMENT_CENTER
	intro.add_theme_constant_override("separation", 5)
	intro_panel.add_child(intro)
	intro.add_child(PREMIUM_SHELL.label("A CORRIDA PELO TROFÉU", 22, PREMIUM_SHELL.COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	intro.add_child(PREMIUM_SHELL.label("32 PARTICIPANTES  •  8 GRUPOS  •  16 VAGAS NO MATA-MATA", 12, PREMIUM_SHELL.COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	if not _is_compact_layout():
		intro.add_child(PREMIUM_SHELL.label("Três partidas no grupo. Os dois primeiros avançam; cada eliminatória decide quem continua.", 12, PREMIUM_SHELL.COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	if CareerManager.has_career():
		var league_division: Dictionary = CareerSeasonManager.player_division(Dictionary(CareerManager.state.get("season", {})))
		root_box.add_child(PREMIUM_SHELL.label("FAIXA COMPETITIVA  •  %s" % CareerConfig.tournament_circuit(int(league_division.get("tier", 0))).to_upper(), 11, PREMIUM_SHELL.COLOR_GREEN, HORIZONTAL_ALIGNMENT_CENTER))
	var scroll: ScrollContainer = TOUCH_SCROLL.new()
	scroll.name = "TournamentModeSelectionScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus = true
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_child(scroll)
	var grid := GridContainer.new()
	grid.name = "TournamentModeSelectionCards"
	grid.columns = 1 if _is_compact_layout() else 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(grid)
	var modes: Array[Dictionary] = [
		{"id":&"eight_ball", "title":"8 BALL", "subtitle":"CLÁSSICO", "description":"Controle os grupos e organize suas bolas para encaçapar a bola 8 na caçapa chamada.", "icon":&"circle-dot", "accent":PREMIUM_SHELL.COLOR_GOLD},
		{"id":&"nine_ball", "title":"9 BALL", "subtitle":"PRECISÃO", "description":"Acerte primeiro a bola de menor número e conquiste a partida com a bola 9.", "icon":&"target", "accent":Color("#5fc7ff")},
		{"id":&"mode_61", "title":"61", "subtitle":"CORRIDA DE PONTOS", "description":"Cada bola encaçapada soma seu número. Alcance 61 pontos antes do adversário.", "icon":&"zap", "accent":Color("#c18aff")},
	]
	for mode_data: Dictionary in modes:
		var card := PREMIUM_SHELL.panel(mode_data.accent, true, 16)
		card.name = "TournamentMode_%s" % String(mode_data.id)
		card.custom_minimum_size.y = 175 if _is_compact_layout() else 250
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(card)
		var box := VBoxContainer.new()
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_theme_constant_override("separation", 5)
		card.add_child(box)
		var mode_icon := TextureRect.new()
		mode_icon.texture = PREMIUM_SHELL.ICONS.texture(mode_data.icon)
		mode_icon.custom_minimum_size = Vector2(36, 36)
		mode_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		mode_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mode_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		mode_icon.modulate = mode_data.accent
		if _is_compact_layout():
			var mode_header := HBoxContainer.new()
			mode_header.alignment = BoxContainer.ALIGNMENT_CENTER
			mode_header.add_theme_constant_override("separation", 8)
			box.add_child(mode_header)
			mode_header.add_child(mode_icon)
			var mode_heading := VBoxContainer.new()
			mode_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			mode_heading.alignment = BoxContainer.ALIGNMENT_CENTER
			mode_heading.add_theme_constant_override("separation", 0)
			mode_header.add_child(mode_heading)
			mode_heading.add_child(PREMIUM_SHELL.label(String(mode_data.title), 21, mode_data.accent, HORIZONTAL_ALIGNMENT_CENTER))
			mode_heading.add_child(PREMIUM_SHELL.label(String(mode_data.subtitle), 9, PREMIUM_SHELL.COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
		else:
			mode_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			box.add_child(mode_icon)
			box.add_child(PREMIUM_SHELL.label(String(mode_data.title), 28, mode_data.accent, HORIZONTAL_ALIGNMENT_CENTER))
			box.add_child(PREMIUM_SHELL.label(String(mode_data.subtitle), 10, PREMIUM_SHELL.COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
		var description := PREMIUM_SHELL.label(String(mode_data.description), 12, PREMIUM_SHELL.COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		description.size_flags_vertical = Control.SIZE_EXPAND_FILL
		box.add_child(description)
		box.add_child(PREMIUM_SHELL.button("CRIAR TORNEIO", Callable(self, "_create_tournament_from_ui").bind(StringName(mode_data.id)), true))

func _create_tournament_from_ui(game_mode: StringName) -> void:
	if TournamentManager.create_tournament(game_mode, 32):
		show_tournament_draw()

func show_tournament_resume() -> void:
	if not TournamentManager.has_tournament():
		show_tournament_mode_selection()
		return
	var root_box := _tournament_screen_root("TORNEIO", show_main_menu)
	var tournament_state: Dictionary = TournamentManager.state
	var completed := String(tournament_state.status) == "completed"
	var compact := _is_compact_layout()
	root_box.add_child(_label("TORNEIO CONCLUÍDO" if completed else "TORNEIO EM ANDAMENTO", 22 if compact else 31, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	root_box.add_child(_label("%s  •  %d PARTICIPANTES  •  %s" % [String(tournament_state.mode_label), tournament_state.participants.size(), TournamentManager.stage_label(String(tournament_state.get("current_stage", tournament_state.phase)))], 12 if compact else 15, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	var summary_panel := _panel()
	summary_panel.custom_minimum_size.y = 118 if compact else 180
	if not compact:
		summary_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_child(summary_panel)
	var summary_box := VBoxContainer.new()
	summary_box.alignment = BoxContainer.ALIGNMENT_CENTER
	summary_box.add_theme_constant_override("separation", 5 if compact else 14)
	summary_panel.add_child(summary_box)
	var campaign := TournamentManager.player_campaign()
	summary_box.add_child(_label("SUA CAMPANHA", 14 if compact else 18, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	summary_box.add_child(_label("%d partidas  •  %d vitórias  •  %d derrotas" % [int(campaign.played), int(campaign.wins), int(campaign.losses)], 16 if compact else 21, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	if not completed:
		var next_match := TournamentManager.current_human_match()
		if not next_match.is_empty():
			var opponent := TournamentManager.opponent_for_match(next_match)
			summary_box.add_child(_label("PRÓXIMO: VOCÊ × %s" % String(opponent.get("name", "RIVAL")).to_upper(), 13 if compact else 17, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	root_box.add_child(actions)
	actions.add_child(_tournament_action_button("CONTINUAR", "CONTINUAR TORNEIO", &"play", show_tournament_hub, true))
	if not tournament_state.bracket_rounds.is_empty():
		actions.add_child(_tournament_action_button("CHAVE" if compact else "VER CHAVE", "VER CHAVE", &"trophy", show_tournament_bracket, false))
	actions.add_child(_tournament_action_button("EXCLUIR" if compact else "EXCLUIR TORNEIO", "EXCLUIR TORNEIO", &"x", _confirm_delete_tournament, false))

func show_tournament_draw() -> void:
	if not TournamentManager.has_tournament():
		show_tournament_mode_selection()
		return
	var root_box := _tournament_screen_root("SORTEIO DOS GRUPOS", show_tournament_resume)
	var content_scroll: ScrollContainer = TOUCH_SCROLL.new()
	content_scroll.name = "TournamentDrawContentScroll"
	content_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	content_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_child(content_scroll)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 6)
	content_scroll.add_child(content)
	var compact := _is_compact_layout()
	content.add_child(_label("SORTEIO CONCLUÍDO", 20 if compact else 30, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var draw_description := _label("Os participantes foram distribuídos sem repetição. Todos jogam contra todos dentro do grupo.", 11 if compact else 14, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	draw_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	draw_description.custom_minimum_size.y = 28 if compact else 0
	content.add_child(draw_description)
	var scroll: ScrollContainer = TOUCH_SCROLL.new()
	scroll.name = "TournamentDrawGroupsScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.custom_minimum_size.y = 210 if compact else 0
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(scroll)
	var groups_row := HBoxContainer.new()
	groups_row.add_theme_constant_override("separation", 18)
	scroll.add_child(groups_row)
	var reveal_cards: Array[Control] = []
	var groups: Array = TournamentManager.state.groups
	for group_data: Dictionary in groups:
		var card := _panel()
		card.custom_minimum_size = Vector2(520 if not compact else 330, 380 if not compact else 228)
		card.modulate = Color(1, 1, 1, 0)
		groups_row.add_child(card)
		reveal_cards.append(card)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 6 if compact else 10)
		card.add_child(box)
		box.add_child(_label(String(group_data.name), 27, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
		var participant_ids: Array = group_data.participant_ids
		for participant_value: Variant in participant_ids:
			_add_tournament_identity(box, String(participant_value), COLOR_TEXT)
	root_box.add_child(_tournament_action_button("VER GRUPOS" if compact else "VER FASE DE GRUPOS", "VER FASE DE GRUPOS", &"chart-no-axes-column-increasing", show_tournament_groups, true))
	var reveal_tween := _app_root.create_tween()
	for card in reveal_cards:
		reveal_tween.tween_property(card, "modulate", Color.WHITE, 0.24)
		reveal_tween.tween_interval(0.07)

func show_tournament_hub() -> void:
	if not TournamentManager.has_tournament():
		show_tournament_mode_selection()
		return
	var tournament_state: Dictionary = TournamentManager.state
	if String(tournament_state.status) == "completed":
		if String(tournament_state.champion_id) == TournamentManager.HUMAN_ID:
			show_tournament_champion()
		else:
			show_tournament_eliminated()
	elif String(tournament_state.phase) == "groups":
		show_tournament_groups()
	else:
		show_tournament_bracket()

func show_tournament_groups() -> void:
	if not TournamentManager.has_tournament():
		show_tournament_mode_selection()
		return
	var root_box := _tournament_screen_root("FASE DE GRUPOS  •  %s" % String(TournamentManager.state.mode_label), show_tournament_resume)
	_add_tournament_next_match(root_box)
	var scroll: ScrollContainer = TOUCH_SCROLL.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_child(scroll)
	var groups_layout: BoxContainer = HBoxContainer.new()
	groups_layout.add_theme_constant_override("separation", 16)
	scroll.add_child(groups_layout)
	var groups: Array = TournamentManager.state.groups
	for group_data: Dictionary in groups:
		var card := _panel()
		card.custom_minimum_size = Vector2(0 if _is_compact_layout() else 570, 390)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		groups_layout.add_child(card)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 8)
		card.add_child(box)
		var group_heading := HBoxContainer.new()
		group_heading.alignment = BoxContainer.ALIGNMENT_CENTER
		group_heading.add_theme_constant_override("separation", 7)
		box.add_child(group_heading)
		group_heading.add_child(_icon_texture(&"chart-no-axes-column-increasing", COLOR_CYAN, 22))
		group_heading.add_child(_label(String(group_data.name), 24, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
		var table := GridContainer.new()
		table.columns = 7
		table.add_theme_constant_override("h_separation", 8)
		table.add_theme_constant_override("v_separation", 7)
		box.add_child(table)
		var standings_headers: Array[Dictionary] = [
			{"label":"POS", "icon":&"trophy"}, {"label":"JOGADOR", "icon":&"user-round"},
			{"label":"J", "icon":&"calendar-days"}, {"label":"V", "icon":&"check"},
			{"label":"D", "icon":&"x"}, {"label":"PTS", "icon":&"chart-no-axes-column-increasing"},
			{"label":"SITUAÇÃO", "icon":&"badge-info"},
		]
		for header: Dictionary in standings_headers:
			var header_box := VBoxContainer.new()
			header_box.alignment = BoxContainer.ALIGNMENT_CENTER
			header_box.add_theme_constant_override("separation", 1)
			table.add_child(header_box)
			header_box.add_child(_icon_texture(header.icon, COLOR_GOLD, 15))
			header_box.add_child(_label(String(header.label), 10, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
		var standings := TournamentManager.group_standings(String(group_data.id))
		for standing in standings:
			var finished := bool(standing.get("qualified", false)) or int(standing.played) >= 3
			var status_text := "CLASSIFICADO" if bool(standing.get("qualified", false)) else ("ELIMINADO" if finished else "EM DISPUTA")
			var row_color := COLOR_CYAN if status_text == "CLASSIFICADO" else (Color("#ff7b82") if status_text == "ELIMINADO" else COLOR_MUTED)
			table.add_child(_label(str(int(standing.position)), 13, row_color, HORIZONTAL_ALIGNMENT_CENTER))
			table.add_child(_label(String(standing.name), 13, COLOR_TEXT))
			table.add_child(_label(str(int(standing.played)), 13, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
			table.add_child(_label(str(int(standing.wins)), 13, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
			table.add_child(_label(str(int(standing.losses)), 13, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
			table.add_child(_label(str(int(standing.points)), 13, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
			var status_icon_id: StringName = &"check" if status_text == "CLASSIFICADO" else (&"x" if status_text == "ELIMINADO" else &"target")
			var status_icon := _icon_texture(status_icon_id, row_color, 18)
			status_icon.tooltip_text = status_text
			status_icon.accessibility_description = status_text
			table.add_child(status_icon)
		box.add_child(_label("Vitória = %d pontos  •  Desempate: vitórias, confronto direto e desempenho" % int(TournamentManager.state.win_points), 11, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))

func show_tournament_bracket() -> void:
	if not TournamentManager.has_tournament():
		show_tournament_mode_selection()
		return
	var root_box := _tournament_screen_root("CHAVE DO TORNEIO  •  %s" % String(TournamentManager.state.mode_label), show_tournament_hub if String(TournamentManager.state.status) == "completed" else show_tournament_resume)
	if String(TournamentManager.state.get("current_stage", "")) == "final" and String(TournamentManager.state.status) != "completed":
		var final_banner := _panel()
		root_box.add_child(final_banner)
		var final_box := VBoxContainer.new()
		final_box.add_theme_constant_override("separation", 4)
		final_banner.add_child(final_box)
		var final_heading := HBoxContainer.new()
		final_heading.alignment = BoxContainer.ALIGNMENT_CENTER
		final_heading.add_theme_constant_override("separation", 8)
		final_box.add_child(final_heading)
		final_heading.add_child(_icon_texture(&"trophy", COLOR_GOLD, 26))
		final_heading.add_child(_label("FINAL DO TORNEIO", 28, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
		final_box.add_child(_label("Uma partida decide o campeão de %s." % String(TournamentManager.state.mode_label), 14, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
		_animate_tournament_highlight.call_deferred(final_banner)
	_add_tournament_next_match(root_box)
	var scroll: ScrollContainer = TOUCH_SCROLL.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_child(scroll)
	var bracket := HBoxContainer.new()
	bracket.add_theme_constant_override("separation", 22)
	scroll.add_child(bracket)
	var rounds: Array = TournamentManager.state.bracket_rounds
	if rounds.is_empty():
		bracket.add_child(_label("A chave será formada quando a fase de grupos terminar.", 18, COLOR_MUTED))
	var visible_round_ids: Array[String] = []
	for round_data: Dictionary in rounds:
		visible_round_ids.append(String(round_data.id))
		var round_panel := _panel()
		round_panel.custom_minimum_size = Vector2(330, 0)
		bracket.add_child(round_panel)
		var round_box := VBoxContainer.new()
		round_box.add_theme_constant_override("separation", 13)
		round_panel.add_child(round_box)
		var round_heading := HBoxContainer.new()
		round_heading.alignment = BoxContainer.ALIGNMENT_CENTER
		round_heading.add_theme_constant_override("separation", 6)
		round_box.add_child(round_heading)
		round_heading.add_child(_icon_texture(&"trophy", COLOR_CYAN, 20))
		round_heading.add_child(_label(String(round_data.label), 21, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
		var match_ids: Array = round_data.match_ids
		for match_value: Variant in match_ids:
			var match_data := TournamentManager.match_by_id(String(match_value))
			var match_panel := _panel()
			match_panel.custom_minimum_size.y = 124
			round_box.add_child(match_panel)
			var match_box := VBoxContainer.new()
			match_box.add_theme_constant_override("separation", 4)
			match_panel.add_child(match_box)
			_add_tournament_bracket_row(match_box, String(match_data.player_a), match_data)
			_add_tournament_bracket_row(match_box, String(match_data.player_b), match_data)
			var match_status := "AGUARDANDO" if String(match_data.status) != TournamentManager.MATCH_FINISHED else "%d × %d" % [int(match_data.score_a), int(match_data.score_b)]
			var match_outcome := HBoxContainer.new()
			match_outcome.alignment = BoxContainer.ALIGNMENT_CENTER
			match_outcome.add_theme_constant_override("separation", 5)
			match_box.add_child(match_outcome)
			match_outcome.add_child(_icon_texture(&"check" if String(match_data.status) == TournamentManager.MATCH_FINISHED else &"history", COLOR_GOLD, 14))
			match_outcome.add_child(_label(match_status, 11, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var bracket_blueprint: Array[Dictionary] = [
		{"id":"round_of_16", "matches":8},
		{"id":"quarterfinal", "matches":4},
		{"id":"semifinal", "matches":2},
		{"id":"final", "matches":1},
	]
	for future_round in bracket_blueprint:
		if visible_round_ids.has(String(future_round.id)):
			continue
		var future_panel := _panel()
		future_panel.custom_minimum_size = Vector2(300, 0)
		bracket.add_child(future_panel)
		var future_box := VBoxContainer.new()
		future_box.add_theme_constant_override("separation", 13)
		future_panel.add_child(future_box)
		var future_heading := HBoxContainer.new()
		future_heading.alignment = BoxContainer.ALIGNMENT_CENTER
		future_heading.add_theme_constant_override("separation", 6)
		future_box.add_child(future_heading)
		future_heading.add_child(_icon_texture(&"lock", COLOR_MUTED, 17))
		future_heading.add_child(_label(TournamentManager.stage_label(String(future_round.id)), 20, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
		for _future_match_index in range(int(future_round.matches)):
			var future_match_panel := _panel()
			future_match_panel.custom_minimum_size.y = 88
			future_box.add_child(future_match_panel)
			var future_match_box := VBoxContainer.new()
			future_match_box.alignment = BoxContainer.ALIGNMENT_CENTER
			future_match_panel.add_child(future_match_box)
			future_match_box.add_child(_label("A DEFINIR", 13, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
			future_match_box.add_child(_label("Vencedores da fase anterior", 10, Color("#737389"), HORIZONTAL_ALIGNMENT_CENTER))
	if String(TournamentManager.state.status) == "completed":
		root_box.add_child(_button("VER RESULTADO", show_tournament_hub, true))

func show_tournament_eliminated() -> void:
	var root_box := _tournament_screen_root("RESULTADO DO TORNEIO", show_main_menu)
	var campaign := TournamentManager.player_campaign()
	var compact := _is_compact_layout()
	var content_scroll: ScrollContainer = TOUCH_SCROLL.new()
	content_scroll.name = "TournamentResultContentScroll"
	content_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	content_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_child(content_scroll)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 6)
	content_scroll.add_child(content)
	var elimination_heading := HBoxContainer.new()
	elimination_heading.alignment = BoxContainer.ALIGNMENT_CENTER
	elimination_heading.add_theme_constant_override("separation", 8)
	content.add_child(elimination_heading)
	elimination_heading.add_child(_icon_texture(&"x", Color("#ff7b82"), 24 if compact else 30))
	elimination_heading.add_child(_label("VOCÊ FOI ELIMINADO", 24 if compact else 35, Color("#ff7b82"), HORIZONTAL_ALIGNMENT_CENTER))
	var eliminated_stage := String(campaign.eliminated_stage)
	var detail := "%s  •  %s" % [String(TournamentManager.state.mode_label), TournamentManager.stage_label(eliminated_stage)]
	if eliminated_stage == "groups":
		detail += "  •  %dº NO GRUPO" % int(campaign.group_position)
	content.add_child(_label(detail, 12 if compact else 16, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	var champion := TournamentManager.participant(String(TournamentManager.state.champion_id))
	var champion_panel := _panel()
	content.add_child(champion_panel)
	var champion_box := VBoxContainer.new()
	champion_box.add_theme_constant_override("separation", 4 if compact else 8)
	champion_panel.add_child(champion_box)
	champion_box.add_child(_icon_texture(&"trophy", COLOR_GOLD, 22 if compact else 32))
	champion_box.add_child(_label("CAMPEÃO DO TORNEIO", 12 if compact else 15, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	_add_tournament_identity(champion_box, String(champion.get("id", "")), COLOR_GOLD)
	champion_box.add_child(_label("Sua campanha: %d partidas  •  %d vitórias  •  %d derrotas" % [int(campaign.played), int(campaign.wins), int(campaign.losses)], 12 if compact else 16, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	_add_tournament_campaign_results(content)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	root_box.add_child(actions)
	actions.add_child(_tournament_action_button("CHAVE" if compact else "VER CHAVE", "VER CHAVE", &"trophy", show_tournament_bracket, true))
	actions.add_child(_tournament_action_button("NOVO" if compact else "NOVO TORNEIO", "NOVO TORNEIO", &"trophy", _start_new_tournament, false))
	actions.add_child(_tournament_action_button("MENU" if compact else "MENU PRINCIPAL", "MENU PRINCIPAL", &"house", show_main_menu, false))

func show_tournament_champion() -> void:
	var root_box := _tournament_screen_root("CAMPEÃO", show_main_menu)
	var trophy_panel := _panel()
	var compact := _is_compact_layout()
	trophy_panel.custom_minimum_size.y = 168 if compact else 250
	root_box.add_child(trophy_panel)
	var trophy_box := VBoxContainer.new()
	trophy_box.alignment = BoxContainer.ALIGNMENT_CENTER
	trophy_box.add_theme_constant_override("separation", 5 if compact else 8)
	trophy_panel.add_child(trophy_box)
	trophy_box.add_child(_icon_texture(&"trophy-large", COLOR_GOLD, 46 if compact else 64))
	trophy_box.add_child(_label("CAMPEÃO DO TORNEIO", 26 if compact else 38, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	trophy_box.add_child(_label("VOCÊ  •  %s" % String(TournamentManager.state.mode_label), 17 if compact else 23, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	var campaign := TournamentManager.player_campaign()
	trophy_box.add_child(_label("%d partidas  •  %d vitórias  •  %d derrotas" % [int(campaign.played), int(campaign.wins), int(campaign.losses)], 13 if compact else 17, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	var defeated_names: Array[String] = []
	var defeated_ids: Array = campaign.opponents_defeated
	for opponent_value: Variant in defeated_ids:
		var opponent := TournamentManager.participant(String(opponent_value))
		defeated_names.append(String(opponent.get("name", opponent_value)))
	if not defeated_names.is_empty():
		var path_label := _label("TRAJETÓRIA  •  %s" % "  →  ".join(defeated_names), 14, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
		path_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		trophy_box.add_child(path_label)
	_animate_tournament_highlight.call_deferred(trophy_panel)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	root_box.add_child(actions)
	actions.add_child(_tournament_action_button("CHAVE" if compact else "VER CHAVE", "VER CHAVE", &"trophy", show_tournament_bracket, true))
	actions.add_child(_tournament_action_button("NOVO" if compact else "NOVO TORNEIO", "NOVO TORNEIO", &"trophy", _start_new_tournament, false))
	actions.add_child(_tournament_action_button("MENU" if compact else "MENU PRINCIPAL", "MENU PRINCIPAL", &"house", show_main_menu, false))

func _tournament_screen_root(title_text: String, back_action: Callable) -> VBoxContainer:
	_app_root.set("screen", &"tournament")
	_clear_screen()
	var root_box := VBoxContainer.new()
	root_box.add_theme_constant_override("separation", 7 if _is_compact_layout() else 13)
	(_app_root.get("safe_root") as Control).add_child(root_box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	root_box.add_child(top)
	var back_button := _button("‹  VOLTAR", back_action, false, 145)
	back_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	top.add_child(back_button)
	var compact := _is_compact_layout()
	var title_icon := _icon_texture(_screen_icon(title_text), COLOR_GOLD, 24 if compact else 28)
	title_icon.name = "TournamentScreenIcon"
	title_icon.accessibility_description = title_text
	top.add_child(title_icon)
	var compact_title := title_text
	if compact:
		compact_title = compact_title.replace("FASE DE GRUPOS", "GRUPOS").replace("CHAVE DO TORNEIO", "CHAVE").replace("RESULTADO DO TORNEIO", "RESULTADO")
	var heading := _label(compact_title, 18 if compact else 29, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	heading.tooltip_text = title_text
	top.add_child(heading)
	var currency := _currency_chip()
	currency.size_flags_horizontal = Control.SIZE_SHRINK_END
	top.add_child(currency)
	return root_box

func _screen_icon(title_text: String) -> StringName:
	var title := title_text.to_upper()
	if "SORTEIO" in title:
		return &"sparkles"
	if "GRUPO" in title:
		return &"chart-no-axes-column-increasing"
	if "CHAVE" in title or "CAMPEÃO" in title:
		return &"trophy"
	if "RESULTADO" in title:
		return &"badge-info"
	return &"trophy"

func _icon_texture(icon_id: StringName, tint: Color, icon_size: float) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = PREMIUM_SHELL.ICONS.texture(icon_id)
	icon.custom_minimum_size = Vector2(icon_size, icon_size)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.modulate = tint
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon

func _tournament_action_button(label_text: String, accessibility_text: String, icon_id: StringName, action: Callable, primary: bool) -> Button:
	var action_button := _button(label_text, action, primary)
	action_button.icon = PREMIUM_SHELL.ICONS.texture(icon_id)
	action_button.expand_icon = false
	action_button.add_theme_constant_override("icon_max_width", 20)
	action_button.accessibility_name = accessibility_text
	return action_button

func _add_tournament_next_match(parent: VBoxContainer) -> void:
	var match_data := TournamentManager.current_human_match()
	if match_data.is_empty():
		return
	var opponent := TournamentManager.opponent_for_match(match_data)
	var panel := _panel()
	panel.name = "TournamentNextMatch"
	parent.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	var match_heading := HBoxContainer.new()
	match_heading.alignment = BoxContainer.ALIGNMENT_CENTER
	match_heading.add_theme_constant_override("separation", 7)
	box.add_child(match_heading)
	match_heading.add_child(_icon_texture(&"target", COLOR_GOLD, 20))
	match_heading.add_child(_label("PRÓXIMA PARTIDA  •  %s" % TournamentManager.stage_label(String(match_data.stage)), 14, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var versus := HBoxContainer.new()
	versus.alignment = BoxContainer.ALIGNMENT_CENTER
	versus.add_theme_constant_override("separation", 16)
	box.add_child(versus)
	versus.add_child(_label("VOCÊ", 21, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	versus.add_child(_label("×", 24, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	versus.add_child(_label(String(opponent.get("name", "RIVAL")).to_upper(), 21, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_button("JOGAR", Callable(self, "_start_tournament_match").bind(String(match_data.match_id)), true))

func _add_tournament_identity(parent: VBoxContainer, participant_id: String, name_color: Color) -> void:
	var participant_data := TournamentManager.participant(participant_id)
	if participant_data.is_empty():
		return
	var row := HBoxContainer.new()
	var compact := _is_compact_layout()
	var portrait_size := 38.0 if compact else 54.0
	row.custom_minimum_size.y = 42 if compact else 62
	row.add_theme_constant_override("separation", 8 if compact else 12)
	parent.add_child(row)
	if bool(participant_data.get("is_human", false)):
		var player_icon := TextureRect.new()
		player_icon.texture = _app_root.get("ICON") as Texture2D
		player_icon.custom_minimum_size = Vector2(portrait_size, portrait_size)
		player_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		player_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(player_icon)
	else:
		row.add_child(_portrait(int(participant_data.get("portrait", 0)), Vector2(portrait_size, portrait_size)))
	var identity := VBoxContainer.new()
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(identity)
	identity.add_child(_label(String(participant_data.name), 14 if compact else 18, name_color))
	var subtitle := "JOGADOR HUMANO" if bool(participant_data.is_human) else "%s  •  IA %s" % [String(participant_data.personality).to_upper(), String(participant_data.difficulty).to_upper()]
	identity.add_child(_label(subtitle, 9 if compact else 11, COLOR_MUTED))

func _add_tournament_bracket_row(parent: VBoxContainer, participant_id: String, match_data: Dictionary) -> void:
	var participant_data := TournamentManager.participant(participant_id)
	var finished := String(match_data.status) == TournamentManager.MATCH_FINISHED
	var won := finished and String(match_data.winner_id) == participant_id
	var row_color := COLOR_GOLD if won else (Color("#737389") if finished else (COLOR_CYAN if participant_id == TournamentManager.HUMAN_ID else COLOR_TEXT))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	parent.add_child(row)
	if bool(participant_data.get("is_human", false)):
		var player_icon := TextureRect.new()
		player_icon.texture = _app_root.get("ICON") as Texture2D
		player_icon.custom_minimum_size = Vector2(32, 32)
		player_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		player_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(player_icon)
	else:
		row.add_child(_portrait(int(participant_data.get("portrait", 0)), Vector2(32, 32)))
	var name_label := _label(String(participant_data.get("name", "A DEFINIR")), 14, row_color)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	if won:
		row.add_child(_label("VENCEU", 10, COLOR_GOLD))

func _add_tournament_campaign_results(parent: VBoxContainer) -> void:
	var results := TournamentManager.human_matches().filter(func(match_data: Dictionary) -> bool: return String(match_data.status) == TournamentManager.MATCH_FINISHED)
	if results.is_empty():
		return
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 5)
	parent.add_child(list)
	var results_heading := HBoxContainer.new()
	results_heading.add_theme_constant_override("separation", 7)
	list.add_child(results_heading)
	results_heading.add_child(_icon_texture(&"history", COLOR_CYAN, 18))
	results_heading.add_child(_label("RESULTADOS DA CAMPANHA", 13, COLOR_CYAN))
	for match_data: Dictionary in results:
		var opponent := TournamentManager.opponent_for_match(match_data)
		var won := String(match_data.winner_id) == TournamentManager.HUMAN_ID
		var result_row := HBoxContainer.new()
		result_row.add_theme_constant_override("separation", 7)
		list.add_child(result_row)
		result_row.add_child(_icon_texture(&"check" if won else &"x", COLOR_GOLD if won else COLOR_MUTED, 16))
		var player_score := int(match_data.score_a) if String(match_data.player_a) == TournamentManager.HUMAN_ID else int(match_data.score_b)
		var opponent_score := int(match_data.score_b) if String(match_data.player_a) == TournamentManager.HUMAN_ID else int(match_data.score_a)
		var result_copy := _label("%s  •  %s  •  %d × %d  •  %s" % [TournamentManager.stage_label(String(match_data.stage)), String(opponent.get("name", "RIVAL")), player_score, opponent_score, "VITÓRIA" if won else "DERROTA"], 12, COLOR_GOLD if won else COLOR_MUTED, HORIZONTAL_ALIGNMENT_LEFT)
		result_copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		result_row.add_child(result_copy)

func _start_tournament_match(match_id: String) -> void:
	start_match(match_id)

func _finish_tournament_match(player_won: bool, pocketed_count: int) -> void:
	finish_match(player_won, pocketed_count)

func _continue_tournament_after_match() -> void:
	continue_after_match()

func _confirm_delete_tournament() -> void:
	var dialog := _modal_panel(Vector2(470, 290))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	dialog.add_child(box)
	box.add_child(_label("EXCLUIR TORNEIO?", 26, Color("#ff7b82"), HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_label("Todo o progresso desta competição será removido. Seu progresso geral permanece intacto.", 14, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_button("EXCLUIR", _delete_tournament_from_ui, false))
	box.add_child(_button("CANCELAR", _close_modal, true))

func _delete_tournament_from_ui() -> void:
	_close_modal()
	TournamentManager.delete_tournament()
	show_tournament_mode_selection()

func _start_new_tournament() -> void:
	start_new()

func _animate_tournament_highlight(control: Control) -> void:
	if not is_instance_valid(control):
		return
	control.modulate = Color(1, 1, 1, 0.35)
	var tween := _app_root.create_tween()
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(control, "modulate", Color.WHITE, 0.48)

func confirm_delete() -> void:
	_confirm_delete_tournament()

func delete_tournament() -> void:
	_delete_tournament_from_ui()

func animate_highlight(control: Control) -> void:
	_animate_tournament_highlight(control)

func show_main_menu() -> void:
	_app_root.call("show_main_menu")

func _clear_screen() -> void:
	_app_root.call("_clear_screen")

func _panel() -> PanelContainer:
	return _app_root.call("_panel") as PanelContainer

func _currency_chip() -> PanelContainer:
	return _app_root.call("_currency_chip") as PanelContainer

func _portrait(index: int, size: Vector2) -> TextureRect:
	return _app_root.call("_portrait", index, size) as TextureRect

func _is_compact_layout() -> bool:
	return bool(_app_root.call("_is_compact_layout"))

func _responsive_menu_columns() -> int:
	return int(_app_root.call("_responsive_menu_columns"))

func _modal_panel(size: Vector2) -> PanelContainer:
	return _app_root.call("_modal_panel", size) as PanelContainer

func _close_modal() -> void:
	_app_root.call("_close_modal")

func _label(
	text_value: String,
	font_size: int,
	color: Color,
	alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER,
) -> Label:
	return _app_root.call("_label", text_value, font_size, color, alignment) as Label

func _button(text_value: String, action: Callable, primary: bool, width: float = 0.0) -> Button:
	return _app_root.call("_button", text_value, action, primary, width) as Button
