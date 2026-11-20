extends SceneTree

const TEN_BALL_RULES := preload("res://gameplay/rules/ten_ball_rules.gd")
const ODD_EVEN_RULES := preload("res://gameplay/rules/odd_even_rules.gd")

class FakeBall extends RefCounted:
	var number: int
	var pocketed: bool

	func _init(value: int, is_pocketed: bool = false) -> void:
		number = value
		pocketed = is_pocketed

class AIFakeBall extends RefCounted:
	var number: int
	var position: Vector2
	var pocketed: bool = false

	func _init(value: int, start: Vector2, is_pocketed: bool = false) -> void:
		number = value
		position = start
		pocketed = is_pocketed

class FakeTournamentSaveService extends Node:
	var data: Dictionary = {"tournament": {}}
	var save_calls := 0

	func save_now() -> bool:
		save_calls += 1
		return true

var failures: Array[String] = []

func _init() -> void:
	_test_profiles()
	_test_group_assignment()
	_test_wrong_first_ball()
	_test_early_eight_ball()
	_test_wpa_eight_ball_break()
	_test_wpa_nine_ball_rules()
	_test_ten_ball_and_odd_even_rules()
	_test_story_save_slots()
	_test_simulation_settles()
	_test_content_progression()
	_test_rival_cue_identity()
	_test_economy_balance()
	_test_cue_attribute_physics()
	_test_touch_cue_shot()
	_test_mouse_cue_shot()
	_test_special_modes()
	_test_npc_story_dialogues()
	_test_edge_cue_and_ball_drawer()
	_test_trajectory_and_rival_duels()
	_test_ball_in_hand_placement()
	_test_spin_pad_mouse()
	_test_cue_ball_click_does_not_open_spin()
	_test_powerup_catalog_and_activation()
	_test_android_interaction_contracts()
	_test_secure_monetization_contract()
	_test_editor_admin_unlock()
	_test_direct_multiplayer_contract()
	_test_modular_pool_ai()
	_test_opening_draw_and_free_ball()
	_test_point_race_61_rules_and_flow()
	_test_mode_61_ai_and_hud()
	_test_spherical_ball_physics()
	_test_tournament_creation_and_groups()
	_test_tournament_knockout_outcomes()
	_test_tournament_persistence_and_reset()
	_test_challenge_generation_contract()
	if failures.is_empty():
		print("Midnight Runout tests: PASS (36 suites)")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func _test_challenge_generation_contract() -> void:
	var signatures: Dictionary = {}
	for index in range(100):
		var challenge: Dictionary = ProceduralChallengeGenerator.generate(81000 + index, 1 + floori(float(index) / 12.0), posmod(index, 7), "boss" if posmod(index, 7) == 6 else "challenge")
		var validation: Dictionary = ChallengeValidator.validate(challenge)
		_expect(bool(validation.get("valid", false)), "Procedural challenge generation must never expose an invalid layout")
		signatures[String(challenge.get("signature", ""))] = true
	_expect(signatures.size() >= 20, "Procedural challenge generation must provide meaningful variety")
	var map_data: Dictionary = ChallengeMapGenerator.generate(81777, 4)
	_expect(bool(ChallengeMapGenerator.validate(map_data).valid), "The challenge sector map must have valid nodes and edges")

func _new_tournament_manager() -> Variant:
	var tournament_script: Script = load("res://autoload/tournament_manager.gd")
	var manager: Variant = tournament_script.new()
	manager.persistence_enabled = false
	return manager

func _test_tournament_creation_and_groups() -> void:
	for mode_id in [&"eight_ball", &"nine_ball", &"mode_61"]:
		var mode_manager: Variant = _new_tournament_manager()
		_expect(mode_manager.create_tournament(mode_id, 32, 6100 + String(mode_id).length()), "Every supported pool mode must create a tournament")
		_expect(String(mode_manager.state.mode) == String(mode_id), "A tournament must keep its selected mode")
		_expect(mode_manager.state.participants.size() == 32 and mode_manager.state.groups.size() == 8, "The standard tournament must create thirty-two participants in eight groups")
		var unique_ids := {}
		for participant_data: Dictionary in mode_manager.state.participants:
			unique_ids[String(participant_data.id)] = true
		_expect(unique_ids.size() == 32 and unique_ids.has("player"), "Tournament participants must be unique and include the human player")
		for group_data: Dictionary in mode_manager.state.groups:
			_expect(group_data.participant_ids.size() == 4 and group_data.match_ids.size() == 6, "A four-player group must generate all six round-robin matches")
		_expect(not mode_manager.current_human_match().is_empty(), "Tournament creation must prepare the first playable human match")
		mode_manager.free()

	var round_manager: Variant = _new_tournament_manager()
	round_manager.create_tournament(&"mode_61", 32, 76161)
	var opening_match: Dictionary = round_manager.current_human_match()
	round_manager.begin_human_match(String(opening_match.match_id))
	round_manager.record_human_result(true, 61, 37)
	var finished_group_matches := 0
	var simulated_scores_are_valid := true
	for match_data: Dictionary in round_manager.state.matches:
		if String(match_data.stage) != "groups" or String(match_data.status) != "finished":
			continue
		finished_group_matches += 1
		if not round_manager._match_has_human(match_data):
			simulated_scores_are_valid = simulated_scores_are_valid and maxi(int(match_data.score_a), int(match_data.score_b)) == 61 and mini(int(match_data.score_a), int(match_data.score_b)) > 0
	_expect(finished_group_matches == 16, "Finishing the human match must simulate every NPC match from the same group matchday")
	for group_data: Dictionary in round_manager.state.groups:
		for standing: Dictionary in round_manager.group_standings(String(group_data.id)):
			_expect(int(standing.played) == 1, "Every participant must have one result after the first group matchday")
	_expect(simulated_scores_are_valid, "Simulated 61 matches must record realistic scores for both NPCs")
	_expect(int(round_manager.current_human_match().group_matchday) == 2, "The next human match must only open after NPC matchday results are recorded")
	var legacy_snapshot: Dictionary = round_manager.export_state()
	for legacy_match: Dictionary in legacy_snapshot.matches:
		legacy_match.erase("group_matchday")
	var migrated_manager: Variant = _new_tournament_manager()
	_expect(migrated_manager.load_state(legacy_snapshot), "A saved tournament without matchday metadata must remain compatible")
	for migrated_match: Dictionary in migrated_manager.state.matches:
		if String(migrated_match.stage) == "groups":
			_expect(int(migrated_match.get("group_matchday", 0)) in [1, 2, 3], "Loaded group matches must recover their matchday")
	migrated_manager.free()
	round_manager.free()

	var tie_manager: Variant = _new_tournament_manager()
	tie_manager.create_tournament(&"eight_ball", 32, 81234)
	var group_a: Dictionary = tie_manager.state.groups[0]
	var group_ids: Array = group_a.participant_ids
	var desired_winners: Array[String] = [String(group_ids[0]), String(group_ids[1]), String(group_ids[2]), String(group_ids[1]), String(group_ids[0]), String(group_ids[2])]
	for index in range(group_a.match_ids.size()):
		var group_match: Dictionary = tie_manager.match_by_id(String(group_a.match_ids[index]))
		var winner_id := desired_winners[index]
		var winner_is_a := String(group_match.player_a) == winner_id
		tie_manager._finish_match(group_match, winner_id, 1 if winner_is_a else 0, 0 if winner_is_a else 1)
	var tied_standings: Array[Dictionary] = tie_manager.group_standings(String(group_a.id))
	var repeated_standings: Array[Dictionary] = tie_manager.group_standings(String(group_a.id))
	_expect(int(tied_standings[0].points) == 6 and int(tied_standings[1].points) == 6 and int(tied_standings[2].points) == 6, "Group standings must handle equal points and wins")
	_expect(String(tied_standings[0].participant_id) == String(repeated_standings[0].participant_id), "Tie-breaking must always produce a deterministic order")

	var strong := {"id":"probe_strong", "name":"Strong", "portrait":0, "skill":0.96, "is_human":false, "seed_order":100, "played":0, "wins":0, "losses":0, "score_for":0, "score_against":0, "opponents_defeated":[]}
	var weak := {"id":"probe_weak", "name":"Weak", "portrait":1, "skill":0.26, "is_human":false, "seed_order":101, "played":0, "wins":0, "losses":0, "score_for":0, "score_against":0, "opponents_defeated":[]}
	tie_manager.state.participants.append(strong)
	tie_manager.state.participants.append(weak)
	var strong_wins := 0
	for simulation_index in range(80):
		var simulated: Dictionary = tie_manager._new_match("simulation_%03d" % simulation_index, "probe", "", "probe_strong", "probe_weak")
		tie_manager.state.matches.append(simulated)
		tie_manager._simulate_match(simulated)
		if String(simulated.winner_id) == "probe_strong":
			strong_wins += 1
	_expect(strong_wins >= 55 and strong_wins < 80, "NPC simulation must strongly favor skill without making upsets impossible")
	tie_manager.free()

func _test_tournament_knockout_outcomes() -> void:
	var champion_manager: Variant = _new_tournament_manager()
	champion_manager.create_tournament(&"mode_61", 32, 91061)
	var safety_counter := 0
	while String(champion_manager.state.status) == "active" and safety_counter < 12:
		var current_match: Dictionary = champion_manager.current_human_match()
		_expect(not current_match.is_empty(), "An active player campaign must always expose its next match")
		if current_match.is_empty():
			break
		champion_manager.begin_human_match(String(current_match.match_id))
		champion_manager.record_human_result(true, 61, 42)
		safety_counter += 1
	_expect(String(champion_manager.state.status) == "completed" and String(champion_manager.state.champion_id) == "player", "Winning every playable match must crown the human player")
	_expect(champion_manager.state.bracket_rounds.size() == 4 and String(champion_manager.state.bracket_rounds[0].id) == "round_of_16" and String(champion_manager.state.bracket_rounds[-1].id) == "final", "A thirty-two-player tournament must generate round of 16, quarterfinal, semifinal and final")
	var champion_campaign: Dictionary = champion_manager.player_campaign()
	_expect(int(champion_campaign.wins) == 7 and int(champion_campaign.losses) == 0, "The champion trajectory must contain three group wins and four knockout victories")
	champion_manager.free()

	var group_exit_manager: Variant = _new_tournament_manager()
	group_exit_manager.create_tournament(&"eight_ball", 32, 92008)
	for group_loss in range(3):
		var group_match: Dictionary = group_exit_manager.current_human_match()
		group_exit_manager.begin_human_match(String(group_match.match_id))
		group_exit_manager.record_human_result(false, 0, 1)
	_expect(String(group_exit_manager.state.status) == "completed" and String(group_exit_manager.state.human_eliminated_stage) == "groups", "Three group defeats must eliminate the player while the NPC tournament continues")
	_expect(String(group_exit_manager.state.champion_id) != "player" and int(group_exit_manager.state.human_group_position) > 2, "A group elimination must still produce an NPC champion and final player position")
	group_exit_manager.free()

	var semifinal_exit_manager: Variant = _new_tournament_manager()
	semifinal_exit_manager.create_tournament(&"nine_ball", 32, 93009)
	for group_win in range(3):
		var group_match: Dictionary = semifinal_exit_manager.current_human_match()
		semifinal_exit_manager.begin_human_match(String(group_match.match_id))
		semifinal_exit_manager.record_human_result(true, 1, 0)
	for early_knockout_win in range(2):
		var early_match: Dictionary = semifinal_exit_manager.current_human_match()
		semifinal_exit_manager.begin_human_match(String(early_match.match_id))
		semifinal_exit_manager.record_human_result(true, 1, 0)
	var semifinal: Dictionary = semifinal_exit_manager.current_human_match()
	_expect(String(semifinal.stage) == "semifinal", "A qualified player must reach the semifinal after winning the round of 16 and quarterfinal")
	semifinal_exit_manager.begin_human_match(String(semifinal.match_id))
	semifinal_exit_manager.record_human_result(false, 0, 1)
	_expect(String(semifinal_exit_manager.state.status) == "completed" and String(semifinal_exit_manager.state.human_eliminated_stage) == "semifinal", "A knockout defeat must eliminate the player and simulate the remaining final")
	semifinal_exit_manager.free()

	var final_exit_manager: Variant = _new_tournament_manager()
	final_exit_manager.create_tournament(&"eight_ball", 32, 94008)
	for victory_index in range(6):
		var winning_match: Dictionary = final_exit_manager.current_human_match()
		final_exit_manager.begin_human_match(String(winning_match.match_id))
		final_exit_manager.record_human_result(true, 1, 0)
	var final_match: Dictionary = final_exit_manager.current_human_match()
	_expect(String(final_match.stage) == "final", "Winning the semifinal must prepare the tournament final")
	final_exit_manager.begin_human_match(String(final_match.match_id))
	final_exit_manager.record_human_result(false, 0, 1)
	_expect(String(final_exit_manager.state.human_eliminated_stage) == "final" and String(final_exit_manager.state.status) == "completed", "Losing the final must record a final-stage elimination and NPC champion")
	final_exit_manager.free()

func _test_tournament_persistence_and_reset() -> void:
	var source_manager: Variant = _new_tournament_manager()
	source_manager.create_tournament(&"mode_61", 32, 95061)
	var interrupted_match: Dictionary = source_manager.current_human_match()
	source_manager.begin_human_match(String(interrupted_match.match_id))
	var serialized := JSON.stringify(source_manager.export_state())
	var parsed_state: Variant = JSON.parse_string(serialized)
	var resumed_manager: Variant = _new_tournament_manager()
	_expect(parsed_state is Dictionary and resumed_manager.load_state(parsed_state), "A JSON tournament snapshot must load successfully")
	var resumed_match: Dictionary = resumed_manager.current_human_match()
	_expect(String(resumed_match.match_id) == String(interrupted_match.match_id) and String(resumed_match.status) == "ready", "Loading must recover an interrupted match at the exact previous stage")
	_expect(String(resumed_manager.state.mode) == "mode_61" and resumed_manager.state.participants.size() == 32, "Tournament mode and participants must survive save/load")
	var fake_save := FakeTournamentSaveService.new()
	var disk_source: Variant = _new_tournament_manager()
	disk_source.persistence_enabled = true
	disk_source.save_service_override = fake_save
	disk_source.create_tournament(&"eight_ball", 32, 95532)
	var disk_interrupted: Dictionary = disk_source.current_human_match()
	disk_source.begin_human_match(String(disk_interrupted.match_id))
	var disk_loaded: Variant = _new_tournament_manager()
	disk_loaded.persistence_enabled = true
	disk_loaded.save_service_override = fake_save
	disk_loaded._ready()
	var disk_resumed: Dictionary = disk_loaded.current_human_match()
	_expect(fake_save.save_calls >= 2 and String(disk_resumed.match_id) == String(disk_interrupted.match_id) and String(disk_resumed.status) == "ready", "Closing and reopening must persist the tournament and safely restart an interrupted table match")

	resumed_manager.create_tournament(&"nine_ball", 32, 96009)
	var reset_campaign: Dictionary = resumed_manager.player_campaign()
	_expect(String(resumed_manager.state.mode) == "nine_ball" and int(reset_campaign.played) == 0, "A new tournament must not inherit results from the previous competition")
	var unique_ids := {}
	for participant_data: Dictionary in resumed_manager.state.participants:
		unique_ids[String(participant_data.id)] = true
	_expect(unique_ids.size() == resumed_manager.state.participants.size(), "Consecutive tournaments must never contaminate or duplicate their participant list")

	var expanded_manager: Variant = _new_tournament_manager()
	expanded_manager.create_tournament(&"eight_ball", 32, 97016)
	for expanded_group_win in range(3):
		var expanded_match: Dictionary = expanded_manager.current_human_match()
		expanded_manager.begin_human_match(String(expanded_match.match_id))
		expanded_manager.record_human_result(true, 1, 0)
	_expect(expanded_manager.state.groups.size() == 8 and String(expanded_manager.state.current_stage) == "round_of_16", "The minimum tournament must create eight groups and a complete round of 16")
	source_manager.free()
	resumed_manager.free()
	expanded_manager.free()
	disk_source.free()
	disk_loaded.free()
	fake_save.free()

func _finish_opening_for_test(simulation: PoolSimulation) -> void:
	if simulation.ball_in_hand:
		simulation._set_ball_in_hand(false)

func _test_opening_draw_and_free_ball() -> void:
	var player_starts := PoolSimulation.new()
	player_starts._opening_player_override = 0
	player_starts.new_match()
	_expect(player_starts.opening_player == 0 and player_starts.rules.current_player == 0, "The opening draw must assign the selected player to the rules engine")
	_expect(player_starts.ball_in_hand and not player_starts.controls_locked, "The player who wins the draw must receive a movable cue ball")
	player_starts._table_origin = Vector2.ZERO
	player_starts._render_scale = 1.0
	player_starts._move_cue_ball(Vector2(620, 250))
	_expect(player_starts.balls[0].position.x <= PoolSimulation.HEAD_STRING_X, "Opening ball in hand must stay behind the head string")
	player_starts._finish_ball_in_hand_placement()
	_expect(not player_starts.ball_in_hand and player_starts.shoot(), "Confirming the opening cue position must immediately allow the first shot")
	_expect(not player_starts._opening_placement_active, "The kitchen restriction must end as soon as the opening shot starts")
	player_starts.free()
	var rival_starts := PoolSimulation.new()
	rival_starts._opening_player_override = 1
	rival_starts.new_match()
	_expect(rival_starts.opening_player == 1 and rival_starts.rules.current_player == 1, "The rival must be able to win the opening draw")
	_expect(rival_starts.controls_locked and rival_starts._ai_has_ball_in_hand, "An AI opening must reserve free cue-ball placement for the rival")
	var rival_opening_position := rival_starts.ai.choose_ball_in_hand_position(rival_starts.balls, rival_starts.rules.legal_targets(rival_starts.balls), PoolSimulation.BALL_RADIUS, rival_starts._ai_context())
	_expect(rival_opening_position.x <= PoolSimulation.HEAD_STRING_X and rival_opening_position.distance_to(Vector2(675, 250)) > 400.0, "The AI opening placement must stay legally inside the kitchen and away from the rack")
	_expect(absf(rival_opening_position.y - 250.0) < 55.0, "The AI should choose a controlled near-center break angle")
	rival_starts.free()
	var missed_player_break := PoolSimulation.new()
	missed_player_break._opening_player_override = 0
	missed_player_break.new_match()
	missed_player_break._set_ball_in_hand(false)
	missed_player_break._opening_placement_active = false
	missed_player_break._first_hit = -1
	missed_player_break._pocketed_this_shot.clear()
	missed_player_break._rail_after_contact = false
	missed_player_break._rail_balls.clear()
	missed_player_break.balls[0].position = Vector2(400, 180)
	missed_player_break._finish_shot()
	_expect(missed_player_break.rules.current_player == 1 and missed_player_break._ai_has_ball_in_hand, "Missing every ball on the first shot must pass the turn and hand opening placement to the AI")
	_expect(missed_player_break._rack_shot_number == 0 and bool(missed_player_break._ai_context().is_break), "An offline no-contact opening must rerack and give the opponent a new break")
	_expect(missed_player_break._opening_placement_active and missed_player_break.balls[0].position.distance_to(Vector2(230, 250)) < 0.01, "A no-contact opening foul must return the cue ball to its initial point and preserve kitchen placement")
	var inherited_opening_position := missed_player_break.ai.choose_ball_in_hand_position(missed_player_break.balls, missed_player_break.rules.legal_targets(missed_player_break.balls), PoolSimulation.BALL_RADIUS, missed_player_break._ai_context())
	_expect(inherited_opening_position.x <= PoolSimulation.HEAD_STRING_X, "The incoming AI must remain restricted to the initial free-placement area after an opening miss")
	missed_player_break.free()
	var missed_rival_break := PoolSimulation.new()
	missed_rival_break._opening_player_override = 1
	missed_rival_break.new_match()
	missed_rival_break._opening_placement_active = false
	missed_rival_break._first_hit = -1
	missed_rival_break._pocketed_this_shot.clear()
	missed_rival_break._rail_after_contact = false
	missed_rival_break._rail_balls.clear()
	missed_rival_break._finish_shot()
	_expect(missed_rival_break.rules.current_player == 0 and missed_rival_break.ball_in_hand and not missed_rival_break.controls_locked, "When the AI misses every ball on the opening shot, the player must receive the same initial ball-in-hand area")
	_expect(missed_rival_break._opening_placement_active and missed_rival_break._rack_shot_number == 0, "An offline AI opening miss must rerack and give the player a new break")
	missed_rival_break.free()
	var practice := PoolSimulation.new()
	practice.configure_mode(&"practice")
	practice._opening_player_override = 1
	practice.new_match()
	_expect(practice.opening_player == 0 and practice.ball_in_hand, "Practice mode must always let the player place the opening cue ball")
	practice.free()

func _test_point_race_61_rules_and_flow() -> void:
	var opening_miss := PoolSimulation.new()
	opening_miss.configure_mode(&"mode_61")
	opening_miss._opening_player_override = 0
	opening_miss.new_match()
	opening_miss._set_ball_in_hand(false)
	opening_miss._opening_placement_active = false
	opening_miss._first_hit = -1
	opening_miss._pocketed_this_shot.clear()
	opening_miss._rail_after_contact = false
	opening_miss._rail_balls.clear()
	opening_miss._finish_shot()
	_expect(opening_miss.point_rules.current_player == 1 and opening_miss._ai_has_ball_in_hand, "Mode 61 opening no-contact foul must pass the turn with opening ball in hand to the rival")
	_expect(opening_miss._rack_shot_number == 1 and opening_miss._opening_placement_active and opening_miss.balls[0].position.distance_to(Vector2(230, 250)) < 0.01, "Mode 61 opening miss must restore the initial cue position while counting the shot")
	opening_miss.free()
	var sequential := PointRaceRules.new()
	var first := sequential.evaluate_shot(10, [10], false, true)
	_expect(sequential.scores[0] == 10 and int(first.points_gained) == 10, "Mode 61 must score ball 10 as ten points")
	var second := sequential.evaluate_shot(15, [15], false, true)
	_expect(sequential.scores[0] == 25 and int(second.points_gained) == 15, "Mode 61 must accumulate ball 15 after ball 10")
	_expect(bool(second.continue_turn) and sequential.current_player == 0, "A legal pot must continue the Mode 61 turn")

	var multiple := PointRaceRules.new()
	var multi_result := multiple.evaluate_shot(8, [8, 12], false, true)
	_expect(multiple.scores[0] == 20 and int(multi_result.points_gained) == 20, "Mode 61 must sum multiple balls in one shot")
	var duplicate_result := multiple.evaluate_shot(7, [7, 7], false, true)
	_expect(int(duplicate_result.points_gained) == 7 and multiple.scores[0] == 27, "One ball must never score twice in the same shot")

	var exact := PointRaceRules.new()
	var exact_result := exact.evaluate_shot(15, [15, 14, 13, 12, 7], false, true)
	_expect(exact.scores[0] == 61 and exact.is_finished and int(exact_result.winner) == 0, "Reaching exactly 61 must win immediately after shot validation")
	var blocked_after_win := exact.evaluate_shot(1, [1], false, true)
	_expect(exact.scores[0] == 61 and int(blocked_after_win.points_gained) == 0, "A finished Mode 61 match must reject any later scoring")

	var exceeded := PointRaceRules.new()
	exceeded.scores[0] = 58
	var exceeded_result := exceeded.evaluate_shot(7, [7], false, true)
	_expect(exceeded.scores[0] == 65 and exceeded.is_finished and int(exceeded_result.winner) == 0, "Exceeding 61 must also win normally")
	var drawn_table := PointRaceRules.new()
	drawn_table.scores = [60, 60]
	_expect(drawn_table.finish_draw_if_table_empty(0) and drawn_table.is_finished and drawn_table.winner == -1, "An exhausted Mode 61 table tied at 60-60 must end as a draw")

	var foul_without_ball := PointRaceRules.new()
	var empty_foul := foul_without_ball.evaluate_shot(1, [0], true, true, false, 4, [1, 5, 15])
	_expect(bool(empty_foul.foul) and foul_without_ball.scores == [0, 15] and foul_without_ball.current_player == 1, "A cue-ball scratch alone must award the highest active ball to the opponent")
	_expect(int(empty_foul.penalty_ball_removed) == 15 and Array(empty_foul.scored_balls) == [15], "A scratch-only penalty must remove and report the highest active ball")
	var foul_with_ball := PointRaceRules.new()
	var pocket_foul := foul_with_ball.evaluate_shot(10, [10, 0], true, true)
	_expect(bool(pocket_foul.foul) and int(pocket_foul.points_gained) == 10 and foul_with_ball.scores == [0, 10], "A scratch with object balls must transfer their value to the opponent")
	_expect(int(pocket_foul.penalty_ball_removed) == -1 and int(pocket_foul.scoring_player) == 1, "Pocketed object balls on a scratch must not remove an additional high ball")
	var scratch_win := PointRaceRules.new()
	scratch_win.scores[1] = 55
	var scratch_win_result := scratch_win.evaluate_shot(6, [6, 0], true, true)
	_expect(scratch_win.is_finished and scratch_win.winner == 1 and int(scratch_win_result.winner) == 1, "Transferred scratch points must be able to win Mode 61 immediately")
	var miss := PointRaceRules.new()
	var miss_result := miss.evaluate_shot(4, [], false, true)
	_expect(bool(miss_result.legal) and not bool(miss_result.continue_turn) and miss.current_player == 1, "A legal miss must pass the Mode 61 turn")
	var no_rail := PointRaceRules.new()
	var no_rail_result := no_rail.evaluate_shot(4, [], false, false)
	_expect(bool(no_rail_result.foul) and no_rail.current_player == 1, "Missing without a rail after contact must use the existing foul convention")

	var configurable := PointRaceRules.new()
	configurable.foul_point_penalty = 5
	configurable.scores[0] = 20
	configurable.evaluate_shot(-1, [], false, true)
	_expect(configurable.scores[0] == 15, "The generic point race must support a configurable future foul penalty")
	configurable.reset()
	_expect(configurable.scores == [0, 0] and configurable.winner == -1 and not configurable.is_finished, "Restarting Mode 61 must clear all prior score state")

	var simulation := PoolSimulation.new()
	simulation.configure_mode(&"mode_61")
	simulation._opening_player_override = 0
	simulation.new_match()
	simulation.point_rules.scores[0] = 58
	simulation._first_hit = 7
	simulation._pocketed_this_shot = [7]
	simulation._rail_after_contact = true
	simulation._finish_point_race_player_shot(false)
	_expect(simulation._mode_finished and simulation.controls_locked and not simulation.shoot(), "A Mode 61 victory must lock all new shots")
	simulation.new_match()
	_expect(simulation.point_rules.scores == [0, 0] and simulation.mode_score == 0 and simulation.rival_score == 0, "Playing again must not retain old Mode 61 scores")
	simulation.free()
	var scratch_simulation := PoolSimulation.new()
	scratch_simulation.configure_mode(&"mode_61")
	scratch_simulation._opening_player_override = 0
	scratch_simulation.new_match()
	scratch_simulation._first_hit = 1
	scratch_simulation._pocketed_this_shot = [0]
	scratch_simulation._rail_after_contact = true
	scratch_simulation._finish_point_race_player_shot(true)
	_expect(scratch_simulation.point_rules.scores == [0, 15] and scratch_simulation._ball_by_number(15).pocketed, "Mode 61 physics flow must remove ball 15 and credit the rival after a scratch-only shot")
	scratch_simulation.free()
	var draw_simulation := PoolSimulation.new()
	draw_simulation.configure_mode(&"mode_61")
	draw_simulation._opening_player_override = 0
	draw_simulation.new_match()
	draw_simulation.point_rules.scores = [59, 60]
	draw_simulation.point_rules.current_player = 0
	for draw_ball: Variant in draw_simulation.balls:
		if draw_ball.number > 1:
			draw_ball.pocketed = true
	var last_ball := draw_simulation._ball_by_number(1)
	last_ball.pocketed = true
	draw_simulation._first_hit = 1
	draw_simulation._pocketed_this_shot = [1]
	draw_simulation._rail_after_contact = true
	draw_simulation._finish_point_race_player_shot(false)
	_expect(draw_simulation.point_rules.scores == [60, 60] and draw_simulation.point_rules.is_finished and draw_simulation.point_rules.winner == -1, "The final ball at 60-59 must declare a 60-60 draw")
	_expect(draw_simulation.balls.size() == 16 and draw_simulation._object_balls_remaining() == 0, "A 60-60 draw must never put the object balls back on the table")
	draw_simulation.free()

func _test_mode_61_ai_and_hud() -> void:
	var strategy := AI61Strategy.new()
	var hard := AIDifficultyProfile.for_id(&"hard")
	var planner_ai := PoolAI.new()
	planner_ai.configure(&"hard", &"strategic")
	planner_ai.set_deterministic_seed(61061)
	var value_balls: Array = [
		AIFakeBall.new(0, Vector2(180, 250)),
		AIFakeBall.new(2, Vector2(650, 175)),
		AIFakeBall.new(15, Vector2(650, 325)),
	]
	var value_context := {
		"mode": &"mode_61",
		"table_size": Vector2(1000, 500),
		"pockets": [Vector2(1000, 0), Vector2(1000, 500)],
		"point_scores": [0, 0],
		"target_score": 61,
		"physics": {"maximum_speed": 1220.0, "minimum_strike_speed": 145.0, "power_curve_exponent": 1.3, "cloth_deceleration": 66.0, "sliding_deceleration": 128.0, "rolling_transition_rate": 9.0, "spin_decay": 0.72, "ball_restitution": 0.925, "cushion_restitution": 0.79, "ball_tangent_friction": 0.032, "cushion_tangent_friction": 0.045, "side_spin_cushion_factor": 0.18, "top_spin_collision_factor": 0.30, "back_spin_collision_factor": 0.38, "pocket_assist_radius": 1.16, "pocket_funnel_acceleration": 92.0, "sleep_speed": 2.6, "sleep_angular_speed": 0.24, "low_speed_damping": 7.5, "maximum_substeps": 9},
	}
	var value_shot := planner_ai.choose_shot(value_balls, [2, 15], 12.0, value_context)
	_expect(int(value_shot.object_number) == 15, "Mode 61 planning must prefer a similarly difficult ball 15 over ball 2")
	var near_win_table := {"mode": &"mode_61", "point_scores": [38, 54], "target_score": 61}
	var easy_finish := AIShotCandidate.new()
	easy_finish.object_number = 7
	easy_finish.success_probability = 0.86
	easy_finish.next_shot_quality = 0.45
	easy_finish.total_score = 0.0
	strategy.adjust_candidate(easy_finish, near_win_table, hard)
	var unlikely_high_ball := AIShotCandidate.new()
	unlikely_high_ball.object_number = 15
	unlikely_high_ball.success_probability = 0.20
	unlikely_high_ball.next_shot_quality = 0.1
	unlikely_high_ball.total_score = 0.0
	strategy.adjust_candidate(unlikely_high_ball, near_win_table, hard)
	_expect(easy_finish.total_score > unlikely_high_ball.total_score, "Near 61, AI must prefer an achievable winning ball over an unlikely high ball")

	var behind_table := {"mode": &"mode_61", "point_scores": [52, 25], "target_score": 61}
	var behind_offense := AIShotCandidate.new()
	behind_offense.object_number = 15
	behind_offense.success_probability = 0.62
	behind_offense.total_score = 0.0
	strategy.adjust_candidate(behind_offense, behind_table, hard)
	var behind_safety := AIShotCandidate.new()
	behind_safety.shot_type = &"safety"
	behind_safety.total_score = 0.0
	strategy.adjust_candidate(behind_safety, behind_table, hard)
	_expect(behind_offense.total_score > behind_safety.total_score, "An AI far behind must accept more valuable offense instead of passive safety")

	var tied_table := {"mode": &"mode_61", "point_scores": [40, 40], "target_score": 61}
	var lead_table := {"mode": &"mode_61", "point_scores": [31, 53], "target_score": 61}
	var tied_risky := AIShotCandidate.new()
	tied_risky.object_number = 7
	tied_risky.success_probability = 0.55
	tied_risky.foul_risk = 0.35
	tied_risky.scratch_risk = 0.28
	tied_risky.total_score = 0.0
	var lead_risky := AIShotCandidate.new()
	lead_risky.object_number = 7
	lead_risky.success_probability = 0.55
	lead_risky.foul_risk = 0.35
	lead_risky.scratch_risk = 0.28
	lead_risky.total_score = 0.0
	strategy.adjust_candidate(tied_risky, tied_table, hard)
	strategy.adjust_candidate(lead_risky, lead_table, hard)
	_expect(lead_risky.total_score < tied_risky.total_score, "An AI well ahead must discount risky offense more strongly")
	var easy_profile := AIDifficultyProfile.for_id(&"easy")
	var easy_value := AIShotCandidate.new()
	easy_value.object_number = 15
	easy_value.success_probability = 0.7
	easy_value.total_score = 0.0
	var hard_value := AIShotCandidate.new()
	hard_value.object_number = 15
	hard_value.success_probability = 0.7
	hard_value.total_score = 0.0
	strategy.adjust_candidate(easy_value, tied_table, easy_profile)
	strategy.adjust_candidate(hard_value, tied_table, hard)
	_expect(hard_value.total_score > easy_value.total_score, "Higher AI difficulty must reason more strongly about ball value without changing raw precision")

	var hud := Mode61HUD.new()
	hud.configure("JOGADOR", "IA", 61)
	hud.update_scores([34, 42], 1, -1, 0, [], "", false)
	var score_texts := hud.score_texts_for_test()
	_expect(score_texts == PackedStringArray(["34", "42"]), "The Mode 61 HUD must permanently reflect both scores")
	hud.free()

func _test_modular_pool_ai() -> void:
	var ai := PoolAI.new()
	ai.configure(&"hard", &"technical")
	ai.configure_quality(&"balanced")
	_expect(ai.quality == &"high", "AI compute quality must remain high even when an old save requests another setting")
	_expect(PoolAIController.MOBILE_COMPUTE_QUALITY == &"balanced", "Android must use the balanced AI compute budget")
	var ai_visual := PoolSimulation.new()
	var easy_visual := ai_visual._ai_preparation_motion_profile(&"easy", 0.25, 0.3)
	var master_visual := ai_visual._ai_preparation_motion_profile(&"master", 0.25, 0.3)
	var strong_visual := ai_visual._ai_preparation_motion_profile(&"master", 0.90, 0.3)
	_expect(int(easy_visual.adjustments) < int(master_visual.adjustments), "Master cue preparation should use more deliberate micro-adjustments than Easy")
	_expect(float(easy_visual.correction_rad) > float(master_visual.correction_rad), "Higher difficulties must make smaller and more precise visual corrections")
	_expect(float(strong_visual.pull_target) > float(master_visual.pull_target), "AI cue pullback must visibly follow the selected physical power")
	_expect(PoolSimulation.AI_IDLE == &"AI_IDLE" and PoolSimulation.AI_WAITING == &"AI_WAITING", "AI preparation must expose the requested explicit state contract")
	ai_visual.free()
	var mobile_master := AIDifficultyProfile.for_id(&"master")
	mobile_master.apply_quality(&"balanced")
	_expect(mobile_master.maximum_candidates == 38 and mobile_master.maximum_simulations == 8 and mobile_master.simulation_steps == 160, "Balanced Master AI must preserve a stronger mobile search budget")
	ai.set_deterministic_seed(42017)
	var balls: Array = [
		AIFakeBall.new(0, Vector2(500, 400)),
		AIFakeBall.new(1, Vector2(500, 180)),
		AIFakeBall.new(9, Vector2(790, 390)),
	]
	var context := {
		"mode": &"nine_ball",
		"table_size": Vector2(1000, 500),
		"pockets": [Vector2(500, 0), Vector2(1000, 500)],
		"physics": {"maximum_speed": 1250.0, "cloth_deceleration": 72.0, "ball_restitution": 0.94, "cushion_restitution": 0.82},
	}
	var shot := ai.choose_shot(balls, [1], 12.0, context)
	_expect(int(shot.target_number) == 1, "Nine-ball AI must contact the lowest legal ball first")
	_expect(Vector2(shot.direction).dot(Vector2.UP) > 0.98, "Ghost-ball planning should aim through the center on a straight pot")
	_expect(float(shot.power) >= 0.06 and float(shot.power) <= 0.96, "AI power must remain inside the physical shot envelope")
	_expect(Vector2(shot.pocket).distance_to(Vector2(500, 0)) < 0.01, "AI must choose the straight, shortest and widest pocket route instead of an inferior diagonal pocket")
	_expect(bool(Dictionary(shot.simulation).get("target_pocketed", false)), "The selected power must be physically validated to pocket the intended ball")
	_expect(bool(Dictionary(shot.simulation).get("validated_pot", false)) and bool(Dictionary(shot.simulation).get("intended_pocket_matched", false)), "Physical validation must confirm the intended pocket with safe execution margins")
	_expect(float(Dictionary(shot.simulation).get("target_pocket_speed", 0.0)) >= 75.0, "A validated direct pot must reach the pocket with a safe residual speed instead of dying at the jaw")
	_expect(float(Dictionary(shot.simulation).get("target_pocket_alignment", 0.0)) >= 0.9, "A direct pot must enter through the central pocket corridor instead of grazing the capture circle")
	_expect(float(shot.power) >= float(shot.validated_power_floor), "Execution dispersion must never weaken a shot below its physically validated power floor")
	var authoritative := PoolSimulation.new()
	authoritative._opening_player_override = 0
	authoritative.new_match()
	for authoritative_ball in authoritative.balls:
		authoritative_ball.pocketed = authoritative_ball.number not in [0, 1]
	var authoritative_cue: Variant = authoritative._ball_by_number(0)
	var authoritative_target: Variant = authoritative._ball_by_number(1)
	authoritative_cue.position = Vector2(500, 400)
	authoritative_target.position = Vector2(500, 180)
	authoritative._prepare_ball_shot(authoritative_cue, Vector2(shot.direction), authoritative.profile.shot_speed(float(shot.power)), Vector2(shot.spin))
	authoritative._shot_active = true
	for _step in range(900):
		authoritative._step_simulation(PoolSimulation.FIXED_STEP)
		if authoritative_target.pocketed or authoritative._all_stopped():
			break
	_expect(authoritative_target.pocketed and not authoritative_cue.pocketed, "A planner-confirmed direct pot must also succeed in the authoritative match physics")
	authoritative.free()
	_expect(ai.last_result.candidates_considered > 0 and ai.last_result.elapsed_ms < 250.0, "AI planning must produce candidates within the Android decision budget")
	var placement_balls: Array = [
		AIFakeBall.new(0, Vector2(120, 120)),
		AIFakeBall.new(5, Vector2(700, 250)),
	]
	var placement_context := {
		"mode": &"mode_61",
		"table_size": Vector2(1000, 500),
		"pockets": [Vector2(1000, 250)],
		"ball_in_hand_bounds": Rect2(Vector2(15, 15), Vector2(970, 470)),
	}
	var placement := ai.choose_ball_in_hand_position(placement_balls, [5], 12.0, placement_context)
	_expect(placement.x > 400.0 and absf(placement.y - 250.0) < 30.0, "Ball-in-hand AI must derive a strong ghost-ball alignment after evaluating the full table")
	var direct_candidates := ai.planner.last_candidates.filter(func(item: AIShotCandidate) -> bool: return item.shot_type == &"direct")
	_expect(not direct_candidates.is_empty(), "A clear table must produce an offensive direct candidate")
	var beginner := AIDifficultyProfile.for_id(&"beginner")
	var normal := AIDifficultyProfile.for_id(&"normal")
	var master := AIDifficultyProfile.for_id(&"master")
	_expect(beginner.aim_sigma > master.aim_sigma and beginner.maximum_candidates < master.maximum_candidates, "Difficulty must scale execution error and reasoning budget independently")
	_expect(beginner.aim_sigma <= 0.032 and beginner.minimum_success >= 0.45 and beginner.planning_depth >= 1, "Even Beginner AI must retain competent aim, reject bad odds, and plan beyond a blind direct hit")
	_expect(master.maximum_candidates == 48 and master.maximum_simulations == 10 and master.simulation_steps == 200, "Master AI must use the tuned strategic search budget")
	_expect(master.aim_sigma > 0.0 and master.aim_sigma < normal.aim_sigma * 0.1, "Master must retain a tiny nonzero execution dispersion while being far more precise than Normal")
	var power_calculator := AIPowerCalculator.new()
	var physics := Dictionary(context.physics)
	var short_power := power_calculator.calculate(100.0, 100.0, 0.0, &"direct", physics)
	var long_power := power_calculator.calculate(600.0, 650.0, 0.0, &"direct", physics)
	var cut_power := power_calculator.calculate(600.0, 650.0, 55.0, &"direct", physics)
	_expect(short_power < long_power and long_power < cut_power, "Force calculation must increase from short to long routes and compensate energy loss on a cut")
	for difficulty_id in [&"beginner", &"easy", &"normal", &"hard", &"professional", &"master"]:
		var pocket_ai := PoolAI.new()
		pocket_ai.configure(difficulty_id, &"strategic")
		pocket_ai.set_deterministic_seed(7701)
		var level_shot := pocket_ai.choose_shot(balls, [1], 12.0, context)
		_expect(Vector2(level_shot.pocket).distance_to(Vector2(500, 0)) < 0.01, "Every difficulty must use the same correct pocket geometry on a clear table")
		_expect(bool(Dictionary(level_shot.simulation).get("target_pocketed", false)), "Every difficulty must physically validate its selected route and force")
		_expect(float(Dictionary(level_shot.simulation).get("target_pocket_speed", 0.0)) >= 75.0, "Every difficulty must retain a safe pocket-speed reserve after physical calibration")
		_expect(float(Dictionary(level_shot.simulation).get("target_pocket_alignment", 0.0)) >= 0.9, "Every difficulty must validate a centered pocket entry direction")
		_expect(float(level_shot.power) >= float(level_shot.validated_power_floor), "Every difficulty must preserve the calibrated minimum force after execution error")
		var geometric_direction := Vector2(balls[0].position).direction_to(Vector2(level_shot.ghost))
		_expect(absf(Vector2(level_shot.direction).angle_to(geometric_direction)) < 0.0001, "Difficulty execution must not corrupt a physically validated direction")
		var break_context := context.duplicate(true)
		break_context["is_break"] = true
		var break_shot := pocket_ai.choose_shot(balls, [1], 12.0, break_context)
		_expect(String(break_shot.type) == "break", "Every difficulty must use the dedicated calibrated break")
		_expect(float(break_shot.power) >= 0.88, "Every difficulty must preserve enough break power to satisfy the four-rail rule after execution error")
	var choice_planner := AIShotPlanner.new()
	var ranked_choices: Array[AIShotCandidate] = []
	for score in [1000.0, 930.0, 875.0]:
		var ranked := AIShotCandidate.new()
		ranked.total_score = score
		ranked.success_probability = 0.82
		ranked_choices.append(ranked)
	choice_planner.last_candidates = ranked_choices
	for difficulty_id in [&"beginner", &"easy", &"normal", &"hard", &"professional", &"master"]:
		var decision_profile := AIDifficultyProfile.for_id(difficulty_id)
		for test_seed in range(24):
			choice_planner.set_deterministic_seed(test_seed)
			_expect(choice_planner._select_candidate(decision_profile, AIPersonalityProfile.new()) == ranked_choices[0], "Every AI level must consistently take the strongest fully analyzed decision")
	var risky_choice := AIShotCandidate.new()
	risky_choice.shot_type = &"direct"
	risky_choice.object_number = 15
	risky_choice.total_score = 1000.0
	risky_choice.success_probability = 0.58
	risky_choice.simulation = {"validated_pot": true}
	var reliable_choice := AIShotCandidate.new()
	reliable_choice.shot_type = &"direct"
	reliable_choice.object_number = 10
	reliable_choice.total_score = 900.0
	reliable_choice.success_probability = 0.9
	reliable_choice.simulation = {"validated_pot": true}
	choice_planner.last_candidates = [risky_choice, reliable_choice]
	_expect(choice_planner._select_candidate(normal, AIPersonalityProfile.new()) == reliable_choice, "AI must prefer a clearly more reliable scoring ball when the small score difference cannot justify the risky target")
	var safer_remote := AIShotCandidate.new()
	safer_remote.shot_type = &"direct"
	safer_remote.object_number = 12
	safer_remote.object_distance = 200.0
	safer_remote.total_score = 4652.0
	safer_remote.success_probability = 0.867
	safer_remote.scratch_risk = 0.0
	safer_remote.simulation = {"validated_pot": true}
	var risky_hanger := AIShotCandidate.new()
	risky_hanger.shot_type = &"direct"
	risky_hanger.object_number = 8
	risky_hanger.object_distance = 37.0
	risky_hanger.total_score = 1521.0
	risky_hanger.success_probability = 0.795
	risky_hanger.scratch_risk = 0.36
	risky_hanger.simulation = {"validated_pot": true}
	choice_planner.last_candidates = [safer_remote, risky_hanger]
	_expect(choice_planner._select_candidate(master, AIPersonalityProfile.new()) == safer_remote, "A ball at the mouth must not override a clearly safer and higher-value confirmed pot")
	var rejected_winner := AIShotCandidate.new()
	rejected_winner.shot_type = &"direct"
	rejected_winner.total_score = 3006.0
	rejected_winner.success_probability = 0.90
	rejected_winner.simulation = {"valid": true, "target_pocketed": false, "validated_pot": false, "cue_pocketed": false}
	var legal_safety := AIShotCandidate.new()
	legal_safety.shot_type = &"safety"
	legal_safety.total_score = 1020.0
	legal_safety.simulation = {"valid": true, "cue_pocketed": false}
	choice_planner.last_candidates = [rejected_winner, legal_safety]
	_expect(choice_planner._select_candidate(master, AIPersonalityProfile.new()) == legal_safety, "A physically rejected winning attempt must not override a valid safety")
	var reasonable_offense := AIShotCandidate.new()
	reasonable_offense.shot_type = &"direct"
	reasonable_offense.object_number = 3
	reasonable_offense.total_score = 360.0
	reasonable_offense.success_probability = 0.88
	reasonable_offense.simulation = {"valid": true, "target_pocketed": true, "validated_pot": true, "cue_pocketed": false}
	var marginal_safety := AIShotCandidate.new()
	marginal_safety.shot_type = &"safety"
	marginal_safety.total_score = 1000.0
	marginal_safety.success_probability = 0.91
	marginal_safety.simulation = {"valid": true, "cue_pocketed": false}
	for difficulty_id in [&"beginner", &"easy", &"normal", &"hard", &"professional", &"master"]:
		choice_planner.last_candidates = [marginal_safety, reasonable_offense]
		var commitment_profile := AIDifficultyProfile.for_id(difficulty_id)
		_expect(choice_planner._select_candidate(commitment_profile, AIPersonalityProfile.from_descriptor(&"strategic")) == reasonable_offense, "Every difficulty must take a confirmed reasonable pot over a marginal strategic safety")
	choice_planner.last_candidates = [marginal_safety, reasonable_offense]
	_expect(choice_planner._select_candidate(normal, AIPersonalityProfile.from_descriptor(&"defensive")) == marginal_safety, "A genuinely defensive personality must retain its tactical identity")
	var budget_bank := AIShotCandidate.new()
	budget_bank.target_number = 5
	budget_bank.object_number = 5
	budget_bank.shot_type = &"bank"
	budget_bank.total_score = 1400.0
	var budget_direct := AIShotCandidate.new()
	budget_direct.target_number = 5
	budget_direct.object_number = 5
	budget_direct.shot_type = &"direct"
	budget_direct.total_score = 1200.0
	choice_planner.last_candidates = [budget_bank, budget_direct]
	var budget_table := {"legal_numbers": [5]}
	_expect(choice_planner._simulation_candidates(budget_table, master).has(budget_direct), "The best direct route for each legal ball must always receive a physical simulation slot")
	var analyzer := AITableAnalyzer.new()
	var table := analyzer.analyze(balls, [1], [Vector2(1000, 250)], 12.0, Vector2(1000, 500), context)
	var predictor := AITrajectoryPredictor.new()
	var candidate := predictor.direct_candidate(table.cue, analyzer.find_ball(table, 1), Vector2(500, 0), 0, table, analyzer, master)
	_expect(candidate.accepted and candidate.ghost.distance_to(Vector2(500, 204)) < 0.01, "Ghost ball must be exactly two radii behind the object ball")
	var blocked_balls := balls.duplicate()
	blocked_balls.append(AIFakeBall.new(4, Vector2(500, 300)))
	var blocked_table := analyzer.analyze(blocked_balls, [1], [Vector2(500, 0)], 12.0, Vector2(1000, 500), context)
	var blocked := predictor.direct_candidate(blocked_table.cue, analyzer.find_ball(blocked_table, 1), Vector2(500, 0), 0, blocked_table, analyzer, master)
	_expect(not blocked.accepted, "A ball inside the true two-radius cue corridor must reject a false direct pot")
	var safety := AISafetyPlanner.new().generate(blocked_table, analyzer, master, AIPersonalityProfile.from_descriptor(&"defensive"))
	_expect(not safety.is_empty() or not predictor.kick_candidates(blocked_table.cue, analyzer.find_ball(blocked_table, 1), blocked_table, analyzer, master).is_empty(), "A blocked offense should expose a legal safety or one-rail escape")
	var strategic_safety := AISafetyPlanner.new().generate(blocked_table, analyzer, master, AIPersonalityProfile.from_descriptor(&"strategic"))
	if not safety.is_empty() and not strategic_safety.is_empty():
		_expect(is_equal_approx(safety[0].defensive_score, strategic_safety[0].defensive_score), "Safety geometry must be personality-neutral before the central ranking applies the personality exactly once")

func _test_direct_multiplayer_contract() -> void:
	_expect(not FileAccess.file_exists("res://autoload/lan_multiplayer_service.gd"), "The obsolete ENet transport must stay removed so full snapshots never exceed its UDP MTU")
	_expect(PoolStateCodec.normalize_room_code(" ab-c 29 ") == "ABC29", "Online multiplayer should normalize a partially typed room code")
	_expect(PoolStateCodec.normalize_room_code("ABCI01") == "ABC", "Room codes should reject ambiguous characters that are difficult to read on a phone")
	var host := PoolSimulation.new()
	host.configure_mode(&"eight_ball")
	host.configure_lan(0, true)
	host.new_match()
	var initial_state := host.get_network_state()
	_expect(Array(initial_state.get("balls", [])).size() == 16, "Multiplayer snapshots should contain the complete rack")
	var encoded_state := PoolStateCodec.encode_state(initial_state, 1)
	_expect(encoded_state.size() <= PoolStateCodec.MAX_PACKET_BYTES, "Compact pool snapshots must fit in one EOS P2P packet")
	var decoded_state := PoolStateCodec.decode(encoded_state)
	_expect(int(decoded_state.get("sequence", 0)) == 1 and Array(Dictionary(decoded_state.get("state", {})).get("balls", [])).size() == 16, "EOS snapshots should retain sequence and every ball")
	var corrupted_state := encoded_state.duplicate()
	corrupted_state[8] = corrupted_state[8] ^ 1
	_expect(PoolStateCodec.decode(corrupted_state).is_empty(), "Corrupted EOS snapshots must fail their state hash")
	var guest := PoolSimulation.new()
	guest.configure_mode(&"eight_ball")
	guest.configure_lan(1, false)
	guest.new_match()
	guest.apply_network_state(initial_state)
	_expect(guest.controls_locked and guest.rules.current_player == 0, "The guest must wait for the host's opening turn")
	guest.rules.current_player = 1
	guest.controls_locked = false
	guest.aim_angle = 0.42
	var stale_host_state := initial_state.duplicate(true)
	stale_host_state.current_player = 1
	stale_host_state.aim_angle = -1.2
	stale_host_state.shot_active = false
	guest.apply_network_state(stale_host_state)
	_expect(is_equal_approx(guest.aim_angle, 0.42), "Host snapshots must never overwrite the guest's local aim during its turn")
	var emitted_pose_power := [-1.0]
	guest.network_cue_pose_requested.connect(func(_angle: float, power: float, _spin: Vector2, _phase: int, _cue_id: String) -> void: emitted_pose_power[0] = power)
	guest._network_cue_pose_last_msec = -1000
	guest.ball_in_hand = false
	guest.adjust_aim(0.1)
	_expect(is_zero_approx(float(emitted_pose_power[0])), "Aiming on the guest must not make the remote power control look permanently active")
	guest.perform_remote_cue_pose(0.2, 0.8, Vector2.ZERO, PoolStateCodec.CuePhase.AIM)
	_expect(is_zero_approx(guest._remote_cue_pull), "Remote aim packets must not retain stale cue force on the client")
	guest._pull_touch = 4
	guest._power_control_pressed = true
	guest.cue_pull = 0.7
	var host_turn_state := initial_state.duplicate(true)
	host_turn_state.current_player = 0
	host_turn_state.shot_active = false
	guest.apply_network_state(host_turn_state)
	_expect(guest._pull_touch == -1 and not guest._power_control_pressed and is_zero_approx(guest.cue_pull), "An authoritative turn change must cancel stale client power input")
	var guest_pocket_events: Array[int] = []
	var guest_pocket_routes: Array[int] = []
	guest.ball_pocketed.connect(func(number: int, pocket_index: int) -> void:
		guest_pocket_events.append(number)
		guest_pocket_routes.append(pocket_index)
	)
	var pocketed_state := host_turn_state.duplicate(true)
	pocketed_state.shot_active = true
	for ball_state_value: Variant in pocketed_state.balls:
		var ball_state: Dictionary = ball_state_value
		if int(ball_state.number) == 1:
			ball_state.position = Vector2.ZERO
			ball_state.velocity = Vector2(-80.0, -45.0)
			ball_state.pocketed = true
	guest.apply_network_state(pocketed_state)
	_expect(not guest._pocket_effects.is_empty() and guest_pocket_events.is_empty(), "A remote pocket must show its table fall before entering the drawer")
	guest._update_visual_effects(PoolSimulation.NETWORK_POCKET_DRAWER_DELAY + 0.01)
	_expect(guest_pocket_events.is_empty() and guest._ball_return_events.size() == 1, "A remote pocket must enter the continuous return route instead of teleporting into the drawer")
	guest._update_visual_effects(1.1)
	_expect(guest_pocket_events == [1], "The remote pocket must reach the drawer only after completing the rear return route")
	_expect(guest_pocket_routes == [0], "The remote drawer event must preserve the real pocket route")
	host.rules.current_player = 1
	host.controls_locked = true
	_expect(host.perform_remote_cue_placement(Vector2(240, 245), false), "The host should accept a valid live cue-ball placement preview from the guest")
	_expect(host.ball_in_hand and host._ball_by_number(0).position.is_equal_approx(Vector2(240, 245)), "A placement preview must move the authoritative cue ball without ending ball in hand")
	_expect(host.perform_remote_cue_placement(Vector2(270, 250)), "The remote opening player should confirm free cue-ball placement through the host")
	guest.ball_in_hand = true
	guest.controls_locked = false
	_expect(guest._cue_ball_uses_hand_visual(), "The local ball-in-hand glove must replace, not duplicate, the cue-ball sprite and shadow")
	_expect(host.balls[0].position.x <= PoolSimulation.HEAD_STRING_X, "The host must enforce the opening kitchen limit on remote clients")
	_expect(host.perform_remote_shot(0.0, 0.35, Vector2.ZERO, GameContent.cues()[-1]), "The authoritative host should accept the guest's legal turn with its equipped cue")
	_expect(host._shot_active, "A remote request should start the authoritative simulation")
	host.free()
	guest.free()

func _test_profiles() -> void:
	var arcade := PhysicsProfile.arcade()
	var balanced := PhysicsProfile.balanced()
	var realistic := PhysicsProfile.realistic()
	_expect(arcade.cloth_deceleration < balanced.cloth_deceleration, "Arcade should roll longer than Balanced")
	_expect(realistic.cloth_deceleration > balanced.cloth_deceleration, "Realistic should lose speed faster than Balanced")
	var beginner_ai := PoolSimulation.new()
	beginner_ai.configure_rival("Beginner", &"beginner")
	var beginner_skill := beginner_ai.rival_skill
	_expect(beginner_ai.ai_difficulty == &"beginner" and beginner_ai.ai.profile.id == &"beginner", "The selected beginner profile must reach the live AI controller")
	beginner_ai.configure_rival("Master", &"master")
	_expect(beginner_skill < beginner_ai.rival_skill, "The selectable match difficulty must also scale simulated rival scoring")
	_expect(beginner_ai.ai_difficulty == &"master" and beginner_ai.ai.profile.id == &"master", "The selected master profile must replace the normal AI profile")
	beginner_ai.free()
	var save_script: Script = load("res://autoload/save_service.gd")
	var fresh_service: Node = save_script.new()
	_expect(String(fresh_service.defaults().settings.match_difficulty) == "normal", "New saves must persist a default difficulty for quick and special matches")
	_expect(bool(fresh_service.defaults().settings.music_enabled), "New saves must enable background music by default")
	_expect(is_equal_approx(float(fresh_service.defaults().settings.music_volume), 0.35), "New saves must use the restrained default music volume")
	_expect(bool(fresh_service.defaults().settings.effects_enabled), "New saves must enable gameplay effects by default")
	_expect(is_equal_approx(float(fresh_service.defaults().settings.effects_volume), 0.8), "New saves must persist an independent gameplay-effects volume")
	_expect(is_equal_approx(float(fresh_service.defaults().settings.ui_volume), 0.75), "New saves must persist an independent interface volume")
	_expect(bool(fresh_service.defaults().settings.notifications_enabled), "New saves must enable real in-game mission notices by default")
	_expect(bool(fresh_service.defaults().settings.rack_preparation_animation), "New saves must enable the optional rack preparation animation by default")
	fresh_service.free()

func _test_spherical_ball_physics() -> void:
	var simulation := PoolSimulation.new()
	var ball: Variant = PoolSimulation.BallState.new(10, Vector2(200, 250))
	var initial_orientation: Quaternion = ball.orientation
	var initial_visual_angle: float = ball.visual_rotation_angle
	var expected_visual_angle := initial_visual_angle
	simulation._prepare_ball_shot(ball, Vector2.RIGHT, simulation.profile.shot_speed(0.5), Vector2(0.35, -0.25))
	_expect(ball.spin.length() <= 1.001 and ball.motion_state == &"MOVING", "A struck ball must start with normalized English in the moving state")
	for step in range(120):
		var visual_distance: float = ball.velocity.length() * PoolSimulation.FIXED_STEP
		ball.position += ball.velocity * PoolSimulation.FIXED_STEP
		simulation._apply_motion_decay(ball, PoolSimulation.FIXED_STEP)
		simulation._integrate_ball_orientation(ball, PoolSimulation.FIXED_STEP, visual_distance)
		expected_visual_angle = fposmod(expected_visual_angle + visual_distance / PoolSimulation.BALL_RADIUS, TAU)
	_expect(not ball.orientation.is_equal_approx(initial_orientation), "Distance travelled must change the full spherical orientation")
	_expect(not is_equal_approx(ball.visual_rotation_angle, initial_visual_angle), "Travel distance must advance the persistent 2D sprite rotation")
	_expect(absf(angle_difference(ball.visual_rotation_angle, expected_visual_angle)) < 0.0001, "The sprite must rotate one exact radian per ball radius travelled so it never looks like it is sliding")
	_expect(ball.angular_velocity.length() > 0.0 and ball.velocity.length() < simulation.profile.shot_speed(0.5), "Rolling must remain synchronized while cloth friction removes speed")
	_expect(simulation.profile.shot_speed(0.2) < simulation.profile.shot_speed(0.6) and simulation.profile.shot_speed(0.6) < simulation.profile.shot_speed(1.0), "The centralized shot curve must be monotonic")
	_expect(not bool(ProjectSettings.get_setting("debug/physics_visualizer", true)), "The physics visualizer must remain disabled in normal builds")
	var atlas: Texture2D = load("res://assets/balls/pool_ball_64f_atlas.png")
	_expect(atlas != null and atlas.get_width() == BallSpriteSheet.ATLAS_SIZE, "All sixteen balls must share the pre-rendered sprite atlas")
	var surface_atlas: Texture2D = load("res://assets/balls/pool_ball_surface_atlas.png")
	_expect(surface_atlas != null and surface_atlas.get_size() == Vector2(1152, 640), "Live ball rendering must share one padded lossless spherical surface atlas")
	var drawer_atlas: Texture2D = load("res://assets/balls/pool_ball_drawer_atlas.png")
	_expect(drawer_atlas != null and drawer_atlas.get_size() == Vector2(512, 512), "The drawer must use its dedicated high-resolution lossless ball atlas")
	var drawer_source := FileAccess.get_file_as_string("res://ui/pocketed_ball_drawer.gd")
	_expect(drawer_source.find("DRAWER_BALL_ATLAS") >= 0 and drawer_source.find("pool_ball_64f_atlas") == -1, "The drawer must not sample the large compressed animation atlas")
	simulation._setup_ball_sphere_sprites()
	_expect(simulation._ball_sphere_sprites.size() == 16 and simulation._ball_sphere_sprites[10].material is ShaderMaterial, "Gameplay must render sixteen CanvasItem spheres without a 3D viewport")
	_expect(BallSpriteSheet.FRAME_COUNT == 64 and BallSpriteSheet.frame_for_angle(0.0) == 0 and BallSpriteSheet.frame_for_angle(TAU - 0.0001) == 63, "One complete visual rotation must map continuously to exactly 64 frames")
	_expect(BallSpriteSheet.frame_region(8, 0) != BallSpriteSheet.frame_region(9, 0), "Ball 8 and striped ball 9 must keep distinct atlas regions")
	var right_roll: Variant = PoolSimulation.BallState.new(10, Vector2.ZERO)
	var diagonal_roll: Variant = PoolSimulation.BallState.new(10, Vector2.ZERO)
	right_roll.velocity = Vector2.RIGHT * 120.0
	diagonal_roll.velocity = Vector2(0.7, 0.7).normalized() * 120.0
	simulation._integrate_ball_orientation(right_roll, PoolSimulation.FIXED_STEP, PoolSimulation.BALL_RADIUS)
	simulation._integrate_ball_orientation(diagonal_roll, PoolSimulation.FIXED_STEP, PoolSimulation.BALL_RADIUS)
	_expect(not right_roll.orientation.is_equal_approx(diagonal_roll.orientation), "The visible spherical rotation axis must follow the actual travel direction")
	var stopped_visual_angle: float = ball.visual_rotation_angle
	simulation._reset_ball_motion(ball)
	simulation._integrate_ball_orientation(ball, PoolSimulation.FIXED_STEP)
	_expect(is_equal_approx(ball.visual_rotation_angle, stopped_visual_angle), "A stopped ball must preserve its current sprite frame")
	simulation.free()

func _test_group_assignment() -> void:
	var rules := EightBallRules.new()
	var balls: Array = []
	for number in range(16):
		balls.append(FakeBall.new(number, number == 1))
	var result := rules.evaluate_shot(1, [1], false, balls)
	_expect(result.legal, "An open-table hit on ball 1 should be legal")
	_expect(rules.groups[0] == EightBallRules.Group.SOLIDS, "Pocketing ball 1 should assign solids")
	_expect(result.continue_turn, "A legal own-group pocket should continue the turn")

func _test_wrong_first_ball() -> void:
	var rules := EightBallRules.new()
	rules.groups = [EightBallRules.Group.SOLIDS, EightBallRules.Group.STRIPES]
	var balls: Array = [FakeBall.new(0), FakeBall.new(2), FakeBall.new(10)]
	var result := rules.evaluate_shot(10, [], false, balls)
	_expect(result.foul, "A solid player hitting a stripe first should foul")
	_expect(rules.current_player == 1, "A foul should pass the turn")

func _test_early_eight_ball() -> void:
	var rules := EightBallRules.new()
	var balls: Array = [FakeBall.new(0), FakeBall.new(1), FakeBall.new(8, true)]
	var result := rules.evaluate_shot(1, [8], false, balls)
	_expect(rules.is_finished, "Pocketing ball 8 should finish the match")
	_expect(result.winner == 1, "Early ball 8 should award the rival")

func _test_wpa_eight_ball_break() -> void:
	var balls: Array = []
	for number in range(16):
		balls.append(FakeBall.new(number, number == 1))
	var rules := EightBallRules.new()
	var break_result := rules.evaluate_shot(1, [1], false, balls, true, true, 4)
	_expect(break_result.legal and break_result.continue_turn, "A legal 8-ball break pocket should continue the inning")
	_expect(rules.groups[0] == EightBallRules.Group.OPEN, "The 8-ball table must remain open after the break")
	var eight_break := EightBallRules.new()
	var eight_result := eight_break.evaluate_shot(1, [8], false, balls, true, true, 4)
	_expect(bool(eight_result.spot_eight) and not eight_break.is_finished, "The 8-ball made on a legal break must be spotted, not end the rack")
	var assigned := EightBallRules.new()
	assigned.groups = [EightBallRules.Group.SOLIDS, EightBallRules.Group.STRIPES]
	var no_rail := assigned.evaluate_shot(2, [], false, balls, false, false, 0)
	_expect(no_rail.foul, "A shot with no pocket and no rail after contact must be a foul")

func _test_wpa_nine_ball_rules() -> void:
	var combo := NineBallRules.new()
	var combo_result := combo.evaluate_shot(1, [9], false, true, 1)
	_expect(combo_result.legal and combo.is_finished and combo.winner == 0, "A legal combination into the 9-ball must win immediately")
	var foul := NineBallRules.new()
	var foul_result := foul.evaluate_shot(2, [9], false, true, 1)
	_expect(foul_result.foul and bool(foul_result.spot_nine), "A 9-ball pocketed after hitting the wrong ball first must be spotted")
	var three_fouls := NineBallRules.new()
	for index in range(3):
		three_fouls.current_player = 0
		three_fouls.evaluate_shot(2, [], false, false, 1)
	_expect(three_fouls.is_finished and three_fouls.winner == 1, "Three consecutive 9-ball fouls must lose the rack")

func _test_ten_ball_and_odd_even_rules() -> void:
	var early_ten := TEN_BALL_RULES.new()
	var early_result: Dictionary = early_ten.evaluate_shot(1, [10], false, true, 1)
	_expect(bool(early_result.spot_ten) and not early_ten.is_finished, "10-ball pocketed before becoming the lowest ball must be respotted")
	var final_ten := TEN_BALL_RULES.new()
	var final_result: Dictionary = final_ten.evaluate_shot(10, [10], false, true, 10)
	_expect(final_result.legal and final_ten.is_finished and final_ten.winner == 0, "10-ball must win only as the final ordered ball")
	var wrong_ten := TEN_BALL_RULES.new()
	_expect(bool(wrong_ten.evaluate_shot(2, [], false, true, 1).foul), "10-ball must require first contact with the lowest active ball")

	var parity_balls: Array = []
	for number in range(1, 16):
		parity_balls.append(FakeBall.new(number, number == 2))
	var parity := ODD_EVEN_RULES.new()
	var assignment: Dictionary = parity.evaluate_shot(2, [2], false, parity_balls, true, false)
	_expect(parity.groups == [ODD_EVEN_RULES.Group.EVEN, ODD_EVEN_RULES.Group.ODD] and assignment.continue_turn, "The first legal even ball must assign the even group")
	var penalties: Dictionary = parity.evaluate_shot(3, [], false, parity_balls, true, false)
	_expect(penalties.foul and Array(penalties.penalty_balls_removed) == [3, 5], "Directly hitting the opponent group must apply the two-ball Brazilian penalty")
	var early_castigo := ODD_EVEN_RULES.new()
	early_castigo.groups = [ODD_EVEN_RULES.Group.EVEN, ODD_EVEN_RULES.Group.ODD]
	var early_castigo_result: Dictionary = early_castigo.evaluate_shot(1, [1], false, parity_balls, true, false)
	_expect(early_castigo_result.winner == 1 and early_castigo.is_finished, "Pocketing the castigo before clearing the group must lose the rack")
	var winning_balls: Array = []
	for number in range(1, 16):
		winning_balls.append(FakeBall.new(number, number == 1 or (number % 2 == 0)))
	var legal_castigo := ODD_EVEN_RULES.new()
	legal_castigo.groups = [ODD_EVEN_RULES.Group.EVEN, ODD_EVEN_RULES.Group.ODD]
	var castigo_result: Dictionary = legal_castigo.evaluate_shot(1, [1], false, winning_balls, true, false)
	_expect(castigo_result.winner == 0 and legal_castigo.is_finished, "After clearing the even group, a separate legal shot on ball 1 must win")

func _test_story_save_slots() -> void:
	var save_script: Script = load("res://autoload/save_service.gd")
	var service: Node = save_script.new()
	var legacy: Dictionary = service.defaults()
	legacy.erase("story_slots")
	legacy.erase("active_story_slot")
	legacy.version = 7
	legacy.defeated_npcs = ["n00", "n01"]
	var migrated: Dictionary = service._migrate(legacy)
	_expect(Array(migrated.story_slots).size() == 3 and bool(migrated.story_slots[0].occupied), "The existing campaign must migrate into story slot 1")
	_expect(Array(migrated.story_slots[0].defeated_npcs) == ["n00", "n01"], "Story-slot migration must preserve defeated NPC IDs")
	_expect(int(migrated.active_story_slot) == 0, "The migrated campaign must remain the active story slot")
	service.free()

func _test_simulation_settles() -> void:
	var simulation := PoolSimulation.new()
	simulation.new_match()
	var cue: Variant = simulation.balls[0]
	var start: Vector2 = cue.position
	cue.velocity = Vector2(520.0, 0.0)
	for step in range(3600):
		simulation._step_simulation(PoolSimulation.FIXED_STEP)
	_expect(cue.position.distance_to(start) > 50.0, "A moving cue ball should advance across the table")
	_expect(simulation._all_stopped(), "The fixed-step simulation should settle without residual motion")
	simulation.free()

func _test_content_progression() -> void:
	_expect(GameContent.REGIONS.size() == 6, "Story Mode should expose six playable districts")
	_expect(GameContent.npcs().size() == 60, "Story Mode should expose sixty distinct NPCs")
	_expect(GameContent.cues().size() == 66, "Shop should expose sixty-six distinct cues")
	var personal_cue := GameContent.cue("personal_rose_wings")
	_expect(String(personal_cue.get("id", "")) == "personal_rose_wings", "The Asas de Rosa cue must resolve by its stable content ID")
	_expect(GameContent.cues().any(func(cue_data: Dictionary) -> bool: return String(cue_data.id) == "personal_rose_wings"), "The Asas de Rosa cue must be available in the public shop catalog")
	_expect(int(personal_cue.get("price", 0)) > 0, "The Asas de Rosa cue must have a real purchase price")
	_expect(GameContent.owned_cues(["aurora"]).size() == 1, "A save that has not purchased Asas de Rosa must not see it in inventory")
	_expect(GameContent.owned_cues(["aurora", "personal_rose_wings"]).size() == 2, "A save that owns Asas de Rosa must see it in inventory")
	var defeated_npcs: Array = []
	for region_index in range(GameContent.REGIONS.size()):
		var region_data: Dictionary = GameContent.REGIONS[region_index]
		_expect(GameContent.npcs_for_region(String(region_data.id)).size() == 10, "Every region should expose ten NPC rivals")
		_expect(GameContent.is_region_unlocked(region_data, defeated_npcs), "A district must unlock only after the previous district is complete")
		for npc_data in GameContent.npcs_for_region(String(region_data.id)):
			var match_mode := StringName(npc_data.match_mode)
			_expect(match_mode in [&"eight_ball", &"nine_ball", &"ten_ball", &"mode_61", &"odd_even"], "Every story rival fallback must use one of the five campaign modes")
		if region_index + 1 < GameContent.REGIONS.size():
			_expect(not GameContent.is_region_unlocked(GameContent.REGIONS[region_index + 1], defeated_npcs), "The next district must remain locked before all ten rivals are defeated")
		for npc_id in region_data.npc_ids:
			defeated_npcs.append(String(npc_id))
		_expect(GameContent.is_region_completed(region_data, defeated_npcs), "Defeating all ten rivals must complete the district")
	for index in range(1, GameContent.REGIONS.size()):
		_expect(int(GameContent.REGIONS[index].unlock_wins) > int(GameContent.REGIONS[index - 1].unlock_wins), "Region unlock requirements must increase")
	var cues := GameContent.cues()
	for index in range(1, cues.size()):
		_expect(int(cues[index].price) > int(cues[index - 1].price), "Cue prices must increase with tier")
		_expect(float(cues[index].power) >= float(cues[index - 1].power), "Cue power must not regress through the catalog")
		_expect(float(cues[index].aim) >= float(cues[index - 1].aim), "Cue aim must not regress through the catalog")
		_expect(float(cues[index].spin) >= float(cues[index - 1].spin), "Cue spin must not regress through the catalog")
		_expect(float(cues[index].control) >= float(cues[index - 1].control), "Cue control must not regress through the catalog")
	var weighted_modes: Array[StringName] = []
	for roll in [0.0, 0.249, 0.25, 0.449, 0.45, 0.599, 0.60, 0.849, 0.85, 0.999]:
		weighted_modes.append(StoryContent.random_story_mode(float(roll)))
	_expect(weighted_modes.has(&"eight_ball") and weighted_modes.has(&"nine_ball") and weighted_modes.has(&"ten_ball") and weighted_modes.has(&"mode_61") and weighted_modes.has(&"odd_even"), "Weighted story selection must reach all five campaign modes")
	var total_story_weight := 0.0
	for mode_data in StoryContent.STORY_MODE_WEIGHTS:
		total_story_weight += float(mode_data.weight)
	_expect(is_equal_approx(total_story_weight, 100.0), "Story mode probabilities must total exactly 100 percent")

func _test_rival_cue_identity() -> void:
	var available_cues: Dictionary = {}
	for cue_data: Dictionary in GameContent.cues():
		available_cues[String(cue_data.id)] = true
	var assigned_cues: Dictionary = {}
	for npc_data: Dictionary in GameContent.npcs():
		var cue_id := String(npc_data.get("cue_id", ""))
		_expect(available_cues.has(cue_id), "Every NPC cue must exist in the visual catalog")
		_expect(not assigned_cues.has(cue_id), "Every NPC must keep a distinct personal cue")
		assigned_cues[cue_id] = true
	var simulation := PoolSimulation.new()
	simulation.configure_content(GameContent.cue("aurora"), GameContent.REGIONS[0])
	var npc_data := GameContent.npc("n00")
	var npc_cue := GameContent.cue(String(npc_data.cue_id))
	simulation.configure_rival(String(npc_data.name), &"beginner", npc_data.personality, npc_cue)
	var rival_cue_id := simulation.rival_cue_content_id
	var rival_design := simulation.rival_cue_design_index
	simulation.configure_content(GameContent.cue("cue_64"), GameContent.REGIONS[0])
	_expect(simulation.rival_cue_content_id == rival_cue_id and simulation.rival_cue_design_index == rival_design, "Changing player equipment must not mirror onto the NPC")
	_expect(simulation.cue_content_id == "cue_64", "Player equipment must remain independent from the NPC cue")
	simulation.free()

func _test_economy_balance() -> void:
	_expect(EconomyBalance.STARTING_COINS == 100, "A new player should start well below every premium item")
	var regions := GameContent.REGIONS
	var campaign_reward := EconomyBalance.STARTING_COINS
	for region_index in range(regions.size()):
		var region_data: Dictionary = regions[region_index]
		_expect(int(region_data.entry) == 0, "Story chapters must never charge an entry fee")
		_expect(int(region_data.completion_bonus) == EconomyBalance.district_completion_bonus(region_index), "Every district must expose its balanced completion bonus")
		for npc_data in GameContent.npcs_for_region(String(region_data.id)):
			campaign_reward += int(npc_data.reward)
		campaign_reward += int(region_data.completion_bonus)
		if region_index > 0:
			_expect(int(region_data.reward) > int(regions[region_index - 1].reward), "Story rewards must rise with district difficulty")
			_expect(int(region_data.completion_bonus) > int(regions[region_index - 1].completion_bonus), "District completion bonuses must rise with difficulty")
	var cues := GameContent.cues()
	_expect(int(cues[1].price) > EconomyBalance.STARTING_COINS, "The first upgrade should be earned instead of purchased immediately")
	var early_savings := EconomyBalance.STARTING_COINS
	var first_district_npcs := GameContent.npcs_for_region("velvet")
	for index in range(first_district_npcs.size()):
		early_savings += int(first_district_npcs[index].reward)
	early_savings += int(GameContent.REGIONS[0].completion_bonus)
	var second_district_npcs := GameContent.npcs_for_region("cobalt")
	for index in range(5):
		early_savings += int(second_district_npcs[index].reward)
	_expect(int(cues[1].price) > early_savings, "The first paid cue should remain locked through the first district and five Cobalt victories without ball bonuses")
	early_savings += int(second_district_npcs[5].reward)
	_expect(int(cues[1].price) <= early_savings, "Six Cobalt victories after finishing the first district must guarantee the first paid cue")
	_expect(int(cues[-1].price) > campaign_reward, "The final legendary cue should remain a post-story aspiration")
	_expect(int(cues[15].price) <= campaign_reward and int(cues[16].price) > campaign_reward, "A no-spend story completion should reach roughly one quarter of the long cue catalog")
	_expect(int(GameContent.POWERUPS[0].price) >= 5000 and int(GameContent.POWERUPS[-1].price) >= 18000, "Power-ups must be rare and expensive strategic consumables")
	_expect(EconomyBalance.quick_match_reward(&"master") >= EconomyBalance.quick_match_reward(&"beginner") * 10, "Post-story master matches must support the high-end economy")
	_expect(EconomyBalance.quick_match_reward(&"normal") <= 45 and EconomyBalance.quick_match_reward(&"master") <= 200, "Repeatable quick matches must not overpower story progression")
	_expect(EconomyBalance.rematch_reward(int(GameContent.npc("n00").reward)) < int(GameContent.npc("n00").reward), "Rematches must pay less than first victories to prevent easy farming")
	_expect(EconomyBalance.earned_coins(false, 5, 999) == 5 * EconomyBalance.LOSS_BALL_BONUS, "Defeats should pay only a small performance consolation")

func _test_cue_attribute_physics() -> void:
	var cues := GameContent.cues()
	var starter: Dictionary = cues[0]
	var best: Dictionary = cues[-1]
	var starter_simulation := PoolSimulation.new()
	starter_simulation._opening_player_override = 0
	starter_simulation.new_match()
	starter_simulation.configure_content(starter, GameContent.REGIONS[0])
	starter_simulation._set_ball_in_hand(false)
	# Este caso compara uma tacada normal; a saída tem piso competitivo próprio.
	starter_simulation._rack_shot_number = 1
	starter_simulation._execute_shot(0.0, 1.0, Vector2(0.72, 0.0))
	var starter_cue: Variant = starter_simulation._ball_by_number(0)
	var starter_speed: float = starter_cue.velocity.length()
	var starter_spin: float = starter_cue.spin.length()
	var starter_effects: Dictionary = starter_simulation.cue_attribute_effects()

	var best_simulation := PoolSimulation.new()
	best_simulation._opening_player_override = 0
	best_simulation.new_match()
	best_simulation.configure_content(best, GameContent.REGIONS[0])
	best_simulation._set_ball_in_hand(false)
	best_simulation._rack_shot_number = 1
	best_simulation._execute_shot(0.0, 1.0, Vector2(0.72, 0.0))
	var best_cue: Variant = best_simulation._ball_by_number(0)
	var best_speed: float = best_cue.velocity.length()
	var best_spin: float = best_cue.spin.length()
	var best_effects: Dictionary = best_simulation.cue_attribute_effects()

	_expect(best_speed > starter_speed + 180.0, "A top cue must produce materially more real cue-ball speed than the starter at equal pull")
	_expect(best_spin > starter_spin + 0.20, "A top cue must apply materially more real English than the starter at the same selected contact point")
	_expect(float(best_effects.aim_line_distance) > float(starter_effects.aim_line_distance) + 500.0, "Aim must extend the useful trajectory preview instead of being a cosmetic stat")
	_expect(float(best_effects.aim_input_scale) < float(starter_effects.aim_input_scale), "Control must provide finer directional adjustment")
	_expect(float(best_effects.minimum_speed_multiplier) < float(starter_effects.minimum_speed_multiplier), "Control must unlock genuinely softer low-speed shots")
	_expect(float(best_effects.maximum_speed_multiplier) > float(starter_effects.maximum_speed_multiplier), "Power must retain distinct physical capacity from starter to top cue")
	_expect(float(best_effects.spin_capacity) > float(starter_effects.spin_capacity), "Spin must retain distinct capacity without upper-tier saturation")
	starter_simulation.free()
	best_simulation.free()

func _test_touch_cue_shot() -> void:
	var simulation := PoolSimulation.new()
	simulation.new_match()
	_finish_opening_for_test(simulation)
	simulation._table_origin = Vector2(80.0, 80.0)
	simulation._render_scale = 0.9
	var cue: Variant = simulation.balls[0]
	var cue_screen: Vector2 = simulation._table_to_screen(cue.position)
	var press := InputEventScreenTouch.new()
	press.index = 7
	press.pressed = true
	press.position = cue_screen - Vector2(95.0, 0.0)
	simulation._input(press)
	var drag := InputEventScreenDrag.new()
	drag.index = 7
	drag.position = press.position - Vector2(205.0, 0.0)
	simulation._input(drag)
	var release := InputEventScreenTouch.new()
	release.index = 7
	release.pressed = false
	release.position = drag.position
	simulation._input(release)
	_expect(simulation.controls_locked, "Releasing a pulled cue should start and lock the shot")
	_expect(cue.velocity.length() > 200.0, "Touch cue pull should impart velocity to the cue ball")
	simulation.free()

func _test_android_interaction_contracts() -> void:
	_expect(int(ProjectSettings.get_setting("display/window/handheld/orientation", -1)) == 4, "Android must rotate between both landscape sides without allowing portrait")
	_expect(String(ProjectSettings.get_setting("display/window/stretch/aspect", "")) == "expand", "Mobile aspect ratios must expand the viewport instead of drawing black bars")
	var orientation_source := FileAccess.get_file_as_string("res://ui/core/mobile_orientation_controller.gd")
	_expect(orientation_source.contains("DisplayServer.SCREEN_SENSOR_LANDSCAPE"), "Runtime orientation must remain restricted to sensor landscape")
	var left_cutout := MobileUIPolicy.display_safe_margins(Vector2(1280, 720), Vector2(2400, 1080), Rect2(80, 0, 2320, 1080), false)
	var right_cutout := MobileUIPolicy.display_safe_margins(Vector2(1280, 720), Vector2(2400, 1080), Rect2(0, 0, 2320, 1080), false)
	_expect(left_cutout.x > 0.0 and is_zero_approx(left_cutout.z), "Default landscape must reserve the left camera cutout")
	_expect(right_cutout.z > 0.0 and is_zero_approx(right_cutout.x), "Reverse landscape must move the camera cutout margin to the right")
	var simulation := PoolSimulation.new()
	simulation.new_match()
	simulation._table_origin = Vector2(80.0, 80.0)
	simulation._render_scale = 0.9
	for table_point in [Vector2.ZERO, Vector2(250, 125), Vector2(999, 499)]:
		_expect(simulation._screen_to_table(simulation._table_to_screen(table_point)).is_equal_approx(table_point), "Touch/table coordinate conversion must round-trip without scale or offset error")
	var initial_origin := simulation._table_origin
	var initial_scale := simulation._render_scale
	var fine_start := simulation.aim_angle
	simulation._apply_relative_aim_drag(Vector2(10.0, 0.0))
	var fine_delta := absf(angle_difference(fine_start, simulation.aim_angle))
	simulation.aim_angle = fine_start
	simulation._apply_relative_aim_drag(Vector2(50.0, 0.0))
	var medium_delta := absf(angle_difference(fine_start, simulation.aim_angle))
	simulation.aim_angle = fine_start
	simulation._apply_relative_aim_drag(Vector2(100.0, 0.0))
	var large_delta := absf(angle_difference(fine_start, simulation.aim_angle))
	_expect(fine_delta > 0.0 and fine_delta < medium_delta and medium_delta < large_delta, "Relative touch aiming must respond proportionally at 10, 50 and 100 pixel drags")
	_expect(fine_delta < deg_to_rad(2.2), "A ten-pixel touch drag must remain inside the fine aiming range")
	simulation.aim_angle = fine_start
	var cue: Variant = simulation.balls[0]
	var cue_screen: Vector2 = simulation._table_to_screen(cue.position)
	var press := InputEventScreenTouch.new()
	press.index = 31
	press.pressed = true
	press.position = cue_screen + Vector2(0.0, 100.0)
	simulation._input(press)
	var drag := InputEventScreenDrag.new()
	drag.index = 31
	drag.position = press.position + Vector2(75.0, -55.0)
	drag.relative = Vector2(75.0, -55.0)
	simulation._input(drag)
	_expect(simulation._table_origin.is_equal_approx(initial_origin) and is_equal_approx(simulation._render_scale, initial_scale), "Aiming gestures must never move or zoom the automatically fitted table")
	var reserved_area := Rect2(Vector2(120, 90), Vector2(980, 500))
	simulation.set_play_area(reserved_area)
	var table_visual_rect := Rect2(simulation._table_origin - PoolSimulation.TABLE_VISUAL_MARGIN * 0.5 * simulation._render_scale, (PoolSimulation.TABLE_SIZE + PoolSimulation.TABLE_VISUAL_MARGIN) * simulation._render_scale)
	_expect(reserved_area.encloses(table_visual_rect), "Automatic table fitting must keep rails and pockets completely inside the reserved play area")
	var tested_resolutions := [Vector2(720, 1280), Vector2(1080, 1920), Vector2(1080, 2340), Vector2(1080, 2400), Vector2(1440, 3200), Vector2(1280, 800), Vector2(1920, 1080), Vector2(2560, 1440)]
	for requested_size: Vector2 in tested_resolutions:
		# Android is locked to landscape; portrait-reported panel dimensions are
		# normalized to the actual gameplay orientation.
		var landscape_size := Vector2(maxf(requested_size.x, requested_size.y), minf(requested_size.x, requested_size.y))
		var safe_margin := clampf(minf(landscape_size.x, landscape_size.y) * 0.035, 18.0, 38.0)
		var responsive_area := Rect2(
			Vector2(safe_margin + 76.0 + 92.0 + 16.0, safe_margin + 70.0),
			Vector2(landscape_size.x - safe_margin * 2.0 - 296.0, landscape_size.y - safe_margin * 2.0 - 88.0)
		)
		simulation.set_play_area(responsive_area)
		var expected_scale := minf(responsive_area.size.x / (PoolSimulation.TABLE_SIZE.x + PoolSimulation.TABLE_VISUAL_MARGIN.x), responsive_area.size.y / (PoolSimulation.TABLE_SIZE.y + PoolSimulation.TABLE_VISUAL_MARGIN.y))
		_expect(is_equal_approx(simulation._render_scale, expected_scale), "Every requested aspect ratio must fit the largest undistorted table inside its available area")
		_expect(PoolSimulation.BALL_RADIUS * simulation._render_scale >= 5.0, "Balls must remain proportional and legible at every supported Android resolution")

	var cue_for_placement: Variant = simulation._ball_by_number(0)
	_expect(not simulation._cue_placement_is_valid(Vector2(16, 250), cue_for_placement), "Ball in hand must reject positions inside a side cushion")
	_expect(not simulation._cue_placement_is_valid(Vector2(20, 20), cue_for_placement), "Ball in hand must reject corner and pocket collision areas")
	var safe_ai_target: Vector2 = simulation._safe_ai_ball_in_hand_target(Vector2(8, 8), cue_for_placement)
	_expect(simulation._cue_placement_is_valid(safe_ai_target, cue_for_placement), "AI ball-in-hand placement must be sanitized by the same physical validator")
	simulation.ball_in_hand = true
	cue_for_placement.position = Vector2(8, 8)
	simulation._finish_ball_in_hand_placement()
	_expect(simulation.ball_in_hand, "Releasing an invalid cue-ball placement must keep ball in hand active")
	cue_for_placement.position = safe_ai_target
	simulation.ball_in_hand = false

	simulation.game_mode = &"eight_ball"
	simulation.rules.groups = [EightBallRules.Group.SOLIDS, EightBallRules.Group.STRIPES]
	simulation.rules.current_player = 0
	_expect(simulation._aim_target_state(1) == EightBallRules.TARGET_VALID, "A player's own solid must be a valid visual target")
	_expect(simulation._aim_target_state(10) == EightBallRules.TARGET_OPPONENT, "An opponent stripe must be marked invalid without blocking aim")
	_expect(simulation._aim_target_state(8) == EightBallRules.TARGET_NOT_AVAILABLE, "The final eight ball must remain unavailable while the player's group remains")
	for own_number in range(1, 8):
		var own_ball: Variant = simulation._ball_by_number(own_number)
		if own_ball != null:
			own_ball.pocketed = true
	_expect(simulation._aim_target_state(8) == EightBallRules.TARGET_FINAL, "The real eight-ball rules must expose the final ball only after the assigned group is cleared")
	simulation.game_mode = &"nine_ball"
	for active_number in range(1, 10):
		var active_ball: Variant = simulation._ball_by_number(active_number)
		if active_ball != null:
			active_ball.pocketed = false
	_expect(simulation._aim_target_state(1) == NineBallRules.TARGET_VALID and simulation._aim_target_state(9) == NineBallRules.TARGET_NOT_AVAILABLE, "Nine-ball aim feedback must follow the lowest active ball instead of hard-coding ball nine")
	for cleared_number in range(1, 9):
		var cleared_ball: Variant = simulation._ball_by_number(cleared_number)
		if cleared_ball != null:
			cleared_ball.pocketed = true
	_expect(simulation._aim_target_state(9) == NineBallRules.TARGET_FINAL, "Ball nine must become the final valid target when it is the lowest active ball")
	simulation._set_ball_in_hand(false)
	var before_adjustment := simulation.aim_angle
	simulation.adjust_aim(deg_to_rad(0.35))
	_expect(is_equal_approx(simulation.aim_angle, before_adjustment + deg_to_rad(0.35)), "Bottom aim controls must adjust the player direction in precise fixed steps")
	simulation.free()
	var slider_simulation := PoolSimulation.new()
	slider_simulation.new_match()
	_finish_opening_for_test(slider_simulation)
	slider_simulation.set_power_control_area(Rect2(Vector2(20, 120), Vector2(80, 400)))
	var slider_track := slider_simulation._side_power_track_rect()
	var slider_press := InputEventScreenTouch.new()
	slider_press.index = 41
	slider_press.pressed = true
	slider_press.position = slider_track.position + Vector2(slider_track.size.x * 0.5, slider_track.size.y * 0.25)
	slider_simulation._input(slider_press)
	_expect(is_equal_approx(slider_simulation.cue_pull, 0.25), "The side power slider must accept a comfortable touch anywhere along its track")
	var slider_drag := InputEventScreenDrag.new()
	slider_drag.index = 41
	slider_drag.position = slider_track.position + Vector2(slider_track.size.x * 0.5, slider_track.size.y * 0.75)
	slider_drag.relative = Vector2(0, slider_track.size.y * 0.5)
	slider_simulation._input(slider_drag)
	_expect(is_equal_approx(slider_simulation.cue_pull, 0.75), "The vertical power slider must map absolute touch position precisely from 0 to 100 percent")
	var slider_release := InputEventScreenTouch.new()
	slider_release.index = 41
	slider_release.pressed = false
	slider_release.position = slider_drag.position
	slider_simulation._input(slider_release)
	_expect(slider_simulation.controls_locked and slider_simulation._ball_by_number(0).velocity.length() > 0.0, "Releasing the Android power slider must launch the selected force")
	slider_simulation.free()
	var touch_scroll_script: Script = load("res://ui/touch_scroll_container.gd")
	var touch_scroll: ScrollContainer = touch_scroll_script.new()
	_expect(touch_scroll.has_method(&"_input"), "Mobile lists must expose direct touch-drag scrolling")
	touch_scroll.free()
	var app_source := FileAccess.get_file_as_string("res://ui/app.gd")
	var match_hud_source := FileAccess.get_file_as_string("res://ui/app/match_hud.gd")
	_expect(app_source.find("OptionButton.new()") == -1, "Android selectors must use touch-sized segmented controls instead of native popup OptionButtons")
	_expect(app_source.find("cycle_camera") == -1 and app_source.find("_on_camera") == -1, "Match UI must not expose manual camera modes after automatic table fitting")
	_expect(app_source.find("match_table_slot.resized.connect") == -1, "Ordinary HUD changes must not continually resize the table during a match")
	_expect(match_hud_source.find("button.button_down.connect(Callable(_app_root, \"_start_aim_hold\")") >= 0 and match_hud_source.find("var ticks := int(_app_root.get(\"aim_hold_ticks\")) + 1") >= 0 and match_hud_source.find("aim_hold_timer.start(lerpf(0.050, 0.030") >= 0, "Holding either aim button must accelerate repeated aim adjustments without per-frame polling")
	_expect(match_hud_source.find("table_return_stack.add_child(ball_drawer)") >= 0 and match_hud_source.find("table_return_stack.add_child(match_table_slot)") >= 0, "The ball return must own a dedicated row below the table instead of overlapping its play area")
	var navigator_source := FileAccess.get_file_as_string("res://ui/app/app_navigator.gd")
	var online_flow_source := FileAccess.get_file_as_string("res://ui/app/online_flow.gd")
	var online_room_source := FileAccess.get_file_as_string("res://ui/online/online_room_setup_screen.gd")
	_expect(navigator_source.find("safe_root.z_index = 10") >= 0 and navigator_source.find("modal.z_index = 100") >= 0 and match_hud_source.find("notice.z_index = 100") >= 0, "Balls and cues must always remain below HUD controls, notices and modal dialogs")
	_expect(online_room_source.find("CÓDIGO DE 6 CARACTERES") >= 0 and online_flow_source.find("MultiplayerManager.join_room(normalized_code)") >= 0 and online_room_source.find("IP, domínio") == -1, "The Android versus screen must use a visible room code instead of an IP address")
	var simulation_source := FileAccess.get_file_as_string("res://gameplay/physics/pool_simulation.gd")
	_expect(simulation_source.find("size_changed.connect(_refresh_layout)") == -1, "Table fitting must be controlled by the settled match layout instead of reacting independently to every resize event")
	_expect(simulation_source.find("_power_panel_style") == -1 and simulation_source.find('draw_string(font, Vector2(panel.position.x + 7.0') == -1, "The side pull control must render only the equipped cue while keeping its invisible touch area")
	_expect(simulation_source.find("_draw_opening_draw()") >= 0, "The animated opening draw interface must remain visible before the first turn")
	_expect(simulation_source.find("IA POSICIONANDO") == -1 and simulation_source.find("duration := clampf(0.88 + distance / 650.0") >= 0, "AI ball-in-hand placement must be a smooth visible ball movement without text or target graphics")
	_expect(simulation_source.find("SubViewport.new()") == -1 and simulation_source.find("BALL_SPRITE_ATLAS") >= 0 and simulation_source.find("frame_for_angle") >= 0, "Android ball rendering must use only the pre-rendered 64-frame 2D atlas")
	_expect(simulation_source.find("BALL_IN_HAND_GLOVE_TEXTURE") >= 0 and FileAccess.file_exists("res://assets/ui/ball_in_hand_glove.png"), "Ball in hand must use the compact glove reference instead of the rejected realistic hand")
	_expect(simulation_source.find("if lan_mode and lan_authoritative and _shot_active:") >= 0, "Online snapshots must stop while the table is idle to save Android radio, CPU and EOS traffic")
	_expect(ProjectSettings.has_setting("autoload/EOSManager") and ProjectSettings.has_setting("autoload/EOSLobbyManager") and ProjectSettings.has_setting("autoload/MultiplayerManager"), "EOS auth, lobby and multiplayer responsibilities must remain separate autoloads")
	var eos_android_setup := FileAccess.get_file_as_string("res://tools/configure_eos_android.ps1")
	_expect(eos_android_setup.find("eossdk-StaticSTDC-release.aar") >= 0 and eos_android_setup.find("coreLibraryDesugaringEnabled true") >= 0 and eos_android_setup.find("EOSSDK.init") >= 0, "Android EOS builds must package and initialize the native SDK with desugaring")
	_expect(simulation_source.find("shot_speed(float(rival_shot.power), 0.92)") == -1, "Mode 61 must execute exactly the force physically validated by the AI")
	var audio_script: Script = load("res://autoload/audio_service.gd")
	_expect(audio_script.get_source_code().find("load_from_file") == -1, "Android audio must use imported resources instead of loose file access")
	_expect(FileAccess.file_exists("res://addons/GodotGooglePlayBilling/BillingClient.gd"), "The Android build must package the Google Play Billing client")
	_expect(bool(ProjectSettings.get_setting("editor_plugins/enabled", PackedStringArray()).has("res://addons/GodotGooglePlayBilling/plugin.cfg")), "The Google Play Billing export plugin must stay enabled")
	var monetization_source := FileAccess.get_file_as_string("res://autoload/monetization_service.gd")
	_expect(monetization_source.find("BILLING_CLIENT_SCRIPT.new()") >= 0 and monetization_source.find("ClassDB.instantiate(\"BillingClient\")") == -1, "Google Play Billing must instantiate its GDScript client without a ClassDB runtime error")
	_expect(monetization_source.find("store_test_mode") == -1 and monetization_source.find("local_store") == -1, "The commercial store must never grant simulated purchases")
	_expect(monetization_source.find("purchase_state") >= 0 and monetization_source.find("purchase_token") >= 0 and monetization_source.find("consume_purchase") >= 0, "Real billing must validate the purchase state, deduplicate the Play token and consume coin products")
	for product_id in ["coins_5000", "coins_15000", "coins_50000", "coins_150000"]:
		_expect(monetization_source.find(product_id) >= 0, "Every configured Play Console product ID must remain in the billing catalog")
	var export_source := FileAccess.get_file_as_string("res://export_presets.cfg")
	var exports_aab := export_source.find("gradle_build/export_format=1") >= 0 and export_source.find("midnight-runout.aab") >= 0
	var exports_apk := export_source.find("gradle_build/export_format=0") >= 0 and export_source.find("midnight-runout.apk") >= 0
	_expect(exports_aab or exports_apk, "The Android export extension must match the configured Gradle package format")
	_expect(export_source.find("permissions/vibrate=true") >= 0, "Android exports must declare vibration permission before gameplay requests haptic feedback")

func _test_editor_admin_unlock() -> void:
	var app_source := FileAccess.get_file_as_string("res://ui/app.gd").replace("\r\n", "\n")
	var match_result_source := FileAccess.get_file_as_string("res://ui/app/match_result_flow.gd").replace("\r\n", "\n")
	_expect(app_source.find("OS.has_feature(\"editor\")") >= 0, "The administrative unlock must be restricted to editor-enabled Godot runs")
	var handler_start := app_source.find("func _apply_editor_admin_code")
	var handler_end := app_source.find("\nfunc ", handler_start + 1)
	var handler_source := app_source.substr(handler_start, handler_end - handler_start)
	_expect(handler_start >= 0 and handler_source.find("_editor_story_unlock_all = true") >= 0, "The administrative unlock must use an in-memory session flag")
	_expect(handler_source.find("SaveService") == -1 and handler_source.find("save_now") == -1, "The administrative unlock handler must never touch the persistent save service")
	_expect(match_result_source.find("if editor_story_test:\n\t\tpass") >= 0, "Story match results must skip persistent progression during an editor test session")

func _test_secure_monetization_contract() -> void:
	var monetization_source := FileAccess.get_file_as_string("res://autoload/monetization_service.gd").replace("\r\n", "\n")
	var validator_source := FileAccess.get_file_as_string("res://autoload/monetization_validator.gd")
	var purchase_backend := FileAccess.get_file_as_string("res://backend/supabase/functions/verify-google-play-purchase/index.ts")
	var reward_backend := FileAccess.get_file_as_string("res://backend/supabase/functions/verify-rewarded-ad/index.ts")
	var database_source := FileAccess.get_file_as_string("res://backend/supabase/migrations/001_monetization.sql")
	var project_source := FileAccess.get_file_as_string("res://project.godot")
	var purchase_handler_start := monetization_source.find("func _process_purchases")
	var purchase_handler_end := monetization_source.find("\nfunc ", purchase_handler_start + 1)
	var purchase_handler := monetization_source.substr(purchase_handler_start, purchase_handler_end - purchase_handler_start)
	_expect(purchase_handler_start >= 0 and purchase_handler.find("verify_purchase") >= 0 and purchase_handler.find("grant_google_play_coins") == -1, "A Play PURCHASED callback must request authoritative verification instead of granting coins locally")
	_expect(monetization_source.find("func _on_purchase_verified") >= 0 and monetization_source.find("_grant_validated_purchase(product_id, purchase_token, coins)") >= 0, "Only the verified purchase callback may enter the coin grant path")
	_expect(validator_source.find("validation_endpoint") >= 0 and validator_source.find("/verify-google-play-purchase") >= 0 and validator_source.find("/verify-rewarded-ad") >= 0, "The client validator must use the configured authoritative purchase and reward endpoints")
	_expect(purchase_backend.find("androidpublisher.googleapis.com") >= 0 and purchase_backend.find("purchaseState") >= 0 and purchase_backend.find("consumptionState") >= 0 and purchase_backend.find("SHA-256") >= 0, "The backend must verify purchase eligibility with Google and store only a purchase-token digest")
	_expect(database_source.find("token_hash text primary key") >= 0, "A Play token must be globally idempotent in the authoritative database")
	_expect(reward_backend.find("claim_admob_reward") >= 0 and database_source.find("and claimed_at is null") >= 0, "Reward verification and claiming must be atomic to reject concurrent duplicate grants")
	_expect(project_source.find("reward_ssv_enabled=false") >= 0, "Rewarded ads must remain fail-closed until the verified AdMob SSV receiver is deployed")
	_expect(FileAccess.file_exists("res://ui/core/mobile_ui_policy.gd") and FileAccess.file_exists("res://ui/core/app_ui_factory.gd") and FileAccess.file_exists("res://ui/screens/coin_store_screen.gd"), "Shared mobile policy, UI factory and coin-store screen must remain separated from the app shell")
	_expect(FileAccess.file_exists("res://gameplay/physics/pool_table_geometry.gd") and FileAccess.file_exists("res://gameplay/physics/pool_motion_kernel.gd"), "Table geometry and the motion kernel must remain separated from the simulation coordinator")

func _test_mouse_cue_shot() -> void:
	var simulation := PoolSimulation.new()
	simulation.new_match()
	_finish_opening_for_test(simulation)
	simulation._table_origin = Vector2(80.0, 80.0)
	simulation._render_scale = 0.9
	var cue: Variant = simulation.balls[0]
	var cue_screen: Vector2 = simulation._table_to_screen(cue.position)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = cue_screen - Vector2(95.0, 0.0)
	simulation._input(press)
	var drag := InputEventMouseMotion.new()
	drag.position = press.position - Vector2(205.0, 0.0)
	drag.relative = Vector2(-205.0, 0.0)
	simulation._input(drag)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = drag.position
	simulation._input(release)
	_expect(simulation.controls_locked, "Mouse pull on PC should trigger the same shot state as touch")
	_expect(cue.velocity.length() > 200.0, "Mouse cue pull should impart velocity for desktop testing")
	simulation.free()
	var slider_simulation := PoolSimulation.new()
	slider_simulation.new_match()
	_finish_opening_for_test(slider_simulation)
	slider_simulation.set_power_control_area(Rect2(Vector2(20, 100), Vector2(80, 420)))
	var track := slider_simulation._side_power_track_rect()
	var slider_press := InputEventMouseButton.new()
	slider_press.button_index = MOUSE_BUTTON_LEFT
	slider_press.pressed = true
	slider_press.position = track.position + Vector2(track.size.x * 0.5, track.size.y * 0.4)
	slider_simulation._input(slider_press)
	var slider_motion := InputEventMouseMotion.new()
	slider_motion.position = track.position + Vector2(track.size.x * 0.5, track.size.y * 0.62)
	slider_motion.relative = Vector2(0, track.size.y * 0.22)
	slider_simulation._input(slider_motion)
	var slider_release := InputEventMouseButton.new()
	slider_release.button_index = MOUSE_BUTTON_LEFT
	slider_release.pressed = false
	slider_release.position = slider_motion.position
	slider_simulation._input(slider_release)
	_expect(slider_simulation.controls_locked and slider_simulation._ball_by_number(0).velocity.length() > 0.0, "The vertical power slider must support click, drag and release on PC")
	slider_simulation.free()

func _test_special_modes() -> void:
	var expected_ball_counts := {
		&"nine_ball": 10,
		&"ten_ball": 11,
		&"odd_even": 16,
		&"mode_61": 16,
		&"time_attack": 16,
		&"precision": 7,
		&"trick_shot": 4,
		&"arcade": 16,
	}
	for mode: StringName in expected_ball_counts:
		var simulation := PoolSimulation.new()
		simulation.configure_mode(mode)
		simulation.new_match()
		_expect(simulation.balls.size() == int(expected_ball_counts[mode]), "%s should load its own table layout" % mode)
		_expect(not simulation.get_mode_summary().is_empty(), "%s should expose live objective counters" % mode)
		_expect(simulation._is_special_mode(), "%s should use the special-mode rule path" % mode)
		simulation.free()
	for mode: StringName in [&"time_attack", &"precision", &"trick_shot", &"arcade"]:
		var rival_starter := PoolSimulation.new()
		rival_starter.configure_mode(mode)
		rival_starter.configure_rival("Rival", &"normal")
		rival_starter.new_match()
		rival_starter.rules.current_player = 1
		rival_starter.controls_locked = true
		rival_starter._special_rival_active = true
		rival_starter._rack_shot_number = 1
		rival_starter._finish_special_rival_shot()
		_expect(rival_starter.rules.current_player == 0 and rival_starter._is_local_turn() and not rival_starter.controls_locked, "%s must return control and the table cue to the player after the rival's opening shot" % mode)
		rival_starter.free()

func _test_npc_story_dialogues() -> void:
	var intros := {}
	var reveals := {}
	var losses := {}
	var player_lines := {}
	var npc_lines := {}
	for npc_data in GameContent.npcs():
		_expect(npc_data.dialogue is Array and npc_data.dialogue.size() == 3, "%s should have a three-part pre-match dialogue" % npc_data.name)
		_expect(npc_data.conversation is Array and npc_data.conversation.size() == 5, "%s should have a five-beat staged conversation" % npc_data.name)
		_expect(String(npc_data.conversation[1].speaker) == "VOCÊ", "%s conversation should alternate with the player" % npc_data.name)
		_expect(String(npc_data.conversation[3].speaker) == "VOCÊ", "%s conversation should return to the player before the challenge" % npc_data.name)
		_expect(not String(npc_data.win).is_empty(), "%s should reveal story after victory" % npc_data.name)
		intros[String(npc_data.dialogue[1])] = true
		reveals[String(npc_data.win)] = true
		losses[String(npc_data.loss)] = true
		player_lines[String(npc_data.conversation[1].text)] = true
		player_lines[String(npc_data.conversation[3].text)] = true
		npc_lines[String(npc_data.conversation[0].text)] = true
		npc_lines[String(npc_data.conversation[2].text)] = true
		npc_lines[String(npc_data.conversation[4].text)] = true
		var challenge_text := String(npc_data.conversation[4].text).to_lower()
		_expect(not challenge_text.contains("meu estilo") and not challenge_text.contains("mesa escolheu") and not challenge_text.contains("minha técnica"), "%s dialogue must not announce an NPC style or claim the table chose a mode" % npc_data.name)
	_expect(intros.size() == 60, "Every NPC should have a distinct personal story")
	_expect(reveals.size() == 60, "Every NPC should have a distinct victory reveal")
	_expect(losses.size() == 60, "Every NPC should have a distinct defeat response")
	_expect(player_lines.size() == 120, "The player should have two unique authored responses for every rival")
	_expect(npc_lines.size() >= 130, "Every NPC must retain unique personal beats even when neutral match invitations are reused")
	_expect(FileAccess.file_exists("res://data/story_content.gd"), "Original Story Mode content must be packaged")
	_expect(FileAccess.file_exists("res://assets/cues/cue_atlas_premium.png"), "The 35-cue premium atlas should be packaged")
	_expect(FileAccess.file_exists("res://assets/cues/cue_atlas_professional_2.png"), "The 30-cue professional atlas should be packaged")
	_expect(FileAccess.file_exists("res://assets/cues/cue_atlas_premium_redesign.png"), "The redesigned 35-cue atlas should be packaged")
	_expect(FileAccess.file_exists("res://assets/cues/cue_atlas_professional_2_redesign.png"), "The redesigned 30-cue atlas should be packaged")
	_expect(FileAccess.file_exists("res://assets/characters/npc_atlas_c.png") and FileAccess.file_exists("res://assets/characters/npc_atlas_d.png"), "Both new 15-NPC portrait atlases should be packaged")

func _test_edge_cue_and_ball_drawer() -> void:
	var simulation := PoolSimulation.new()
	simulation.new_match()
	_finish_opening_for_test(simulation)
	simulation._table_origin = Vector2.ZERO
	simulation._render_scale = 1.0
	var cue: Variant = simulation.balls[0]
	cue.position = Vector2(450.0, 250.0)
	var centered_segment := simulation._cue_screen_segment(cue, Vector2.RIGHT)
	_expect(not bool(centered_segment.clipped), "A fully visible cue should not show an edge-handle indicator behind its butt")
	simulation._play_area = Rect2(Vector2(180.0, 80.0), Vector2(920.0, 520.0))
	var hud_safe_segment := simulation._cue_screen_segment(cue, Vector2.RIGHT)
	_expect(Vector2(hud_safe_segment.end).x >= simulation._play_area.position.x - 0.01, "The table cue should stop at the real play-area boundary instead of overlapping the side pull control")
	simulation._play_area = Rect2()
	cue.position = Vector2(PoolSimulation.BALL_RADIUS, 250.0)
	simulation.aim_angle = 0.0
	var segment := simulation._cue_screen_segment(cue, Vector2.RIGHT)
	_expect(bool(segment.clipped), "A cue cut by the viewport should expose its compact edge-handle indicator")
	_expect(simulation._is_touching_cue(segment.handle), "An edge handle should keep an off-screen cue draggable")
	_expect(segment.handle.x >= 24.0, "The edge cue handle should remain inside the PC viewport")
	var edge_press := InputEventScreenTouch.new()
	edge_press.index = 12
	edge_press.pressed = true
	edge_press.position = segment.handle
	simulation._input(edge_press)
	var edge_drag := InputEventScreenDrag.new()
	edge_drag.index = 12
	edge_drag.position = Vector2(segment.handle) + Vector2(210, 0)
	simulation._input(edge_drag)
	var edge_release := InputEventScreenTouch.new()
	edge_release.index = 12
	edge_release.pressed = false
	edge_release.position = edge_drag.position
	simulation._input(edge_release)
	_expect(cue.velocity.length() > 200.0, "The inward edge gesture should charge an otherwise off-screen cue")
	simulation._power_control_area = Rect2(100, 80, 92, 500)
	var full_power_panel := simulation._side_cue_handle_rect()
	_expect(full_power_panel.size == Vector2(76, 500), "The PUXE panel should match the full-size drawer width and height")
	simulation._power_control_area = Rect2(100, 80, 82, 420)
	var compact_power_panel := simulation._side_cue_handle_rect()
	_expect(compact_power_panel.size == Vector2(62, 420), "The compact PUXE panel should match the compact drawer width and height")
	simulation.set_ball_return_geometry(Rect2(0, 600, 820, 62))
	var return_start := simulation._ball_return_visual_state(1, 0.0)
	var return_middle := simulation._ball_return_visual_state(1, 0.60)
	var return_finish := simulation._ball_return_visual_state(1, 1.0)
	_expect(Vector2(return_start.center).is_equal_approx(simulation._table_to_screen(simulation._pocket_positions()[1])), "A return animation must begin at the exact pocket where the ball fell")
	_expect(Vector2(return_middle.center).y > Vector2(return_start.center).y and Vector2(return_middle.center).y < Vector2(return_finish.center).y, "A top-pocket ball must follow a continuous path behind the table")
	_expect(is_equal_approx(Vector2(return_finish.center).x, simulation._table_to_screen(simulation._pocket_positions()[4]).x), "A top-middle pocket must connect to the lower-middle rear tube")
	simulation.free()
	var drawer := PocketedBallDrawer.new()
	drawer.size = Vector2(820, 62)
	drawer.configure_pocket_screen_positions(PackedVector2Array([
		Vector2(24, -400), Vector2(410, -400), Vector2(796, -400),
		Vector2(24, -20), Vector2(410, -20), Vector2(796, -20),
	]))
	drawer.add_ball(3, 0)
	drawer.add_ball(10, 4)
	drawer.add_ball(10)
	drawer.add_ball(0)
	_expect(drawer._entries.size() == 2, "The drawer should retain one copy of each object ball but not a respotted cue ball")
	_expect(int(drawer._entries[1].number) == 10 and drawer.ball_visual_kind(10) == &"stripe", "A pocketed stripe must preserve its number and striped identity in the drawer")
	_expect(drawer.ball_visual_kind(3) == &"solid", "A pocketed solid must preserve its solid identity in the drawer")
	drawer._process(0.8)
	_expect(float(drawer._entries[0].progress) > 0.0 and float(drawer._entries[0].progress) < 1.0, "A pocketed ball should visibly travel through the drawer chute")
	_expect(is_zero_approx(float(drawer._entries[1].progress)), "The drawer must serialize arrivals instead of animating multiple balls through each other")
	var entering_state := drawer._entry_visual_state(0.08, 0)
	_expect(Vector2(entering_state.center).x < drawer.size.x * 0.15, "A top-left pocket must feed the matching lower-left return outlet")
	_expect(absf(float(entering_state.rotation)) > 0.01, "A ball travelling inside the return must rotate its numbered texture")
	var right_entry_state := drawer._entry_visual_state(0.08, 5)
	_expect(Vector2(right_entry_state.center).x > drawer.size.x * 0.85, "A bottom-right pocket must feed the matching lower-right return outlet")
	var resting_state := drawer._entry_visual_state(1.0)
	_expect(Vector2(resting_state.center).y > 20.0 and Vector2(resting_state.center).y < drawer.size.y - 8.0, "A pocketed ball should rest inside the horizontal return channel")
	_expect(absf(float(resting_state.rotation) - float(entering_state.rotation)) > 0.5, "The drawer ball rotation must follow the full distance rolled before stopping")
	drawer._process(0.9)
	drawer._process(0.8)
	drawer._process(0.3)
	drawer._process(0.2)
	_expect(absf(float(drawer._entries[0].x) - drawer._outlet_x(1)) >= PocketedBallDrawer.BALL_SPACING - 0.1 and is_equal_approx(float(drawer._entries[1].target_x), drawer._outlet_x(1)), "A newly arriving center ball must push the previous ball aside instead of passing behind it")
	_expect(absf(float(drawer._entries[0].push_rotation)) > 0.01, "A ball displaced by another ball must rotate while being pushed")
	drawer.remove_ball(3)
	_expect(drawer._entries.size() == 1 and int(drawer._entries[0].number) == 10, "A spotted object ball should leave the pocket drawer without changing another ball")
	drawer.free()
	var six_ball_drawer := PocketedBallDrawer.new()
	six_ball_drawer.size = Vector2(820, 62)
	var observed_balls: Array[int] = [1, 9, 3, 11, 8, 14]
	for pocket_index in range(observed_balls.size()):
		six_ball_drawer.add_ball(observed_balls[pocket_index], pocket_index)
	for frame_index in range(900):
		six_ball_drawer._process(1.0 / 60.0)
	var settled_positions: Array[float] = []
	for entry: Dictionary in six_ball_drawer._entries:
		_expect(is_equal_approx(float(entry.progress), 1.0), "All six balls should complete the return route")
		settled_positions.append(float(entry.x))
	settled_positions.sort()
	for position_index in range(1, settled_positions.size()):
		_expect(is_equal_approx(settled_positions[position_index] - settled_positions[position_index - 1], PocketedBallDrawer.BALL_SPACING), "A center arrival should push one side without leaving gaps or overlapping balls")
	_expect(float(six_ball_drawer._entries[3].x) < float(six_ball_drawer._entries[0].x), "A new left-pocket ball must not cross an earlier left-pocket ball")
	_expect(float(six_ball_drawer._entries[5].x) > float(six_ball_drawer._entries[2].x), "A new right-pocket ball must not cross an earlier right-pocket ball")
	six_ball_drawer.free()
	var center_speed_drawer := PocketedBallDrawer.new()
	center_speed_drawer.size = Vector2(820, 62)
	center_speed_drawer.add_ball(4, 1)
	center_speed_drawer._process(0.7)
	_expect(is_equal_approx(float(center_speed_drawer._entries[0].progress), 1.0), "A center-pocket ball should complete its short drop in less than 0.7 seconds")
	center_speed_drawer.free()
	var audio_script: Script = load("res://autoload/audio_service.gd")
	var audio_service: Node = audio_script.new()
	audio_service._ready()
	_expect(audio_service._ball_stream is AudioStreamMP3, "Pool collisions should use the real CC0 recording")
	_expect(audio_service._ball_stream.get_length() > 0.2, "The recorded collision sample should decode with audible duration")
	_expect(FileAccess.file_exists("res://assets/audio/cue_strike_zoom_h5.mp3"), "The Zoom H5 cue strike should be packaged")
	_expect(FileAccess.file_exists("res://assets/audio/ball_pocket_cc0_routenote.mp3"), "The new CC0 pocket recording should be packaged")
	_expect(audio_service._cue_stream.get_length() > 5.0, "The Zoom H5 cue strike should decode with its real recorded tail")
	_expect(audio_service._cue_player != null and audio_service._cue_player.stream == audio_service._cue_stream, "The cue recording should use its own stoppable player")
	_expect(float(audio_service.CUE_MAX_DURATION) <= 0.5, "The cue recording should be trimmed to a short impact")
	_expect(audio_service.has_method(&"stop_cue"), "The long cue recording should stop when table motion ends")
	_expect(audio_service._pocket_stream.get_length() > 1.0, "The pocket recording should include the ball return roll")
	_expect(audio_service.music_track_count() > 0, "The background playlist should package at least one track")
	var unique_music_paths: Dictionary = {}
	for music_path: String in audio_service.MUSIC_PATHS:
		unique_music_paths[music_path] = true
		_expect(FileAccess.file_exists(music_path), "Every playlist track should exist as an imported project asset")
		var music_stream := load(music_path) as AudioStreamMP3
		_expect(music_stream != null and music_stream.get_length() > 0.5, "Every playlist track should decode as audible MP3 audio")
	_expect(unique_music_paths.size() == audio_service.MUSIC_PATHS.size(), "The playlist should not contain duplicate tracks")
	audio_service._music_rng.seed = 24680
	audio_service._refill_music_order()
	var first_order: Array[int] = audio_service._music_order.duplicate()
	_expect(first_order.size() == audio_service.music_track_count(), "A shuffle bag should contain every configured music track")
	audio_service._music_last_index = first_order[0]
	audio_service._refill_music_order()
	_expect(audio_service._music_order[0] != audio_service._music_last_index, "A new shuffle bag should not repeat the previous track immediately")
	# Este serviço foi iniciado fora da árvore e não recebe _process/_exit_tree.
	# Consuma o pedido assíncrono antes de liberar a instância de teste.
	if not String(audio_service._music_pending_path).is_empty():
		var pending_music: Resource = ResourceLoader.load_threaded_get(String(audio_service._music_pending_path))
		_expect(pending_music is AudioStream, "The pending playlist request must finish with a valid audio stream")
	audio_service.shutdown_music()
	audio_service.free()
	_expect(PoolSimulation.POCKET_RADIUS < 24.0, "Competition pockets should be narrower than the old arcade mouths")
	_expect(PoolSimulation.CORNER_POCKET_RADIUS > PoolSimulation.POCKET_RADIUS, "Corner pockets should be slightly more forgiving than the unchanged middle pockets")
	_expect(PoolSimulation.CORNER_JAW_BEVEL >= 10.0 and PoolSimulation._pocket_corner_opening_for_test() >= 49.0, "Corner pockets should expose a mildly wider diagonal mouth like the 8 Ball Pool reference")
	_expect(PoolSimulation.CORNER_JAW_BEVEL > PoolSimulation.MIDDLE_JAW_BEVEL, "Corner-pocket jaws should be slightly larger while middle-pocket jaws remain unchanged")
	_expect(PoolSimulation.TABLE_CORNER_BLOCK_RADIUS > PoolSimulation.CORNER_POCKET_COLLAR_RADIUS, "The solid table corner blocks should contain the corner pocket collars")
	_expect(PoolSimulation.TABLE_CORNER_BLOCK_RADIUS <= 32.0, "Corner blocks should stay contained within the outer rail instead of becoming oversized discs")
	var cue_render_simulation := PoolSimulation.new()
	cue_render_simulation._setup_equipped_cue_sprite()
	var equipped_atlas := cue_render_simulation._cue_sprite.texture as AtlasTexture
	_expect(equipped_atlas != null and equipped_atlas.filter_clip, "The equipped cue atlas should clip cell borders so no black grid line leaks onto the table")
	cue_render_simulation.free()
	var jaw_simulation := PoolSimulation.new()
	var corner_capture := PoolSimulation.BallState.new(11, Vector2(PoolSimulation.CORNER_POCKET_RADIUS - 0.2, 0.0))
	jaw_simulation._check_pocket_or_cushion(corner_capture)
	_expect(corner_capture.pocketed, "The widened corner capture should accept a ball just beyond the middle-pocket radius")
	var middle_capture := PoolSimulation.BallState.new(12, Vector2(PoolSimulation.TABLE_SIZE.x * 0.5 + PoolSimulation.CORNER_POCKET_RADIUS - 0.2, 0.0))
	jaw_simulation._check_pocket_or_cushion(middle_capture)
	_expect(not middle_capture.pocketed, "Middle-pocket capture should remain unchanged when only corner mouths are widened")
	_expect(jaw_simulation._pocket_jaw_segments().size() == 12, "Every visible blue pocket bevel should expose a matching collision segment")
	_expect(jaw_simulation._cushion_collision_segments().size() == 18, "All six long inner cushion edges plus twelve pocket bevels should have collision")
	var jaw_segment: PackedVector2Array = jaw_simulation._pocket_jaw_segments()[0]
	var jaw_midpoint: Vector2 = jaw_segment[0].lerp(jaw_segment[1], 0.5)
	var jaw_normal: Vector2 = (jaw_segment[1] - jaw_segment[0]).orthogonal().normalized()
	if jaw_normal.dot(PoolSimulation.TABLE_SIZE * 0.5 - jaw_midpoint) < 0.0:
		jaw_normal = -jaw_normal
	var jaw_ball := PoolSimulation.BallState.new(4, jaw_midpoint + jaw_normal * (PoolSimulation.BALL_RADIUS - 1.0))
	jaw_ball.velocity = -jaw_normal * 180.0
	_expect(jaw_simulation._resolve_cushion_collision(jaw_ball) and jaw_ball.velocity.dot(jaw_normal) > 0.0, "A ball should rebound from the full angled blue jaw face")
	var jaw_nose: Vector2 = jaw_segment[1]
	var center_approach := Vector2(1, 1).normalized()
	var nose_ball := PoolSimulation.BallState.new(5, jaw_nose + center_approach * (PoolSimulation.BALL_RADIUS - 0.5))
	nose_ball.velocity = -center_approach * 210.0
	_expect(jaw_simulation._resolve_cushion_collision(nose_ball) and nose_ball.velocity.dot(center_approach) > 0.0, "A ball arriving from table center should rebound from the rounded physical jaw nose")
	var moving_nose_ball := PoolSimulation.BallState.new(6, jaw_nose + center_approach * 90.0)
	moving_nose_ball.velocity = -center_approach * 420.0
	var nose_rebounded := false
	for step in range(80):
		moving_nose_ball.position += moving_nose_ball.velocity * PoolSimulation.FIXED_STEP
		jaw_simulation._check_pocket_or_cushion(moving_nose_ball)
		if moving_nose_ball.velocity.dot(center_approach) > 0.0:
			nose_rebounded = true
			break
	_expect(nose_rebounded and not moving_nose_ball.pocketed, "A full-speed gameplay trajectory from table center should visibly rebound instead of passing through the blue corner")
	var top_rail_ball := PoolSimulation.BallState.new(7, Vector2(250, PoolSimulation.CUSHION_DEPTH + PoolSimulation.BALL_RADIUS - 1.0))
	top_rail_ball.velocity = Vector2(0, -240)
	_expect(jaw_simulation._resolve_cushion_collision(top_rail_ball) and top_rail_ball.velocity.y > 0.0, "The complete long blue top edge marked in red should rebound balls")
	var bottom_rail_ball := PoolSimulation.BallState.new(9, Vector2(750, PoolSimulation.TABLE_SIZE.y - PoolSimulation.CUSHION_DEPTH - PoolSimulation.BALL_RADIUS + 1.0))
	bottom_rail_ball.velocity = Vector2(0, 240)
	_expect(jaw_simulation._resolve_cushion_collision(bottom_rail_ball) and bottom_rail_ball.velocity.y < 0.0, "The complete long blue bottom edge marked in red should rebound balls")
	jaw_simulation.free()

func _test_powerup_catalog_and_activation() -> void:
	_expect(GameContent.POWERUPS.size() == 3, "The shop should start with exactly three power-ups")
	var save_script: Script = load("res://autoload/save_service.gd")
	var fresh_service: Node = save_script.new()
	var fresh_save: Dictionary = fresh_service.defaults()
	_expect(fresh_save.powerups is Dictionary and fresh_save.powerups.size() == 3, "New and migrated saves should contain the three power-up inventory slots")
	fresh_service.free()
	var identifiers := {}
	for powerup in GameContent.POWERUPS:
		identifiers[String(powerup.id)] = true
		_expect(int(powerup.price) > 0 and not String(powerup.description).is_empty(), "Every power-up needs a price and gameplay description")
	_expect(identifiers.has("ball_in_hand") and identifiers.has("precision_line") and identifiers.has("control_boost"), "The initial power-up set should include ball-in-hand, pro trajectory and control")
	var simulation := PoolSimulation.new()
	simulation.new_match()
	_finish_opening_for_test(simulation)
	_expect(simulation.activate_powerup("precision_line") and simulation._powerup_trajectory_shots == 1, "Linha Pro should arm the full trajectory for one shot")
	_expect(simulation.activate_powerup("control_boost") and simulation._powerup_control_shots == 1, "Controle Total should arm the next shot")
	_expect(simulation.activate_powerup("ball_in_hand") and simulation.ball_in_hand, "Bola na Mão should unlock cue-ball placement")
	simulation.free()

func _test_trajectory_and_rival_duels() -> void:
	var simulation := PoolSimulation.new()
	simulation.configure_mode(&"arcade")
	simulation.configure_rival("Rival de teste", &"hard")
	simulation.new_match()
	_expect(simulation.rival_target == 1500, "Arcade duels should expose the shared competitive target")
	_expect(simulation.get_mode_summary().contains("RIVAL DE TESTE"), "Special-mode HUD should identify the random rival")
	simulation._apply_special_rival_result(1)
	_expect(simulation.rival_score > 0 and simulation.rival_turns == 1, "A rival turn should update the visible duel score")
	var cue: Variant = simulation.balls[0]
	var target: Variant = simulation.balls[1]
	var direction: Vector2 = cue.position.direction_to(target.position)
	var hit := simulation._predict_first_hit(cue.position, direction)
	_expect(simulation._aim_hits_ball(hit), "Aim assistance should enable its continuation only when the primary line contacts a ball")
	var route := simulation._predict_object_route(int(hit.number), hit.position, direction)
	_expect(not route.is_empty(), "Aim assistance should calculate the object-ball route after contact")
	_expect(Vector2(route.finish).distance_to(Vector2(route.start)) > PoolSimulation.BALL_RADIUS, "Predicted object route should advance beyond the collision point")
	var corner_direction: Vector2 = cue.position.direction_to(Vector2.ZERO)
	var corner_route := simulation._predict_cue_cushion_route(cue.position, corner_direction)
	_expect(bool(corner_route.pocket), "A cue-ball line aimed directly into a corner should predict the scratch instead of a false rebound")
	var rail_route := simulation._predict_cue_cushion_route(cue.position, Vector2(0.35, -1.0).normalized())
	_expect(not bool(rail_route.pocket) and Vector2(rail_route.direction).y > 0.0, "A cue-ball line aimed at a rail should calculate the reflected white-ball path")
	_expect(not simulation._aim_hits_ball({"number":-1, "position":Vector2.ZERO}), "A cushion contact should remain distinct from the ball-contact continuation")
	simulation.cue_power_preview_width_ratio = 0.19
	simulation.cue_visual_cross_center_ratio = 0.0058
	var pull_panel := Rect2(Vector2.ZERO, Vector2(74.0, 580.0))
	_expect(simulation._side_cue_visual_length(pull_panel) <= (pull_panel.size.x - 6.0) / 0.19 + 0.01, "A wide decorative cue should fit inside the pull-control slot without being distorted")
	_expect(simulation._side_cue_visual_length(pull_panel) > (pull_panel.size.x - 14.0) / 0.19, "The text-free pull cue should be slightly larger than the previous framed version")
	var corrected_center := simulation._centered_cue_sprite_position(Vector2(37.0, 290.0), Vector2.UP, 300.0)
	_expect(corrected_center.x < 37.0 and is_equal_approx(corrected_center.y, 290.0), "The pull-control cue should compensate the artwork's visual center without changing its longitudinal position")
	simulation.free()

func _test_ball_in_hand_placement() -> void:
	var simulation := PoolSimulation.new()
	simulation.new_match()
	simulation._opening_placement_active = false
	simulation._table_origin = Vector2(80.0, 80.0)
	simulation._render_scale = 0.9
	simulation._begin_ball_in_hand()
	var target_table := Vector2(430.0, 135.0)
	var target_screen := simulation._table_to_screen(target_table)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = target_screen
	simulation._input(press)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = target_screen
	simulation._input(release)
	var cue: Variant = simulation.balls[0]
	_expect(cue.position.distance_to(target_table) < 1.0, "Ball in hand should let the player freely position the cue ball")
	_expect(not simulation.ball_in_hand, "Releasing a valid ball-in-hand placement should return to aiming")
	simulation.free()

func _test_spin_pad_mouse() -> void:
	var spin_pad := SpinPad.new()
	spin_pad.size = Vector2(220, 220)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = Vector2(185, 55)
	spin_pad._gui_input(press)
	var drag := InputEventMouseMotion.new()
	drag.position = Vector2(190, 110)
	spin_pad._gui_input(drag)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = Vector2(190, 110)
	spin_pad._gui_input(release)
	_expect(spin_pad.value.x > 0.7, "The spin selector should respond to mouse dragging on PC")
	spin_pad.free()

func _test_cue_ball_click_does_not_open_spin() -> void:
	var simulation := PoolSimulation.new()
	simulation.new_match()
	_finish_opening_for_test(simulation)
	simulation._table_origin = Vector2(80.0, 80.0)
	simulation._render_scale = 0.9
	var cue: Variant = simulation.balls[0]
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = simulation._table_to_screen(cue.position)
	simulation._input(press)
	_expect(simulation._drag_touch == 999, "Clicking the cue ball should remain an aiming gesture")
	_expect(simulation._pull_touch == -1, "Clicking the cue ball should not open spin or begin a cue pull")
	simulation.free()
