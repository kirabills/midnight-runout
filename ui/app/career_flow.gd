class_name CareerFlow
extends RefCounted
## Ciclo de partida da liga offline.

const TOUCH_SCROLL := preload("res://ui/touch_scroll_container.gd")
const MOBILE_UI_POLICY := preload("res://ui/core/mobile_ui_policy.gd")
const COLOR_GOLD := Color("#e5b94f")
const COLOR_CYAN := Color("#19dc7b")
const COLOR_TEXT := Color("#f3f6f4")
const COLOR_MUTED := Color("#aab7b4")

var _app_root: Control

func _init(app_root: Control) -> void:
	_app_root = app_root

func start_match() -> void:
	var context: Dictionary = CareerManager.prepare_match()
	if context.is_empty():
		return
	var opponent: Dictionary = context.get("opponent", {})
	_app_root.set("current_npc", {
		"id": String(opponent.get("id", "league_opponent")),
		"name": String(opponent.get("name", "Adversário")),
		"portrait": int(opponent.get("portrait", 0)),
		"difficulty": _app_root.call("_career_difficulty_for_overall", int(opponent.get("overall", 55))),
		"personality": opponent.get("personality", &"strategic"),
		"win": "Vitória na liga.",
		"loss": "A temporada continua.",
	})
	_app_root.set("current_region", GameContent.region("velvet"))
	_app_root.set("current_mode", &"career_match")
	_app_root.set("story_match_active", false)
	_app_root.set("tournament_match_active", false)
	_app_root.set("career_match_active", true)
	_app_root.set("_selected_difficulty_active", false)
	_app_root.call("show_match")

func complete_match(player_won: bool, pocketed_count: int) -> Dictionary:
	var match_snapshot: Dictionary = CareerManager.next_match().duplicate(true)
	var result: Dictionary = CareerManager.complete_real_match(
		player_won,
		4 if player_won else 2,
		2 if player_won else 4,
	)
	var progression_context: Dictionary = _app_root.call(
		"_match_progression_context",
		player_won,
		pocketed_count,
	)
	progression_context["activity_id"] = "league_match"
	var season_outcome: Dictionary = result.get("season_outcome", {})
	progression_context["promoted"] = bool(season_outcome.get("promoted", false))
	progression_context["league_champion"] = bool(season_outcome.get("champion", false))
	var fallback_event_id := String(_app_root.get("_progression_match_event_id"))
	SaveService.record_recent_match(player_won, pocketed_count, {
		"event_id":"league:%s" % String(match_snapshot.get("id", fallback_event_id)),
		"mode_id":"league_match",
		"mode_label":"Partida de Liga",
		"opponent":String(_app_root.get("current_npc").get("name", "Adversário")),
		"player_score":int(result.get("player_score", -1)),
		"opponent_score":int(result.get("opponent_score", -1)),
	}, false)
	var xp_result: Dictionary = ProgressionManager.award_activity(
		"league_match",
		progression_context,
		"league:%s" % String(match_snapshot.get("id", fallback_event_id)),
	)
	_app_root.set("career_match_active", false)
	return {
		"result": result,
		"xp_result": xp_result,
	}

func finish_match(player_won: bool, pocketed_count: int) -> void:
	var completion := complete_match(player_won, pocketed_count)
	var result: Dictionary = completion.result
	var competitive_context: Dictionary = result.get("competitive_context", {})
	var note := "PARTIDA DE LIGA • CLASSIFICAÇÃO #%d • %d PTS" % [int(competitive_context.get("position", 0)), int(competitive_context.get("points", 0))]
	if bool(result.get("season_finished", false)):
		var completed_outcome: Dictionary = result.get("season_outcome", {})
		var outcome_label := "CAMPEÃO" if bool(completed_outcome.get("champion", false)) else ("PROMOVIDO" if bool(completed_outcome.get("promoted", false)) else ("REBAIXADO" if bool(completed_outcome.get("relegated", false)) else "PERMANECEU"))
		note += " • TEMPORADA CONCLUÍDA: %s" % outcome_label
	var continue_league := func() -> void:
		_app_root.call("_close_modal")
		_app_root.call("show_career_hub")
	_app_root.call("_show_premium_match_result", player_won, pocketed_count, 0, completion.xp_result, {
		"mode":"PARTIDA DE LIGA", "note":note,
		"score":[int(result.get("player_score", 0)), int(result.get("opponent_score", 0))],
		"stats":[
			{"label":"BOLAS ENCAÇAPADAS", "value":str(pocketed_count), "icon":"●"},
			{"label":"RANKING", "value":"%+d" % int(result.get("ranking_delta", 0)), "icon":"♛"},
			{"label":"PONTOS NA LIGA", "value":str(int(competitive_context.get("points", 0))), "icon":"◆"},
		],
		"show_replay":false, "continue_label":"CONTINUAR NA LIGA", "continue_action":continue_league,
	})

func show_career_hub() -> void:
	_app_root.set("screen", &"career_hub")
	_app_root.set("career_match_active", false)
	_clear_screen()
	if not CareerManager.has_career():
		_show_career_welcome()
		return
	if not Dictionary(CareerManager.state.get("pending_match", {})).is_empty():
		CareerManager.recover_interrupted_match()
	var summary: Dictionary = CareerManager.summary()
	var season: Dictionary = summary.get("season", {})
	var division: Dictionary = summary.get("division", {})
	var standing: Dictionary = summary.get("standing", {})
	var ranking: Dictionary = summary.get("ranking", {})
	var competitive_context: Dictionary = summary.get("competitive_context", {})
	var root := _career_screen_root("LIGA COMPETITIVA", show_main_menu)
	var overview := _panel()
	root.add_child(overview)
	var overview_box := VBoxContainer.new()
	overview_box.add_theme_constant_override("separation", 9)
	overview.add_child(overview_box)
	overview_box.add_child(_label("%s" % String(division.get("name", "Circuito Regional")).to_upper(), 27, COLOR_GOLD))
	overview_box.add_child(_label("TEMPORADA %02d  •  CIRCUITO DE TORNEIOS: %s" % [int(season.get("number", 1)), CareerConfig.tournament_circuit(int(division.get("tier", 0))).to_upper()], 13, COLOR_CYAN))
	overview_box.add_child(_label("RODADA %d/%d  •  RANKING MUNDIAL #%d" % [mini(int(season.get("current_round", 1)), CareerSeasonManager.league_round_count()), CareerSeasonManager.league_round_count(), int(ranking.get("position", 72))], 13, COLOR_CYAN))
	var metrics := GridContainer.new()
	metrics.columns = 3 if _app_root.get_viewport_rect().size.x >= 900.0 else 2
	metrics.add_theme_constant_override("h_separation", 10)
	metrics.add_theme_constant_override("v_separation", 6)
	overview_box.add_child(metrics)
	metrics.add_child(_career_metric("POSIÇÃO", "#%d" % int(standing.get("position", 12))))
	metrics.add_child(_career_metric("PONTOS", str(int(standing.get("points", 0)))))
	metrics.add_child(_career_metric("PARTIDAS", str(int(standing.get("played", 0)))))
	metrics.add_child(_career_metric("VITÓRIAS", str(int(standing.get("wins", 0)))))
	metrics.add_child(_career_metric("DERROTAS", str(int(standing.get("losses", 0)))))
	metrics.add_child(_career_metric("RESTANTES", str(int(competitive_context.get("matches_remaining", 0)))))
	_add_career_competitive_context(overview_box, competitive_context)
	if bool(season.get("finished", false)):
		var outcome: Dictionary = CareerSeasonManager.season_outcome(season)
		var status_text := "CAMPEÃO" if bool(outcome.get("champion", false)) else ("PROMOVIDO" if bool(outcome.get("promoted", false)) else ("REBAIXADO" if bool(outcome.get("relegated", false)) else "PERMANECEU"))
		overview_box.add_child(_label(status_text, 22, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
		overview_box.add_child(_button("INICIAR NOVA TEMPORADA", _career_start_next_season, true))
	else:
		var match_data: Dictionary = summary.get("match", {})
		if not match_data.is_empty():
			var stakes: Dictionary = match_data.get("stakes", {})
			overview_box.add_child(_label("PRÓXIMA PARTIDA  •  %s  •  %s" % [String(match_data.get("stage", "Rodada")), String(match_data.get("venue", "CASA"))], 13, COLOR_CYAN))
			overview_box.add_child(_label("VOCÊ  ×  %s" % String(match_data.get("opponent_name", "Adversário")), 22, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
			overview_box.add_child(_label("#%d  %d PTS     ×     #%d  %d PTS" % [int(stakes.get("player_position", 0)), int(stakes.get("player_points", 0)), int(stakes.get("opponent_position", 0)), int(stakes.get("opponent_points", 0))], 14, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
			var stakes_label := _label(String(stakes.get("statement", "Cada partida move a classificação.")), 15, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
			stakes_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			overview_box.add_child(stakes_label)
			overview_box.add_child(_button("JOGAR PRÓXIMA PARTIDA  →", show_career_pre_match, true))
	var navigation := GridContainer.new()
	navigation.columns = _responsive_menu_columns()
	navigation.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	navigation.add_theme_constant_override("h_separation", 10)
	navigation.add_theme_constant_override("v_separation", 10)
	root.add_child(navigation)
	for item in [["CLASSIFICAÇÃO", "standings"], ["CALENDÁRIO", "calendar"], ["RANKING", "ranking"], ["HISTÓRICO", "history"]]:
		navigation.add_child(_button(String(item[0]), Callable(self, "show_career_section").bind(String(item[1])), false))
	_enforce_career_touch_targets(root)

func _show_career_welcome() -> void:
	var root := _career_screen_root("LIGA COMPETITIVA", show_main_menu)
	var panel := _panel()
	root.add_child(panel)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	box.add_child(_label("SUA JORNADA COMPETITIVA", 30, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_label("Dispute temporadas, suba de divisão e avance no ranking mundial. Resultados em mesa definem sua trajetória.", 16, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_label("A liga possui 12 jogadores por divisão, turno e returno, promoção, playoffs e rebaixamento.", 14, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_button("INICIAR NA LIGA", _create_default_career, true))

func _create_default_career() -> void:
	CareerManager.create_career(_progression_player_name())
	show_career_hub()

func _career_start_next_season() -> void:
	if CareerManager.start_next_season():
		show_career_hub()

func _career_screen_root(title_text: String, back_action: Callable, include_currency: bool = true) -> VBoxContainer:
	var shell := VBoxContainer.new()
	shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shell.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shell.add_theme_constant_override("separation", 10)
	(_app_root.get("safe_root") as Control).add_child(shell)
	var top := HBoxContainer.new()
	top.name = "FixedScreenHeader"
	top.custom_minimum_size.y = 58
	top.add_theme_constant_override("separation", 10)
	shell.add_child(top)
	var back_button := _button("‹  VOLTAR", back_action, false, 135)
	back_button.name = "FixedBackButton"
	back_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	top.add_child(back_button)
	var heading := _label(title_text, 30, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(heading)
	if include_currency:
		var currency := _currency_chip()
		currency.size_flags_horizontal = Control.SIZE_SHRINK_END
		top.add_child(currency)
	var scroll: ScrollContainer = TOUCH_SCROLL.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shell.add_child(scroll)
	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 12)
	scroll.add_child(root)
	return root

func _career_metric(title_text: String, value_text: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(_label(title_text, 11, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_label(value_text, 21, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	return box

func _add_career_competitive_context(parent: VBoxContainer, context: Dictionary) -> void:
	if context.is_empty():
		return
	var panel := _panel()
	parent.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	var title_text := "TÍTULO  •  VOCÊ LIDERA" if int(context.get("position", 0)) == 1 else "TÍTULO  •  %d PTS DE DISTÂNCIA" % int(context.get("points_to_title", 0))
	box.add_child(_label(title_text, 13, COLOR_GOLD))
	if int(context.get("tier", 0)) < CareerConfig.DIVISION_COUNT - 1:
		var promotion_text := "PROMOÇÃO DIRETA  •  DENTRO DA ZONA" if int(context.get("position", 0)) <= CareerConfig.DIRECT_PROMOTION_COUNT else "PROMOÇÃO DIRETA  •  %d PTS DE DISTÂNCIA" % int(context.get("points_to_promotion", 0))
		box.add_child(_label(promotion_text, 13, Color("#76e6a5")))
	if int(context.get("tier", 0)) == 0:
		box.add_child(_label("REBAIXAMENTO  •  NÃO SE APLICA À DIVISÃO INICIAL", 13, COLOR_MUTED))
	elif bool(context.get("in_relegation", false)):
		box.add_child(_label("REBAIXAMENTO  •  NA ZONA  •  %d PTS PARA A SEGURANÇA" % int(context.get("points_to_safety", 0)), 13, Color("#ff668c")))
	else:
		box.add_child(_label("REBAIXAMENTO  •  MARGEM DE %d PTS" % int(context.get("safety_margin", 0)), 13, COLOR_MUTED))

func _format_number(value: int) -> String:
	var negative := value < 0
	var source := str(absi(value))
	var grouped := ""
	while source.length() > 3:
		grouped = ".%s%s" % [source.right(3), grouped]
		source = source.left(source.length() - 3)
	return ("-" if negative else "") + source + grouped

func show_career_section(section: String) -> void:
	if not CareerManager.has_career():
		show_career_hub()
		return
	_app_root.set("screen", StringName("career_%s" % section))
	_clear_screen()
	var titles := {"standings":"CLASSIFICAÇÃO", "calendar":"CALENDÁRIO", "ranking":"RANKING", "history":"HISTÓRICO"}
	var root := _career_screen_root(String(titles.get(section, "LIGA COMPETITIVA")), show_career_hub)
	match section:
		"standings": _populate_career_standings(root)
		"calendar": _populate_career_calendar(root)
		"ranking": _populate_career_ranking(root)
		"history": _populate_career_history(root)
		_: _populate_career_standings(root)
	_enforce_career_touch_targets(root)

func _populate_career_standings(root: VBoxContainer) -> void:
	var season: Dictionary = CareerManager.state.get("season", {})
	var division: Dictionary = CareerSeasonManager.player_division(season)
	var context: Dictionary = CareerSeasonManager.competitive_context(season)
	var compact: bool = DisplayServer.window_get_size().x < 900
	root.add_child(_label("%s  •  TEMPORADA %d" % [String(division.get("name", "Liga")).to_upper(), int(season.get("number", 1))], 20, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	root.add_child(_label("SUA POSIÇÃO  #%d  •  %d PTS  •  %d PJ  •  %dV/%dD" % [int(context.get("position", 0)), int(context.get("points", 0)), int(context.get("played", 0)), int(context.get("wins", 0)), int(context.get("losses", 0))], 17, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	var grid := GridContainer.new()
	grid.columns = 6 if compact else 7
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 12 if compact else 16)
	grid.add_theme_constant_override("v_separation", 5)
	root.add_child(grid)
	var headers: Array[String] = ["POS", "JOGADOR", "PJ", "V", "D", "PTS"]
	if not compact:
		headers.insert(5, "SD")
	for header: String in headers:
		var alignment := HORIZONTAL_ALIGNMENT_LEFT if header == "JOGADOR" else HORIZONTAL_ALIGNMENT_CENTER
		grid.add_child(_label(header, 16 if compact else 13, COLOR_CYAN, alignment))
	for row: Dictionary in CareerSeasonManager.standings(season):
		var difference: int = int(row.get("frame_difference", 0))
		var color: Color = COLOR_CYAN if bool(row.get("player", false)) else _career_zone_color(String(row.get("zone", "neutral")))
		var player_name := "VOCÊ" if bool(row.get("player", false)) else String(row.get("name", "Jogador")).left(22)
		var values: Array[String] = [str(int(row.get("position", 0))), player_name, str(int(row.get("played", 0))), str(int(row.get("wins", 0))), str(int(row.get("losses", 0)))]
		if not compact:
			values.append("%+d" % difference)
		values.append(str(int(row.get("points", 0))))
		for value: String in values:
			var alignment := HORIZONTAL_ALIGNMENT_LEFT if value == player_name else HORIZONTAL_ALIGNMENT_CENTER
			var cell := _label(value, 18 if compact else 14, color, alignment)
			if value == player_name:
				cell.custom_minimum_size.x = 250.0 if compact else 290.0
			grid.add_child(cell)
	var legend := _label(CareerConfig.zone_legend(int(division.get("tier", 0))), 15 if compact else 13, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(legend)

func _career_zone_color(zone: String) -> Color:
	return {"title":COLOR_GOLD, "direct_promotion":Color("#76e6a5"), "playoffs":Color("#5aa9ff"), "relegation":Color("#ff668c")}.get(zone, COLOR_TEXT)

func _populate_career_calendar(root: VBoxContainer) -> void:
	var season: Dictionary = CareerManager.state.get("season", {})
	var next_match: Dictionary = CareerSeasonManager.next_match(season)
	root.add_child(_label("TEMPORADA %d  •  %d RODADAS" % [int(season.get("number", 1)), CareerSeasonManager.league_round_count()], 18, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	for match_data: Dictionary in CareerSeasonManager.player_calendar(season):
		var status: String = "PRÓXIMA" if bool(match_data.get("is_next", false)) else ("ENCERRADA" if String(match_data.get("status", "")) == CareerSeasonManager.MATCH_FINISHED else "AGENDADA")
		var location := "CASA" if bool(match_data.get("home", false)) else "FORA"
		var line := "RODADA %02d  •  %-9s  •  %s  •  %s" % [int(match_data.get("round", 1)), status, String(match_data.get("opponent", "Adversário")), location]
		if not Dictionary(match_data.get("result", {})).is_empty():
			line += "  •  %d × %d" % [int(match_data.get("player_frames", 0)), int(match_data.get("opponent_frames", 0))]
		root.add_child(_label(line, 14, COLOR_GOLD if bool(match_data.get("is_next", false)) else COLOR_TEXT))
		if bool(match_data.get("is_next", false)):
			var stakes: Dictionary = CareerSeasonManager.match_stakes(season, next_match)
			root.add_child(_label("EM JOGO  •  %s" % String(stakes.get("statement", "A classificação segue aberta.")), 13, COLOR_CYAN))

func _populate_career_ranking(root: VBoxContainer) -> void:
	var ranking: Dictionary = CareerManager.state.get("ranking", {})
	root.add_child(_label("#%d DO MUNDO" % int(ranking.get("position", 72)), 42, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	root.add_child(_label("Melhor posição: #%d  •  Pontos: %d" % [int(ranking.get("best_position", 72)), int(ranking.get("points", 120))], 17, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	var season: Dictionary = CareerManager.state.get("season", {})
	var division: Dictionary = CareerSeasonManager.player_division(season)
	_populate_career_ranking_list(root, "RANKING MUNDIAL", CareerRankingManager.ranking_scope(season), 25)
	_populate_career_ranking_list(root, "RANKING DA DIVISÃO", CareerRankingManager.ranking_scope(season, String(division.get("id", ""))), CareerConfig.PLAYERS_PER_DIVISION)

func _populate_career_ranking_list(root: VBoxContainer, title_text: String, ranking_rows: Array[Dictionary], limit: int) -> void:
	root.add_child(_label(title_text, 18, COLOR_GOLD))
	for index in range(mini(limit, ranking_rows.size())):
		var competitor: Dictionary = ranking_rows[index]
		var is_player: bool = String(competitor.get("id", "")) == CareerSeasonManager.PLAYER_ID
		root.add_child(_label("#%d  %s  •  %d PTS  •  %dV/%dD" % [int(competitor.get("ranking_position", index + 1)), String(competitor.get("name", "Jogador")), int(competitor.get("ranking_points", 0)), int(competitor.get("wins", 0)), int(competitor.get("losses", 0))], 13, COLOR_CYAN if is_player else COLOR_TEXT))

func _populate_career_history(root: VBoxContainer) -> void:
	var history: Array = CareerManager.state.get("history", [])
	if history.is_empty():
		root.add_child(_label("Nenhuma temporada concluída.", 15, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
		return
	for outcome_value: Variant in history:
		if not outcome_value is Dictionary:
			continue
		var outcome: Dictionary = outcome_value
		var status := "CAMPEÃO" if bool(outcome.get("champion", false)) else ("PROMOVIDO" if bool(outcome.get("promoted", false)) else ("REBAIXADO" if bool(outcome.get("relegated", false)) else "PERMANECEU"))
		var history_panel := _panel()
		root.add_child(history_panel)
		var history_box := VBoxContainer.new()
		history_box.add_theme_constant_override("separation", 4)
		history_panel.add_child(history_box)
		history_box.add_child(_label("TEMPORADA %02d  •  %s" % [int(outcome.get("season", 1)), String(outcome.get("division", "Liga")).to_upper()], 13, COLOR_CYAN))
		var history_color: Color = COLOR_GOLD if bool(outcome.get("champion", false)) else _career_zone_color(String(outcome.get("zone", "neutral")))
		history_box.add_child(_label("#%d  •  %d PTS  •  %dV/%dD  •  %s" % [int(outcome.get("position", 0)), int(outcome.get("points", 0)), int(outcome.get("wins", 0)), int(outcome.get("losses", 0)), status], 17, history_color))
		var rewards: Array = outcome.get("rewards", [])
		if not rewards.is_empty():
			var reward_labels: Array[String] = []
			for reward_value: Variant in rewards:
				if reward_value is Dictionary:
					var reward: Dictionary = reward_value
					var reward_suffix := " +%d" % int(reward.get("amount", 0)) if String(reward.get("type", "")) == "coins" else ""
					reward_labels.append("%s%s" % [String(reward.get("label", "Recompensa")), reward_suffix])
			history_box.add_child(_label("RECOMPENSAS  •  %s" % "  •  ".join(reward_labels), 12, COLOR_MUTED))

func show_career_pre_match() -> void:
	var match_data: Dictionary = CareerManager.next_match()
	if match_data.is_empty():
		show_career_hub()
		return
	_app_root.set("screen", &"career_pre_match")
	_clear_screen()
	var root := _career_screen_root("PARTIDA DE LIGA", show_career_hub)
	var opponent: Dictionary = match_data.get("opponent", {})
	var stakes: Dictionary = match_data.get("stakes", {})
	root.add_child(_label("VOCÊ  ×  %s" % String(opponent.get("name", "Adversário")).to_upper(), 29, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	root.add_child(_label("%s  •  %s  •  %s" % [String(match_data.get("competition", "Liga")), String(match_data.get("stage", "Rodada")), String(match_data.get("venue", "CASA"))], 15, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	var details := _panel()
	root.add_child(details)
	var details_box := VBoxContainer.new()
	details_box.add_theme_constant_override("separation", 8)
	details.add_child(details_box)
	details_box.add_child(_label("ADVERSÁRIO", 15, COLOR_GOLD))
	details_box.add_child(_label("%s  •  FORÇA %d/100  •  %s" % [CareerConfig.personality_label(opponent.get("personality", &"strategic")), int(opponent.get("overall", 55)), String(opponent.get("nationality", ""))], 16, COLOR_TEXT))
	details_box.add_child(_label("Precisão %d  •  Defesa %d  •  Efeito %d  •  Controle %d" % [int(opponent.get("precision", 55)), int(opponent.get("defense", 55)), int(opponent.get("spin", 55)), int(opponent.get("power_control", 55))], 13, COLOR_CYAN))
	var style_summary := _label(CareerConfig.personality_summary(opponent.get("personality", &"strategic")), 13, COLOR_MUTED)
	style_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details_box.add_child(style_summary)
	details_box.add_child(_label("Melhor de %d frames  •  vitória vale %d pontos" % [int(Dictionary(match_data.get("rules", {})).get("best_of", 7)), CareerConfig.LEAGUE_WIN_POINTS], 13, COLOR_MUTED))
	details_box.add_child(_label("VOCÊ #%d • %d PTS     ×     ADVERSÁRIO #%d • %d PTS" % [int(stakes.get("player_position", 0)), int(stakes.get("player_points", 0)), int(stakes.get("opponent_position", 0)), int(stakes.get("opponent_points", 0))], 14, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	var stakes_summary := _label(String(stakes.get("statement", "Cada partida move a classificação.")), 15, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	stakes_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details_box.add_child(stakes_summary)
	details_box.add_child(_label("IA LOCAL  •  PROGRESSO SALVO OFFLINE", 12, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	root.add_child(actions)
	actions.add_child(_button("JOGAR", _start_career_match, true))
	_enforce_career_touch_targets(root)

func _career_difficulty_for_overall(overall: int) -> StringName:
	if overall >= 88:
		return &"master"
	if overall >= 78:
		return &"professional"
	if overall >= 68:
		return &"hard"
	if overall >= 56:
		return &"normal"
	if overall >= 46:
		return &"easy"
	return &"beginner"

func _start_career_match() -> void:
	start_match()

func _simulate_career_match() -> void:
	var result: Dictionary = CareerManager.simulate_next_match()
	if result.is_empty():
		return
	var title := "VITÓRIA NA SIMULAÇÃO" if bool(result.get("won", false)) else "DERROTA NA SIMULAÇÃO"
	var body := "Placar %d × %d  •  Chance calculada %d%%  •  Ranking: %s%d" % [int(result.get("player_score", 0)), int(result.get("opponent_score", 0)), roundi(float(result.get("win_probability", 0.5)) * 100.0), "+" if int(result.get("ranking_delta", 0)) >= 0 else "", int(result.get("ranking_delta", 0))]
	_show_career_message(title, body, show_career_hub)

func _show_career_message(title_text: String, body_text: String, continue_action: Callable) -> void:
	var dialog := _modal_panel(Vector2(520, 300))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	dialog.add_child(box)
	box.add_child(_label(title_text, 27, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var body := _label(body_text, 16, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(body)
	box.add_child(_button("CONTINUAR", func() -> void: _close_modal(); continue_action.call(), true))

func _enforce_career_touch_targets(root: Node) -> void:
	MOBILE_UI_POLICY.enforce_touch_targets(root)

func screen_root(title_text: String, back_action: Callable, include_currency: bool = true) -> VBoxContainer:
	return _career_screen_root(title_text, back_action, include_currency)

func difficulty_for_overall(overall: int) -> StringName:
	return _career_difficulty_for_overall(overall)

func simulate_match() -> void:
	_simulate_career_match()

func show_message(title_text: String, body_text: String, continue_action: Callable) -> void:
	_show_career_message(title_text, body_text, continue_action)

func enforce_touch_targets(root: Node) -> void:
	_enforce_career_touch_targets(root)

func show_main_menu() -> void:
	_app_root.call("show_main_menu")

func _clear_screen() -> void:
	_app_root.call("_clear_screen")

func _panel() -> PanelContainer:
	return _app_root.call("_panel") as PanelContainer

func _currency_chip() -> PanelContainer:
	return _app_root.call("_currency_chip") as PanelContainer

func _responsive_menu_columns() -> int:
	return int(_app_root.call("_responsive_menu_columns"))

func _progression_player_name() -> String:
	return String(_app_root.call("_progression_player_name"))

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
