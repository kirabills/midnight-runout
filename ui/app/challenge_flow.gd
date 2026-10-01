class_name ChallengeFlow
extends RefCounted
## Ciclo de navegação e estado do Circuito Infinito.

const TOUCH_SCROLL := preload("res://ui/touch_scroll_container.gd")
const SAVE_DATA := preload("res://challenge/challenge_save_data.gd")
const MAP_VIEW := preload("res://ui/challenge_map_view.tscn")
const FAMILY_CATALOG := preload("res://challenge/challenge_family_catalog.gd")
const COLOR_GOLD := Color("#e5b94f")
const COLOR_CYAN := Color("#19dc7b")
const COLOR_TEXT := Color("#f3f6f4")
const COLOR_MUTED := Color("#aab7b4")

var _app_root: Control

func _init(app_root: Control) -> void:
	_app_root = app_root

func show_map() -> void:
	_app_root.set("screen", &"challenge_map")
	_app_root.set("challenge_match_active", false)
	_app_root.set("challenge_training_active", false)
	_app_root.call("_clear_screen")
	var run: Dictionary = ChallengeModeManager.resume_or_start()
	var map_data: Dictionary = run.get("map", {})
	var compact := bool(_app_root.call("_is_compact_layout"))
	var safe_root := _app_root.get("safe_root") as Control
	var root_box := VBoxContainer.new()
	root_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_theme_constant_override("separation", 8)
	safe_root.add_child(root_box)
	var top := HBoxContainer.new()
	top.custom_minimum_size.y = 56
	top.add_theme_constant_override("separation", 8)
	root_box.add_child(top)
	var menu_button := _button("‹  MENU", Callable(_app_root, "show_main_menu"), false, 130)
	menu_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	top.add_child(menu_button)
	var heading_box := VBoxContainer.new()
	heading_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(heading_box)
	var theme_data: Dictionary = map_data.get("theme", {})
	var map_title := _label("CIRCUITO INFINITO", 20 if compact else 28, COLOR_TEXT)
	map_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading_box.add_child(map_title)
	var sector_plan: Dictionary = map_data.get("sector_plan", {})
	var primary_family: Dictionary = FAMILY_CATALOG.family_data(String(sector_plan.get("primary_family", "precision")))
	var sector_label := _label(
		"SETOR %d  •  %s  •  %s" % [
			int(run.get("sector", 1)),
			String(theme_data.get("name", "Circuito procedural")).to_upper(),
			String(primary_family.get("name", "Corte Cirúrgico")).to_upper(),
		],
		11,
		Color(String(theme_data.get("color", "#36d8e8"))),
	)
	sector_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading_box.add_child(sector_label)
	var rule_label := _label(
		"%s  •  %s" % [
			String(sector_plan.get("rule_name", "Linha de Ouro")).to_upper(),
			String(sector_plan.get("rule_description", "")),
		],
		10,
		COLOR_MUTED,
	)
	rule_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading_box.add_child(rule_label)
	var meta: Dictionary = Dictionary(ChallengeModeManager.state.get("meta", {}))
	var run_stats := _label(
		"FÔLEGO ♥ %d/%d   •   ★ %d\n%d PTS  •  RECORDE %d" % [
			int(run.get("breath", 3)),
			int(run.get("max_breath", 3)),
			int(run.get("stars", 0)),
			int(run.get("score", 0)),
			int(meta.get("best_score", 0)),
		],
		12,
		COLOR_GOLD,
		HORIZONTAL_ALIGNMENT_RIGHT,
	)
	run_stats.custom_minimum_size.x = 130
	root_box.add_child(run_stats)
	var map_view := MAP_VIEW.instantiate() as ChallengeMapView
	map_view.name = "ChallengeMapView"
	map_view.custom_minimum_size = Vector2(240.0, 160.0)
	map_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_view.configure(map_data, run.get("completed", []), ChallengeModeManager.available_node_ids())
	map_view.node_selected.connect(on_node_selected)
	root_box.add_child(map_view)
	var bottom := HFlowContainer.new()
	bottom.alignment = FlowContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override("h_separation", 8)
	bottom.add_theme_constant_override("v_separation", 8)
	root_box.add_child(bottom)
	bottom.add_child(_button("−", map_view.zoom_out, false, 58))
	bottom.add_child(_button("CENTRALIZAR", map_view.center_map, false, 210))
	bottom.add_child(_button("+", map_view.zoom_in, false, 58))
	bottom.add_child(_button("NOVA RUN", Callable(self, "confirm_new_run"), false, 180))
	if OS.is_debug_build():
		bottom.add_child(_button("DEBUG", Callable(self, "show_debug"), false, 140))
	for child: Control in bottom.get_children():
		child.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var route_legend := _label(
		"CONTROLE — margem maior   •   TÉCNICA — domínio   •   PRESSÃO — risco e recompensa   •   ♥ recupera fôlego",
		11,
		COLOR_MUTED,
	)
	route_legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_box.add_child(route_legend)

func on_node_selected(node_id: String) -> void:
	var node: Dictionary = {}
	var run: Dictionary = ChallengeModeManager.current_run()
	for node_value: Variant in Dictionary(run.get("map", {})).get("nodes", []):
		if node_value is Dictionary and String(Dictionary(node_value).get("id", "")) == node_id:
			node = Dictionary(node_value)
			break
	if node.is_empty():
		return
	if String(node.get("kind", "")) == "recovery":
		var recovery_result: Dictionary = ChallengeModeManager.collect_recovery_node(node_id)
		show_map()
		show_reward_notice(recovery_result)
		return
	if String(node.get("kind", "")) == "reward":
		var reward_result: Dictionary = ChallengeModeManager.collect_reward_node(node_id)
		show_map()
		show_reward_notice(reward_result)
		return
	var challenge: Dictionary = ChallengeModeManager.select_node(node_id)
	if challenge.is_empty():
		return
	var dialog := _app_root.call("_modal_panel", Vector2(590, 650)) as PanelContainer
	var scroll: ScrollContainer = TOUCH_SCROLL.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dialog.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 12)
	scroll.add_child(box)
	box.add_child(_label("%s  %s" % [String(challenge.get("icon", "◆")), String(challenge.get("name", "DESAFIO")).to_upper()], 28, COLOR_TEXT))
	box.add_child(_label(
		"%s  •  ROTA %s  •  %s" % [
			String(challenge.get("family_name", challenge.get("category", "Precisão"))).to_upper(),
			String(challenge.get("route_label", "CONTROLE")),
			String(challenge.get("role", "prática")).to_upper(),
		],
		12,
		Color(String(challenge.get("route_color", "#23d8e6"))),
	))
	var difficulty: Dictionary = challenge.get("difficulty", {})
	box.add_child(_label(
		"EXECUÇÃO %d/5  •  PLANO %d/5  •  PRESSÃO %d/5  •  REGRAS %d/5" % [
			int(difficulty.get("execution", 1)),
			int(difficulty.get("planning", 1)),
			int(difficulty.get("pressure", 1)),
			int(difficulty.get("restrictions", 1)),
		],
		12,
		COLOR_CYAN,
	))
	var sector_rule_text := _label(
		"REGRA DO SETOR • %s\n%s" % [
			String(challenge.get("sector_rule_name", "Linha de Ouro")).to_upper(),
			String(challenge.get("sector_rule_description", "")),
		],
		12,
		COLOR_GOLD,
	)
	sector_rule_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(sector_rule_text)
	var objective := _label(String(challenge.get("objective", "Conclua o objetivo.")), 17, COLOR_TEXT)
	objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(objective)
	var failure_condition := _label(
		"RISCO: " + String(challenge.get("failure_condition", "A prova termina quando as tacadas acabam.")),
		13,
		COLOR_GOLD,
	)
	failure_condition.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(failure_condition)
	var hint_label := _label(
		String(challenge.get("hint", ChallengeContent.hint(String(challenge.get("type", "precision"))))),
		14,
		COLOR_MUTED,
	)
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(hint_label)
	var limits := "TACADAS %d" % int(challenge.get("shot_limit", 0))
	if int(challenge.get("time_limit", 0)) > 0:
		limits += "  •  TEMPO %ds" % int(challenge.time_limit)
	box.add_child(_label(limits, 15, COLOR_GOLD))
	var target_text := _number_list_text(challenge.get("target_numbers", []))
	var obstacle_count := Array(Dictionary(challenge.get("layout", {})).get("obstacles", [])).size()
	box.add_child(_label(
		"ALVOS: %s%s" % [
			target_text,
			"  •  OBSTÁCULOS ESTÁTICOS: %d" % obstacle_count if obstacle_count > 0 else "",
		],
		14,
		COLOR_CYAN,
	))
	var modifiers: Array = challenge.get("modifiers", [])
	if modifiers.is_empty():
		box.add_child(_label("SEM MODIFICADORES", 13, COLOR_MUTED))
	else:
		for modifier_value: Variant in modifiers:
			var modifier: Dictionary = ChallengeContent.modifier_data(String(modifier_value))
			box.add_child(_label("• %s — %s" % [String(modifier.get("name", modifier_value)), String(modifier.get("description", ""))], 13, COLOR_MUTED))
	var reward: Dictionary = challenge.get("reward", {})
	var criteria: Array = challenge.get("star_criteria", [])
	for criterion_index in range(criteria.size()):
		var criterion_label := _label(
			"%s  %s" % ["★".repeat(criterion_index + 1), String(criteria[criterion_index])],
			12,
			COLOR_MUTED,
			HORIZONTAL_ALIGNMENT_LEFT,
		)
		criterion_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(criterion_label)
	var active_run: Dictionary = ChallengeModeManager.current_run()
	box.add_child(_label("FÔLEGO %d/%d  •  UMA FALHA CONSOME 1" % [int(active_run.get("breath", 3)), int(active_run.get("max_breath", 3))], 13, COLOR_GOLD))
	box.add_child(_label("ATÉ +%d MOEDAS  •  +%d XP" % [int(reward.get("coins", 0)), int(reward.get("xp", 0))], 16, COLOR_GOLD))
	box.add_child(_button("JOGAR", Callable(_app_root, "_start_selected_challenge"), true))
	box.add_child(_button("TREINAR ESTA MESA", func() -> void: _app_root.call("_start_challenge_training", challenge)))
	box.add_child(_button("VOLTAR AO MAPA", Callable(_app_root, "_close_modal")))

func start_selected() -> void:
	var challenge: Dictionary = ChallengeModeManager.current_challenge()
	if challenge.is_empty():
		_app_root.call("_close_modal")
		show_map()
		return
	_app_root.call("_close_modal")
	_app_root.set("current_mode", &"challenge")
	_app_root.set("challenge_match_active", true)
	_app_root.set("challenge_training_active", false)
	_app_root.set("story_match_active", false)
	_app_root.set("tournament_match_active", false)
	_app_root.set("career_match_active", false)
	var sector_theme: Dictionary = ChallengeContent.sector_theme(
		int(ChallengeModeManager.current_run().get("seed", 0)),
		int(challenge.get("sector", 1)),
	)
	_app_root.set("current_region", {
		"id": "challenge",
		"name": String(sector_theme.name),
		"room": String(sector_theme.name),
		"felt": "#127b91",
		"rail": "#35144e",
		"accent": String(sector_theme.color),
		"difficulty": &"normal",
	})
	_app_root.set("current_npc", {
		"id": "challenge_core",
		"name": "NÚCLEO INFINITO",
		"rank": 1,
		"reward": 0,
		"difficulty": &"normal",
		"personality": &"strategic",
		"portrait": 0,
		"win": "Rota estabilizada.",
		"loss": "A run terminou.",
	})
	_app_root.call("show_match")

func start_training(challenge: Dictionary) -> void:
	if challenge.is_empty():
		return
	var previous_config: Dictionary = _app_root.get("challenge_training_config")
	if previous_config != challenge:
		_app_root.set("challenge_training_failures", 0)
	_app_root.set("challenge_training_config", challenge.duplicate(true))
	_app_root.call("_close_modal")
	_app_root.set("challenge_match_active", false)
	_app_root.set("challenge_training_active", true)
	_app_root.set("story_match_active", false)
	_app_root.set("career_match_active", false)
	_app_root.set("tournament_match_active", false)
	_app_root.set("current_mode", &"challenge")
	_app_root.set("current_region", {
		"id": "challenge_training",
		"name": "Treino de desafios",
		"room": "Treino",
		"felt": "#127b91",
		"rail": "#35144e",
		"accent": "#58e39b",
		"difficulty": &"normal",
	})
	_app_root.set("current_npc", {
		"id": "challenge_training",
		"name": "TREINO",
		"rank": 1,
		"reward": 0,
		"difficulty": &"normal",
		"personality": &"strategic",
		"portrait": 0,
		"win": "Técnica dominada.",
		"loss": "Tente de novo.",
	})
	_app_root.call("show_match")

func demonstrate_training() -> void:
	var training_config: Dictionary = _app_root.get("challenge_training_config")
	start_training(training_config)
	var training_game := _app_root.get("game") as PoolSimulation
	if training_game == null:
		return
	training_game.controls_locked = true
	training_game.paused = true
	training_game.status_changed.emit("TREINADOR • preparando uma tacada válida…")
	var current_cue: Dictionary = _app_root.get("current_cue")
	var shot: Dictionary = await ChallengeDemonstration.find_first_shot(
		training_config.duplicate(true),
		current_cue.duplicate(true),
		_app_root.get_tree(),
		func() -> bool:
			return (
				not is_instance_valid(training_game)
				or _app_root.get("game") != training_game
				or not bool(_app_root.get("challenge_training_active"))
			),
	)
	if (
		not is_instance_valid(training_game)
		or _app_root.get("game") != training_game
		or not bool(_app_root.get("challenge_training_active"))
	):
		return
	training_game.paused = _app_root.get("modal") != null
	while training_game.paused:
		await _app_root.get_tree().process_frame
		if not is_instance_valid(training_game) or _app_root.get("game") != training_game:
			return
	training_game.controls_locked = false
	if shot.is_empty():
		training_game.status_changed.emit("O treinador não encontrou uma demonstração segura nesta mesa. Consulte a dica e tente outra linha.")
		return
	training_game._execute_shot(float(shot.angle), float(shot.power), Vector2(shot.spin))

func start_new_run() -> void:
	_app_root.call("_close_modal")
	ChallengeModeManager.abandon_run()
	ChallengeModeManager.start_checkpoint_run()
	_app_root.call("show_challenge_map")

func show_hint() -> void:
	_app_root.call("_close_modal")
	var game := _app_root.get("game") as PoolSimulation
	if game == null:
		return
	game.paused = true
	var dialog := _app_root.call("_modal_panel", Vector2(540, 490)) as PanelContainer
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	dialog.add_child(box)
	box.add_child(_label("OBJETIVO E DICA", 24, COLOR_CYAN))
	var challenge: Dictionary = game.challenge_config
	for text_value: String in [
		String(challenge.get("objective", "")),
		String(challenge.get("hint", ChallengeContent.hint(String(challenge.get("type", "precision"))))),
	]:
		var detail := _label(text_value, 16, COLOR_TEXT)
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(detail)
	var training_active := bool(_app_root.get("challenge_training_active"))
	if game._mode_finished and training_active:
		box.add_child(_button(
			"REPETIR TREINO",
			func() -> void: _app_root.call("_start_challenge_training", _app_root.get("challenge_training_config")),
			true,
		))
	else:
		box.add_child(_button("CONTINUAR", Callable(_app_root, "_resume_match"), true))

func abandon_run() -> void:
	_app_root.call("_close_modal")
	var game := _app_root.get("game") as PoolSimulation
	if game != null:
		game.paused = false
	ChallengeModeManager.abandon_run()
	_app_root.set("challenge_match_active", false)
	_app_root.set("challenge_training_active", false)
	_app_root.call("show_main_menu")

func finish_training(success: bool) -> void:
	var failures := int(_app_root.get("challenge_training_failures"))
	if not success:
		failures += 1
		_app_root.set("challenge_training_failures", failures)
	var game := _app_root.get("game") as PoolSimulation
	var training_config: Dictionary = _app_root.get("challenge_training_config")
	var message := (
		"Você cumpriu as regras. O treino não altera a run nem concede recompensas."
		if success
		else (game.challenge_failure_reason if game != null else "Objetivo não concluído.")
	)
	var extra_actions: Array[Dictionary] = [
		{"label":"OBJETIVO E DICA", "action":Callable(_app_root, "_show_challenge_hint")},
	]
	if failures >= 1:
		message += " • DICA: " + String(training_config.get("hint", ChallengeContent.hint(String(training_config.get("type", "precision")))))
	if failures >= 3:
		extra_actions.append({"label":"DEMONSTRAR TACADA", "action":Callable(_app_root, "_demonstrate_challenge_training")})
	_app_root.call("_show_premium_match_result", success, 0, 0, {}, {
		"mode":"TREINO DO CIRCUITO", "headline":"TREINO CONCLUÍDO" if success else "TENTE NOVAMENTE",
		"note":message, "opponent":"TREINADOR", "coins":0, "xp":0,
		"stats":[
			{"label":"TENTATIVAS", "value":str(failures + 1), "icon":"●"},
			{"label":"RESULTADO", "value":"CONCLUÍDO" if success else "INCOMPLETO", "icon":"✓" if success else "×"},
			{"label":"RECOMPENSAS", "value":"SEM SAVE", "icon":"◆"},
		],
		"replay_label":"REPETIR TREINO", "replay_action":Callable(_app_root, "_start_challenge_training").bind(training_config),
		"continue_label":"VOLTAR AO MAPA", "continue_action":Callable(self, "_close_and_call").bind(&"show_challenge_map"),
		"extra_actions":extra_actions,
	})

func confirm_new_run() -> void:
	var dialog := _app_root.call("_modal_panel", Vector2(500, 300)) as PanelContainer
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 15)
	dialog.add_child(box)
	box.add_child(_label("NOVA RUN", 28, COLOR_GOLD))
	var warning := _label(
		"A run atual será encerrada. Recordes, estrelas e recompensas já recebidas permanecem.",
		16,
		COLOR_TEXT,
	)
	warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(warning)
	box.add_child(_button("COMEÇAR NOVA RUN", Callable(self, "start_new_run"), true))
	box.add_child(_button("CANCELAR", Callable(_app_root, "_close_modal")))

func show_reward_notice(result: Dictionary) -> void:
	if not bool(result.get("ok", false)):
		return
	var dialog := _app_root.call("_modal_panel", Vector2(440, 250)) as PanelContainer
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	dialog.add_child(box)
	var recovered := bool(result.get("recovery_node", false))
	box.add_child(_label("FÔLEGO RECUPERADO" if recovered else "RECOMPENSA COLETADA", 25, COLOR_GOLD))
	var notice_text := (
		"FÔLEGO %d/%d" % [int(result.get("breath", 3)), SAVE_DATA.MAX_BREATH]
		if recovered
		else "+%d MOEDAS" % int(result.get("coins", 0))
	)
	if recovered and int(result.get("restored", 0)) == 0:
		notice_text = "FÔLEGO JÁ ESTAVA COMPLETO"
	box.add_child(_label(notice_text, 20, COLOR_TEXT))
	box.add_child(_button("CONTINUAR", Callable(_app_root, "_close_modal"), true))

func show_debug() -> void:
	var dialog := _app_root.call("_modal_panel", Vector2(570, 520)) as PanelContainer
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 11)
	dialog.add_child(box)
	box.add_child(_label("DEBUG • DESAFIO PROCEDURAL", 24, COLOR_CYAN))
	var run: Dictionary = ChallengeModeManager.current_run()
	var map_validation: Dictionary = ChallengeMapGenerator.validate(run.get("map", {}))
	box.add_child(_label(
		"SEED %d  •  SETOR %d  •  MAPA %s" % [
			int(run.get("seed", 0)),
			int(run.get("sector", 1)),
			"VÁLIDO" if bool(map_validation.get("valid", false)) else "INVÁLIDO",
		],
		14,
		COLOR_TEXT,
	))
	box.add_child(_button("REGERAR SETOR (+1 SEED)", func() -> void:
		ChallengeModeManager.regenerate_current_sector()
		_close_and_call("show_challenge_map")
	))
	for amount: int in [100, 500, 1000]:
		box.add_child(_button(
			"VALIDAR %d MAPAS" % amount,
			Callable(self, "run_debug_batch").bind(amount),
		))
	box.add_child(_button("FECHAR", Callable(_app_root, "_close_modal")))

func run_debug_batch(amount: int) -> void:
	var report: Dictionary = ChallengeModeManager.debug_generate_batch(amount)
	print("CHALLENGE DEBUG: %s" % JSON.stringify(report))
	_app_root.call("_close_modal")
	var dialog := _app_root.call("_modal_panel", Vector2(480, 280)) as PanelContainer
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	dialog.add_child(box)
	box.add_child(_label("VALIDAÇÃO CONCLUÍDA", 24, COLOR_CYAN))
	box.add_child(_label(
		"%d provas  •  %d inválidas  •  %d fallbacks\n%d impressões  •  %d estruturas semânticas\n%.3f ms por prova" % [
			int(report.requested),
			int(report.invalid),
			int(report.fallbacks),
			int(report.unique_signatures),
			int(report.get("unique_semantic_keys", 0)),
			float(report.get("average_ms", 0.0)),
		],
		16,
		COLOR_TEXT,
	))
	box.add_child(_button("OK", Callable(_app_root, "_close_modal"), true))

func complete_match(player_won: bool, pocketed_count: int) -> Dictionary:
	var game := _app_root.get("game") as PoolSimulation
	var performance: Dictionary = (
		game.get_challenge_result(player_won)
		if game != null
		else {"success": player_won, "pocketed": pocketed_count}
	)
	var mission_context: Dictionary = game.get_mission_match_snapshot(player_won) if game != null else {}
	mission_context.merge(performance, true)
	mission_context.completed = true
	mission_context.won = player_won
	mission_context.pocketed = pocketed_count
	mission_context.game_mode = "challenge"
	mission_context.event_id = _app_root.get("_progression_match_event_id")
	var mission_progress: Array[Dictionary] = MissionManager.record_activity("challenge", mission_context)
	var failed_config: Dictionary = game.challenge_config.duplicate(true) if game != null else {}
	var result: Dictionary = ChallengeModeManager.complete_current(performance)
	_app_root.set("challenge_match_active", false)
	_app_root.set("challenge_training_active", false)
	return {
		"performance": performance,
		"failed_config": failed_config,
		"result": result,
		"mission_progress": mission_progress,
	}

func finish_match(player_won: bool, pocketed_count: int) -> void:
	var completion := complete_match(player_won, pocketed_count)
	var performance: Dictionary = completion.performance
	var failed_config: Dictionary = completion.failed_config
	var result: Dictionary = completion.result
	var mission_progress: Array[Dictionary] = completion.mission_progress
	SaveService.record_recent_match(player_won, pocketed_count, {
		"event_id":String(_app_root.get("_progression_match_event_id")),
		"mode_id":"challenge",
		"mode_label":"Circuito Infinito",
		"opponent":"Desafio",
		"coins":int(result.get("coins", 0)),
	})
	var run_ended := bool(result.get("run_ended", false))
	var stars := int(result.get("stars", 0))
	var note := String(result.get("feedback", "DESAFIO CONCLUÍDO")) if player_won else String(performance.get("failure_reason", "Objetivo não concluído."))
	if bool(result.get("sector_advanced", false)):
		note += " • CHECKPOINT ATUALIZADO"
	if not String(result.get("cosmetic", "")).is_empty():
		var cosmetic: Dictionary = CosmeticData.item(String(result.cosmetic))
		note += " • VISUAL: %s" % String(cosmetic.get("name", "RECOMPENSA")).to_upper()
	var replay_action := Callable(_app_root, "_return_to_menu")
	var continue_action := Callable(self, "_close_and_call").bind(&"show_challenge_map")
	var replay_label := "MENU PRINCIPAL"
	var continue_label := "CONTINUAR NO MAPA"
	var extra_actions: Array[Dictionary] = []
	if not player_won and not run_ended:
		replay_action = Callable(self, "_close_and_call").bind(&"_start_selected_challenge")
		replay_label = "REPETIR A MESA"
		continue_label = "ESCOLHER OUTRA ROTA"
		extra_actions.append({"label":"TREINAR ESTA MESA", "action":Callable(_app_root, "_start_challenge_training").bind(failed_config)})
		extra_actions.append({"label":"MENU PRINCIPAL", "action":Callable(_app_root, "_return_to_menu")})
	elif not player_won:
		note += " • RECOMPENSAS ANTERIORES PRESERVADAS"
		replay_action = Callable(_app_root, "_start_challenge_training").bind(failed_config)
		replay_label = "TREINAR ESTA MESA"
		continue_action = func() -> void:
			_app_root.call("_close_modal")
			ChallengeModeManager.start_checkpoint_run()
			_app_root.call("show_challenge_map")
		continue_label = "NOVA RUN"
		extra_actions.append({"label":"MENU PRINCIPAL", "action":Callable(_app_root, "_return_to_menu")})
	_app_root.call("_show_premium_match_result", player_won, pocketed_count, int(result.get("coins", 0)), {
		"xp_awarded":int(result.get("xp", 0)),
		"mission_progress":mission_progress,
	}, {
		"mode":"CIRCUITO INFINITO", "headline":"DESAFIO CONCLUÍDO" if player_won else ("RUN ENCERRADA" if run_ended else "TENTATIVA ENCERRADA"),
		"note":note, "opponent":"DESAFIO",
		"stats":[
			{"label":"PONTOS", "value":str(int(result.get("score", 0))), "icon":"◆"},
			{"label":"ESTRELAS", "value":"%d/3" % stars, "icon":"★"},
			{"label":"FÔLEGO", "value":"%d/%d" % [int(result.get("breath", 0)), SAVE_DATA.MAX_BREATH], "icon":"●"},
		],
		"replay_label":replay_label, "replay_action":replay_action,
		"continue_label":continue_label, "continue_action":continue_action,
		"extra_actions":extra_actions,
	})

func _close_and_call(method: StringName) -> void:
	_app_root.call("_close_modal")
	_app_root.call(method)

func _label(
	text_value: String,
	font_size: int,
	color: Color,
	text_alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER,
) -> Label:
	return _app_root.call("_label", text_value, font_size, color, text_alignment) as Label

func _button(
	text_value: String,
	action: Callable,
	primary: bool = false,
	minimum_width: float = 150.0,
) -> Button:
	return _app_root.call("_button", text_value, action, primary, minimum_width) as Button

static func _number_list_text(value: Variant) -> String:
	if not value is Array:
		return ""
	var labels := PackedStringArray()
	for number_value: Variant in value:
		labels.append(str(int(number_value)))
	return ", ".join(labels)
