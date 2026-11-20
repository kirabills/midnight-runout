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
var _active_match_key := ""
var _active_frame_index := 1
var _frame_result_processed := false
var _saving_result := false
var _frame_finished := false

func _init(app_root: Control) -> void:
	_app_root = app_root

func start_match() -> void:
	if _saving_result or CareerManager.commit_in_progress:
		return
	_saving_result = true
	_show_commit_status("PREPARANDO CONFRONTO")
	var context := await CareerManager.prepare_match_async()
	_saving_result = false
	_close_modal()
	if context.is_empty():
		show_message("CONFRONTO INDISPONÍVEL", "Não foi possível preparar ou salvar o confronto. Seu progresso foi preservado.", show_career_hub)
		return
	var session: Dictionary = context.get("session", {})
	_active_match_key = String(session.get("match_id", ""))
	_active_frame_index = int(session.get("frame_index", 1))
	_frame_result_processed = false
	_frame_finished = false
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
	if _frame_result_processed or _saving_result:
		return {"ok":false, "reason":"duplicate_frame"}
	var progression_context: Dictionary = _app_root.call("_match_progression_context", player_won, pocketed_count)
	_frame_finished = true
	_saving_result = true
	var match_game := _app_root.get("game") as PoolSimulation
	if match_game != null:
		match_game.paused = true
		match_game.status_changed.emit("SALVANDO CONFRONTO…")
	var result := await CareerManager.complete_frame(_active_match_key, _active_frame_index, player_won, pocketed_count, progression_context, true)
	_saving_result = false
	if bool(result.get("ok", false)):
		_frame_result_processed = true
	return result

func finish_match(player_won: bool, pocketed_count: int) -> void:
	var result := await complete_match(player_won, pocketed_count)
	if not bool(result.get("ok", false)):
		if String(result.get("reason", "")) == "duplicate_frame":
			return
		if String(result.get("reason", "")) in ["stale_match", "missing_session"]:
			show_message("CONFRONTO ATUALIZADO", "O perfil mudou. Volte à liga para continuar o confronto atual.", show_career_hub)
			return
		var retry := func() -> void:
			_close_modal()
			finish_match(player_won, pocketed_count)
		show_message("RESULTADO AINDA NÃO SALVO", "Seu confronto foi preservado. Toque em continuar para tentar salvar novamente.", retry)
		return
	var series_finished := bool(result.get("series_finished", false))
	var won := bool(result.get("won", player_won))
	var competitive_context: Dictionary = result.get("competitive_context", {})
	var note := "PLACAR DO CONFRONTO • %d × %d" % [int(result.get("player_score", 0)), int(result.get("opponent_score", 0))]
	if series_finished:
		note = "CLASSIFICAÇÃO #%d • %d PTS" % [int(competitive_context.get("position", 0)), int(competitive_context.get("points", 0))]
		if bool(result.get("season_finished", false)):
			var outcome: Dictionary = result.get("season_outcome", {})
			note += " • " + ("CAMPEÃO" if bool(outcome.get("champion", false)) else ("PROMOVIDO" if bool(outcome.get("promoted", false)) else ("REBAIXADO" if bool(outcome.get("relegated", false)) else "PERMANECEU")))

		_app_root.set("career_match_active", false)
	var continue_action := func() -> void:
		_close_modal()
		if series_finished:
			show_career_hub()
		else:
			start_match()
	var stats: Array[Dictionary] = [{"label":"BOLAS ENCAÇAPADAS", "value":str(int(result.get("pocketed", pocketed_count))), "icon":"●"}]
	if series_finished:
		stats.append({"label":"RANKING", "value":"%+d" % int(result.get("ranking_delta", 0)), "icon":"♛"})
		stats.append({"label":"PONTOS NA LIGA", "value":str(int(competitive_context.get("points", 0))), "icon":"◆"})
	_app_root.call("_show_premium_match_result", won, pocketed_count, 0, Dictionary(result.get("xp_result", {})), {
		"mode":"PARTIDA DE LIGA" if series_finished else "FRAME CONCLUÍDO", "note":note,
		"score":[int(result.get("player_score", 0)), int(result.get("opponent_score", 0))], "stats":stats,
		"show_replay":false, "continue_label":"CONTINUAR NA LIGA" if series_finished else "JOGAR PRÓXIMO FRAME",
		"continue_action":continue_action,
	})

func show_career_hub() -> void:
	_app_root.set("career_match_active", false)
	_app_root.call("show_competition_hub", &"leagues")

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

func _show_commit_status(title_text: String) -> void:
	var dialog := _modal_panel(Vector2(420, 180))
	var box := VBoxContainer.new()
	dialog.add_child(box)
	box.add_child(_label(title_text, 24, COLOR_GOLD))
	box.add_child(_label("SALVANDO SEU PROGRESSO…", 15, COLOR_MUTED))

func _create_default_career() -> void:
	if _saving_result or CareerManager.commit_in_progress:
		return
	_saving_result = true
	_show_commit_status("INICIANDO A LIGA")
	var created := await CareerManager.create_career_async(_progression_player_name())
	_saving_result = false
	_close_modal()
	if created:
		show_career_hub()
	else:
		show_message("NÃO FOI POSSÍVEL SALVAR", "Não foi possível iniciar a liga. Seu perfil foi preservado.", show_career_hub)

func _career_start_next_season() -> void:
	if _saving_result or CareerManager.commit_in_progress:
		return
	_saving_result = true
	_show_commit_status("NOVA TEMPORADA")
	var advanced := await CareerManager.start_next_season_async()
	_saving_result = false
	_close_modal()
	if advanced:
		show_career_hub()
	else:
		show_message("TEMPORADA PRESERVADA", "Não foi possível salvar a próxima temporada. Tente novamente.", show_career_hub)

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
	var compact := bool(_app_root.call("_is_compact_layout"))
	var heading := _label(title_text, 20 if compact else 30, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	heading.tooltip_text = title_text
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
	_app_root.call("show_competition_hub", StringName(section))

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
	details_box.add_child(_label("DIFICULDADE • %s" % String(_app_root.call("_match_difficulty_label", _career_difficulty_for_overall(int(opponent.get("overall", 55))))).to_upper(), 13, COLOR_CYAN))
	var style_summary := _label(CareerConfig.personality_summary(opponent.get("personality", &"strategic")), 13, COLOR_MUTED)
	style_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details_box.add_child(style_summary)
	var playoff := String(Dictionary(CareerManager.state.get("season", {})).get("phase", "regular")) == "playoffs"
	var rule_summary := "ELIMINATÓRIA DE ACESSO" if playoff else "VITÓRIA VALE %d PONTOS" % CareerConfig.LEAGUE_WIN_POINTS
	details_box.add_child(_label("Melhor de %d frames • %s" % [int(Dictionary(match_data.get("rules", {})).get("best_of", 7)), rule_summary], 13, COLOR_MUTED))
	details_box.add_child(_label("VOCÊ #%d • %d PTS     ×     ADVERSÁRIO #%d • %d PTS" % [int(stakes.get("player_position", 0)), int(stakes.get("player_points", 0)), int(stakes.get("opponent_position", 0)), int(stakes.get("opponent_points", 0))], 14, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	var stakes_summary := _label(String(stakes.get("statement", "Cada partida move a classificação.")), 15, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	stakes_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details_box.add_child(stakes_summary)
	details_box.add_child(_label("IA LOCAL  •  PROGRESSO SALVO OFFLINE", 12, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	root.add_child(actions)
	var pending: Dictionary = CareerManager.state.get("pending_match", {})
	if not pending.is_empty():
		details_box.add_child(_label("CONFRONTO SALVO • %d × %d • FRAME %d" % [int(pending.get("player_frames", 0)), int(pending.get("opponent_frames", 0)), int(pending.get("frame_index", 1))], 15, COLOR_GOLD))
	actions.add_child(_button("RETOMAR CONFRONTO" if not pending.is_empty() else "JOGAR", _start_career_match, true))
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
