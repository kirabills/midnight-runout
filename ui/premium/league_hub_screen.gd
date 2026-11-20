class_name LeagueHubScreen
extends VBoxContainer

const SHELL := preload("res://ui/premium/premium_shell.gd")
const TOUCH_SCROLL := preload("res://ui/touch_scroll_container.gd")
const MOBILE_UI := preload("res://ui/core/mobile_ui_policy.gd")
const RANKING_PAGE_SIZE := 18

var _host: Control
var _section: StringName
var _body: VBoxContainer
var _summary: Dictionary
var _ranking_page := 0
var _compact := false

func build(host: Control, section: StringName = &"leagues") -> void:
	name = "LeagueHubScreen"
	_host = host
	_section = section
	_compact = MOBILE_UI.is_compact(host.get_viewport_rect().size)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var scroll: ScrollContainer = TOUCH_SCROLL.new()
	scroll.name = "LeagueContentScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	scroll.add_child(_body)
	_refresh()
	CareerManager.career_changed.connect(_refresh)

func _refresh() -> void:
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	if not CareerManager.has_career():
		_welcome()
		return
	_summary = CareerManager.summary()
	_heading()
	_navigation()
	match _section:
		&"standings": _standings()
		&"calendar": _calendar()
		&"ranking": _ranking()
		&"history": _history()
		_: _overview()
	MOBILE_UI.enforce_touch_targets(self)

func _card(title_text: String, accent: Color = SHELL.COLOR_LINE) -> VBoxContainer:
	var panel := SHELL.panel(accent, true)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	if not title_text.is_empty():
		var heading := HBoxContainer.new()
		heading.add_theme_constant_override("separation", 8)
		box.add_child(heading)
		var icon := TextureRect.new()
		icon.texture = SHELL.ICONS.texture(_card_icon(title_text))
		icon.custom_minimum_size = Vector2(22, 22)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.modulate = accent if accent != SHELL.COLOR_LINE else SHELL.COLOR_GOLD
		icon.accessibility_description = title_text
		heading.add_child(icon)
		heading.add_child(SHELL.label(title_text, 19, accent if accent != SHELL.COLOR_LINE else SHELL.COLOR_TEXT))
	return box

func _card_icon(title_text: String) -> StringName:
	var title := title_text.to_upper()
	if "JORNADA" in title or "TEMPORADA" in title or "CAMPEÃO" in title or "CLASSIFICAÇÃO" in title:
		return &"trophy"
	if "CONFRONTO" in title or "OBJETIVO" in title or "PLAYOFF" in title:
		return &"target"
	if "FORMA" in title or "HISTÓRICO" in title:
		return &"history"
	if "RECOMPENSA" in title:
		return &"gift"
	if "PARTIDA" in title or "JOGO" in title or "CALENDÁRIO" in title:
		return &"calendar-days"
	if "RANKING" in title or "TABELA" in title:
		return &"chart-no-axes-column-increasing"
	return &"badge-info"

func _copy(parent: Node, text_value: String, color: Color = SHELL.COLOR_MUTED, font_size: int = 14) -> void:
	var label := SHELL.label(text_value, font_size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	parent.add_child(label)

func _welcome() -> void:
	var box := _card("SUA JORNADA NA LIGA", SHELL.COLOR_GOLD)
	_copy(box, "Comece no Circuito Regional e avance pelas seis divisões até a Elite Mundial.", SHELL.COLOR_TEXT, 22)
	_copy(box, "12 participantes • 22 rodadas • adversários controlados pelo jogo")
	_copy(box, "Vitórias valem 3 pontos. Os três primeiros sobem diretamente; do 4º ao 7º, a última vaga é decidida em playoffs jogáveis.")
	box.add_child(SHELL.button("INICIAR NA LIGA", Callable(_host, "_create_default_career"), true))

func _heading() -> void:
	var season: Dictionary = _summary.get("season", {})
	var division: Dictionary = _summary.get("division", {})
	var standing: Dictionary = _summary.get("standing", {})
	var phase := String(season.get("phase", "regular"))
	var finished := bool(season.get("finished", false))
	var regular_rounds := CareerSeasonManager.league_round_count()
	var round_number := int(season.get("current_round", 1))
	var stage := "TEMPORADA CONCLUÍDA" if finished else ("PLAYOFFS DE ACESSO" if phase == "playoffs" else "RODADA %d DE %d" % [mini(round_number, regular_rounds), regular_rounds])
	var accent := SHELL.COLOR_GOLD if finished or phase == "playoffs" else SHELL.COLOR_GREEN
	var hero := SHELL.panel(accent, true, 16)
	hero.name = "LeagueSeasonHero"
	hero.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(hero)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10 if _compact else 14)
	hero.add_child(row)
	var emblem := SHELL.panel(SHELL.COLOR_GOLD, true, 12)
	emblem.name = "LeagueDivisionEmblem"
	emblem.custom_minimum_size = Vector2(66, 66) if _compact else Vector2(78, 78)
	row.add_child(emblem)
	var emblem_box := VBoxContainer.new()
	emblem_box.alignment = BoxContainer.ALIGNMENT_CENTER
	emblem_box.add_theme_constant_override("separation", 0)
	emblem.add_child(emblem_box)
	var division_icon := TextureRect.new()
	division_icon.texture = SHELL.ICONS.texture(&"trophy")
	division_icon.custom_minimum_size = Vector2(22, 22)
	division_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	division_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	division_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	division_icon.modulate = SHELL.COLOR_GOLD
	emblem_box.add_child(division_icon)
	emblem_box.add_child(SHELL.label("DIV.", 9, SHELL.COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	emblem_box.add_child(SHELL.label("%02d" % (int(division.get("tier", 0)) + 1), 20, SHELL.COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var detail := VBoxContainer.new()
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.alignment = BoxContainer.ALIGNMENT_CENTER
	detail.add_theme_constant_override("separation", 2)
	row.add_child(detail)
	var division_label := SHELL.label(String(division.get("name", "Liga")).to_upper(), 20 if _compact else 24, SHELL.COLOR_TEXT)
	division_label.name = "LeagueDivisionName"
	detail.add_child(division_label)
	var season_label := SHELL.label("TEMPORADA %02d  •  %s" % [int(season.get("number", 1)), stage], 10 if _compact else 12, accent)
	season_label.name = "LeagueSeasonStage"
	detail.add_child(season_label)
	if phase == "regular" and not finished:
		var season_progress := float(maxi(0, round_number - 1)) / float(maxi(1, regular_rounds))
		detail.add_child(SHELL.progress_bar(season_progress, accent, 6 if _compact else 8))
	if not _compact:
		var form_line := SHELL.label("%d VITÓRIAS  •  %d DERROTAS  •  %d PTS" % [int(standing.get("wins", 0)), int(standing.get("losses", 0)), int(standing.get("points", 0))], 11, SHELL.COLOR_MUTED)
		form_line.name = "LeagueSeasonRecord"
		detail.add_child(form_line)
	var rank_chip := SHELL.panel(SHELL.COLOR_GREEN, false, 10)
	rank_chip.name = "LeaguePositionChip"
	rank_chip.custom_minimum_size = Vector2(82, 54) if _compact else Vector2(112, 58)
	rank_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var rank_style := rank_chip.get_theme_stylebox("panel") as StyleBoxFlat
	if rank_style != null:
		rank_style.content_margin_left = 5.0 if _compact else 14.0
		rank_style.content_margin_right = 5.0 if _compact else 14.0
	row.add_child(rank_chip)
	var rank_box := VBoxContainer.new()
	rank_box.alignment = BoxContainer.ALIGNMENT_CENTER
	rank_box.add_theme_constant_override("separation", 0)
	rank_chip.add_child(rank_box)
	var rank_icon := TextureRect.new()
	rank_icon.texture = SHELL.ICONS.texture(&"chart-no-axes-column-increasing")
	rank_icon.custom_minimum_size = Vector2(18, 18)
	rank_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rank_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rank_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rank_icon.modulate = SHELL.COLOR_GREEN
	rank_box.add_child(rank_icon)
	rank_box.add_child(SHELL.label("POSIÇÃO", 8, SHELL.COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	rank_box.add_child(SHELL.label("#%d" % int(standing.get("position", 12)), 15 if _compact else 16, SHELL.COLOR_GREEN, HORIZONTAL_ALIGNMENT_CENTER))
	rank_box.add_child(SHELL.label("%d PTS" % int(standing.get("points", 0)), 9, SHELL.COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))

func _navigation() -> void:
	var grid := GridContainer.new()
	grid.columns = 5
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 4 if _compact else 8)
	_body.add_child(grid)
	var tab_icons: Dictionary = {&"leagues":&"chart-no-axes-column-increasing", &"standings":&"trophy", &"calendar":&"calendar-days", &"ranking":&"target", &"history":&"history"}
	for item: Array in [[&"leagues", "RESUMO"], [&"standings", "TABELA"], [&"calendar", "JOGOS"], [&"ranking", "RANKING"], [&"history", "HISTÓRICO"]]:
		var section_id := StringName(item[0])
		var full_label := String(item[1])
		var display_label := "HIST." if _compact and section_id == &"history" else full_label
		var button := SHELL.button(display_label, Callable(_host, "show_competition_hub").bind(section_id), section_id == _section)
		button.accessibility_name = full_label
		button.icon = SHELL.ICONS.texture(tab_icons[section_id])
		button.expand_icon = false
		button.add_theme_constant_override("icon_max_width", 20 if _compact else 24)
		MOBILE_UI.bind_font(button, 12 if _compact else 14, SaveService.data.settings, SHELL.COLOR_TEXT, SHELL.COLOR_MUTED)
		grid.add_child(button)

func _overview() -> void:
	var season: Dictionary = _summary.get("season", {})
	var context: Dictionary = _summary.get("competitive_context", {})
	if bool(season.get("finished", false)):
		var outcome := CareerSeasonManager.season_outcome(season)
		var status := "CAMPEÃO" if bool(outcome.get("champion", false)) else ("PROMOVIDO" if bool(outcome.get("promoted", false)) else ("REBAIXADO" if bool(outcome.get("relegated", false)) else "PERMANECEU NA DIVISÃO"))
		var outcome_color := SHELL.COLOR_GOLD if bool(outcome.get("champion", false)) else (SHELL.COLOR_GREEN if bool(outcome.get("promoted", false)) else (SHELL.COLOR_DANGER if bool(outcome.get("relegated", false)) else SHELL.COLOR_LINE))
		var box := _card(status, outcome_color)
		_copy(box, "Campanha encerrada. As recompensas confirmadas estão no histórico da temporada.")
		box.add_child(SHELL.button("INICIAR NOVA TEMPORADA", Callable(_host, "_career_start_next_season"), true))
	else:
		var fixture: Dictionary = _summary.get("match", {})
		var opponent: Dictionary = fixture.get("opponent", {})
		var next_box := _card("PRÓXIMO CONFRONTO • %s" % String(fixture.get("stage", "Rodada")).to_upper(), SHELL.COLOR_GREEN)
		var rival := HBoxContainer.new()
		rival.add_theme_constant_override("separation", 14)
		next_box.add_child(rival)
		rival.add_child(_host.call("_portrait", int(opponent.get("portrait", 0)), Vector2(58, 58)))
		var rival_info := VBoxContainer.new()
		rival_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rival.add_child(rival_info)
		_copy(rival_info, "VOCÊ × %s" % String(opponent.get("name", "Adversário")).to_upper(), SHELL.COLOR_TEXT, 22)
		_copy(rival_info, "%s • %s" % [CareerConfig.personality_label(opponent.get("personality", "strategic")), String(opponent.get("nationality", ""))])
		_copy(next_box, String(Dictionary(fixture.get("stakes", {})).get("statement", "Cada vitória vale 3 pontos.")), SHELL.COLOR_GOLD)
		var pending: Dictionary = CareerManager.state.get("pending_match", {})
		if not pending.is_empty():
			_copy(next_box, "CONFRONTO SALVO • %d × %d • PRÓXIMO FRAME %d" % [int(pending.get("player_frames", 0)), int(pending.get("opponent_frames", 0)), int(pending.get("frame_index", 1))], SHELL.COLOR_GREEN)
		next_box.add_child(SHELL.button("RETOMAR CONFRONTO" if not pending.is_empty() else "VER CONFRONTO", Callable(_host, "show_career_pre_match"), true))
	var standing: Dictionary = _summary.get("standing", {})
	var form: Array = standing.get("form", [])
	var form_box := _card("FORMA RECENTE", SHELL.COLOR_GREEN)
	var recent_results := HBoxContainer.new()
	recent_results.name = "LeagueRecentForm"
	recent_results.add_theme_constant_override("separation", 6)
	form_box.add_child(recent_results)
	if form.is_empty():
		_copy(form_box, "Seus últimos resultados aparecerão aqui depois dos confrontos.", SHELL.COLOR_MUTED, 12)
	else:
		for result_value: Variant in form:
			var result_text := String(result_value)
			var result_color := SHELL.COLOR_GREEN if result_text == "V" else SHELL.COLOR_DANGER
			var result_chip := SHELL.panel(result_color, true, 8)
			result_chip.custom_minimum_size = Vector2(38, 34)
			recent_results.add_child(result_chip)
			result_chip.add_child(SHELL.label(result_text, 14, result_color, HORIZONTAL_ALIGNMENT_CENTER))
	var progress_box := _card("OBJETIVOS DA TEMPORADA")
	var tier := int(Dictionary(_summary.get("division", {})).get("tier", 0))
	var position := int(context.get("position", 12))
	var target_position := CareerConfig.DIRECT_PROMOTION_COUNT
	var promotion_distance := int(context.get("points_to_promotion", 0))
	var promotion_text := "NA ZONA DE ACESSO DIRETO" if position <= target_position else "%d PTS PARA O ACESSO DIRETO" % promotion_distance
	if tier == CareerConfig.DIVISION_COUNT - 1:
		_copy(progress_box, "ELITE • DISPUTE A LIDERANÇA E O TÍTULO", SHELL.COLOR_GOLD, 13)
	else:
		_copy(progress_box, "PROMOÇÃO  •  " + promotion_text, SHELL.COLOR_GREEN, 13)
		var promotion_target := maxi(1, int(context.get("promotion_cutoff_points", 0)))
		progress_box.add_child(SHELL.progress_bar(float(context.get("points", 0)) / float(promotion_target), SHELL.COLOR_GREEN, 7))
	_copy(progress_box, "TÍTULO  •  %d PTS DE DISTÂNCIA" % int(context.get("points_to_title", 0)), SHELL.COLOR_GOLD, 12)
	if tier < CareerConfig.DIVISION_COUNT - 1:
		_copy(progress_box, "PLAYOFFS  •  " + ("VOCÊ ESTÁ NA ZONA" if position >= CareerConfig.PLAYOFF_FIRST_POSITION and position <= CareerConfig.PLAYOFF_LAST_POSITION else "4º–7º DISPUTAM A ÚLTIMA VAGA"), Color("#68b6ff"), 12)
	if tier > 0:
		_copy(progress_box, "REBAIXAMENTO • %s" % ("%d PTS PARA A SEGURANÇA" % int(context.get("points_to_safety", 0)) if bool(context.get("in_relegation", false)) else "MARGEM DE %d PTS" % int(context.get("safety_margin", 0))), SHELL.COLOR_DANGER if bool(context.get("in_relegation", false)) else SHELL.COLOR_MUTED)
	var rewards_box := _card("RECOMPENSAS DA TEMPORADA", SHELL.COLOR_GOLD)
	var rewards := CareerConfig.division_reward(tier)
	_copy(rewards_box, "Conclusão: %d moedas • Promoção: +%d • Título: +%d" % [int(rewards.get("completion_coins", 0)), int(rewards.get("promotion_coins", 0)), int(rewards.get("champion_coins", 0))])
	_copy(rewards_box, "CAMPEÃO • %s" % String(rewards.get("cosmetic_label", "Cosmético")), SHELL.COLOR_TEXT)
	_copy(rewards_box, "Item já possuído: bônus de %d moedas. Recompensas são entregues uma vez por temporada." % CareerConfig.DUPLICATE_COSMETIC_COINS)

func _standings() -> void:
	var box := _card("CLASSIFICAÇÃO COMPLETA")
	for entry: Dictionary in CareerSeasonManager.standings(Dictionary(_summary.get("season", {}))):
		var is_player := bool(entry.get("player", false))
		var zone := String(entry.get("zone", "neutral"))
		var accent := _zone_color(zone)
		var row_panel := SHELL.panel(SHELL.COLOR_GREEN if is_player else accent, is_player, 8)
		row_panel.name = "LeagueStanding%d" % int(entry.get("position", 0))
		box.add_child(row_panel)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row_panel.add_child(row)
		var zone_icon := TextureRect.new()
		zone_icon.texture = SHELL.ICONS.texture(_zone_icon(zone))
		zone_icon.custom_minimum_size = Vector2(18, 18)
		zone_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		zone_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		zone_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		zone_icon.modulate = accent
		zone_icon.tooltip_text = String(entry.get("zone_label", zone.replace("_", " ").to_upper()))
		row.add_child(zone_icon)
		var position_label := SHELL.label("#%d" % int(entry.get("position", 0)), 17, accent)
		position_label.custom_minimum_size.x = 48
		row.add_child(position_label)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		_copy(info, ("VOCÊ • " if is_player else "") + String(entry.get("name", "Jogador")), SHELL.COLOR_TEXT, 15)
		_copy(info, "%d J • %dV / %dD • SALDO %+d" % [int(entry.get("played", 0)), int(entry.get("wins", 0)), int(entry.get("losses", 0)), int(entry.get("frame_difference", 0))], SHELL.COLOR_MUTED, 12)
		var points_label := SHELL.label("%d PTS" % int(entry.get("points", 0)), 16, SHELL.COLOR_GREEN if is_player else SHELL.COLOR_TEXT)
		points_label.custom_minimum_size.x = 76
		row.add_child(points_label)
	_copy(box, CareerConfig.zone_legend(int(Dictionary(_summary.get("division", {})).get("tier", 0))))

func _calendar() -> void:
	var box := _card("PARTIDAS DA TEMPORADA")
	for fixture: Dictionary in CareerSeasonManager.player_calendar(Dictionary(_summary.get("season", {}))):
		var finished := String(fixture.get("status", "")) == CareerSeasonManager.MATCH_FINISHED
		var status := "%d × %d" % [int(fixture.get("player_frames", 0)), int(fixture.get("opponent_frames", 0))] if finished else ("PRÓXIMA" if bool(fixture.get("is_next", false)) else "AGENDADA")
		var fixture_row := HBoxContainer.new()
		fixture_row.add_theme_constant_override("separation", 8)
		box.add_child(fixture_row)
		fixture_row.add_child(_icon(_calendar_icon(fixture), SHELL.COLOR_GREEN if bool(fixture.get("is_next", false)) else SHELL.COLOR_MUTED, 18))
		var fixture_copy := SHELL.label("%s • %s • %s" % [String(fixture.get("date_label", "Partida")), String(fixture.get("opponent", "Adversário")), status], 12, SHELL.COLOR_GREEN if bool(fixture.get("is_next", false)) else SHELL.COLOR_TEXT)
		fixture_copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fixture_row.add_child(fixture_copy)
	var bracket: Dictionary = Dictionary(Dictionary(_summary.get("season", {})).get("playoffs", {})).get(String(Dictionary(_summary.get("division", {})).get("id", "")), {})
	if not bracket.is_empty():
		_copy(box, "PLAYOFFS DE ACESSO", SHELL.COLOR_GOLD, 18)
		var fixtures: Array = Array(bracket.get("semifinals", [])).duplicate()
		if not Dictionary(bracket.get("final", {})).is_empty():
			fixtures.append(bracket["final"])
		for fixture_value: Variant in fixtures:
			var fixture: Dictionary = fixture_value
			var result: Dictionary = fixture.get("result", {})
			var left := CareerSeasonManager.competitor_by_id(Dictionary(_summary.get("season", {})), String(fixture.get("player_a_id", "")))
			var right := CareerSeasonManager.competitor_by_id(Dictionary(_summary.get("season", {})), String(fixture.get("player_b_id", "")))
			var playoff_row := HBoxContainer.new()
			playoff_row.add_theme_constant_override("separation", 8)
			box.add_child(playoff_row)
			playoff_row.add_child(_icon(&"trophy", SHELL.COLOR_GOLD, 18))
			var playoff_copy := SHELL.label("%s • %s × %s • %s" % [String(fixture.get("stage", "Playoff")), String(left.get("name", "")), String(right.get("name", "")), "%d × %d" % [int(result.get("player_a_frames", 0)), int(result.get("player_b_frames", 0))] if not result.is_empty() else "AGENDADA"], 12, SHELL.COLOR_TEXT)
			playoff_copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			playoff_row.add_child(playoff_copy)

func _ranking() -> void:
	var ranking: Dictionary = _summary.get("ranking", {})
	var box := _card("RANKING DO CIRCUITO", SHELL.COLOR_GOLD)
	_copy(box, "VOCÊ #%d • %d PONTOS • MELHOR POSIÇÃO #%d" % [int(ranking.get("position", 72)), int(ranking.get("points", 0)), int(ranking.get("best_position", 72))], SHELL.COLOR_GREEN, 17)
	_copy(box, "72 competidores locais, controlados pelo jogo. A pontuação do circuito é independente dos pontos da temporada.")
	var rows := CareerRankingManager.ranking_scope(Dictionary(_summary.get("season", {})))
	var start := _ranking_page * RANKING_PAGE_SIZE
	for index in range(start, mini(start + RANKING_PAGE_SIZE, rows.size())):
		var entry: Dictionary = rows[index]
		var rank_row := HBoxContainer.new()
		rank_row.name = "LeagueRank%d" % int(entry.get("ranking_position", index + 1))
		rank_row.add_theme_constant_override("separation", 8)
		box.add_child(rank_row)
		var player_row := String(entry.get("id", "")) == CareerSeasonManager.PLAYER_ID
		rank_row.add_child(_icon(&"target" if player_row else &"chart-no-axes-column-increasing", SHELL.COLOR_GREEN if player_row else SHELL.COLOR_MUTED, 17))
		var rank_copy := SHELL.label("#%d • %s • %d PTS" % [int(entry.get("ranking_position", index + 1)), String(entry.get("name", "Jogador")), int(entry.get("ranking_points", 0))], 13, SHELL.COLOR_GREEN if player_row else SHELL.COLOR_TEXT)
		rank_copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rank_row.add_child(rank_copy)
	var navigation := HBoxContainer.new()
	box.add_child(navigation)
	var previous := SHELL.button("ANTERIOR", _change_page.bind(-1))
	previous.disabled = _ranking_page == 0
	navigation.add_child(previous)
	navigation.add_child(SHELL.label("%d / %d" % [_ranking_page + 1, ceili(float(rows.size()) / RANKING_PAGE_SIZE)], 14))
	var next := SHELL.button("PRÓXIMA", _change_page.bind(1))
	next.disabled = start + RANKING_PAGE_SIZE >= rows.size()
	navigation.add_child(next)
	box.add_child(SHELL.button("IR À MINHA POSIÇÃO", _show_player_page))

func _change_page(delta: int) -> void:
	_ranking_page = clampi(_ranking_page + delta, 0, 3)
	_refresh()

func _show_player_page() -> void:
	_ranking_page = floori(float(maxi(0, int(Dictionary(_summary.get("ranking", {})).get("position", 1)) - 1)) / RANKING_PAGE_SIZE)
	_refresh()
	await get_tree().process_frame
	var player_position := int(Dictionary(_summary.get("ranking", {})).get("position", 1))
	var player_row := find_child("LeagueRank%d" % player_position, true, false) as Control
	var scroll := get_node("LeagueContentScroll") as ScrollContainer
	if player_row != null:
		scroll.ensure_control_visible(player_row)

func _history() -> void:
	var history: Array = _summary.get("history", [])
	if history.is_empty():
		_copy(_card("HISTÓRICO"), "Sua primeira temporada está em andamento.")
	for outcome_value: Variant in history:
		var outcome: Dictionary = outcome_value
		var box := _card("TEMPORADA %02d • %s" % [int(outcome.get("season", 1)), String(outcome.get("division", "Liga")).to_upper()], SHELL.COLOR_GOLD)
		var status := "CAMPEÃO" if bool(outcome.get("champion", false)) else ("PROMOVIDO" if bool(outcome.get("promoted", false)) else ("REBAIXADO" if bool(outcome.get("relegated", false)) else "PERMANECEU"))
		var outcome_row := HBoxContainer.new()
		outcome_row.add_theme_constant_override("separation", 8)
		box.add_child(outcome_row)
		outcome_row.add_child(_icon(_outcome_icon(outcome), _zone_color(String(outcome.get("zone", "neutral"))), 20))
		var outcome_copy := SHELL.label("#%d • %d PTS • %dV / %dD • %s" % [int(outcome.get("position", 0)), int(outcome.get("points", 0)), int(outcome.get("wins", 0)), int(outcome.get("losses", 0)), status], 13, SHELL.COLOR_TEXT)
		outcome_copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		outcome_row.add_child(outcome_copy)
		for reward_value: Variant in outcome.get("rewards", []):
			var reward: Dictionary = reward_value
			var reward_row := HBoxContainer.new()
			reward_row.add_theme_constant_override("separation", 8)
			box.add_child(reward_row)
			reward_row.add_child(_icon(&"coins" if String(reward.get("type", "")) == "coins" else &"gift", SHELL.COLOR_GREEN, 17))
			var reward_copy := SHELL.label("%s%s" % [String(reward.get("label", "Recompensa")), " • +%d MOEDAS" % int(reward.get("amount", 0)) if String(reward.get("type", "")) == "coins" else ""], 12, SHELL.COLOR_GREEN)
			reward_copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			reward_row.add_child(reward_copy)

func _zone_color(zone: String) -> Color:
	return {"title":SHELL.COLOR_GOLD, "direct_promotion":SHELL.COLOR_GREEN, "playoffs":Color("#68b6ff"), "relegation":SHELL.COLOR_DANGER}.get(zone, SHELL.COLOR_MUTED)

func _zone_icon(zone: String) -> StringName:
	return {"title":&"trophy", "direct_promotion":&"chart-no-axes-column-increasing", "playoffs":&"target", "relegation":&"x"}.get(zone, &"badge-info")

func _calendar_icon(fixture: Dictionary) -> StringName:
	if bool(fixture.get("is_next", false)):
		return &"play"
	if String(fixture.get("status", "")) == CareerSeasonManager.MATCH_FINISHED:
		return &"check"
	return &"calendar-days"

func _outcome_icon(outcome: Dictionary) -> StringName:
	if bool(outcome.get("champion", false)):
		return &"trophy"
	if bool(outcome.get("promoted", false)):
		return &"arrow-right"
	if bool(outcome.get("relegated", false)):
		return &"x"
	return &"badge-info"

func _icon(icon_id: StringName, tint: Color, icon_size: float) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = SHELL.ICONS.texture(icon_id)
	icon.custom_minimum_size = Vector2(icon_size, icon_size)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.modulate = tint
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon
