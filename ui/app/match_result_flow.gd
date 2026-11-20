class_name MatchResultFlow
extends RefCounted
## Resolve recompensas e apresenta o resultado sem concentrar o fluxo na cena raiz.

var _app_root: Control

func _init(app_root: Control) -> void:
	_app_root = app_root

func finish(player_won: bool, pocketed_count: int) -> void:
	var league_match: bool = _app_root.get("current_mode") == &"career_match"
	if not league_match and not bool(_app_root.get("career_match_active")):
		_publish_event_activity(player_won, pocketed_count)
	if bool(_app_root.get("challenge_training_active")):
		_app_root.call("_finish_challenge_training", player_won)
		return
	if bool(_app_root.get("challenge_match_active")):
		_app_root.call("_finish_challenge_match", player_won, pocketed_count)
		return
	if league_match or bool(_app_root.get("career_match_active")):
		_app_root.call("_finish_career_match", player_won, pocketed_count)
		return
	if bool(_app_root.get("tournament_match_active")):
		_app_root.call("_finish_tournament_match", player_won, pocketed_count)
		return
	var story_match_active: bool = _app_root.get("story_match_active")
	var current_npc: Dictionary = _app_root.get("current_npc")
	var current_region: Dictionary = _app_root.get("current_region")
	var current_mode: StringName = _app_root.get("current_mode")
	var online_match := MultiplayerManager.active
	var editor_story_test := story_match_active and bool(_app_root.get("_editor_story_unlock_all"))
	var already_defeated: bool = bool(SaveService.data.defeated_npcs.has(String(current_npc.id)))
	var first_story_victory: bool = story_match_active and player_won and not already_defeated and not editor_story_test
	var district_completed_now: bool = first_story_victory and int(current_npc.rank) == 10
	var ending_definition: Dictionary = {}
	var xp_result: Dictionary = {}
	var reward := 0
	var granted_coins := 0
	if not online_match and current_mode not in [&"practice", &"lan_versus"] and not editor_story_test and player_won:
		if story_match_active:
			reward = int(current_npc.reward) if not already_defeated else EconomyBalance.rematch_reward(int(current_npc.reward))
			if district_completed_now:
				reward += int(current_region.completion_bonus)
		elif bool(_app_root.call("_is_special_mode")):
			reward = int(_app_root.call("_special_mode_reward"))
		else:
			reward = EconomyBalance.quick_match_reward(_app_root.call("_rival_difficulty_for_match"))
	if editor_story_test:
		pass
	elif story_match_active:
		var story_context: Dictionary = _app_root.call("_match_progression_context", player_won, pocketed_count)
		story_context["activity_id"] = "story_match"
		granted_coins = SaveService.record_match(player_won, pocketed_count, reward, false, _recent_match_details("story_match", "Modo História"))
		xp_result = ProgressionManager.award_activity("story_match", story_context, String(_app_root.get("_progression_match_event_id")))
		if first_story_victory:
			SaveService.record_story_victory(current_npc, GameContent.region_index(current_region))
			if String(current_npc.id) == "n59":
				ending_definition = SaveService.resolve_story_ending()
	elif online_match:
		SaveService.record_recent_match(player_won, pocketed_count, _recent_match_details(
			"online_%s" % String(current_mode),
			"Online • %s" % String(_app_root.call("_current_mode_name")),
		).merged({"online":true}, true))
	elif bool(_app_root.call("_is_special_mode")):
		var challenge_context: Dictionary = _app_root.call("_match_progression_context", player_won, pocketed_count)
		challenge_context["activity_id"] = String(current_mode)
		granted_coins = SaveService.record_challenge(player_won, pocketed_count, reward, false, _recent_match_details(String(current_mode), String(_app_root.call("_current_mode_name"))))
		xp_result = ProgressionManager.award_activity(String(current_mode), challenge_context, String(_app_root.get("_progression_match_event_id")))
	elif current_mode not in [&"practice", &"lan_versus"]:
		var match_context: Dictionary = _app_root.call("_match_progression_context", player_won, pocketed_count)
		match_context["activity_id"] = "quick_match"
		granted_coins = SaveService.record_match(player_won, pocketed_count, reward, false, _recent_match_details("quick_match", "Partida rápida"))
		xp_result = ProgressionManager.award_activity("quick_match", match_context, String(_app_root.get("_progression_match_event_id")))
	_show_shared_result(player_won, pocketed_count, granted_coins, xp_result, ending_definition, editor_story_test, district_completed_now)

func _recent_match_details(mode_id: String, mode_label: String) -> Dictionary:
	var current_npc: Dictionary = _app_root.get("current_npc")
	var opponent := String(current_npc.get("name", "Adversário"))
	if MultiplayerManager.active:
		opponent = String(MultiplayerManager.remote_profile.get("name", opponent))
	return {
		"event_id": String(_app_root.get("_progression_match_event_id")),
		"mode_id": mode_id,
		"mode_label": mode_label,
		"opponent": opponent,
	}

func _show_shared_result(player_won: bool, pocketed_count: int, granted_coins: int, xp_result: Dictionary, ending_definition: Dictionary, editor_story_test: bool, district_completed_now: bool) -> void:
	var story_match_active: bool = _app_root.get("story_match_active")
	var current_npc: Dictionary = _app_root.get("current_npc")
	var current_mode: StringName = _app_root.get("current_mode")
	var online_match := MultiplayerManager.active
	var earned_coins := 0 if editor_story_test or online_match or current_mode in [&"practice", &"lan_versus"] else granted_coins
	var options: Dictionary = {}
	if story_match_active:
		options["mode"] = "MODO HISTÓRIA"
		options["note"] = String(ending_definition.get("body", current_npc.get("win" if player_won else "loss", "")))
		options["headline"] = String(ending_definition.get("title", "DISTRITO CONCLUÍDO" if district_completed_now else ("VITÓRIA" if player_won else "DERROTA")))
		options["replay_label"] = "JOGAR NOVAMENTE" if player_won else "TENTAR NOVAMENTE"
		options["continue_label"] = "CONTINUAR HISTÓRIA" if player_won else "MENU PRINCIPAL"
		options["continue_action"] = Callable(_app_root, "_continue_story_after_match") if player_won else Callable(_app_root, "_return_to_menu")
		if editor_story_test:
			options["note"] = String(options["note"]) + " • SESSÃO DO EDITOR SEM SAVE"
	elif online_match:
		options["note"] = "PARTIDA AMISTOSA • SEM RECOMPENSAS"
		options["show_replay"] = true
		options["replay_label"] = "PEDIR REVANCHE"
		options["replay_action"] = Callable(MultiplayerManager, "request_rematch")
		options["online_rematch"] = true
		options["continue_label"] = "SAIR DA SALA"
		if current_mode == &"mode_61":
			var online_game := _app_root.get("game") as PoolSimulation
			if online_game != null:
				var point_result: Dictionary = online_game.get_point_race_result()
				var is_draw := bool(point_result.get("draw", false))
				var scores: Array = point_result.get("scores", [0, 0])
				var runs: Array = point_result.get("largest_runs", [0, 0])
				var local_index := online_game.local_player
				var rival_index := 1 - local_index
				var elapsed := roundi(float(point_result.get("elapsed_seconds", 0.0)))
				options["score"] = [int(scores[local_index]), int(scores[rival_index])]
				options["draw"] = is_draw
				if is_draw:
					options["headline"] = "EMPATE"
				options["note"] = "MODO 61 ONLINE • META %d • %02d:%02d • SEM RECOMPENSAS" % [int(point_result.get("target", 61)), floori(float(elapsed) / 60.0), elapsed % 60]
				options["stats"] = [
					{"label":"BOLAS ENCAÇAPADAS", "value":str(pocketed_count), "icon":"●"},
					{"label":"MAIOR SEQUÊNCIA", "value":str(int(runs[local_index])), "icon":"◆"},
					{"label":"RESULTADO", "value":"EMPATE" if is_draw else ("VENCEU" if player_won else "PERDEU"), "icon":"=" if is_draw else ("✓" if player_won else "×")},
				]
	elif current_mode == &"mode_61":
		var game := _app_root.get("game") as PoolSimulation
		if game != null:
			var point_result: Dictionary = game.get_point_race_result()
			var is_draw := bool(point_result.get("draw", false))
			var scores: Array = point_result.get("scores", [0, 0])
			var runs: Array = point_result.get("largest_runs", [0, 0])
			var elapsed := roundi(float(point_result.get("elapsed_seconds", 0.0)))
			options["score"] = [int(scores[0]), int(scores[1])]
			options["draw"] = is_draw
			if is_draw:
				options["headline"] = "EMPATE"
			options["note"] = "META %d • DURAÇÃO %02d:%02d" % [int(point_result.get("target", 61)), floori(float(elapsed) / 60.0), elapsed % 60]
			options["stats"] = [
				{"label":"BOLAS ENCAÇAPADAS", "value":str(pocketed_count), "icon":"●"},
				{"label":"MAIOR SEQUÊNCIA", "value":str(int(runs[0])), "icon":"◆"},
				{"label":"RESULTADO", "value":"EMPATE" if is_draw else ("VENCEU" if player_won else "PERDEU"), "icon":"=" if is_draw else ("✓" if player_won else "×")},
			]
	elif current_mode == &"lucky_ball":
		var lucky_game := _app_root.get("game") as PoolSimulation
		if lucky_game != null:
			var lucky_result := lucky_game.get_lucky_ball_snapshot()
			var lucky_scores: Array = lucky_result.get("scores", [0, 0])
			options["score"] = [int(lucky_scores[0]), int(lucky_scores[1])]
			options["note"] = "PLACAR FINAL • BOLA DA SORTE"
			options["stats"] = [
				{"label":"BOLAS-ALVO", "value":str(pocketed_count), "icon":"●"},
				{"label":"PONTOS", "value":str(int(lucky_scores[0])), "icon":"◆"},
				{"label":"RESULTADO", "value":"VENCEU" if player_won else "PERDEU", "icon":"✓" if player_won else "×"},
			]
	elif bool(_app_root.call("_is_special_mode")):
		options["note"] = "OBJETIVO CUMPRIDO" if player_won else "OBJETIVO NÃO CONCLUÍDO"
	_app_root.call("_show_premium_match_result", player_won, pocketed_count, earned_coins, xp_result, options)

func _publish_event_activity(player_won: bool, pocketed_count: int) -> void:
	var current_mode: StringName = _app_root.get("current_mode")
	if bool(_app_root.get("challenge_training_active")) or current_mode == &"practice":
		return
	var operation_id := String(_app_root.get("_progression_match_event_id"))
	if operation_id.is_empty():
		operation_id = String(_app_root.call("_new_progression_event_id", String(current_mode)))
	EventManager.record_gameplay_event(&"match_finished", {
		"completed":true,
		"won":player_won,
		"pocketed":maxi(0, pocketed_count),
		"mode_id":String(current_mode),
		"online":MultiplayerManager.active,
	}, operation_id)
