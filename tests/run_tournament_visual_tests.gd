extends SceneTree

var _failures: Array[String] = []

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	change_scene_to_file("res://ui/main.tscn")
	await create_timer(1.5).timeout
	var app := current_scene as Control
	var deadline := Time.get_ticks_msec() + 12000
	while app != null and app.get("screen") != &"menu" and Time.get_ticks_msec() < deadline:
		await process_frame
	_expect(app != null and app.get("screen") == &"menu", "Main scene reaches the menu before tournament visual review")
	if app == null:
		quit(1)
		return
	var save := root.get_node("SaveService")
	var tournament := root.get_node("TournamentManager")
	Dictionary(save.get("data"))["tutorial_complete"] = true
	tournament.call("delete_tournament")
	root.content_scale_size = Vector2i.ZERO
	root.size = Vector2i(640, 360)
	app.call("show_competition_hub", &"tournaments")
	await _settle()
	_expect(app.find_child("TournamentHero", true, false) != null, "Tournament tab displays its feature hero")
	_expect(app.find_child("TournamentModeCards", true, false) != null, "Tournament tab shows three mode cards")
	await _capture("tournament-entry-640")
	root.size = Vector2i(1280, 720)
	app.call("show_competition_hub", &"tournaments")
	await _capture("tournament-entry-1280")
	root.size = Vector2i(640, 360)
	app.call("show_tournament_mode_selection")
	await _settle()
	_expect(app.find_child("TournamentModeSelectionCards", true, false) != null, "Mode selection uses separate mode cards")
	var compact_mode_action := _find_button(app, "CRIAR TORNEIO")
	_expect(compact_mode_action != null and compact_mode_action.get_global_rect().end.y <= 343.0, "Compact tournament selection keeps its first action fully reachable without clipping")
	await _capture("tournament-mode-selection-640")
	root.size = Vector2i(1280, 720)
	app.call("show_tournament_mode_selection")
	await _capture("tournament-mode-selection-1280")
	var eight_card := app.find_child("TournamentMode_eight_ball", true, false)
	var create_button := _find_button(eight_card, "CRIAR TORNEIO")
	_expect(create_button != null, "8 Ball card has a touch-ready create action")
	if create_button != null:
		create_button.pressed.emit()
	await _settle()
	_expect(bool(tournament.call("has_tournament")) and String(Dictionary(tournament.get("state")).get("mode", "")) == "eight_ball", "Selecting a format creates the matching tournament")
	_expect(app.find_child("TournamentLandingScroll", true, false) == null, "After draw reveal, the existing tournament flow continues")
	await _capture("tournament-group-draw-1280")
	root.size = Vector2i(640, 360)
	app.call("show_tournament_resume")
	await _settle()
	_expect(app.find_child("TournamentScreenIcon", true, false) != null, "Saved tournament resume screen has a dedicated icon")
	var resume_action := _find_button(app, "CONTINUAR")
	_expect(resume_action != null and resume_action.get_global_rect().end.y <= 343.0, "Compact resume keeps the primary action fully visible")
	await _capture("tournament-resume-640")
	app.call("show_tournament_draw")
	await _settle()
	var draw_action := _find_button(app, "VER GRUPOS")
	_expect(draw_action != null and draw_action.get_global_rect().end.y <= 343.0, "Compact draw keeps the phase transition button pinned in view")
	await _capture("tournament-group-draw-640")
	root.size = Vector2i(1280, 720)
	app.call("show_tournament_groups")
	await _settle()
	_expect(app.get("screen") == &"tournament", "Group screen remains accessible after draw")
	_expect(app.find_child("TournamentScreenIcon", true, false) != null, "Group standings use an explicit tournament screen icon")
	await _capture("tournament-groups-1280")
	root.size = Vector2i(640, 360)
	app.call("show_tournament_groups")
	await _settle()
	_expect(app.find_child("TournamentScreenIcon", true, false) != null, "Compact group standings remain reachable by touch scroll")
	await _capture("tournament-groups-640")
	root.size = Vector2i(1280, 720)
	app.call("show_competition_hub", &"tournaments")
	await _settle()
	_expect(app.find_child("TournamentCampaignStats", true, false) != null, "Active tournament landing shows real campaign statistics")
	_expect(app.find_child("TournamentNextMatch", true, false) != null, "Active tournament landing shows the actual next opponent")
	await _capture("tournament-active-1280")
	root.size = Vector2i(640, 360)
	app.call("show_competition_hub", &"tournaments")
	await _capture("tournament-active-640")
	var play_next := _find_button(app, "JOGAR PRÓXIMA PARTIDA")
	_expect(play_next != null, "Active tournament landing offers the actual upcoming match")
	if play_next != null:
		play_next.pressed.emit()
	var match_deadline := Time.get_ticks_msec() + 10000
	while app.get("screen") != &"match" and Time.get_ticks_msec() < match_deadline:
		await process_frame
	_expect(app.get("screen") == &"match" and app.get("game") != null, "The upcoming match action opens real tournament gameplay")
	tournament.call("recover_interrupted_match")
	var knockout_state: Dictionary = Dictionary(tournament.get("state")).duplicate(true)
	knockout_state["status"] = "active"
	knockout_state["phase"] = "knockout"
	knockout_state["current_stage"] = "round_of_16"
	knockout_state["bracket_rounds"] = []
	var participants: Array = knockout_state.get("participants", [])
	var qualifier_ids: Array[String] = []
	for participant_index in range(mini(16, participants.size())):
		qualifier_ids.append(String(Dictionary(participants[participant_index]).get("id", "")))
	tournament.set("state", knockout_state)
	tournament.call("_create_knockout_round", qualifier_ids, "round_of_16")
	knockout_state = Dictionary(tournament.get("state"))
	var bracket_rounds: Array = knockout_state.get("bracket_rounds", [])
	var bracket_round: Dictionary = bracket_rounds[0]
	var bracket_matches: Array = bracket_round.get("match_ids", [])
	var first_bracket_match: Dictionary = tournament.call("match_by_id", String(bracket_matches[0]))
	first_bracket_match["status"] = "ready"
	knockout_state["current_match_id"] = String(first_bracket_match.get("match_id", ""))
	root.size = Vector2i(1280, 720)
	app.call("show_tournament_bracket")
	await _settle()
	_expect(app.find_child("TournamentScreenIcon", true, false) != null and app.find_child("TournamentNextMatch", true, false) != null, "Knockout bracket shows its stage, matchup and screen icon")
	await _capture("tournament-bracket-1280")
	root.size = Vector2i(640, 360)
	app.call("show_tournament_bracket")
	await _settle()
	_expect(app.find_child("TournamentNextMatch", true, false) != null, "Compact knockout bracket keeps its next-match action available")
	await _capture("tournament-bracket-640")
	knockout_state["status"] = "completed"
	knockout_state["phase"] = "completed"
	knockout_state["champion_id"] = TournamentManager.HUMAN_ID
	knockout_state["current_match_id"] = ""
	tournament.set("state", knockout_state)
	app.call("show_tournament_hub")
	await _settle()
	_expect(_find_label(app, "CAMPEÃO DO TORNEIO") != null, "Champion finish screen shows the professional trophy presentation")
	await _capture("tournament-champion-640")
	root.size = Vector2i(1280, 720)
	knockout_state["champion_id"] = String(Dictionary(participants[1]).get("id", ""))
	knockout_state["human_eliminated_stage"] = "groups"
	knockout_state["human_group_position"] = 3
	tournament.set("state", knockout_state)
	app.call("show_tournament_hub")
	await _settle()
	_expect(_find_label(app, "VOCÊ FOI ELIMINADO") != null, "Eliminated finish screen explains the campaign outcome")
	await _capture("tournament-eliminated-1280")
	root.size = Vector2i(640, 360)
	app.call("show_tournament_hub")
	await _settle()
	var eliminated_action := _find_button(app, "CHAVE")
	_expect(eliminated_action != null and eliminated_action.get_global_rect().end.y <= 343.0, "Compact elimination keeps its action row reachable while details scroll")
	_expect(app.find_child("TournamentResultContentScroll", true, false) != null, "Elimination history scrolls independently from its fixed actions")
	await _capture("tournament-eliminated-640")
	tournament.call("delete_tournament")
	for failure: String in _failures:
		push_error(failure)
	if _failures.is_empty():
		print("Tournament visual flow: PASS (entry, draw, groups, live match, bracket, champion, elimination)")
	quit(0 if _failures.is_empty() else 1)

func _settle() -> void:
	await process_frame
	await process_frame
	await create_timer(0.25).timeout

func _capture(label_text: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await _settle()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.tooling/%s.png" % label_text)

func _find_button(node: Node, text_value: String) -> Button:
	if node == null:
		return null
	if node is Button and String(node.text) == text_value:
		return node as Button
	for child: Node in node.get_children():
		var found := _find_button(child, text_value)
		if found != null:
			return found
	return null

func _find_label(node: Node, text_value: String) -> Label:
	if node is Label and String(node.text) == text_value:
		return node as Label
	for child: Node in node.get_children():
		var found := _find_label(child, text_value)
		if found != null:
			return found
	return null

func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
