class_name AppLaunchRunner
extends RefCounted
## Isola rotas de automação, smokes e capturas do bootstrap de produção.

var _app_root: Control

func _init(app_root: Control) -> void:
	_app_root = app_root

func handle(launch_args: Array) -> bool:
	_app_root.set("_automated_preview", _is_automation_launch(launch_args))
	if await _handle_smoke(launch_args):
		return true
	if await _handle_simple_visual(launch_args):
		return true
	return await _handle_custom_visual(launch_args)

func _handle_smoke(launch_args: Array) -> bool:
	if _has(launch_args, "result-modes-smoke"):
		await _run_result_modes_smoke()
		return true
	if _has(launch_args, "ai-opening-cue-smoke"):
		await _run_ai_opening_cue_smoke()
		return true
	if _has(launch_args, "lucky-ball-smoke"):
		await _run_lucky_ball_smoke()
		return true
	if _has(launch_args, "mission-smoke"):
		await _run_mission_smoke()
		return true
	if _has(launch_args, "mission-reload-smoke"):
		await _run_mission_reload_smoke()
		return true
	if _has(launch_args, "inventory-smoke"):
		await _run_inventory_smoke()
		return true
	if _has(launch_args, "career-reload-smoke"):
		await _run_career_reload_smoke()
		return true
	if _has(launch_args, "challenge-reload-smoke"):
		await _run_challenge_reload_smoke()
		return true
	if _has(launch_args, "progression-reload-smoke"):
		await _run_progression_reload_smoke()
		return true
	if _has(launch_args, "profile-reload-smoke"):
		await _run_profile_reload_smoke()
		return true
	if _has(launch_args, "music-reload-smoke"):
		await _run_music_reload_smoke()
		return true
	if _has(launch_args, "music-integration-smoke"):
		await _run_music_integration_smoke()
		return true
	if _has(launch_args, "progression-integration-smoke"):
		await _run_progression_integration_smoke()
		return true
	if _has(launch_args, "profile-integration-smoke"):
		await _run_profile_integration_smoke()
		return true
	if _has(launch_args, "challenge-integration-smoke"):
		await _run_challenge_integration_smoke()
		return true
	if _has(launch_args, "tournament-integration-smoke"):
		await _run_tournament_integration_smoke()
		return true
	if _has(launch_args, "career-integration-smoke"):
		await _run_career_integration_smoke()
		return true
	var smoke_routes: Array = [
	]
	for route: Array in smoke_routes:
		if _has(launch_args, String(route[0])):
			await _app_root.call(StringName(route[1]))
			return true
	if _has(launch_args, "reference-opening-smoke"):
		await _run_reference_opening_smoke(_has(launch_args, "capture-ui"))
		return true
	if _has(launch_args, "ui-translation-smoke"):
		_app_root.call("show_main_menu")
		await _run_translation_refresh_smoke()
		return true
	if _has(launch_args, "roulette-smoke"):
		_app_root.call("show_roulette")
		var safe_root := _app_root.get("safe_root") as Control
		var roulette_view := safe_root.find_child("RouletteScreen", true, false) as RouletteScreen
		var roulette_ok := roulette_view != null and bool(await roulette_view.run_smoke_test())
		_app_root.get_tree().quit(0 if roulette_ok else 1)
		return true
	if _has(launch_args, "pc-input-smoke"):
		_app_root.call("show_match")
		var pc_game := _game()
		pc_game._opening_player_override = 0
		pc_game.new_match()
		await _run_pc_input_smoke_test()
		return true
	if _has(launch_args, "special-rival-smoke"):
		_app_root.call("_start_special_mode", &"arcade")
		await _run_special_rival_smoke_test()
		return true
	if _has(launch_args, "mode61-smoke"):
		_app_root.call("_start_special_mode", &"mode_61")
		await _run_mode_61_smoke_test()
		return true
	if _has(launch_args, "online-mode61-smoke"):
		await _run_online_mode_61_smoke_test()
		return true
	if _has(launch_args, "special-modes-scroll-smoke"):
		await _run_special_modes_scroll_smoke_test()
		return true
	if _has(launch_args, "watch-master-match"):
		await _run_watch_master_match()
		return true
	if _has(launch_args, "watch-spin-test"):
		await _run_watch_spin_test()
		return true
	if _has(launch_args, "watch-cue-attributes"):
		await _run_watch_cue_attributes()
		return true
	return false

func _run_result_modes_smoke() -> void:
	var modes: Array[StringName] = [&"eight_ball", &"nine_ball", &"ten_ball", &"odd_even", &"mode_61", &"time_attack", &"precision", &"trick_shot", &"arcade", &"lucky_ball", &"practice"]
	var failed_modes: Array[String] = []
	SaveService.data = SaveService.defaults()
	SaveService.data.tutorial_complete = true
	SaveService.data.mode_61_tutorial_complete = true
	for mode: StringName in modes:
		_app_root.call("_start_mode", mode)
		var match_game := _game()
		match_game._rack_shot_number = 2
		if mode == &"mode_61":
			match_game.point_rules.scores = [61, 43]
		_app_root.call("_on_match_finished", true, 3)
		await _app_root.get_tree().create_timer(0.32).timeout
		var modal := _app_root.get("modal") as Control
		var panel := modal.find_child("PremiumMatchResultPanel", true, false) if modal != null else null
		if panel == null:
			failed_modes.append(String(mode))
		else:
			var image := _app_root.get_viewport().get_texture().get_image()
			if image.save_png("res://.tooling/result-%s.png" % mode) != OK:
				failed_modes.append("%s (captura)" % mode)
		_app_root.call("_close_modal")
	_app_root.set("_editor_story_unlock_all", true)
	_app_root.set("story_match_active", true)
	_app_root.set("current_mode", &"eight_ball")
	_app_root.set("current_region", GameContent.region("velvet"))
	_app_root.set("current_npc", GameContent.npc("n00"))
	_app_root.call("show_match")
	_app_root.call("_on_match_finished", true, 3)
	await _app_root.get_tree().create_timer(0.32).timeout
	var story_modal := _app_root.get("modal") as Control
	var story_panel := story_modal.find_child("PremiumMatchResultPanel", true, false) if story_modal != null else null
	if story_panel == null:
		failed_modes.append("story")
	else:
		var story_text := ""
		for label_node: Node in story_panel.find_children("*", "Label", true, false):
			story_text += (label_node as Label).text
		if not story_text.contains(String((_app_root.get("current_npc") as Dictionary).win)):
			failed_modes.append("story (diálogo final)")
		var story_image := _app_root.get_viewport().get_texture().get_image()
		if story_image.save_png("res://.tooling/result-story.png") != OK:
			failed_modes.append("story (captura)")
	await AudioService.shutdown_music_for_quit()
	if failed_modes.is_empty():
		print("RESULT MODES SMOKE: PASS (9 especiais, partida comum, treino e narrativa só na história)")
		_app_root.get_tree().quit(0)
	else:
		push_error("RESULT MODES SMOKE: %s" % ", ".join(failed_modes))
		_app_root.get_tree().quit(1)

func _run_ai_opening_cue_smoke() -> void:
	SaveService.data.tutorial_complete = true
	SaveService.data.mode_61_tutorial_complete = true
	var cue_failures: Array[String] = []
	var modes: Array[StringName] = [&"nine_ball", &"ten_ball", &"odd_even", &"mode_61", &"time_attack", &"precision", &"trick_shot", &"arcade"]
	for mode: StringName in modes:
		_app_root.call("_start_special_mode", mode)
		var mode_game := _game()
		mode_game._opening_player_override = 0
		mode_game._skip_opening_reveal_once = true
		mode_game.new_match()
		mode_game._rack_shot_number = 1
		mode_game._opening_placement_active = false
		if mode_game.ball_in_hand:
			mode_game._set_ball_in_hand(false)
		mode_game.queue_redraw()
		var rack_deadline := Time.get_ticks_msec() + 2200
		while mode_game._rack_preparation_active() and Time.get_ticks_msec() < rack_deadline:
			await _app_root.get_tree().process_frame
		await _app_root.get_tree().create_timer(0.15).timeout
		if mode_game._cue_sprite == null or not mode_game._cue_sprite.visible:
			cue_failures.append(String(mode))
		if DisplayServer.get_name() != "headless":
			var cue_image := _app_root.get_viewport().get_texture().get_image()
			if cue_image == null or cue_image.save_png("res://.tooling/table-cue-%s.png" % mode) != OK:
				cue_failures.append("%s (captura)" % mode)
	_app_root.call("_start_special_mode", &"precision")
	var match_game := _game()
	match_game._opening_player_override = 1
	match_game._skip_opening_reveal_once = true
	match_game.new_match()
	var deadline := Time.get_ticks_msec() + 30000
	var ai_cue_seen := false
	while Time.get_ticks_msec() < deadline and not match_game._mode_finished:
		await _app_root.get_tree().process_frame
		ai_cue_seen = ai_cue_seen or (match_game._rival_cue_sprite != null and match_game._rival_cue_sprite.visible)
		if match_game.rival_turns > 0 and not match_game._special_rival_active and not match_game._shot_active:
			break
	if match_game.ball_in_hand:
		match_game._set_ball_in_hand(false)
	match_game.queue_redraw()
	await _app_root.get_tree().create_timer(0.15).timeout
	var player_cue_seen := match_game._cue_sprite != null and match_game._cue_sprite.visible
	var turn_restored := match_game.rules.current_player == 0 and match_game._is_local_turn() and not match_game.controls_locked
	var capture_ok := true
	if DisplayServer.get_name() != "headless":
		var image := _app_root.get_viewport().get_texture().get_image()
		capture_ok = image != null and image.save_png("res://.tooling/ai-opening-player-cue.png") == OK
	await AudioService.shutdown_music_for_quit()
	if cue_failures.is_empty() and ai_cue_seen and player_cue_seen and turn_restored and capture_ok:
		print("AI OPENING CUE SMOKE: PASS • taco na mesa nos 8 modos; taco rival e retorno do jogador após abertura da IA")
		_app_root.get_tree().quit(0)
	else:
		push_error("AI OPENING CUE SMOKE: modos=%s rival=%s jogador=%s turno=%s captura=%s" % [", ".join(cue_failures), ai_cue_seen, player_cue_seen, turn_restored, capture_ok])
		_app_root.get_tree().quit(1)

func _run_lucky_ball_smoke() -> void:
	SaveService.data.tutorial_complete = true
	_app_root.call("_start_special_mode", &"lucky_ball")
	var match_game := _game()
	var lag_active := match_game._lag_active
	match_game.aim_angle = 0.0
	match_game.shot_power = 0.42
	var lag_shot_started := match_game.shoot()
	await _app_root.get_tree().physics_frame
	var lag_cue := match_game._ball_by_number(0)
	var lag_physics_started := lag_cue != null and lag_cue.velocity.length_squared() > 0.0
	match_game._opening_player_override = 0
	match_game._skip_opening_reveal_once = true
	match_game.lucky_ball_mode.roulette_duration = 0.65
	match_game.new_match()
	var reveal_deadline := Time.get_ticks_msec() + 5000
	while Time.get_ticks_msec() < reveal_deadline and not match_game.lucky_ball_mode.can_shoot():
		await _app_root.get_tree().process_frame
	var target := match_game.lucky_ball_mode.target_ball
	var active_numbers := match_game._active_object_numbers()
	var lucky_hud := (_app_root.get("safe_root") as Control).find_child("LuckyBallHUD", true, false)
	var target_ok := target > 0 and active_numbers.has(target)
	var hud_ok: bool = lucky_hud != null and lucky_hud.visible
	if match_game.ball_in_hand:
		match_game._set_ball_in_hand(false)
	var cue := match_game._ball_by_number(0)
	var target_ball := match_game._ball_by_number(target)
	if cue != null and target_ball != null:
		match_game.aim_angle = cue.position.direction_to(target_ball.position).angle()
	match_game.shot_power = 0.34
	var shot_started := match_game.shoot()
	var shot_deadline := Time.get_ticks_msec() + 18000
	while Time.get_ticks_msec() < shot_deadline and (match_game._rack_shot_number < 1 or match_game._shot_active):
		await _app_root.get_tree().process_frame
	var resolved := match_game._rack_shot_number >= 1 and match_game.lucky_ball_mode.state not in [LuckyBallGameMode.State.SHOT_IN_PROGRESS, LuckyBallGameMode.State.RESOLVING_SHOT]
	var capture_ok := true
	if DisplayServer.get_name() != "headless":
		var image := _app_root.get_viewport().get_texture().get_image()
		capture_ok = image != null and image.save_png("res://.tooling/lucky-ball-flow.png") == OK

	match_game._opening_player_override = 1
	match_game._skip_opening_reveal_once = true
	match_game.lucky_ball_mode.roulette_duration = 0.45
	match_game.new_match()
	var ai_deadline := Time.get_ticks_msec() + 35000
	var ai_shot_seen := false
	var ai_target_ok := false
	while Time.get_ticks_msec() < ai_deadline and not match_game._mode_finished:
		await _app_root.get_tree().process_frame
		if match_game._special_rival_physical_shot:
			ai_shot_seen = true
			var ai_target := match_game.lucky_ball_mode.target_ball
			var selected := match_game.ai.last_result.selected as AIShotCandidate
			ai_target_ok = ai_target > 0 and selected != null and selected.object_number == ai_target and (selected.shot_type == &"combination" or selected.target_number == ai_target)
			break
	var ai_resolution_deadline := Time.get_ticks_msec() + 18000
	while ai_shot_seen and Time.get_ticks_msec() < ai_resolution_deadline and match_game._shot_active:
		await _app_root.get_tree().process_frame
	var ai_resolved := ai_shot_seen and not match_game._shot_active and match_game._rack_shot_number >= 1
	await AudioService.shutdown_music_for_quit()
	if lag_active and lag_shot_started and lag_physics_started and target_ok and hud_ok and shot_started and resolved and capture_ok and ai_shot_seen and ai_target_ok and ai_resolved:
		print("LUCKY BALL SMOKE: PASS • disputa de saída, roleta dinâmica, alvo real, HUD, tacadas físicas do jogador e da IA, alvo exclusivo e resolução")
		_app_root.get_tree().quit(0)
	else:
		push_error("LUCKY BALL SMOKE: lag=%s lag_shot=%s lag_physics=%s target=%s hud=%s shot=%s resolved=%s capture=%s ai_shot=%s ai_target=%s ai_resolved=%s state=%s" % [lag_active, lag_shot_started, lag_physics_started, target_ok, hud_ok, shot_started, resolved, capture_ok, ai_shot_seen, ai_target_ok, ai_resolved, match_game.lucky_ball_mode.state_name()])
		_app_root.get_tree().quit(1)

func _handle_simple_visual(launch_args: Array) -> bool:
	var routes: Array = [
		["visual-test-first-run-auth", "show_first_run_auth", [true]],
		["visual-test-first-run-auth-google", "show_first_run_auth", [true]],
		["visual-test-menu", "show_main_menu", []],
		["visual-test-rewards-hub", "show_rewards_hub", []],
		["visual-test-quick-match", "show_quick_match_setup", []],
		["visual-test-progression", "show_progression", []],
		["visual-test-profile-editor", "show_profile_editor", []],
		["visual-test-trophy-room", "show_trophy_room", []],
		["visual-test-customization", "show_customization", ["table"]],
		["visual-test-match", "show_match", []],
		["visual-test-regions", "show_regions", []],
		["visual-test-story-slots", "show_story_entry", []],
		["visual-test-inventory", "show_inventory", []],
		["visual-test-powerups", "show_powerup_shop", []],
		["visual-test-coins", "show_coin_store", []],
		["visual-test-roulette", "show_roulette", []],
		["visual-test-missions", "show_missions", []],
		["visual-test-modes", "show_modes", []],
		["visual-test-online", "show_lan_lobby", []],
		["visual-test-online-room", "show_online_room_setup", []],
	]
	for route: Array in routes:
		if _has(launch_args, String(route[0])):
			_app_root.callv(StringName(route[1]), route[2])
			await _capture(launch_args)
			return true
	return false

func _handle_custom_visual(launch_args: Array) -> bool:
	if _has(launch_args, "visual-test-events"):
		var tools: RefCounted = EventManager.debug_tools
		if tools == null or not bool(tools.call("simulate_date", "2026-10-25T12:00:00Z")):
			push_error("EVENT VISUAL: ferramentas debug indisponíveis")
			_app_root.get_tree().quit(1)
			return true
		tools.call("reset_event_progress", "event_halloween_2026")
		for match_index: int in range(3):
			EventManager.record_gameplay_event(&"match_finished", {
				"completed":true,
				"won":match_index < 2,
				"pocketed":5,
				"mode_id":"eight_ball",
				"online":false,
			}, "visual-event-match-%d" % match_index)
		tools.call("complete_challenge", "event_halloween_2026", "halloween_win_5")
		_app_root.call("show_events")
		await _capture(launch_args)
		return true
	if _has(launch_args, "visual-test-online-match-result"):
		_app_root.call("show_main_menu")
		MultiplayerManager.active = true
		MultiplayerManager.is_host = false
		MultiplayerManager.local_player = 1
		MultiplayerManager.selected_mode = &"mode_61"
		MultiplayerManager.remote_profile = {"name":"Rival EOS", "avatar":12, "level":27}
		_app_root.set("current_mode", &"mode_61")
		_app_root.call("_show_premium_match_result", false, 4, 0, {}, {
			"score":[48, 61],
			"mode":"Modo 61 online",
			"note":"MODO 61 ONLINE • META 61 • 03:24 • SEM RECOMPENSAS",
			"show_replay":true,
			"replay_label":"PEDIR REVANCHE",
			"replay_action":Callable(MultiplayerManager, "request_rematch"),
			"online_rematch":true,
			"continue_label":"SAIR DA SALA",
		})
		_app_root.set("screen", &"online_match_result")
		MultiplayerManager.call("_handle_rematch_packet", PoolStateCodec.decode(PoolStateCodec.encode_rematch(1, PoolStateCodec.RematchAction.REQUEST)))
		await _capture(launch_args)
		MultiplayerManager.active = false
		MultiplayerManager.remote_profile.clear()
		return true
	if _has(launch_args, "visual-test-online-draw-result"):
		_app_root.call("show_main_menu")
		MultiplayerManager.active = true
		MultiplayerManager.is_host = true
		MultiplayerManager.local_player = 0
		MultiplayerManager.remote_profile = {"name":"Rival EOS", "avatar":12, "level":27}
		_app_root.set("current_mode", &"mode_61")
		_app_root.call("_show_premium_match_result", false, 7, 0, {}, {
			"score":[60, 60],
			"mode":"Modo 61 online",
			"note":"MODO 61 ONLINE • MESA ENCERRADA • SEM RECOMPENSAS",
			"draw":true,
			"headline":"EMPATE",
			"stats":[
				{"label":"BOLAS ENCAÇAPADAS", "value":"7", "icon":"●"},
				{"label":"MAIOR SEQUÊNCIA", "value":"4", "icon":"◆"},
				{"label":"RESULTADO", "value":"EMPATE", "icon":"="},
			],
			"show_replay":true,
			"replay_label":"PEDIR REVANCHE",
			"replay_action":Callable(MultiplayerManager, "request_rematch"),
			"online_rematch":true,
			"continue_label":"SAIR DA SALA",
		})
		_app_root.set("screen", &"online_draw_result")
		await _capture(launch_args)
		MultiplayerManager.active = false
		MultiplayerManager.remote_profile.clear()
		return true
	if _has(launch_args, "visual-test-online-social"):
		_app_root.call("show_main_menu")
		MultiplayerManager.active = true
		MultiplayerManager.is_host = true
		MultiplayerManager.local_player = 0
		MultiplayerManager.selected_mode = &"eight_ball"
		MultiplayerManager.remote_profile = {"name":"Rival EOS", "avatar":12, "level":27}
		_app_root.set("current_mode", &"eight_ball")
		_app_root.call("show_match")
		await _app_root.get_tree().process_frame
		var chat_button := _app_root.find_child("OnlineQuickChatButton", true, false) as Button
		if chat_button != null:
			chat_button.pressed.emit()
		await _capture(launch_args)
		MultiplayerManager.active = false
		MultiplayerManager.remote_profile.clear()
		return true
	if _has(launch_args, "visual-test-online-ping"):
		_app_root.call("show_main_menu")
		MultiplayerManager.active = true
		MultiplayerManager.is_host = true
		MultiplayerManager.local_player = 0
		MultiplayerManager.selected_mode = &"eight_ball"
		MultiplayerManager.remote_profile = {"name":"Rival EOS", "avatar":12, "level":27}
		_app_root.set("current_mode", &"eight_ball")
		_app_root.call("show_match")
		await _app_root.get_tree().process_frame
		MultiplayerManager.latency_milliseconds = 64
		MultiplayerManager.latency_updated.emit(64)
		_app_root.set("screen", &"online_ping")
		await _capture(launch_args)
		MultiplayerManager.active = false
		MultiplayerManager.remote_profile.clear()
		MultiplayerManager._reset_protocol_state()
		return true
	if _has(launch_args, "visual-test-online-social-message"):
		_app_root.call("show_main_menu")
		MultiplayerManager.active = true
		MultiplayerManager.is_host = true
		MultiplayerManager.local_player = 0
		MultiplayerManager.selected_mode = &"eight_ball"
		MultiplayerManager.remote_profile = {"name":"Rival EOS", "avatar":12, "level":27}
		_app_root.set("current_mode", &"eight_ball")
		_app_root.call("show_match")
		await _app_root.get_tree().process_frame
		MultiplayerManager.call("_handle_quick_chat_packet", PoolStateCodec.decode(PoolStateCodec.encode_quick_chat(1, 38)))
		_app_root.set("screen", &"online_social_message")
		await _capture(launch_args)
		MultiplayerManager.active = false
		MultiplayerManager.remote_profile.clear()
		return true
	if _has(launch_args, "visual-test-match-result"):
		_app_root.call("show_main_menu")
		_app_root.call("_show_premium_match_result", true, 7, 180, {
			"xp_awarded":95,
			"mission_progress":[
				{"id":"daily_chalk_line", "category":"daily", "title":"Traço de Giz", "before":3, "after":4, "target":4, "completed":true, "reward":"8 XP"},
				{"id":"weekly_legal_volume", "category":"weekly", "title":"Sete Noites de Disciplina", "before":27, "after":35, "target":60, "completed":false, "reward":""},
			],
		})
		_app_root.set("screen", &"match_result")
		await _capture(launch_args)
		return true
	if _has(launch_args, "visual-test-competition-hub"):
		_prepare_career_visual_state()
		_app_root.call("show_competition_hub")
		await _capture(launch_args)
		return true
	if _has(launch_args, "visual-test-settings"):
		_app_root.call("show_main_menu")
		_app_root.call("show_settings")
		_app_root.set("screen", &"settings")
		_show_settings_tab(launch_args)
		await _capture(launch_args)
		return true
	if _has(launch_args, "visual-test-accessibility"):
		SaveService.data.settings["text_scale"] = 1.15
		SaveService.data.settings["high_contrast"] = true
		_app_root.call("show_main_menu")
		_app_root.set("screen", &"accessibility_menu")
		await _capture(launch_args)
		return true
	if _has(launch_args, "visual-test-loading"):
		_app_root.call("show_main_menu")
		await _app_root.get_tree().create_timer(0.20).timeout
		LoadingManager.show_context_preview(&"default")
		await _capture(launch_args)
		return true
	if await _handle_career_visual(launch_args):
		return true
	if await _handle_challenge_visual(launch_args):
		return true
	if await _handle_match_visual(launch_args):
		return true
	if await _handle_tournament_visual(launch_args):
		return true
	if await _handle_commerce_visual(launch_args):
		return true
	if await _handle_story_visual(launch_args):
		return true
	if _has(launch_args, "visual-test-editor-admin"):
		_app_root.call("show_main_menu")
		_app_root.call("show_settings")
		_app_root.set("screen", &"editor_admin")
		await _capture(launch_args)
		return true
	if _has(launch_args, "visual-test-special"):
		_app_root.call("_start_special_mode", &"arcade")
		await _capture(launch_args)
		return true
	if _has(launch_args, "visual-test-drawer"):
		_app_root.call("show_match")
		_prepare_static_visual_match_turn()
		var ball_drawer := _app_root.get("ball_drawer") as PocketedBallDrawer
		if _has(launch_args, "observe-drawer-live"):
			await _record_drawer_observation()
			return true
		var visual_drawer_balls: Array[int] = [1, 9, 3, 11, 8, 14]
		for pocket_index in range(visual_drawer_balls.size()):
			_game()._queue_ball_return(visual_drawer_balls[pocket_index], pocket_index)
			await _app_root.get_tree().create_timer(0.32).timeout
		# A referência permanece viva para garantir que o cenário valide também a
		# gaveta, além dos tubos traseiros desenhados pela simulação.
		if ball_drawer == null:
			push_error("Canaleta visual indisponível")
		_game().queue_redraw()
		await _capture(launch_args)
		return true
	return false

func _handle_career_visual(launch_args: Array) -> bool:
	var section := ""
	if _has(launch_args, "visual-test-career"):
		section = "hub"
	elif _has(launch_args, "visual-test-career-pre-match"):
		section = "pre_match"
	elif _has(launch_args, "visual-test-career-standings"):
		section = "standings"
	elif _has(launch_args, "visual-test-career-history"):
		section = "history"
	else:
		return false
	_prepare_career_visual_state()
	match section:
		"hub":
			_app_root.call("show_career_hub")
		"pre_match":
			_app_root.call("show_career_pre_match")
		"standings":
			_app_root.call("show_career_section", "standings")
		"history":
			for visual_round: int in range(7, CareerSeasonManager.league_round_count()):
				CareerManager.complete_real_match(visual_round != 12, 4 if visual_round != 12 else 2, 2 if visual_round != 12 else 4)
			_app_root.call("show_career_section", "history")
	await _capture(launch_args)
	return true

func _handle_challenge_visual(launch_args: Array) -> bool:
	if _has(launch_args, "visual-test-challenge-details"):
		ChallengeModeManager.start_run(424242, 1)
		_app_root.call("show_challenge_map")
		await _app_root.get_tree().create_timer(0.35).timeout
		_app_root.call("_on_challenge_node_selected", ChallengeModeManager.available_node_ids()[0])
		await _app_root.get_tree().process_frame
		_app_root.set("screen", &"challenge_details")
		await _capture(launch_args)
		return true
	if _has(launch_args, "visual-test-challenge-match"):
		ChallengeModeManager.start_run(606060, 1)
		var visual_nodes: Array[String] = ChallengeModeManager.available_node_ids()
		if not visual_nodes.is_empty():
			ChallengeModeManager.select_node(visual_nodes[0])
			_app_root.call("_start_selected_challenge")
		await _capture(launch_args)
		return true
	if _has(launch_args, "visual-test-challenge"):
		ChallengeModeManager.start_run(424242, 1)
		_app_root.call("show_challenge_map")
		await _capture(launch_args)
		return true
	return false

func _handle_match_visual(launch_args: Array) -> bool:
	if _has(launch_args, "visual-test-level-up"):
		SaveService.data = SaveService.defaults()
		SaveService.data["tutorial_complete"] = true
		CosmeticManager.persistence_enabled = false
		CosmeticManager.state = CosmeticManager.normalize(CosmeticData.defaults())
		SaveService.data["cosmetics"] = CosmeticManager.state
		ProgressionManager.persistence_enabled = false
		ProgressionManager.reset_for_tests(145)
		_app_root.set("current_mode", &"quick_match")
		_app_root.set("story_match_active", false)
		_app_root.set("tournament_match_active", false)
		_app_root.set("career_match_active", false)
		_app_root.set("_selected_difficulty_active", true)
		_app_root.call("show_match")
		_game()._rack_shot_number = 3
		_app_root.call("_on_match_finished", true, 4)
		await _capture(launch_args)
		return true
	if _has(launch_args, "visual-test-cosmetic-match"):
		CosmeticManager.persistence_enabled = false
		CosmeticManager.state = CosmeticManager.normalize(CosmeticData.defaults())
		for cosmetic_id: String in ["table_neon", "cloth_neon", "balls_neon", "shot_neon", "ball_fx_energy", "pocket_neon", "trajectory_neon"]:
			if not CosmeticManager.state.owned.has(cosmetic_id):
				CosmeticManager.state.owned.append(cosmetic_id)
			CosmeticManager.equip(cosmetic_id)
		SaveService.data.selected_cue = "cue_09"
		_app_root.call("show_match")
		_prepare_static_visual_match_turn()
		var cosmetic_game := _game()
		cosmetic_game.aim_angle = -0.08
		cosmetic_game._spawn_cosmetic_effect(cosmetic_game.shot_cosmetic_visual, Vector2(250, 250), Vector2.RIGHT, 0.65, 6.0)
		cosmetic_game.queue_redraw()
		await _app_root.get_tree().create_timer(0.08).timeout
		await _capture(launch_args)
		return true
	if _has(launch_args, "visual-test-spin") or _has(launch_args, "visual-test-pause"):
		_app_root.call("show_match")
		await _app_root.get_tree().process_frame
		var pause_visual := _has(launch_args, "visual-test-pause")
		_app_root.call("show_pause" if pause_visual else "show_spin_selector")
		_app_root.set("screen", &"pause" if pause_visual else &"spin_selector")
		await _capture(launch_args)
		return true
	if _has(launch_args, "visual-test-rival-cue"):
		_app_root.call("show_match")
		_prepare_static_visual_match_turn()
		var rival_game := _game()
		rival_game.rules.current_player = 1
		rival_game.controls_locked = true
		rival_game._ai_cue_visible = true
		rival_game.aim_angle = -0.28
		rival_game.cue_pull = 0.34
		_app_root.call("_on_turn_changed", 1, &"group_open")
		var current_npc: Dictionary = _app_root.get("current_npc")
		_app_root.call("_on_status_changed", "%s PREPARA A TACADA" % String(current_npc.name).to_upper())
		rival_game.queue_redraw()
		_app_root.set("screen", &"rival_cue")
		await _capture(launch_args)
		return true
	if _has(launch_args, "visual-test-ball-in-hand"):
		_app_root.call("show_match")
		_prepare_static_visual_match_turn()
		var hand_game := _game()
		hand_game.controls_locked = false
		hand_game.rules.current_player = 0
		hand_game.ball_in_hand = true
		hand_game._opening_placement_active = false
		_app_root.call("_on_turn_clock_changed", 24, 24, 0)
		hand_game.queue_redraw()
		await _capture(launch_args)
		return true
	if _has(launch_args, "visual-test-ai-ball-in-hand"):
		_app_root.call("show_match")
		_prepare_static_visual_match_turn()
		var ai_game := _game()
		ai_game.controls_locked = true
		var visual_cue: Variant = ai_game._ball_by_number(0)
		ai_game._ai_ball_in_hand_visual_start = Vector2(220, 250)
		ai_game._ai_ball_in_hand_visual_target = Vector2(390, 155)
		ai_game._ai_ball_in_hand_visual_progress = 0.58
		ai_game._ai_ball_in_hand_visual_active = true
		visual_cue.position = ai_game._ai_ball_in_hand_visual_start.lerp(ai_game._ai_ball_in_hand_visual_target, ai_game._ai_ball_in_hand_visual_progress)
		visual_cue.previous_position = visual_cue.position
		ai_game.queue_redraw()
		await _capture(launch_args)
		return true
	if _has(launch_args, "visual-test-target-feedback"):
		_app_root.call("show_match")
		_prepare_static_visual_match_turn()
		var target_game := _game()
		target_game.rules.groups = [EightBallRules.Group.SOLIDS, EightBallRules.Group.STRIPES]
		for visual_ball in target_game.balls:
			visual_ball.pocketed = visual_ball.number not in [0, 10]
		target_game._ball_by_number(0).position = Vector2(260, 250)
		target_game._ball_by_number(10).position = Vector2(720, 250)
		target_game.aim_angle = 0.0
		target_game.queue_redraw()
		await _capture(launch_args)
		return true
	if _has(launch_args, "visual-test-rolling"):
		SaveService.data["tutorial_complete"] = true
		_app_root.call("show_match")
		await _run_rolling_visual_test(launch_args)
		return true
	if _has(launch_args, "visual-test-mode61"):
		_app_root.call("_start_special_mode", &"mode_61")
		var mode_game := _game()
		mode_game.point_rules.scores = [34, 42]
		mode_game.point_rules.current_player = 1
		mode_game._sync_point_race_scores()
		_app_root.call("_on_point_race_changed", [34, 42], 1, 1, 12, [12], "FALTAM 19 PONTOS")
		await _capture(launch_args)
		return true
	if _has(launch_args, "visual-test-corner-aim"):
		_app_root.call("show_match")
		var corner_game := _game()
		var cue: Variant = corner_game.balls[0]
		corner_game.aim_angle = cue.position.direction_to(Vector2(50, 0)).angle()
		corner_game.queue_redraw()
		await _capture(launch_args)
		return true
	return false

func _handle_tournament_visual(launch_args: Array) -> bool:
	var target: StringName
	var method: StringName
	if _has(launch_args, "visual-test-tournament-selection"):
		target = &"selection"
		method = &"show_tournament_mode_selection"
	elif _has(launch_args, "visual-test-tournament-draw"):
		target = &"draw"
		method = &"show_tournament_draw"
	elif _has(launch_args, "visual-test-tournament-groups"):
		target = &"groups"
		method = &"show_tournament_groups"
	elif _has(launch_args, "visual-test-tournament-bracket"):
		target = &"bracket"
		method = &"show_tournament_bracket"
	elif _has(launch_args, "visual-test-tournament-champion"):
		target = &"champion"
		method = &"show_tournament_champion"
	elif _has(launch_args, "visual-test-tournament-eliminated"):
		target = &"eliminated"
		method = &"show_tournament_eliminated"
	else:
		return false
	if target != &"selection":
		_prepare_tournament_visual_state(&"groups" if target == &"draw" else target)
	_app_root.call(method)
	_app_root.set("screen", StringName("tournament_%s" % target))
	await _capture(launch_args)
	return true

func _handle_commerce_visual(launch_args: Array) -> bool:
	var category := ""
	var item := ""
	for argument_value: Variant in launch_args:
		var argument := String(argument_value).trim_prefix("--")
		if argument.begins_with("visual-test-shop="):
			category = argument.get_slice("=", 1)
		elif argument.begins_with("visual-test-shop-item="):
			item = argument.get_slice("=", 1)
	if category.is_empty() and item.is_empty() and not _has(launch_args, "visual-test-shop"):
		return false
	_app_root.call("show_shop", item, category if not category.is_empty() else "cues")
	await _app_root.get_tree().create_timer(1.25).timeout
	if not item.is_empty():
		_app_root.set("screen", StringName("shop-%s" % item))
	await _capture(launch_args)
	return true

func _handle_story_visual(launch_args: Array) -> bool:
	if _has(launch_args, "visual-test-dialogue"):
		_app_root.call("show_region_story", GameContent.REGIONS[0])
		_app_root.call("_show_npc_dialogue", GameContent.REGIONS[0], GameContent.npc("n00"))
		await _app_root.get_tree().create_timer(1.6).timeout
		await _capture(launch_args)
		return true
	if _has(launch_args, "visual-test-story-choice"):
		await _app_root.call("show_regions")
		var choice_npc := GameContent.npc("n09")
		_app_root.call("_show_story_choice", GameContent.REGIONS[1], choice_npc, choice_npc.choice)
		await _capture(launch_args)
		return true
	return false

func _show_settings_tab(launch_args: Array) -> void:
	for argument_value: Variant in launch_args:
		var argument := String(argument_value).trim_prefix("--")
		if argument.begins_with("settings-tab="):
			var settings_view := _app_root.find_child("SettingsScreen", true, false) as PremiumSettingsScreen
			if settings_view != null:
				settings_view.show_tab(StringName(argument.trim_prefix("settings-tab=")))
			return

func _capture(launch_args: Array) -> void:
	if not _has(launch_args, "capture-ui"):
		return
	await _app_root.get_tree().create_timer(0.30).timeout
	await _app_root.get_tree().process_frame
	await _app_root.get_tree().process_frame
	await _app_root.get_tree().process_frame
	var viewport_texture := _app_root.get_viewport().get_texture()
	if viewport_texture == null:
		push_error("Captura visual indisponível no renderizador atual")
		_app_root.get_tree().quit(1)
		return
	var image := viewport_texture.get_image()
	if image == null:
		push_error("Captura visual não produziu uma imagem")
		_app_root.get_tree().quit(1)
		return
	var directory_error := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.tooling"))
	var screen_name := String(_app_root.get("screen"))
	var capture_error := image.save_png("res://.tooling/capture-%s.png" % screen_name) if directory_error == OK else directory_error
	if capture_error != OK:
		push_error("Não foi possível salvar a captura visual: erro %d" % capture_error)
		_app_root.get_tree().quit(1)
		return
	_app_root.get_tree().quit()

func _record_drawer_observation() -> void:
	var observed_balls: Array[int] = [1, 9, 3, 11, 8, 14]
	for pocket_index in range(observed_balls.size()):
		_game()._queue_ball_return(observed_balls[pocket_index], pocket_index)
		await _app_root.get_tree().create_timer(0.40).timeout
	await _app_root.get_tree().create_timer(10.0).timeout
	await AudioService.shutdown_music_for_quit()
	_app_root.get_tree().quit()

func _prepare_static_visual_match_turn() -> void:
	var match_game := _game()
	match_game._ai_analysis_token += 1
	match_game._lag_active = false
	match_game._opening_draw_visible = false
	match_game._opening_draw_result_revealed = true
	match_game._opening_placement_active = false
	match_game.rules.current_player = match_game.local_player
	match_game.nine_rules.current_player = match_game.local_player
	match_game.point_rules.current_player = match_game.local_player
	match_game.controls_locked = false

func _run_rolling_visual_test(launch_args: Array) -> void:
	var match_game := _game()
	match_game._opening_player_override = 0
	match_game.new_match()
	match_game._ai_analysis_token += 1
	match_game._opening_draw_visible = false
	match_game._opening_placement_active = false
	match_game.ball_in_hand = false
	match_game.controls_locked = true
	match_game._rack_shot_number = 1
	for ball in match_game.balls:
		ball.pocketed = ball.number != 10
	var test_ball: Variant = match_game._ball_by_number(10)
	test_ball.pocketed = false
	test_ball.position = Vector2(185, 155)
	test_ball.previous_position = test_ball.position
	match_game._prepare_ball_shot(test_ball, Vector2(0.82, 0.57).normalized(), 175.0, Vector2(0.08, 0.18))
	match_game._shot_active = true
	match_game.motion_changed.emit(true)
	match_game.status_changed.emit("ROLAMENTO DA BOLA 10 • SPIN E ILUMINAÇÃO")
	var capture_delays: Array[float] = [0.03, 0.14, 0.14]
	for frame_index in range(3):
		await _app_root.get_tree().create_timer(capture_delays[frame_index]).timeout
		if _has(launch_args, "capture-ui"):
			await _app_root.get_tree().process_frame
			var image := _app_root.get_viewport().get_texture().get_image()
			image.save_png("res://.tooling/capture-rolling-%d.png" % (frame_index + 1))
	if _has(launch_args, "capture-ui"):
		match_game._shot_active = false
		test_ball.pocketed = true
		var cue_ball: Variant = match_game._ball_by_number(0)
		cue_ball.pocketed = false
		cue_ball.position = Vector2(360, 250)
		cue_ball.previous_position = cue_ball.position
		match_game._reset_ball_motion(cue_ball)
		match_game.controls_locked = false
		match_game.aim_angle = -0.22
		match_game.queue_redraw()
		await _app_root.get_tree().process_frame
		await _app_root.get_tree().process_frame
		await _app_root.get_tree().process_frame
		var cue_image := _app_root.get_viewport().get_texture().get_image()
		cue_image.save_png("res://.tooling/capture-cue-antialias.png")
		match_game.controls_locked = true
		for ball in match_game.balls:
			ball.pocketed = ball.number < 9
		for striped_number in range(9, 16):
			var striped_ball: Variant = match_game._ball_by_number(striped_number)
			striped_ball.pocketed = false
			striped_ball.position = Vector2(350.0 + float(striped_number - 9) * 48.0, 250.0)
			striped_ball.previous_position = striped_ball.position
			striped_ball.orientation = (Quaternion(Vector3.RIGHT, -PI * 0.5 + float(striped_number - 9) * 0.32) * Quaternion(Vector3.UP, float(striped_number - 9) * 0.18)).normalized()
			striped_ball.previous_orientation = striped_ball.orientation
			match_game._reset_ball_motion(striped_ball)
		match_game.queue_redraw()
		await _app_root.get_tree().process_frame
		await _app_root.get_tree().process_frame
		await _app_root.get_tree().process_frame
		var striped_image := _app_root.get_viewport().get_texture().get_image()
		striped_image.save_png("res://.tooling/capture-striped-lighting.png")
		_app_root.get_tree().quit()

func _prepare_career_visual_state() -> void:
	CareerManager.persistence_enabled = false
	CareerManager.state = CareerManager._default_state()
	CareerManager.create_career("Você")
	for index in range(7):
		var won: bool = index not in [2, 5]
		CareerManager.complete_real_match(won, 4 if won else 2, 2 if won else 4)

func _prepare_tournament_visual_state(target: StringName) -> void:
	TournamentManager.persistence_enabled = false
	TournamentManager.create_tournament(&"mode_61", 32, 61061)
	if target == &"groups":
		var opening_match := TournamentManager.current_human_match()
		TournamentManager.begin_human_match(String(opening_match.match_id))
		TournamentManager.record_human_result(true, 61, 37)
		return
	if target == &"eliminated":
		for loss_index in range(3):
			var losing_match := TournamentManager.current_human_match()
			TournamentManager.begin_human_match(String(losing_match.match_id))
			TournamentManager.record_human_result(false, 38 + loss_index, 61)
		return
	for group_win in range(3):
		var group_match := TournamentManager.current_human_match()
		TournamentManager.begin_human_match(String(group_match.match_id))
		TournamentManager.record_human_result(true, 61, 31 + group_win * 4)
	if target == &"bracket":
		return
	var safety_counter := 0
	while String(TournamentManager.state.status) == "active" and safety_counter < 4:
		var knockout_match := TournamentManager.current_human_match()
		if knockout_match.is_empty():
			break
		TournamentManager.begin_human_match(String(knockout_match.match_id))
		TournamentManager.record_human_result(true, 61, 48)
		safety_counter += 1

func _game() -> PoolSimulation:
	return _app_root.get("game") as PoolSimulation

var game: PoolSimulation:
	get:
		return _game()

var current_mode: StringName:
	get:
		return _app_root.get("current_mode") as StringName
	set(value):
		_app_root.set("current_mode", value)

var current_region: Dictionary:
	get:
		return _app_root.get("current_region") as Dictionary

func get_tree() -> SceneTree:
	return _app_root.get_tree()

func get_process_delta_time() -> float:
	return _app_root.get_process_delta_time()

func show_match() -> void:
	_app_root.call("show_match")

func _safe_root() -> Control:
	return _app_root.get("safe_root") as Control

func _run_translation_refresh_smoke() -> void:
	var original_locale := TranslationServer.get_locale()
	var test_locale := "en" if original_locale != "en" else "pt_BR"
	TranslationServer.set_locale(test_locale)
	await _app_root.get_tree().process_frame
	await _app_root.get_tree().process_frame
	TranslationServer.set_locale(original_locale)
	await _app_root.get_tree().process_frame
	await _app_root.get_tree().process_frame
	var menu_is_valid: bool = _app_root.get("screen") == &"menu"
	var root := _safe_root()
	menu_is_valid = menu_is_valid and root != null and is_instance_valid(root)
	if menu_is_valid:
		print("UI TRANSLATION SMOKE: PASS")
		_finish_smoke(0)
	else:
		push_error("UI TRANSLATION SMOKE: FAIL - menu nao foi reconstruido")
		_finish_smoke(1)

func _finish_smoke(exit_code: int) -> void:
	AudioService.stop_all()
	var tree := _app_root.get_tree()
	tree.create_timer(0.06).timeout.connect(tree.quit.bind(exit_code))
	_app_root.queue_free()

func _run_pc_input_smoke_test() -> void:
	var match_game := _game()
	var opening_wait := 0.0
	while opening_wait < 3.2 and match_game._opening_draw_visible:
		await _app_root.get_tree().process_frame
		opening_wait += _app_root.get_process_delta_time()
	if match_game.ball_in_hand:
		match_game._finish_ball_in_hand_placement()
	var cue: Variant = match_game.balls[0]
	var cue_screen: Vector2 = match_game._table_to_screen(cue.position)
	var cue_direction := Vector2.RIGHT.rotated(match_game.aim_angle)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = cue_screen - cue_direction * 110.0
	_app_root.get_viewport().push_input(press, true)
	await _app_root.get_tree().process_frame
	var drag := InputEventMouseMotion.new()
	drag.position = press.position - cue_direction * 210.0
	drag.relative = -cue_direction * 210.0
	_app_root.get_viewport().push_input(drag, true)
	await _app_root.get_tree().process_frame
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = drag.position
	_app_root.get_viewport().push_input(release, true)
	await _app_root.get_tree().process_frame
	if match_game.controls_locked and cue.velocity.length() > 200.0:
		print("PC INPUT SMOKE: PASS • mouse atravessou o HUD e iniciou a tacada")
		_finish_smoke(0)
	else:
		push_error("PC INPUT SMOKE: FAIL • o HUD bloqueou o gesto do mouse")
		_finish_smoke(1)

func _run_special_modes_scroll_smoke_test() -> void:
	_app_root.call("show_modes")
	await _app_root.get_tree().process_frame
	await _app_root.get_tree().process_frame
	var scroll: ScrollContainer = null
	for candidate: Node in _safe_root().find_children("*", "ScrollContainer", true, false):
		if candidate is ScrollContainer:
			scroll = candidate as ScrollContainer
			break
	if scroll == null:
		push_error("SPECIAL_MODES_SCROLL_SMOKE: lista rolável ausente")
		_app_root.get_tree().quit(1)
		return
	var maximum_scroll: int = roundi(scroll.get_v_scroll_bar().max_value - scroll.get_v_scroll_bar().page)
	var scroll_rect: Rect2 = scroll.get_global_rect()
	var center: Vector2 = scroll_rect.position + Vector2(scroll_rect.size.x * 0.5, minf(110.0, scroll_rect.size.y * 0.3))
	var wheel := InputEventMouseButton.new()
	wheel.position = center
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	_app_root.get_viewport().push_input(wheel, true)
	await _app_root.get_tree().process_frame
	var wheel_ok: bool = scroll.scroll_vertical > 0
	scroll.scroll_vertical = 0
	var mouse_down := InputEventMouseButton.new()
	mouse_down.position = center
	mouse_down.button_index = MOUSE_BUTTON_LEFT
	mouse_down.pressed = true
	_app_root.get_viewport().push_input(mouse_down, true)
	var mouse_drag := InputEventMouseMotion.new()
	mouse_drag.position = center + Vector2(0, -120)
	mouse_drag.relative = Vector2(0, -120)
	_app_root.get_viewport().push_input(mouse_drag, true)
	await _app_root.get_tree().process_frame
	var mouse_up := InputEventMouseButton.new()
	mouse_up.position = mouse_drag.position
	mouse_up.button_index = MOUSE_BUTTON_LEFT
	mouse_up.pressed = false
	_app_root.get_viewport().push_input(mouse_up, true)
	await _app_root.get_tree().process_frame
	var mouse_drag_ok: bool = scroll.scroll_vertical > 0
	scroll.scroll_vertical = 0
	var touch_down := InputEventScreenTouch.new()
	touch_down.index = 0
	touch_down.position = center
	touch_down.pressed = true
	_app_root.get_viewport().push_input(touch_down, true)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = center + Vector2(0, -120)
	drag.relative = Vector2(0, -120)
	_app_root.get_viewport().push_input(drag, true)
	await _app_root.get_tree().process_frame
	var touch_up := InputEventScreenTouch.new()
	touch_up.index = 0
	touch_up.position = drag.position
	touch_up.pressed = false
	_app_root.get_viewport().push_input(touch_up, true)
	await _app_root.get_tree().process_frame
	var touch_ok: bool = scroll.scroll_vertical > 0
	if maximum_scroll > 0 and wheel_ok and mouse_drag_ok and touch_ok:
		print("SPECIAL_MODES_SCROLL_SMOKE: PASS • roda, arrasto do mouse e toque Android em toda a tela")
		_app_root.get_tree().quit(0)
		return
	var scroll_content := scroll.get_child(0) as Control if scroll.get_child_count() > 0 else null
	push_error("SPECIAL_MODES_SCROLL_SMOKE: FAIL • max=%d roda=%s mouse=%s toque=%s área=%s conteúdo=%s" % [maximum_scroll, str(wheel_ok), str(mouse_drag_ok), str(touch_ok), str(scroll.size), str(scroll_content.size if scroll_content != null else Vector2.ZERO)])
	_app_root.get_tree().quit(1)

func _run_special_rival_smoke_test() -> void:
	var match_game := _game()
	var opening_wait := 0.0
	while opening_wait < 3.2 and match_game._opening_draw_visible:
		await _app_root.get_tree().process_frame
		opening_wait += _app_root.get_process_delta_time()
	if not match_game._special_rival_active:
		match_game._start_special_rival_turn()
	var elapsed := 0.0
	while elapsed < 2.5 and not match_game._special_rival_physical_shot:
		await _app_root.get_tree().process_frame
		elapsed += _app_root.get_process_delta_time()
	if match_game._special_rival_physical_shot and match_game._maximum_ball_speed() > 40.0:
		print("SPECIAL RIVAL SMOKE: PASS • NPC animou e executou uma tacada física")
		_finish_smoke(0)
	else:
		push_error("SPECIAL RIVAL SMOKE: FAIL • NPC não colocou a bola em movimento")
		_finish_smoke(1)

func _run_mode_61_smoke_test() -> void:
	var match_game := _game()
	match_game._ai_analysis_token += 1
	match_game._opening_draw_visible = false
	match_game.point_rules.current_player = 0
	match_game.point_rules.scores = [49, 20]
	match_game._first_hit = 12
	match_game._pocketed_this_shot = [12]
	match_game._rail_after_contact = true
	match_game._finish_point_race_player_shot(false)
	await _app_root.get_tree().process_frame
	var victory_ok: bool = match_game._mode_finished and match_game.point_rules.scores[0] == 61 and _app_root.get("modal") != null
	_app_root.call("_restart_match")
	await _app_root.get_tree().process_frame
	var restart_scores_ok: bool = match_game.point_rules.scores == [0, 0]
	var mode_hud := _app_root.get("mode_61_hud") as Mode61HUD
	var restart_hud_present: bool = mode_hud != null
	var restart_hud_scores := mode_hud.score_texts_for_test() if restart_hud_present else PackedStringArray()
	var restart_hud_ok: bool = restart_hud_scores == PackedStringArray(["0", "0"])
	var restart_ok: bool = restart_scores_ok and restart_hud_present and restart_hud_ok
	_app_root.call("_return_to_menu")
	_app_root.call("_start_special_mode", &"mode_61")
	await _app_root.get_tree().process_frame
	match_game = _game()
	var reentry_ok: bool = match_game.point_rules.scores == [0, 0] and _app_root.get("current_mode") == &"mode_61"
	if victory_ok and restart_ok and reentry_ok:
		print("MODE 61 SMOKE: PASS • vitória, reinício, menu e nova partida sem placar antigo")
		_finish_smoke(0)
	else:
		push_error("MODE 61 SMOKE: FAIL • vitória=%s reinício=%s reentrada=%s placar_reset=%s hud_reset=%s texto_reset=%s" % [str(victory_ok), str(restart_ok), str(reentry_ok), str(restart_scores_ok), str(restart_hud_present), str(restart_hud_scores)])
		_finish_smoke(1)

func _run_online_mode_61_smoke_test() -> void:
	SaveService.data.tutorial_complete = true
	SaveService.data.mode_61_tutorial_complete = true
	MultiplayerManager.active = false
	MultiplayerManager.select_mode(&"mode_61")
	MultiplayerManager.active = true
	MultiplayerManager.is_host = true
	MultiplayerManager.local_player = 0
	_app_root.call("_on_lan_match_started", 0)
	await _app_root.get_tree().process_frame
	await _app_root.get_tree().process_frame
	var match_game := _game()
	var mode_hud := _app_root.get("mode_61_hud") as Mode61HUD
	MultiplayerManager._handle_profile_packet(PoolStateCodec.decode(PoolStateCodec.encode_profile("Rival EOS", 12, 27)))
	await _app_root.get_tree().process_frame
	var opponent_name := _app_root.find_child("OnlineOpponentName", true, false) as Label
	var opponent_portrait := _app_root.find_child("OnlineOpponentPortrait", true, false) as TextureRect
	var profile_visible := opponent_name != null and opponent_name.visible and opponent_name.text == "Rival EOS" and opponent_portrait != null and opponent_portrait.visible
	var configured := (
		match_game != null
		and match_game.game_mode == &"mode_61"
		and match_game.lan_mode
		and match_game.lan_authoritative
		and mode_hud != null
	)
	var opening_started_msec := Time.get_ticks_msec()
	while configured and match_game._opening_draw_visible and Time.get_ticks_msec() - opening_started_msec < 4500:
		await _app_root.get_tree().process_frame
	var opening_completed := configured and not match_game._opening_draw_visible and match_game.ball_in_hand
	if configured:
		match_game.point_rules.scores = [20, 17]
		match_game.point_rules.current_player = 0
		match_game._first_hit = 3
		match_game._pocketed_this_shot = [3]
		match_game._rail_after_contact = true
		match_game._finish_point_race_network_shot(false)
	var scored := configured and match_game.point_rules.scores == [23, 17]
	var state: Dictionary = match_game.get_network_state() if configured else {}
	var synchronized := StringName(state.get("game_mode", &"")) == &"mode_61" and Array(state.get("point_scores", [])) == [23, 17]
	if _has(OS.get_cmdline_args() + OS.get_cmdline_user_args(), "capture-ui"):
		await _capture(OS.get_cmdline_args() + OS.get_cmdline_user_args())
	MultiplayerManager.active = false
	MultiplayerManager.is_host = false
	MultiplayerManager.local_player = 0
	MultiplayerManager.select_mode(&"eight_ball")
	if configured and opening_completed and scored and synchronized and profile_visible:
		print("ONLINE MODE 61 SMOKE: PASS • partida, perfil remoto, HUD, regra autoritativa e snapshot sincronizados")
		_finish_smoke(0)
	else:
		push_error("ONLINE MODE 61 SMOKE: FAIL • configurado=%s abertura=%s perfil=%s placar=%s snapshot=%s" % [configured, opening_completed, profile_visible, scored, synchronized])
		_finish_smoke(1)

func _run_watch_master_match() -> void:
	_app_root.set("selected_match_difficulty", &"master")
	_app_root.call("_start_special_mode", &"mode_61")
	var match_game := _game()
	match_game._opening_player_override = 0
	match_game.new_match()
	var player_driver := PoolAI.new()
	player_driver.configure(&"master", &"strategic")
	player_driver.configure_quality(&"high")
	player_driver.set_deterministic_seed(6102026)
	match_game.ai.set_deterministic_seed(6192026)
	var log_file := FileAccess.open("res://.tooling/watch-master-match-final.jsonl", FileAccess.WRITE)
	var shot_index := 0
	var rival_shot_was_active := false
	await _app_root.get_tree().create_timer(2.5).timeout
	while _app_root.is_inside_tree() and not match_game._mode_finished and shot_index < 160:
		if match_game._shot_active:
			if match_game.point_rules.current_player == 1 and not rival_shot_was_active:
				rival_shot_was_active = true
				shot_index += 1
				_watch_log_decision(log_file, shot_index, "MESTRE", match_game.ai)
			await _app_root.get_tree().process_frame
			continue
		rival_shot_was_active = false
		if match_game.point_rules.current_player != 0 or match_game.controls_locked or match_game._opening_draw_visible:
			await _app_root.get_tree().create_timer(0.08).timeout
			continue
		var legal_numbers: Array[int] = match_game.point_rules.legal_targets(match_game.balls)
		if match_game.ball_in_hand:
			var cue_ball: Variant = match_game._ball_by_number(0)
			if cue_ball != null:
				cue_ball.position = player_driver.choose_ball_in_hand_position(match_game.balls, legal_numbers, PoolSimulation.BALL_RADIUS, match_game._ai_context())
				cue_ball.previous_position = cue_ball.position
				match_game.queue_redraw()
				await _app_root.get_tree().create_timer(0.75).timeout
				match_game._finish_ball_in_hand_placement()
		var shot := player_driver.choose_shot(match_game.balls, legal_numbers, PoolSimulation.BALL_RADIUS, match_game._ai_context())
		shot_index += 1
		_watch_log_decision(log_file, shot_index, "CODEX", player_driver)
		match_game.aim_angle = Vector2(shot.direction).angle()
		match_game.shot_power = float(shot.power)
		match_game.selected_spin = Vector2(shot.spin)
		match_game.status_changed.emit("CODEX: observando a mesa e preparando a tacada...")
		match_game.queue_redraw()
		await _app_root.get_tree().create_timer(1.05).timeout
		if match_game._mode_finished or match_game.point_rules.current_player != 0 or match_game.controls_locked:
			continue
		await match_game._animate_ai_cue(Vector2(shot.direction), float(shot.power), &"master", match_game._ai_shot_visual_complexity(shot))
		var shot_started := match_game.shoot()
		if shot_started:
			match_game._complete_ai_cue_visual()
		else:
			match_game._reset_ai_cue_visual()
		await _app_root.get_tree().create_timer(0.18).timeout
	if log_file != null:
		log_file.store_line(JSON.stringify({"event":"finished", "shots":shot_index, "scores":match_game.point_rules.scores, "winner":match_game.point_rules.winner}))
		log_file.close()
	print("WATCH MASTER FINISHED • shots=", shot_index, " scores=", match_game.point_rules.scores, " winner=", match_game.point_rules.winner)
	await _app_root.get_tree().create_timer(10.0).timeout
	_app_root.get_tree().quit()

func _watch_log_decision(log_file: FileAccess, shot_index: int, side: String, controller: PoolAI) -> void:
	if controller.last_result == null or controller.last_result.selected == null:
		return
	var selected: AIShotCandidate = controller.last_result.selected
	var alternatives: Array[Dictionary] = []
	for candidate in controller.planner.last_candidates.slice(0, mini(10, controller.planner.last_candidates.size())):
		alternatives.append(candidate.to_dictionary())
	var match_game := _game()
	var record := {
		"event":"shot", "index":shot_index, "side":side,
		"scores":match_game.point_rules.scores.duplicate(),
		"selected":selected.to_dictionary(), "alternatives":alternatives,
		"balls":match_game.balls.map(func(ball: Variant) -> Dictionary: return {"number":ball.number, "position":ball.position, "pocketed":ball.pocketed}),
	}
	if log_file != null:
		log_file.store_line(JSON.stringify(record))
		log_file.flush()
	print("WATCH SHOT ", shot_index, " • ", side, " • bola ", selected.object_number, " • ", selected.shot_type, " • chance ", snappedf(selected.success_probability, 0.001), " • força ", snappedf(selected.power, 0.001))

func _run_reference_opening_smoke(capture_result: bool = false) -> void:
	SaveService.data["tutorial_complete"] = true
	_app_root.set("current_mode", &"eight_ball")
	var region: Dictionary = _app_root.get("current_region")
	if region.is_empty():
		region = {"id":"opening_test", "name":"Saída", "felt":"#127b91", "rail":"#35144e", "accent":"#58e39b", "difficulty":&"normal"}
		_app_root.set("current_region", region)
	_app_root.set("current_npc", {"id":"opening_test", "name":"Rival", "rank":1, "reward":0, "difficulty":&"normal", "portrait":0})
	_app_root.call("show_match")
	await _app_root.get_tree().process_frame
	await _app_root.get_tree().create_timer(0.35).timeout
	var match_game := _game()
	var passed := match_game != null and match_game._lag_active and not match_game.controls_locked
	if passed:
		passed = match_game._execute_shot(0, 0.46, Vector2.ZERO)
	var deadline := Time.get_ticks_msec() + 35000
	var max_frame_ms := 0.0
	var saw_retained_player_ball := false
	var saw_visible_result := false
	var result_captured := false
	while passed and Time.get_ticks_msec() < deadline and (match_game._lag_active or match_game._opening_draw_visible):
		await _app_root.get_tree().process_frame
		max_frame_ms = maxf(max_frame_ms, _app_root.get_process_delta_time() * 1000.0)
		if match_game._lag_player == 1 and match_game._lag_finished[0]:
			saw_retained_player_ball = match_game._lag_positions[0] != Vector2.ZERO
		if match_game._lag_result_visible and match_game._lag_finished[0] and match_game._lag_finished[1]:
			saw_visible_result = true
			if capture_result and not result_captured:
				var result_image := _app_root.get_viewport().get_texture().get_image()
				if result_image != null:
					var directory_error := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.tooling"))
					if directory_error == OK and result_image.save_png("res://.tooling/capture-opening-result.png") == OK:
						result_captured = true
	passed = passed and saw_retained_player_ball and saw_visible_result and not match_game._lag_active and match_game.balls.size() == 16 and match_game._rack_shot_number == 0 and (not capture_result or result_captured)
	if passed and match_game.opening_player == 0:
		match_game._ball_by_number(0).position = Vector2(230, 250)
		match_game._set_ball_in_hand(false)
		passed = match_game._execute_shot(0, 0.92, Vector2.ZERO)
		deadline = Time.get_ticks_msec() + 20000
		while match_game._shot_active and Time.get_ticks_msec() < deadline:
			await _app_root.get_tree().process_frame
		passed = passed and not match_game._shot_active
	if not passed:
		print("REFERENCE_OPENING_STATE lag=", match_game._lag_active, " player=", match_game._lag_player, " shot=", match_game._shot_active, " finished=", match_game._lag_finished, " distances=", match_game._lag_distances, " retained=", saw_retained_player_ball, " result=", saw_visible_result, " balls=", match_game.balls.size(), " rack=", match_game._rack_shot_number, " locked=", match_game.controls_locked)
	print("REFERENCE_OPENING_SMOKE: ", "PASS" if passed else "FAIL", " • duas brancas visíveis, vencedor, reorganização e saída • pico frame=", max_frame_ms, "ms")
	if not passed:
		push_error("Disputa de saída não chegou à partida")
	_app_root.get_tree().quit(0 if passed else 1)

func _run_career_integration_smoke() -> void:
	SaveService.data = SaveService.defaults()
	SaveService.data["tutorial_complete"] = true
	CosmeticManager.persistence_enabled = false
	CosmeticManager.state = CosmeticManager.normalize(CosmeticData.defaults())
	SaveService.data["cosmetics"] = CosmeticManager.state
	var legacy: Dictionary = {
		"created":true, "ranking":{"points":640, "position":24, "best_position":18},
		"roster":[{"name":"Jogador Legado"}], "club":{"facilities":{"training":5}},
		"training_session":{"attribute":"precision"}, "career_credits":900000,
		"season":{"number":3, "seed":991, "league_wins":5, "league_losses":2, "world":{}},
	}
	var migrated: Dictionary = CareerManager._normalize(legacy)
	if migrated.has("club") or migrated.has("roster") or migrated.has("training_session") or int(Dictionary(migrated.get("ranking", {})).get("points", 0)) != 640:
		push_error("LEAGUE_SMOKE: migração de save antigo manteve dados exclusivos ou perdeu ranking")
		_app_root.get_tree().quit(1)
		return
	CareerManager.persistence_enabled = false
	CareerManager.state = CareerManager._default_state()
	ProgressionManager.reset_for_tests()
	if not CareerManager.create_career("Você"):
		push_error("LEAGUE_SMOKE: liga competitiva não iniciou")
		_app_root.get_tree().quit(1)
		return
	var initial_rows: Array[Dictionary] = CareerSeasonManager.standings(CareerManager.state.season)
	if initial_rows.size() != CareerConfig.PLAYERS_PER_DIVISION:
		push_error("LEAGUE_SMOKE: classificação incompleta")
		_app_root.get_tree().quit(1)
		return
	var initial_context: Dictionary = CareerSeasonManager.competitive_context(CareerManager.state.season)
	var initial_match: Dictionary = CareerManager.next_match()
	if int(initial_context.get("matches_remaining", 0)) != CareerSeasonManager.league_round_count() or String(Dictionary(initial_match.get("stakes", {})).get("statement", "")).is_empty():
		push_error("LEAGUE_SMOKE: contexto competitivo ou importância da próxima partida ausente")
		_app_root.get_tree().quit(1)
		return
	_app_root.call("_start_career_match")
	await _app_root.get_tree().process_frame
	await _app_root.get_tree().process_frame
	var match_game := _game()
	if _app_root.get("screen") != &"match" or match_game == null or _app_root.get("current_mode") != &"career_match":
		push_error("LEAGUE_SMOKE: partida real de liga não iniciou na mesa principal")
		_app_root.get_tree().quit(1)
		return
	match_game.paused = true
	match_game._rack_shot_number = 3
	var xp_before_league: int = ProgressionManager.total_xp()
	_app_root.call("_finish_career_match", true, 3)
	var result_saved: bool = SaveService.save_now()
	var updated_rows: Array[Dictionary] = CareerSeasonManager.standings(CareerManager.state.season)
	var player_row: Dictionary = {}
	for row: Dictionary in updated_rows:
		if bool(row.get("player", false)):
			player_row = row
			break
	if not result_saved or int(player_row.get("played", 0)) != 1 or int(player_row.get("wins", 0)) != 1 or int(player_row.get("points", 0)) != CareerConfig.LEAGUE_WIN_POINTS or ProgressionManager.total_xp() <= xp_before_league:
		push_error("LEAGUE_SMOKE: resultado não atualizou a classificação")
		_app_root.get_tree().quit(1)
		return
	_app_root.call("_close_modal")
	for round_index in range(1, CareerSeasonManager.league_round_count() - 1):
		var settled: Dictionary = CareerManager.complete_real_match(true, 4, 2)
		if settled.is_empty():
			push_error("LEAGUE_SMOKE: avanço estatístico leve dos adversários falhou na rodada %d" % (round_index + 1))
			_app_root.get_tree().quit(1)
			return
	var coins_before_title: int = int(SaveService.data.get("coins", 0))
	var xp_before_title: int = ProgressionManager.total_xp()
	_app_root.call("_finish_career_match", true, 3)
	var final_report: Dictionary = Dictionary(CareerManager.state.season.get("final_report", {})).get("player", {})
	var title_coin_delta: int = int(SaveService.data.get("coins", 0)) - coins_before_title
	var league_reward_coins := 0
	for reward_value: Variant in final_report.get("rewards", []):
		if reward_value is Dictionary and String(Dictionary(reward_value).get("type", "")) == "coins":
			league_reward_coins += int(Dictionary(reward_value).get("amount", 0))
	if not bool(final_report.get("champion", false)) or not bool(final_report.get("promoted", false)) or Array(final_report.get("rewards", [])).size() != 4 or league_reward_coins != 1100 or title_coin_delta < league_reward_coins or not CosmeticManager.is_owned("cloth_green") or ProgressionManager.total_xp() <= xp_before_title:
		push_error("LEAGUE_SMOKE: integração final inválida • campeão=%s promovido=%s recompensas=%d moedas_liga=%d moedas_totais=%d cosmético=%s xp=%d" % [str(bool(final_report.get("champion", false))), str(bool(final_report.get("promoted", false))), Array(final_report.get("rewards", [])).size(), league_reward_coins, title_coin_delta, str(CosmeticManager.is_owned("cloth_green")), ProgressionManager.total_xp() - xp_before_title])
		_app_root.get_tree().quit(1)
		return
	var coins_after_title: int = int(SaveService.data.get("coins", 0))
	CareerManager._finish_season()
	if int(SaveService.data.get("coins", 0)) != coins_after_title or Array(CareerManager.state.get("history", [])).size() != 1:
		push_error("LEAGUE_SMOKE: recompensa duplicada ou histórico sazonal incorreto")
		_app_root.get_tree().quit(1)
		return
	_app_root.call("_close_modal")
	if not CareerManager.start_next_season():
		push_error("LEAGUE_SMOKE: nova temporada não iniciou após o título")
		_app_root.get_tree().quit(1)
		return
	var promoted_division: Dictionary = CareerSeasonManager.player_division(CareerManager.state.season)
	if int(promoted_division.get("tier", 0)) != 1 or Array(CareerManager.state.get("history", [])).size() != 1:
		push_error("LEAGUE_SMOKE: promoção não moveu o jogador ou perdeu o histórico")
		_app_root.get_tree().quit(1)
		return
	CareerManager.complete_real_match(true, 4, 2)
	var current_state_v5: Dictionary = CareerManager.state.duplicate(true)
	current_state_v5["version"] = 5
	current_state_v5.erase("claimed_season_rewards")
	var current_migration: Dictionary = CareerManager._normalize(current_state_v5)
	if int(current_migration.get("version", 0)) != CareerConfig.STATE_VERSION or int(Dictionary(CareerSeasonManager.competitive_context(Dictionary(current_migration.get("season", {})))).get("played", 0)) != 1:
		push_error("LEAGUE_SMOKE: migração da Liga atual perdeu a temporada em andamento")
		_app_root.get_tree().quit(1)
		return
	SaveService.save_now()
	_app_root.call("show_career_section", "standings")
	await _app_root.get_tree().process_frame
	print("LEAGUE_INTEGRATION_SMOKE: PASS • mesa real, contexto, título, promoção, recompensas, XP, histórico, nova temporada e migrações")
	_app_root.get_tree().quit(0)

func _run_career_reload_smoke() -> void:
	if not CareerManager.has_career():
		push_error("LEAGUE_RELOAD_SMOKE: save competitivo não carregou após reinicialização")
		_app_root.get_tree().quit(1)
		return
	var player_row: Dictionary = {}
	for row: Dictionary in CareerSeasonManager.standings(CareerManager.state.season):
		if bool(row.get("player", false)):
			player_row = row
			break
	if int(player_row.get("played", 0)) < 1:
		push_error("LEAGUE_RELOAD_SMOKE: progresso da classificação não sobreviveu ao restart")
		_app_root.get_tree().quit(1)
		return
	var division: Dictionary = CareerSeasonManager.player_division(CareerManager.state.season)
	if int(division.get("tier", 0)) != 1 or Array(CareerManager.state.get("history", [])).size() != 1 or Array(CareerManager.state.get("claimed_season_rewards", [])).size() != 4 or not CosmeticManager.is_owned("cloth_green") or int(ProgressionManager.state.get("league_titles", 0)) != 1:
		push_error("LEAGUE_RELOAD_SMOKE: divisão, histórico, recompensa cosmética ou XP de título não sobreviveram ao restart")
		_app_root.get_tree().quit(1)
		return
	_app_root.call("show_career_section", "standings")
	await _app_root.get_tree().process_frame
	print("LEAGUE_RELOAD_SMOKE: PASS • divisão, classificação, histórico, recompensas e XP carregados após processo fechado")
	_app_root.get_tree().quit(0)

func _run_challenge_integration_smoke() -> void:
	SaveService.data = SaveService.defaults()
	SaveService.data["tutorial_complete"] = true
	ProgressionManager.reset_for_tests()
	ChallengeModeManager.reset_for_tests()
	var coins_before: int = int(SaveService.data.get("coins", 0))
	ChallengeModeManager.start_run(606060, 1)
	var fixture: Dictionary = ProceduralChallengeGenerator.generate(606060, 1, 0, "challenge")
	fixture.merge({"type":"pocket_target", "name":"Caçapa marcada", "target_numbers":[2], "modifiers":[], "required_pocket":2, "shot_limit":1, "time_limit":0, "obstacle_count":0, "objective":"Encaçape a bola 2 na caçapa superior direita.", "layout":{"cue":[650.0, 350.0], "balls":[{"number":2, "target":true, "position":[850.0, 150.0]}], "obstacles":[]}}, true)
	ChallengeModeManager.state.run.map.nodes[0]["challenge"] = fixture
	_app_root.call("show_challenge_map")
	await _app_root.get_tree().process_frame
	var available: Array[String] = ChallengeModeManager.available_node_ids()
	if available.is_empty():
		push_error("CHALLENGE_INTEGRATION_SMOKE: mapa sem primeiro nó disponível")
		_app_root.get_tree().quit(1)
		return
	_app_root.call("_on_challenge_node_selected", available[0])
	await _app_root.get_tree().process_frame
	var selected: Dictionary = ChallengeModeManager.current_challenge()
	var modal := _app_root.get("modal") as Control
	if selected.is_empty() or modal == null:
		push_error("CHALLENGE_INTEGRATION_SMOKE: seleção do nó falhou")
		_app_root.get_tree().quit(1)
		return
	var play_button: Button = null
	for button_node: Node in modal.find_children("*", "Button", true, false):
		var candidate_button := button_node as Button
		if candidate_button.text == "JOGAR":
			play_button = candidate_button
			break
	if play_button == null:
		push_error("CHALLENGE_INTEGRATION_SMOKE: detalhes sem botão JOGAR")
		_app_root.get_tree().quit(1)
		return
	play_button.pressed.emit()
	await _app_root.get_tree().process_frame
	var selected_targets: Array = selected.get("target_numbers", [])
	var selected_obstacles: Array = Dictionary(selected.get("layout", {})).get("obstacles", [])
	var match_game := _game()
	var physics_ready := match_game != null and match_game.game_mode == &"challenge" and match_game.balls.size() == selected_targets.size() + 1 and match_game.challenge_obstacles.size() == selected_obstacles.size()
	if physics_ready:
		physics_ready = match_game._execute_shot(Vector2(1, -1).angle(), 0.35, Vector2(0, -0.3))
		var deadline := Time.get_ticks_msec() + 20000
		while match_game != null and not match_game._mode_finished and Time.get_ticks_msec() < deadline:
			await _app_root.get_tree().process_frame
	await _app_root.get_tree().process_frame
	var meta: Dictionary = ChallengeModeManager.state.get("meta", {})
	var run: Dictionary = ChallengeModeManager.current_run()
	var passed := (
		physics_ready
		and Array(run.get("completed", [])).size() == 1
		and int(run.get("score", 0)) > 0
		and int(meta.get("total_challenges", 0)) == 1
		and int(SaveService.data.get("coins", 0)) > coins_before
		and ProgressionManager.total_xp() > 0
		and SaveService.save_now()
	)
	if passed:
		print("CHALLENGE_INTEGRATION_SMOKE: PASS • mapa, seleção, mesa física, conclusão, estrelas, moedas, XP e save")
		_app_root.get_tree().quit(0)
		return
	push_error("CHALLENGE_INTEGRATION_SMOKE: FAIL • physics=%s • type=%s • targets=%s • obstacles=%d • balls=%d • run=%s" % [physics_ready, String(selected.get("type", "")), selected_targets, selected_obstacles.size(), match_game.balls.size() if match_game != null else -1, JSON.stringify(run)])
	_app_root.get_tree().quit(1)

func _run_tournament_integration_smoke() -> void:
	_app_root.set("tournament_automated_test", true)
	TournamentManager.persistence_enabled = false
	var passed := true
	for mode_id in [&"eight_ball", &"nine_ball", &"mode_61"]:
		TournamentManager.create_tournament(mode_id, 32, 73000 + String(mode_id).length())
		var match_data := TournamentManager.current_human_match()
		_app_root.call("_start_tournament_match", String(match_data.match_id))
		var match_game := _game()
		var configured: bool = match_game != null and match_game.game_mode == mode_id and bool(_app_root.get("tournament_match_active"))
		if mode_id == &"mode_61" and match_game != null:
			match_game.point_rules.scores = [61, 44]
		_app_root.call("_finish_tournament_match", true, 3)
		var recorded: bool = String(TournamentManager.match_by_id(String(match_data.match_id)).status) == TournamentManager.MATCH_FINISHED
		passed = passed and configured and recorded
		_app_root.call("_close_modal")
		await _app_root.get_tree().process_frame
	if passed:
		print("TOURNAMENT INTEGRATION SMOKE: PASS • 8 Ball, 9 Ball e 61")
		_finish_smoke(0)
	else:
		push_error("TOURNAMENT INTEGRATION SMOKE: FAIL")
		_finish_smoke(1)

func _run_challenge_reload_smoke() -> void:
	var state_snapshot: Dictionary = ChallengeModeManager.snapshot()
	var meta: Dictionary = state_snapshot.get("meta", {})
	var run: Dictionary = state_snapshot.get("run", {})
	var map_validation: Dictionary = ChallengeMapGenerator.validate(run.get("map", {}))
	var passed := (
		bool(run.get("active", false))
		and Array(run.get("completed", [])).size() == 1
		and int(run.get("score", 0)) > 0
		and int(meta.get("total_challenges", 0)) == 1
		and bool(map_validation.get("valid", false))
		and ProgressionManager.total_xp() > 0
	)
	_app_root.call("show_challenge_map")
	await _app_root.get_tree().process_frame
	if passed and _app_root.get("screen") == &"challenge_map":
		print("CHALLENGE_RELOAD_SMOKE: PASS • run, mapa, recordes, moedas e XP carregados após processo fechado")
		_app_root.get_tree().quit(0)
		return
	push_error("CHALLENGE_RELOAD_SMOKE: FAIL • active=%s • completed=%d • score=%d • total=%d • map_valid=%s • map_errors=%s • xp=%d • screen=%s" % [
		bool(run.get("active", false)), Array(run.get("completed", [])).size(), int(run.get("score", 0)),
		int(meta.get("total_challenges", 0)), bool(map_validation.get("valid", false)),
		JSON.stringify(map_validation.get("errors", [])), ProgressionManager.total_xp(), String(_app_root.get("screen")),
	])
	_app_root.get_tree().quit(1)

func _run_progression_integration_smoke() -> void:
	SaveService.data = SaveService.defaults()
	SaveService.data["tutorial_complete"] = true
	SaveService.data["mode_61_tutorial_complete"] = true
	CosmeticManager.persistence_enabled = false
	CosmeticManager.state = CosmeticManager.normalize(CosmeticData.defaults())
	SaveService.data["cosmetics"] = CosmeticManager.state
	ProgressionManager.persistence_enabled = false
	ProgressionManager.reset_for_tests()
	_app_root.set("current_mode", &"ten_ball")
	_app_root.set("story_match_active", false)
	_app_root.set("tournament_match_active", false)
	_app_root.set("career_match_active", false)
	_app_root.set("_selected_difficulty_active", true)
	_app_root.call("show_match")
	_game()._rack_shot_number = 2
	_app_root.call("_on_match_finished", false, 3)
	var loss_level: int = ProgressionManager.level_value()
	var loss_total: int = ProgressionManager.total_xp()
	_app_root.call("_close_modal")
	var common_context := {"completed":true, "actions":5, "won":true, "pocketed":3, "table_clear":false}
	var trick_result: Dictionary = ProgressionManager.award_activity("trick_shot", common_context, "progression-smoke:trick", false)
	var league_context: Dictionary = common_context.duplicate(true)
	league_context["promoted"] = true
	var league_result: Dictionary = ProgressionManager.award_activity("league_match", league_context, "progression-smoke:league", false)
	var tournament_context: Dictionary = common_context.duplicate(true)
	tournament_context["stage"] = "final"
	tournament_context["champion"] = true
	var tournament_result: Dictionary = ProgressionManager.award_activity("tournament_match", tournament_context, "progression-smoke:tournament", false)
	var duplicate_result: Dictionary = ProgressionManager.award_activity("tournament_match", tournament_context, "progression-smoke:tournament", false)
	var progression: Dictionary = ProgressionManager.snapshot()
	var passed: bool = (
		loss_total == int(Dictionary(PlayerProgressionConfig.ACTIVITY_XP["ten_ball"]).get("loss_cap", 0))
		and loss_level == 1
		and bool(trick_result.get("ok", false))
		and bool(league_result.get("ok", false))
		and bool(tournament_result.get("ok", false))
		and String(duplicate_result.get("reason", "")) == "duplicate_event"
		and int(progression.get("level", 1)) > 1
		and not Array(progression.get("claimed_rewards", [])).is_empty()
		and Array(progression.get("recent_xp", [])).size() == 4
		and CosmeticManager.is_owned("pocket_stars")
	)
	ProgressionManager.persistence_enabled = true
	CosmeticManager.persistence_enabled = true
	var saved: bool = SaveService.save_now()
	_app_root.call("show_progression")
	await _app_root.get_tree().process_frame
	if passed and saved and _app_root.get("screen") == &"progression":
		print("PROGRESSION_INTEGRATION_SMOKE: PASS • derrota, Bola 10, Trick Shot, Liga, Torneio, anti-duplicação e recompensas")
		_app_root.get_tree().quit(0)
		return
	push_error("PROGRESSION_INTEGRATION_SMOKE: FAIL")
	_app_root.get_tree().quit(1)

func _run_progression_reload_smoke() -> void:
	var progression: Dictionary = ProgressionManager.snapshot()
	var passed: bool = (
		int(progression.get("level", 1)) > 1
		and int(progression.get("total_xp", 0)) > 0
		and Array(progression.get("recent_xp", [])).size() == 4
		and not Array(progression.get("claimed_rewards", [])).is_empty()
		and CosmeticManager.is_owned("pocket_stars")
	)
	_app_root.call("show_progression")
	await _app_root.get_tree().process_frame
	if passed and _app_root.get("screen") == &"progression":
		print("PROGRESSION_RELOAD_SMOKE: PASS • nível, XP, histórico e recompensas sobreviveram ao processo fechado")
		_app_root.get_tree().quit(0)
		return
	push_error("PROGRESSION_RELOAD_SMOKE: FAIL")
	_app_root.get_tree().quit(1)

func _run_profile_integration_smoke() -> void:
	SaveService.data = SaveService.defaults()
	SaveService.data["tutorial_complete"] = true
	CareerManager.persistence_enabled = false
	CareerManager.state = CareerManager._default_state()
	CareerManager.create_career("Jogador")
	_app_root.call("show_profile_editor")
	await _app_root.get_tree().process_frame
	var name_input := _app_root.get("profile_name_input") as LineEdit
	if name_input == null or not is_instance_valid(name_input):
		push_error("PROFILE_INTEGRATION_SMOKE: editor não criou o campo de nome")
		_app_root.get_tree().quit(1)
		return
	name_input.text = "Alexandre"
	_app_root.call("_select_profile_avatar", 23)
	_app_root.call("_save_player_profile")
	var profile: Dictionary = SaveService.player_profile()
	var player: Dictionary = CareerSeasonManager.competitor_by_id(Dictionary(CareerManager.state.get("season", {})), CareerSeasonManager.PLAYER_ID)
	var saved: bool = SaveService.save_now()
	CareerManager.persistence_enabled = true
	var passed: bool = (
		saved
		and _app_root.get("screen") == &"progression"
		and String(profile.get("name", "")) == "Alexandre"
		and int(profile.get("avatar", -1)) == 23
		and String(CareerManager.state.get("player_name", "")) == "Alexandre"
		and String(player.get("name", "")) == "Alexandre"
	)
	if passed:
		print("PROFILE_INTEGRATION_SMOKE: PASS • nome, avatar, tela de perfil, Liga e save sincronizados")
		_app_root.get_tree().quit(0)
		return
	push_error("PROFILE_INTEGRATION_SMOKE: FAIL")
	_app_root.get_tree().quit(1)

func _run_profile_reload_smoke() -> void:
	var profile: Dictionary = SaveService.player_profile()
	var player: Dictionary = CareerSeasonManager.competitor_by_id(Dictionary(CareerManager.state.get("season", {})), CareerSeasonManager.PLAYER_ID)
	var passed: bool = (
		String(profile.get("name", "")) == "Alexandre"
		and int(profile.get("avatar", -1)) == 23
		and String(CareerManager.state.get("player_name", "")) == "Alexandre"
		and String(player.get("name", "")) == "Alexandre"
	)
	_app_root.call("show_progression")
	await _app_root.get_tree().process_frame
	if passed and _app_root.get("screen") == &"progression":
		print("PROFILE_RELOAD_SMOKE: PASS • nome e avatar sobreviveram ao processo fechado")
		_app_root.get_tree().quit(0)
		return
	push_error("PROFILE_RELOAD_SMOKE: FAIL")
	_app_root.get_tree().quit(1)

func _run_music_integration_smoke() -> void:
	SaveService.data = SaveService.defaults()
	AudioService.apply_audio_settings(SaveService.data.settings)
	_app_root.call("show_settings")
	await _app_root.get_tree().process_frame
	var settings_view := _app_root.find_child("SettingsScreen", true, false) as PremiumSettingsScreen
	if settings_view != null:
		settings_view.show_tab(&"audio")
	await _app_root.get_tree().process_frame
	var music_toggle := settings_view.find_child("MusicEnabledToggle", true, false) as CheckButton if settings_view != null else null
	var music_slider := settings_view.find_child("MusicVolumeSlider", true, false) as HSlider if settings_view != null else null
	var save_button := settings_view.find_child("SettingsSaveButton", true, false) as Button if settings_view != null else null
	if music_toggle == null or music_slider == null or save_button == null:
		push_error("MUSIC_INTEGRATION_SMOKE: controles de música ausentes nas opções")
		_app_root.get_tree().quit(1)
		return
	music_toggle.button_pressed = false
	save_button.pressed.emit()
	await _app_root.get_tree().process_frame
	var disabled_ok: bool = not bool(SaveService.data.settings.get("music_enabled", true)) and not AudioService.music_should_play() and not AudioService.music_is_playing()
	_app_root.call("show_settings")
	await _app_root.get_tree().process_frame
	settings_view = _app_root.find_child("SettingsScreen", true, false) as PremiumSettingsScreen
	if settings_view != null:
		settings_view.show_tab(&"audio")
	await _app_root.get_tree().process_frame
	music_toggle = settings_view.find_child("MusicEnabledToggle", true, false) as CheckButton if settings_view != null else null
	music_slider = settings_view.find_child("MusicVolumeSlider", true, false) as HSlider if settings_view != null else null
	save_button = settings_view.find_child("SettingsSaveButton", true, false) as Button if settings_view != null else null
	if music_toggle == null or music_slider == null or save_button == null:
		push_error("MUSIC_INTEGRATION_SMOKE: controles de música ausentes ao reabrir as opções")
		_app_root.get_tree().quit(1)
		return
	music_toggle.button_pressed = true
	music_slider.value = 60.0
	save_button.pressed.emit()
	await _wait_for_music_smoke()
	var enabled_ok: bool = (
		bool(SaveService.data.settings.get("music_enabled", false))
		and is_equal_approx(float(SaveService.data.settings.get("music_volume", 0.0)), 0.6)
		and AudioService.music_should_play()
		and (AudioService.music_is_playing() or not AudioService.music_playback_allowed())
		and AudioService.music_loops()
		and is_equal_approx(AudioService.music_volume_value(), 0.6)
	)
	if disabled_ok and enabled_ok and SaveService.save_now():
		print("MUSIC_INTEGRATION_SMOKE: PASS • opções, volume, desligamento, loop e save")
		await AudioService.shutdown_music_for_quit()
		_app_root.get_tree().quit(0)
		return
	push_error("MUSIC_INTEGRATION_SMOKE: FAIL")
	_app_root.get_tree().quit(1)

func _run_music_reload_smoke() -> void:
	await _wait_for_music_smoke()
	var passed: bool = (
		bool(SaveService.data.settings.get("music_enabled", false))
		and is_equal_approx(float(SaveService.data.settings.get("music_volume", 0.0)), 0.6)
		and AudioService.music_should_play()
		and (AudioService.music_is_playing() or not AudioService.music_playback_allowed())
		and AudioService.music_loops()
		and is_equal_approx(AudioService.music_volume_value(), 0.6)
	)
	if passed:
		print("MUSIC_RELOAD_SMOKE: PASS • música e volume sobreviveram ao processo fechado")
		await AudioService.shutdown_music_for_quit()
		_app_root.get_tree().quit(0)
		return
	push_error("MUSIC_RELOAD_SMOKE: FAIL")
	_app_root.get_tree().quit(1)

func _wait_for_music_smoke() -> void:
	if not AudioService.music_should_play() or not AudioService.music_playback_allowed():
		return
	var deadline: int = Time.get_ticks_msec() + 10000
	while not AudioService.music_is_playing() and Time.get_ticks_msec() < deadline:
		await _app_root.get_tree().process_frame

func _run_inventory_smoke() -> void:
	SaveService.data = SaveService.defaults()
	SaveService.data.tutorial_complete = true
	for cue_index in range(1, 14):
		SaveService.data.unlocked_cues.append("cue_%02d" % cue_index)
	SaveService.data.powerups.precision_line = 2
	CosmeticManager.persistence_enabled = false
	CosmeticManager.state = CosmeticManager.normalize(CosmeticData.defaults())
	CosmeticManager.grant("table_modern", false)
	CosmeticManager.grant("shot_neon", false)
	SaveService.data.cosmetics = CosmeticManager.state
	_app_root.call("show_inventory")
	await _app_root.get_tree().create_timer(0.5).timeout
	var root := _safe_root()
	var inventory_scroll: ScrollContainer = root.find_child("InventoryScroll", true, false)
	var inventory_grid: GridContainer = root.find_child("InventoryGrid", true, false)
	var navigation: GridContainer = root.find_child("MainMenuNavigation", true, false)
	var owned_cue_count := Array(SaveService.data.unlocked_cues).size()
	if inventory_scroll == null or inventory_grid == null or navigation == null or inventory_grid.get_child_count() != owned_cue_count:
		push_error("INVENTORY_SMOKE: coleção ou navegação fixa não foi exibida")
		_app_root.get_tree().quit(1)
		return
	for label_node: Node in root.find_children("*", "Label", true, false):
		var inventory_label := label_node as Label
		if inventory_label != null and inventory_label.text.contains("BLOQUEADO"):
			push_error("INVENTORY_SMOKE: inventário exibiu item não adquirido")
			_app_root.get_tree().quit(1)
			return
	if inventory_scroll.is_ancestor_of(navigation) or not navigation.is_visible_in_tree():
		push_error("INVENTORY_SMOKE: navegação inferior não ficou fixa")
		_app_root.get_tree().quit(1)
		return
	var maximum_scroll := maxi(0, roundi(inventory_scroll.get_v_scroll_bar().max_value - inventory_scroll.get_v_scroll_bar().page))
	var expected_scroll := mini(260, maximum_scroll)
	inventory_scroll.scroll_vertical = expected_scroll
	await _app_root.get_tree().process_frame
	SaveService.select_cue("cue_01")
	_app_root.call("show_inventory")
	await _app_root.get_tree().create_timer(0.5).timeout
	var rebuilt_scroll: ScrollContainer = _safe_root().find_child("InventoryScroll", true, false)
	if rebuilt_scroll == null or rebuilt_scroll.scroll_vertical != expected_scroll:
		push_error("INVENTORY_SMOKE: atualização alterou a posição da lista")
		_app_root.get_tree().quit(1)
		return
	_app_root.call("show_inventory", "table")
	await _app_root.get_tree().create_timer(0.5).timeout
	var table_grid: GridContainer = _safe_root().find_child("InventoryGrid", true, false)
	if table_grid == null or table_grid.get_child_count() != 2:
		push_error("INVENTORY_SMOKE: categoria de mesas não filtrou somente os itens adquiridos")
		_app_root.get_tree().quit(1)
		return
	print("INVENTORY_SMOKE: somente itens adquiridos, equipamento, posição e navegação fixa passaram")
	_app_root.get_tree().quit()

func _run_mission_smoke() -> void:
	SaveService.data = SaveService.defaults()
	SaveService.data.tutorial_complete = true
	ProgressionManager.reset_for_tests()
	MissionManager.state = {}
	MissionManager.refresh()
	_app_root.call("show_main_menu")
	_app_root.set("current_mode", &"eight_ball")
	_app_root.call("show_match")
	_game()._rack_shot_number = 2
	_app_root.call("_on_match_finished", true, 7)
	_app_root.call("_close_modal")
	_app_root.call("show_missions")
	await _app_root.get_tree().create_timer(0.5).timeout
	var root := _safe_root()
	var view: Control = root.find_child("*", false, false)
	var mission_view: Node = null
	var pending: Array[Node] = [view]
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		if node.get_script() == preload("res://ui/mission_screen.gd"):
			mission_view = node
			break
		for child: Node in node.get_children():
			pending.append(child)
	if mission_view == null:
		push_error("MISSION_SMOKE: screen missing")
		_app_root.get_tree().quit(1)
		return
	for category: String in ["daily", "weekly", "monthly", "achievements"]:
		mission_view.call("_select", category)
		await _app_root.get_tree().process_frame
	await _app_root.get_tree().create_timer(0.4).timeout
	var first: Dictionary = MissionManager.definition_by_id("achievements_quick_first")
	if first.is_empty() or MissionManager.progress(first) != 1:
		push_error("MISSION_SMOKE: real match did not progress")
		_app_root.get_tree().quit(1)
		return
	var claim_button: Button = mission_view.find_child("Claim_%s" % String(first.id), true, false) as Button
	if claim_button == null:
		push_error("MISSION_SMOKE: completed achievement is not visible")
		_app_root.get_tree().quit(1)
		return
	var mission_scroll := mission_view.get_parent() as ScrollContainer
	if mission_scroll == null:
		push_error("MISSION_SMOKE: scrolling list missing")
		_app_root.get_tree().quit(1)
		return
	var maximum_scroll := maxi(0, roundi(mission_scroll.get_v_scroll_bar().max_value - mission_scroll.get_v_scroll_bar().page))
	var expected_scroll := mini(320, maximum_scroll)
	mission_scroll.scroll_vertical = expected_scroll
	await _app_root.get_tree().process_frame
	claim_button.pressed.emit()
	await _app_root.get_tree().create_timer(0.6).timeout
	if not MissionManager.is_claimed(first):
		push_error("MISSION_SMOKE: UI claim failed")
		_app_root.get_tree().quit(1)
		return
	if mission_scroll.scroll_vertical != expected_scroll:
		push_error("MISSION_SMOKE: resgate alterou a posição da lista (%d -> %d)" % [expected_scroll, mission_scroll.scroll_vertical])
		_app_root.get_tree().quit(1)
		return
	var fixed_back: Button = root.find_child("FixedBackButton", true, false)
	if fixed_back == null or mission_scroll.is_ancestor_of(fixed_back) or not fixed_back.is_visible_in_tree():
		push_error("MISSION_SMOKE: botão Voltar não está fixo e acessível")
		_app_root.get_tree().quit(1)
		return
	if DisplayServer.get_name() != "headless":
		var viewport_texture := _app_root.get_viewport().get_texture()
		if viewport_texture != null:
			var mission_image := viewport_texture.get_image()
			if mission_image != null:
				mission_image.save_png("res://.tooling/mission-screen.png")
	print("MISSION_SMOKE: fluxo real, resgate sem salto e botão Voltar fixo passaram")
	_app_root.get_tree().quit()

func _run_mission_reload_smoke() -> void:
	var first: Dictionary = MissionManager.definition_by_id("achievements_quick_first")
	if first.is_empty() or MissionManager.progress(first) != 1 or not MissionManager.is_claimed(first):
		push_error("MISSION_RELOAD: persistent progress or reward missing")
		_app_root.get_tree().quit(1)
		return
	_app_root.call("show_missions")
	await _app_root.get_tree().create_timer(0.5).timeout
	print("MISSION_RELOAD: fresh process persistence passed")
	_app_root.get_tree().quit()

func _run_watch_spin_test() -> void:
	# Diagnóstico observável com a física autoritativa. As quatro tacadas usam
	# a branca real da partida e permitem comparar avanço, recuo e efeito lateral.
	current_mode = &"practice"
	show_match()
	game._ai_analysis_token += 1
	game._opening_draw_visible = false
	game._opening_placement_active = false
	game.ball_in_hand = false
	game.controls_locked = true
	game.physics_debug_enabled = true
	var log_file := FileAccess.open("res://.tooling/watch-spin-test.jsonl", FileAccess.WRITE)
	await get_tree().create_timer(2.0).timeout
	var results: Array[Dictionary] = []
	results.append(await _run_spin_collision_case("EFEITO PARA FRENTE", Vector2(0.0, 0.88), true, log_file))
	results.append(await _run_spin_collision_case("EFEITO PARA TRÁS", Vector2(0.0, -0.88), false, log_file))
	results.append(await _run_spin_cushion_case("EFEITO LATERAL DIREITO", 0.92, 1.0, log_file))
	results.append(await _run_spin_cushion_case("EFEITO LATERAL ESQUERDO", -0.92, -1.0, log_file))
	var passed: bool = results.all(func(result: Dictionary) -> bool: return bool(result.get("passed", false)))
	var summary := "SPIN CONFIRMADO: 4/4 testes físicos aprovados" if passed else "SPIN: foi encontrada uma divergência"
	game.status_changed.emit(summary)
	print(summary, " • ", results)
	if log_file != null:
		log_file.store_line(JSON.stringify({"event":"summary", "passed":passed, "results":results}))
		log_file.close()
	await get_tree().create_timer(7.0).timeout
	get_tree().quit(0 if passed else 1)

func _run_watch_cue_attributes() -> void:
	current_mode = &"practice"
	show_match()
	game._ai_analysis_token += 1
	game._opening_draw_visible = false
	game._opening_placement_active = false
	game.ball_in_hand = false
	game.controls_locked = true
	game.physics_debug_enabled = true
	var starter: Dictionary = GameContent.cues()[0]
	var best: Dictionary = GameContent.cues()[-1]
	var log_file := FileAccess.open("res://.tooling/watch-cue-attributes.jsonl", FileAccess.WRITE)
	await get_tree().create_timer(1.8).timeout
	await _show_cue_aim_comparison(starter, "TACO INICIAL", log_file)
	await _show_cue_aim_comparison(best, "TACO LENDÁRIO", log_file)
	var starter_result := await _run_cue_attribute_shot(starter, "TACO INICIAL", log_file)
	var best_result := await _run_cue_attribute_shot(best, "TACO LENDÁRIO", log_file)
	var passed := (
		float(best_result.launch_speed) > float(starter_result.launch_speed) + 180.0
		and float(best_result.applied_spin) > float(starter_result.applied_spin) + 0.20
		and float(best_result.aim_distance) > float(starter_result.aim_distance) + 500.0
		and float(best_result.fine_aim_degrees) < float(starter_result.fine_aim_degrees)
		and float(best_result.minimum_speed) < float(starter_result.minimum_speed)
	)
	var summary := "ATRIBUTOS CONFIRMADOS: 4/4 afetam a jogabilidade" if passed else "ATRIBUTOS: comparação encontrou divergência"
	game.status_changed.emit(summary)
	print(summary, " • inicial=", starter_result, " • lendário=", best_result)
	if log_file != null:
		log_file.store_line(JSON.stringify({"event":"summary", "passed":passed, "starter":starter_result, "best":best_result}))
		log_file.close()
	await get_tree().create_timer(7.0).timeout
	get_tree().quit(0 if passed else 1)

func _show_cue_aim_comparison(cue_data: Dictionary, tier_label: String, log_file: FileAccess) -> void:
	game.configure_content(cue_data, current_region)
	var setup := _prepare_spin_test_table(true)
	var cue: Variant = setup[0]
	var target: Variant = setup[1]
	cue.position = Vector2(210, 250)
	cue.previous_position = cue.position
	target.position = Vector2(850, 250)
	target.previous_position = target.position
	game.aim_angle = 0.0
	game.shot_power = 0.72
	game.queue_redraw()
	var effects: Dictionary = game.cue_attribute_effects()
	var message := "%s • MIRA %.0f px • CONTROLE %.3f°" % [tier_label, float(effects.aim_line_distance), rad_to_deg(game.player_aim_step())]
	game.status_changed.emit(message)
	if log_file != null:
		log_file.store_line(JSON.stringify({"event":"aim", "tier":tier_label, "cue":String(cue_data.name), "aim_distance":effects.aim_line_distance, "fine_aim_degrees":rad_to_deg(game.player_aim_step())}))
		log_file.flush()
	await get_tree().create_timer(3.0).timeout

func _run_cue_attribute_shot(cue_data: Dictionary, tier_label: String, log_file: FileAccess) -> Dictionary:
	game.configure_content(cue_data, current_region)
	var setup := _prepare_spin_test_table(false)
	var cue: Variant = setup[0]
	cue.position = Vector2(220, 250)
	cue.previous_position = cue.position
	var requested_spin := Vector2(0.72, 0.0)
	var applied_spin: Vector2 = game._cue_strike_spin(requested_spin)
	var launch_speed: float = game._cue_shot_speed(1.0)
	var effects: Dictionary = game.cue_attribute_effects()
	var result := {
		"tier": tier_label,
		"cue": String(cue_data.name),
		"launch_speed": launch_speed,
		"applied_spin": applied_spin.length(),
		"aim_distance": effects.aim_line_distance,
		"fine_aim_degrees": rad_to_deg(game.player_aim_step()),
		"minimum_speed": game._cue_shot_speed(0.0),
	}
	game.status_changed.emit("%s • mesma força: %.0f px/s • spin aplicado %.2f" % [tier_label, launch_speed, applied_spin.length()])
	game._prepare_ball_shot(cue, Vector2.RIGHT, launch_speed, applied_spin)
	game._shot_active = true
	game.motion_changed.emit(true)
	print("CUE ATTRIBUTE TEST • ", result)
	if log_file != null:
		log_file.store_line(JSON.stringify({"event":"shot", "result":result}))
		log_file.flush()
	await get_tree().create_timer(1.0).timeout
	game._shot_active = false
	game._reset_ball_motion(cue)
	await get_tree().create_timer(2.2).timeout
	return result

func _prepare_spin_test_table(include_target: bool) -> Array:
	game._shot_active = false
	game._first_hit = -1
	game._pocketed_this_shot.clear()
	game._rail_after_contact = false
	game._rail_balls.clear()
	for ball in game.balls:
		ball.pocketed = ball.number != 0 and not (include_target and ball.number == 1)
		game._reset_ball_motion(ball)
	var cue: Variant = game._ball_by_number(0)
	var target: Variant = game._ball_by_number(1)
	cue.pocketed = false
	cue.position = Vector2(260, 250)
	cue.previous_position = cue.position
	if include_target:
		target.pocketed = false
		target.position = Vector2(520, 250)
		target.previous_position = target.position
	game.queue_redraw()
	return [cue, target]

func _run_spin_collision_case(label: String, spin: Vector2, expect_forward: bool, log_file: FileAccess) -> Dictionary:
	var setup := _prepare_spin_test_table(true)
	var cue: Variant = setup[0]
	game.status_changed.emit("%s: observe a branca depois do contato" % label)
	await get_tree().create_timer(1.4).timeout
	game._prepare_ball_shot(cue, Vector2.RIGHT, 640.0, spin)
	var launch_angular: Vector3 = cue.angular_velocity
	game._shot_active = true
	game.motion_changed.emit(true)
	var elapsed := 0.0
	while elapsed < 2.0 and game._first_hit != 1:
		await get_tree().process_frame
		elapsed += get_process_delta_time()
	var contact_x: float = cue.position.x
	var velocity_after_contact: Vector2 = cue.velocity
	var observe_time := 0.0
	while observe_time < 0.62:
		await get_tree().process_frame
		observe_time += get_process_delta_time()
	var displacement: float = cue.position.x - contact_x
	var passed: bool = game._first_hit == 1 and (displacement > 8.0 if expect_forward else displacement < -8.0)
	var action := "avançou" if displacement >= 0.0 else "recuou"
	var result := {
		"case": label,
		"passed": passed,
		"spin": spin,
		"launch_angular": launch_angular,
		"velocity_after_contact": velocity_after_contact,
		"cue_displacement_after_contact": displacement,
	}
	game._shot_active = false
	game._reset_ball_motion(cue)
	game.status_changed.emit("%s: branca %s %.1f px • %s" % [label, action, absf(displacement), "PASSOU" if passed else "FALHOU"])
	print("SPIN TEST • ", result)
	if log_file != null:
		log_file.store_line(JSON.stringify(result))
		log_file.flush()
	await get_tree().create_timer(2.4).timeout
	return result

func _run_spin_cushion_case(label: String, side_spin: float, expected_x_sign: float, log_file: FileAccess) -> Dictionary:
	var setup := _prepare_spin_test_table(false)
	var cue: Variant = setup[0]
	# Longe da caçapa central: a trajetória precisa atingir borracha contínua.
	cue.position = Vector2(330, 310)
	cue.previous_position = cue.position
	game.status_changed.emit("%s: observe a saída da tabela" % label)
	game.queue_redraw()
	await get_tree().create_timer(1.4).timeout
	game._prepare_ball_shot(cue, Vector2.UP, 610.0, Vector2(side_spin, 0.0))
	var launch_angular: Vector3 = cue.angular_velocity
	game._shot_active = true
	game.motion_changed.emit(true)
	var elapsed := 0.0
	var bounced := false
	while elapsed < 2.0:
		await get_tree().process_frame
		elapsed += get_process_delta_time()
		if cue.velocity.y > 20.0:
			bounced = true
			break
	var rebound_x: float = cue.velocity.x
	var rebound_position: Vector2 = cue.position
	var observe_time := 0.0
	while observe_time < 0.55:
		await get_tree().process_frame
		observe_time += get_process_delta_time()
	var lateral_displacement: float = cue.position.x - rebound_position.x
	var passed := bounced and signf(lateral_displacement) == expected_x_sign and absf(lateral_displacement) > 6.0
	var direction_label := "esquerda" if lateral_displacement < 0.0 else "direita"
	var result := {
		"case": label,
		"passed": passed,
		"spin": Vector2(side_spin, 0.0),
		"launch_angular": launch_angular,
		"rebound_velocity_x": rebound_x,
		"lateral_displacement_after_cushion": lateral_displacement,
	}
	game._shot_active = false
	game._reset_ball_motion(cue)
	game.status_changed.emit("%s: desviou %.1f px para %s • %s" % [label, absf(lateral_displacement), direction_label, "PASSOU" if passed else "FALHOU"])
	print("SPIN TEST • ", result)
	if log_file != null:
		log_file.store_line(JSON.stringify(result))
		log_file.flush()
	await get_tree().create_timer(2.4).timeout
	return result


static func _has(launch_args: Array, argument: String) -> bool:
	return launch_args.has(argument) or launch_args.has("--" + argument)

static func _is_automation_launch(launch_args: Array) -> bool:
	for argument_value: Variant in launch_args:
		var argument := String(argument_value).trim_prefix("--")
		if argument.begins_with("visual-test-") or argument.ends_with("-smoke") or argument.begins_with("watch-") or argument == "capture-ui":
			return true
	return false
