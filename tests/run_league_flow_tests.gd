extends SceneTree

var _failures: Array[String] = []
var _max_commit_usec := 0
var _measure_commit := false
var _commit_process_peak := 0.0
var _commit_frames := 0
var _last_commit_frame_usec := 0

class FailingProfileSave extends LocalProfileSaveService:
	func save_profile(_profile: Dictionary) -> bool:
		return false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	process_frame.connect(_measure_frame)
	change_scene_to_file("res://ui/main.tscn")
	await create_timer(1.6).timeout
	var app := current_scene as Control
	var deadline := Time.get_ticks_msec() + 15000
	while app.get("screen") != &"menu" and Time.get_ticks_msec() < deadline:
		await process_frame
	_expect(app.get("screen") == &"menu", "Complete startup must reach the menu")
	var career := root.get_node("CareerManager")
	var save := root.get_node("SaveService")
	var progression := root.get_node("ProgressionManager")
	var events := root.get_node("EventManager")
	Dictionary(save.get("data"))["tutorial_complete"] = true
	EventDebugTools.new(events).force_start_event("event_halloween_2026")
	career.set("state", career.call("_default_state"))
	_expect(bool(await career.call("create_career_async", "Liga Teste")), "Create league durably without blocking the main loop")
	var old_season: Dictionary = Dictionary(career.get("state")).get("season", {})
	var original_standings := CareerSeasonManager.standings(old_season)
	CareerRankingManager.ranking_scope(old_season)
	_expect(original_standings == CareerSeasonManager.standings(old_season), "Reading ranking must not change standings")
	var world_before := JSON.stringify(old_season)
	CareerRankingManager.ranking_scope(old_season)
	_expect(world_before == JSON.stringify(old_season), "Ranking queries must not mutate the world")
	var context: Dictionary = career.call("prepare_match")
	var key: String = career.call("match_key")
	_expect(not context.is_empty(), "Prepare the bound fixture")
	var xp_before: int = progression.call("total_xp")
	var frame_context := {"completed":true, "actions":2, "pocketed":3, "duration_msec":15000}
	var result: Dictionary = career.call("complete_frame", key, 1, true, 3, frame_context)
	_expect(bool(result.get("ok", false)) and not bool(result.get("series_finished", false)), "First frame must not close the series")
	_expect(progression.call("total_xp") == xp_before, "No XP before a confirmed complete series")
	_expect(int(Dictionary(Dictionary(career.get("state")).get("season", {})).get("current_round", 0)) == 1, "A frame must not advance the round")
	var repeated: Dictionary = career.call("complete_frame", key, 1, true, 3, frame_context)
	_expect(not bool(repeated.get("ok", false)), "Repeated frame callback must be rejected")
	var normalized: Dictionary = career.call("_normalize", JSON.parse_string(JSON.stringify(career.get("state"))))
	_expect(int(Dictionary(normalized.get("pending_match", {})).get("player_frames", 0)) == 1, "Checkpoint must survive normalization and serialization")
	career.set("state", normalized)
	Dictionary(save.get("data"))["career"] = normalized
	# Force the authoritative profile write to fail, then retry the same frame.
	var profile := root.get_node("PlayerProfileManager")
	var local_save: LocalProfileSaveService = profile.get("local_save")
	profile.set("local_save", FailingProfileSave.new("user://league-write-failure"))
	var before_failure: Dictionary = Dictionary(save.get("data")).duplicate(true)
	var failed: Dictionary = await career.call("complete_frame", key, 2, true, 4, frame_context, true)
	_expect(not bool(failed.get("ok", false)) and String(failed.get("reason", "")) == "save_failed", "Write failure must not announce a committed win")
	for field: Variant in before_failure:
		if before_failure[field] != Dictionary(save.get("data")).get(field):
			print("ROLLBACK DIFFERENCE: ", field)
	_expect(Dictionary(save.get("data")) == before_failure, "Failed commit must roll back wallet, career, XP, history and missions")
	_expect(progression.call("total_xp") == xp_before, "Failed write must not leave XP in runtime")
	profile.set("local_save", local_save)
	await create_timer(0.15).timeout
	var started := Time.get_ticks_usec()
	_last_commit_frame_usec = Time.get_ticks_usec()
	_measure_commit = true
	result = await career.call("complete_frame", key, 2, true, 4, frame_context, true)
	_measure_commit = false
	_max_commit_usec = maxi(_max_commit_usec, Time.get_ticks_usec() - started)
	_expect(bool(result.get("ok", false)) and bool(result.get("series_finished", false)), "Retry must close exactly one series")
	_expect(int(result.get("player_score", -1)) == 2 and int(result.get("opponent_score", -1)) == 0, "Actual score must be 2 x 0")
	_expect(progression.call("total_xp") > xp_before, "Completed real series awards XP")
	var completed_snapshot := JSON.stringify(career.get("state"))
	var stale: Dictionary = career.call("complete_frame", key, 2, true, 4, frame_context)
	_expect(not bool(stale.get("ok", false)) and JSON.stringify(career.get("state")) == completed_snapshot, "Old fixture cannot settle the next round")
	var state: Dictionary = career.get("state")
	var player := CareerSeasonManager.competitor_by_id(Dictionary(state.get("season", {})), CareerSeasonManager.PLAYER_ID)
	_expect(int(Dictionary(state.get("ranking", {})).get("points", 0)) == int(player.get("ranking_points", -1)), "Displayed and ordered ranking points must match")
	var event_progress: Dictionary = events.call("get_event_progress", "event_halloween_2026")
	_expect(int(Dictionary(event_progress.get("challenge_progress", {})).get("halloween_play_10", 0)) == 1, "Events count a completed series once")
	_expect(int(result.get("pocketed", 0)) == 7, "Frame statistics must aggregate across the series")
	_test_series_metrics()
	_test_playoffs()
	# Real scene, actual navigation and gameplay creation at compact sizes.
	root.content_scale_size = Vector2i.ZERO
	root.size = Vector2i(800, 450)
	app.call("show_career_hub")
	await create_timer(0.4).timeout
	_expect(app.get("screen") == &"competition_hub", "League return must use the competition hub")
	app.call("show_career_section", "standings")
	await process_frame
	_expect(app.find_child("LeagueStanding12", true, false) != null, "All 12 players must be reachable")
	_expect(app.find_child("LeagueContentScroll", true, false) != null, "Compact league must scroll")
	await _capture("league-standings-800")
	var league_scroll := app.find_child("LeagueContentScroll", true, false) as ScrollContainer
	league_scroll.ensure_control_visible(app.find_child("LeagueStanding12", true, false) as Control)
	await _capture("league-standings-bottom-800")
	for section: String in ["calendar", "ranking", "history"]:
		app.call("show_career_section", section)
		await process_frame
		_expect(app.find_child("LeagueHubScreen", true, false) != null, "Section %s must use the same league UI" % section)
		await _capture("league-%s-800" % section)
		if section == "ranking":
			var own_position := _find_button(app, "IR À MINHA POSIÇÃO")
			own_position.pressed.emit()
			await process_frame
			await process_frame
			_expect(app.find_child("LeagueRank%d" % int(Dictionary(Dictionary(career.get("state")).get("ranking", {})).get("position", 0)), true, false) != null, "Ranking navigation must reach the player row")
			await _capture("league-ranking-player-800")
	app.call("show_career_pre_match")
	await process_frame
	await _capture("league-pre-match-800")
	var next_fixture: Dictionary = career.call("next_match")
	var opponent: Dictionary = next_fixture.get("opponent", {})
	opponent["overall"] = 92
	var source := CareerSeasonManager.competitor_by_id(Dictionary(state.get("season", {})), String(opponent.get("id", "")))
	source["overall"] = 92
	app.call("_start_career_match")
	await _wait_match(app)
	var game := app.get("game") as PoolSimulation
	_expect(game != null and game.ai_difficulty == &"master", "Real gameplay must use the league rival difficulty")
	_expect(app.find_child("LeagueSeriesScore", true, false) != null, "Gameplay must display series score")
	await _capture("league-game-score-800")
	game._rack_shot_number = 1
	game.match_finished.emit(true, 3)
	await _wait_button(app, "JOGAR PRÓXIMO FRAME")
	_expect(int(Dictionary(Dictionary(career.get("state")).get("pending_match", {})).get("player_frames", 0)) == 1, "Real match callback must persist the frame")
	await _capture("league-frame-result-800")
	var continue_button := _find_button(app, "JOGAR PRÓXIMO FRAME")
	_expect(continue_button != null, "Frame result must offer the next frame")
	if continue_button != null:
		continue_button.pressed.emit()
		await _wait_match(app)
		game = app.get("game") as PoolSimulation
		game._rack_shot_number = 1
		game.match_finished.emit(true, 4)
		await _wait_button(app, "CONTINUAR NA LIGA")
		await _capture("league-series-result-800")
		root.size = Vector2i(640, 360)
		await create_timer(0.4).timeout
		await _capture("league-series-result-640")
		var result_dialog := app.find_child("ModalPanel", true, false) as Control
		_expect(result_dialog.size.x <= root.size.x - 32, "Compact result fits horizontally without clipping portraits or score")
		var result_continue := _find_button(app, "CONTINUAR NA LIGA")
		var result_scroll := result_continue.get_parent().get_parent().get_parent() as ScrollContainer
		result_scroll.ensure_control_visible(result_continue)
		await _capture("league-series-result-actions-640")
		_expect(result_continue.get_global_rect().end.y <= root.size.y, "Compact result action remains reachable")
	var saved_result := JSON.stringify(save.get("data"))
	game.match_finished.emit(true, 4)
	await process_frame
	_expect(JSON.stringify(save.get("data")) == saved_result, "Late final callback cannot grant ordinary-match rewards")
	app.call("_resume_match")
	_expect(app.get("modal") != null, "Back must not dismiss the league result into a finished frame")
	var continue_league := _find_button(app, "CONTINUAR NA LIGA")
	_expect(continue_league != null, "Series result must return to the league")
	if continue_league != null:
		continue_league.pressed.emit()
		await process_frame
	_expect(app.get("screen") == &"competition_hub", "Completed series returns to the same hub")
	await _capture("league-overview-800")
	root.size = Vector2i(1280, 720)
	app.call("show_career_hub")
	await _capture("league-overview-1280")
	root.size = Vector2i(640, 360)
	app.call("show_career_hub")
	await _capture("league-overview-640")
	var action := _find_button(app, "VER CONFRONTO")
	league_scroll = app.find_child("LeagueContentScroll", true, false) as ScrollContainer
	league_scroll.ensure_control_visible(action)
	await _capture("league-overview-action-640")
	_expect(action.size.y >= MobileUIPolicy.MINIMUM_TOUCH_TARGET, "League action preserves the touch target")
	await _test_loss_ui(app, career, save)
	await _test_outcome_ui(app, career, save)
	print("League save: main-loop interval peak %.2f ms, %d responsive frames during write" % [_commit_process_peak * 1000.0, _commit_frames])
	_expect(_commit_frames > 1, "Durable save must yield to the main loop")
	print("League durable commit peak on this host: %.2f ms" % (float(_max_commit_usec) / 1000.0))
	for failure: String in _failures:
		push_error(failure)
	if _failures.is_empty():
		print("League flow: PASS (startup, real UI, frames, retry, checkpoint, ranking, playoffs)")
	quit(0 if _failures.is_empty() else 1)

func _test_loss_ui(app: Node, career: Node, save: Node) -> void:
	root.size = Vector2i(800, 450)
	app.call("_start_career_match")
	await _wait_match(app)
	for frame in range(3):
		var game := app.get("game") as PoolSimulation
		game._rack_shot_number = 1
		game.match_finished.emit(frame == 0, 2)
		var caption := "CONTINUAR NA LIGA" if frame == 2 else "JOGAR PRÓXIMO FRAME"
		await _wait_button(app, caption)
		if frame == 2:
			_expect(int(Dictionary(save.get("data")).get("losses", 0)) == 1, "A lost series counts once")
			await _capture("league-loss-result-800")
		var next := _find_button(app, caption)
		next.pressed.emit()
		if frame < 2:
			await _wait_match(app)
	_expect(Dictionary(Dictionary(career.get("state")).get("pending_match", {})).is_empty(), "Final loss clears the checkpoint")

func _test_series_metrics() -> void:
	var series := LeagueSeries.create("s001:test")
	LeagueSeries.record_frame(series, 1, true, 3, {"fouls":1, "shots":4, "max_run":2, "duration_msec":15000}, 2)
	LeagueSeries.record_frame(series, 2, true, 4, {"fouls":0, "shots":6, "max_run":3, "duration_msec":20000}, 2)
	_expect(int(Dictionary(series.metrics).get("shots", 0)) == 10 and int(Dictionary(series.metrics).get("fouls", 0)) == 1, "Series must include earlier-frame mission metrics")
	_expect(int(Dictionary(series.metrics).get("max_run", 0)) == 3 and int(series.duration_msec) == 35000, "Series must preserve maxima and sum duration")

func _test_outcome_ui(app: Node, career: Node, save: Node) -> void:
	var previous: Dictionary = Dictionary(career.get("state")).duplicate(true)
	var previous_data: Dictionary = Dictionary(save.get("data")).duplicate(true)
	var cosmetics := root.get_node("CosmeticManager")
	var previous_cosmetics: Dictionary = Dictionary(cosmetics.get("state")).duplicate(true)
	for position: int in [1, 3, 8, 12]:
		var season := CareerSeasonManager.create_season(8, 91234, "Liga Teste")
		career.call("_move_player_to_tier", season, 1)
		season = career.call("_rebuild_current_season", season, 8, 91234, "Liga Teste")
		_force_position(season, position)
		season["current_round"] = 23
		LeaguePlayoffs.begin(season)
		var scenario: Dictionary = career.call("_default_state")
		scenario["created"] = true
		scenario["season"] = season
		CareerRankingManager.sync_state(scenario)
		career.set("state", scenario)
		Dictionary(save.get("data"))["career"] = scenario
		career.call("_finish_season")
		var wallet_after_rewards := int(Dictionary(save.get("data")).get("coins", 0))
		career.call("_finish_season")
		_expect(int(Dictionary(save.get("data")).get("coins", 0)) == wallet_after_rewards, "Season rewards cannot repeat")
		root.size = Vector2i(800, 450)
		app.call("show_career_hub")
		await _capture("league-outcome-%d" % position)
		var scroll := app.find_child("LeagueContentScroll", true, false) as ScrollContainer
		scroll.scroll_vertical = 145
		await _capture("league-outcome-detail-%d" % position)
		app.call("show_career_section", "history")
		await _capture("league-history-%d" % position)
		if position == 8:
			_expect(bool(await career.call("start_next_season_async")), "Advance a completed season durably")
			_expect(int(Dictionary(Dictionary(career.get("state")).get("season", {})).get("number", 0)) == 9, "New season increments its identity")
			_expect(String(career.call("match_key")).begins_with("s009:"), "Fixture callbacks are bound to the new season")
			_expect(Dictionary(Dictionary(career.get("state")).get("pending_match", {})).is_empty(), "New season has no old checkpoint")
	var playoff_season := CareerSeasonManager.create_season(9, 91235, "Liga Teste")
	_force_position(playoff_season, 4)
	playoff_season["current_round"] = 23
	LeaguePlayoffs.begin(playoff_season)
	var playoff_scenario: Dictionary = career.call("_default_state")
	playoff_scenario["created"] = true
	playoff_scenario["season"] = playoff_season
	career.set("state", playoff_scenario)
	Dictionary(save.get("data"))["career"] = playoff_scenario
	app.call("show_career_pre_match")
	await _capture("league-playoff-pre-match")
	app.call("show_career_section", "calendar")
	var playoff_scroll := app.find_child("LeagueContentScroll", true, false) as ScrollContainer
	await create_timer(0.4).timeout
	var bracket_heading := _find_label(app, "PLAYOFFS DE ACESSO")
	_expect(bracket_heading != null, "Calendar exposes the actual promotion bracket")
	if bracket_heading != null:
		playoff_scroll.ensure_control_visible(bracket_heading.get_parent().get_child(bracket_heading.get_parent().get_child_count() - 1) as Control)
	await _capture("league-playoff-bracket")
	_expect(playoff_scroll.scroll_vertical > 0, "Promotion bracket remains reachable by scrolling")
	career.set("state", previous)
	cosmetics.set("state", previous_cosmetics)
	save.set("data", previous_data)
	Dictionary(save.get("data"))["career"] = previous
	Dictionary(save.get("data"))["cosmetics"] = previous_cosmetics

func _force_position(season: Dictionary, position: int) -> void:
	var table: Dictionary = CareerSeasonManager.player_division(season).get("table", {})
	var ids: Array = table.keys()
	ids.erase(CareerSeasonManager.PLAYER_ID)
	ids.insert(position - 1, CareerSeasonManager.PLAYER_ID)
	for index in range(ids.size()):
		Dictionary(table[ids[index]])["points"] = 60 - index

func _test_playoffs() -> void:
	var season := CareerSeasonManager.create_season(1, 12345, "Playoffs")
	var table: Dictionary = CareerSeasonManager.player_division(season).get("table", {})
	var ids: Array = table.keys()
	ids.erase(CareerSeasonManager.PLAYER_ID)
	ids.insert(3, CareerSeasonManager.PLAYER_ID)
	for index in range(ids.size()):
		Dictionary(table[ids[index]])["points"] = 40 - index
	season["current_round"] = 23
	LeaguePlayoffs.begin(season)
	_expect(not bool(season.get("finished", false)), "Player playoffs must block season finalization")
	_expect(CareerSeasonManager.finalize_season(season).is_empty(), "Open playoffs cannot be finalized early")
	var semifinal := CareerSeasonManager.next_match(season)
	_expect(String(semifinal.get("stage", "")) == "Semifinal", "Fourth place must play a semifinal")
	_expect(CareerSeasonManager.record_result(season, true, {"player_frames":3, "opponent_frames":1}, String(semifinal.get("id", ""))), "Play semifinal")
	var final := CareerSeasonManager.next_match(season)
	_expect(String(final.get("stage", "")) == "Final de acesso" and not bool(season.get("finished", false)), "Semifinal winner must play a final")
	_expect(CareerSeasonManager.record_result(season, true, {"player_frames":3, "opponent_frames":2}, String(final.get("id", ""))), "Play final")
	_expect(bool(season.get("finished", false)) and bool(CareerSeasonManager.season_outcome(season).get("promoted", false)), "Final winner earns promotion")
	_expect(int(Dictionary(table[CareerSeasonManager.PLAYER_ID]).get("points", 0)) == 37, "Playoffs must not modify the regular-season table")
	var report := CareerSeasonManager.finalize_season(season)
	var next := CareerSeasonManager.create_next_season(season, "Playoffs", 67890)
	_expect(not report.is_empty() and CareerSeasonManager.all_competitors(next).size() == 72, "Promotion preserves the circuit roster")
	for lose_final: bool in [false, true]:
		var losing_season := CareerSeasonManager.create_season(1, 12345, "Playoffs")
		_force_position(losing_season, 4)
		losing_season["current_round"] = 23
		LeaguePlayoffs.begin(losing_season)
		var losing_fixture := CareerSeasonManager.next_match(losing_season)
		if lose_final:
			CareerSeasonManager.record_result(losing_season, true, {"player_frames":3, "opponent_frames":0}, String(losing_fixture.get("id", "")))
			losing_fixture = CareerSeasonManager.next_match(losing_season)
		CareerSeasonManager.record_result(losing_season, false, {"player_frames":1, "opponent_frames":3}, String(losing_fixture.get("id", "")))
		_expect(bool(losing_season.get("finished", false)) and not bool(CareerSeasonManager.season_outcome(losing_season).get("promoted", false)), "Losing %s finishes without promotion" % ("final" if lose_final else "semifinal"))
	var legacy := CareerSeasonManager.create_season(2, 12346, "Legacy")
	var legacy_fixture := CareerSeasonManager.next_match(legacy)
	legacy_fixture["rules"] = CareerConfig.match_rules(7, 1.0, "Liga")
	var legacy_state := {"created":true, "season":legacy}
	var normalized_legacy: Dictionary = root.get_node("CareerManager").call("_normalize", legacy_state)
	_expect(int(Dictionary(CareerSeasonManager.next_match(Dictionary(normalized_legacy.get("season", {}))).get("rules", {})).get("frames_to_win", 0)) == 4, "Existing best-of-seven fixtures keep their saved rules")

func _capture(label_text: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await create_timer(0.35).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.tooling/%s.png" % label_text)

func _measure_frame() -> void:
	if _measure_commit:
		var current_usec := Time.get_ticks_usec()
		_commit_process_peak = maxf(_commit_process_peak, float(current_usec - _last_commit_frame_usec) / 1000000.0)
		_last_commit_frame_usec = current_usec
		_commit_frames += 1

func _wait_match(app: Node) -> void:
	var deadline := Time.get_ticks_msec() + 10000
	while (app.get("screen") != &"match" or app.get("game") == null or app.get("modal") != null) and Time.get_ticks_msec() < deadline:
		await process_frame
	_expect(app.get("screen") == &"match" and app.get("game") != null and app.get("modal") == null, "Real match must finish loading and expose gameplay")
	var ready_game := app.get("game") as PoolSimulation
	if ready_game != null and ready_game._lag_active:
		# Fix the opening winner for this league fixture; render the real rack.
		ready_game._opening_player_override = 0
		ready_game.new_match()
		ready_game._opening_player_override = -1
	while ready_game != null and (ready_game._rack_preparation_active() or ready_game.controls_locked) and Time.get_ticks_msec() < deadline:
		await process_frame
	_expect(ready_game != null and not ready_game._rack_preparation_active() and not ready_game.controls_locked, "Real match must complete the opening presentation before testing frames")

func _wait_button(app: Node, text_value: String) -> void:
	var deadline := Time.get_ticks_msec() + 10000
	while _find_button(app, text_value) == null and Time.get_ticks_msec() < deadline:
		await process_frame

func _find_button(node: Node, text_value: String) -> Button:
	if node is Button and String(node.text) == text_value:
		return node as Button
	for child: Node in node.get_children():
		var result := _find_button(child, text_value)
		if result != null:
			return result
	return null

func _find_label(node: Node, text_value: String) -> Label:
	if node is Label and String(node.text) == text_value:
		return node as Label
	for child: Node in node.get_children():
		var result := _find_label(child, text_value)
		if result != null:
			return result
	return null

func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
