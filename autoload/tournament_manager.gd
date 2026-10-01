extends Node

signal tournament_changed
signal human_match_ready(match_id: String)
signal tournament_finished(champion_id: String)

const STATE_VERSION := 1
const HUMAN_ID := "player"
const WIN_POINTS := 3
const LOSS_POINTS := 0
const GROUP_SIZE := 4
const SUPPORTED_MODES: Array[String] = ["eight_ball", "nine_ball", "mode_61"]
const SUPPORTED_SIZES: Array[int] = [32]

const MATCH_PENDING := "pending"
const MATCH_READY := "ready"
const MATCH_IN_PROGRESS := "in_progress"
const MATCH_FINISHED := "finished"

var state: Dictionary = {}
var persistence_enabled := true
var save_service_override: Node

func _ready() -> void:
	_connect_profile_reload()
	var save_service := _save_service()
	if save_service == null:
		return
	var save_data: Dictionary = save_service.get("data")
	var saved_state: Variant = save_data.get("tournament", {})
	if saved_state is Dictionary and _valid_state(saved_state):
		state = saved_state.duplicate(true)
		_ensure_group_matchdays()
		recover_interrupted_match()

func _connect_profile_reload() -> void:
	if not is_inside_tree():
		return
	var profile_manager := get_node_or_null("/root/PlayerProfileManager")
	var callback := Callable(self, "_reload_from_profile")
	if profile_manager != null and not profile_manager.is_connected(&"runtime_profile_applied", callback):
		profile_manager.connect(&"runtime_profile_applied", callback)

func _reload_from_profile(_game_state: Dictionary) -> void:
	var save_service := _save_service()
	if save_service == null:
		return
	var save_data: Dictionary = save_service.get("data")
	var saved_state: Variant = save_data.get("tournament", {})
	if saved_state is Dictionary and _valid_state(saved_state):
		load_state(saved_state, false)
	else:
		state.clear()
		tournament_changed.emit()

func has_tournament() -> bool:
	return not state.is_empty() and _valid_state(state)

func is_in_progress() -> bool:
	return has_tournament() and String(state.get("status", "")) == "active"

func create_tournament(game_mode: StringName, participant_count: int = 32, seed_value: int = 0) -> bool:
	var normalized_mode := String(game_mode)
	if not SUPPORTED_MODES.has(normalized_mode):
		return false
	var normalized_count := _normalized_size(participant_count)
	var tournament_seed := seed_value
	if tournament_seed == 0:
		tournament_seed = int(Time.get_unix_time_from_system()) ^ int(Time.get_ticks_msec())
	var participants := _create_participants(normalized_count, tournament_seed)
	if participants.size() != normalized_count:
		return false
	state = {
		"version": STATE_VERSION,
		"id": "tournament_%d" % tournament_seed,
		"seed": tournament_seed,
		"mode": normalized_mode,
		"mode_label": mode_label(normalized_mode),
		"status": "active",
		"phase": "groups",
		"participants": participants,
		"groups": [],
		"matches": [],
		"bracket_rounds": [],
		"current_match_id": "",
		"champion_id": "",
		"human_eliminated_stage": "",
		"human_group_position": 0,
		"win_points": WIN_POINTS,
		"loss_points": LOSS_POINTS,
		"created_at": int(Time.get_unix_time_from_system()),
	}
	_create_groups()
	_ensure_group_matchdays()
	_advance_flow()
	_persist()
	tournament_changed.emit()
	return true

func delete_tournament() -> void:
	state.clear()
	_persist()
	tournament_changed.emit()

func recover_interrupted_match() -> void:
	if not is_in_progress():
		return
	var match_data := current_human_match()
	if not match_data.is_empty() and String(match_data.get("status", "")) == MATCH_IN_PROGRESS:
		match_data.status = MATCH_READY
	if match_data.is_empty():
		state.current_match_id = ""
		_advance_flow()
	_persist()

func current_human_match() -> Dictionary:
	if not has_tournament():
		return {}
	return match_by_id(String(state.get("current_match_id", "")))

func begin_human_match(match_id: String) -> bool:
	var match_data := match_by_id(match_id)
	if match_data.is_empty() or not _match_has_human(match_data):
		return false
	var status := String(match_data.get("status", ""))
	if status != MATCH_READY and status != MATCH_PENDING:
		return false
	match_data.status = MATCH_IN_PROGRESS
	state.current_match_id = match_id
	_persist()
	tournament_changed.emit()
	return true

func record_human_result(player_won: bool, human_score: int = 1, opponent_score: int = 0) -> bool:
	var match_data := current_human_match()
	if match_data.is_empty() or not _match_has_human(match_data):
		return false
	var opponent_id := String(match_data.player_b) if String(match_data.player_a) == HUMAN_ID else String(match_data.player_a)
	var winner_id := HUMAN_ID if player_won else opponent_id
	var score_a := human_score if String(match_data.player_a) == HUMAN_ID else opponent_score
	var score_b := opponent_score if String(match_data.player_a) == HUMAN_ID else human_score
	_finish_match(match_data, winner_id, score_a, score_b)
	if not player_won and String(match_data.stage) != "groups":
		state.human_eliminated_stage = String(match_data.stage)
	state.current_match_id = ""
	_advance_flow()
	_persist()
	tournament_changed.emit()
	return true

func match_by_id(match_id: String) -> Dictionary:
	if match_id.is_empty() or not has_tournament():
		return {}
	var matches: Array = state.get("matches", [])
	for match_value: Variant in matches:
		if match_value is Dictionary and String(match_value.get("match_id", "")) == match_id:
			return match_value
	return {}

func participant(participant_id: String) -> Dictionary:
	if not has_tournament():
		return {}
	var participants: Array = state.get("participants", [])
	for participant_value: Variant in participants:
		if participant_value is Dictionary and String(participant_value.get("id", "")) == participant_id:
			return participant_value
	return {}

func opponent_for_match(match_data: Dictionary) -> Dictionary:
	if match_data.is_empty():
		return {}
	var opponent_id := String(match_data.get("player_b", "")) if String(match_data.get("player_a", "")) == HUMAN_ID else String(match_data.get("player_a", ""))
	return participant(opponent_id)

func group_standings(group_id: String) -> Array[Dictionary]:
	var group_data := group_by_id(group_id)
	var standings: Array[Dictionary] = []
	if group_data.is_empty():
		return standings
	var participant_ids: Array = group_data.get("participant_ids", [])
	for participant_value: Variant in participant_ids:
		var participant_id := String(participant_value)
		var participant_data := participant(participant_id)
		standings.append({
			"participant_id": participant_id,
			"name": String(participant_data.get("name", participant_id)),
			"portrait": int(participant_data.get("portrait", -1)),
			"played": 0,
			"wins": 0,
			"losses": 0,
			"points": 0,
			"score_for": 0,
			"score_against": 0,
			"performance": 0,
			"seed_order": int(participant_data.get("seed_order", 9999)),
		})
	var group_matches := matches_for_group(group_id)
	for match_data in group_matches:
		if String(match_data.get("status", "")) != MATCH_FINISHED:
			continue
		var entry_a := _standing_entry(standings, String(match_data.player_a))
		var entry_b := _standing_entry(standings, String(match_data.player_b))
		var score_a := int(match_data.get("score_a", 0))
		var score_b := int(match_data.get("score_b", 0))
		_update_standing_result(entry_a, String(match_data.winner_id) == String(match_data.player_a), score_a, score_b)
		_update_standing_result(entry_b, String(match_data.winner_id) == String(match_data.player_b), score_b, score_a)
	standings.sort_custom(func(left: Dictionary, right: Dictionary) -> bool: return _standing_precedes(left, right, group_id))
	for index in range(standings.size()):
		standings[index].position = index + 1
		standings[index].qualified = index < 2 and _group_finished(group_data)
	return standings

func group_by_id(group_id: String) -> Dictionary:
	if not has_tournament():
		return {}
	var groups: Array = state.get("groups", [])
	for group_value: Variant in groups:
		if group_value is Dictionary and String(group_value.get("id", "")) == group_id:
			return group_value
	return {}

func matches_for_group(group_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not has_tournament():
		return result
	var matches: Array = state.get("matches", [])
	for match_value: Variant in matches:
		if match_value is Dictionary and String(match_value.get("group_id", "")) == group_id:
			result.append(match_value)
	return result

func matches_for_stage(stage_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not has_tournament():
		return result
	var matches: Array = state.get("matches", [])
	for match_value: Variant in matches:
		if match_value is Dictionary and String(match_value.get("stage", "")) == stage_id:
			result.append(match_value)
	return result

func human_matches() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not has_tournament():
		return result
	var matches: Array = state.get("matches", [])
	for match_value: Variant in matches:
		if match_value is Dictionary and _match_has_human(match_value):
			result.append(match_value)
	return result

func export_state() -> Dictionary:
	return state.duplicate(true)

func load_state(snapshot: Dictionary, persist: bool = false) -> bool:
	if not _valid_state(snapshot):
		return false
	state = snapshot.duplicate(true)
	_ensure_group_matchdays()
	recover_interrupted_match()
	if persist:
		_persist()
	tournament_changed.emit()
	return true

func mode_label(game_mode: String) -> String:
	match game_mode:
		"eight_ball":
			return "8 BALL"
		"nine_ball":
			return "9 BALL"
		"mode_61":
			return "61"
	return "TORNEIO"

func stage_label(stage_id: String) -> String:
	match stage_id:
		"groups":
			return "FASE DE GRUPOS"
		"round_of_16":
			return "OITAVAS DE FINAL"
		"quarterfinal":
			return "QUARTAS DE FINAL"
		"semifinal":
			return "SEMIFINAL"
		"final":
			return "FINAL DO TORNEIO"
	return stage_id.to_upper()

func player_campaign() -> Dictionary:
	var player_data := participant(HUMAN_ID)
	return {
		"played": int(player_data.get("played", 0)),
		"wins": int(player_data.get("wins", 0)),
		"losses": int(player_data.get("losses", 0)),
		"score_for": int(player_data.get("score_for", 0)),
		"score_against": int(player_data.get("score_against", 0)),
		"opponents_defeated": player_data.get("opponents_defeated", []).duplicate(),
		"group_position": int(state.get("human_group_position", 0)),
		"eliminated_stage": String(state.get("human_eliminated_stage", "")),
	}

func _normalized_size(requested: int) -> int:
	for supported_size in SUPPORTED_SIZES:
		if requested <= supported_size:
			return supported_size
	return SUPPORTED_SIZES[-1]

func _create_participants(count: int, seed_value: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = [{
		"id": HUMAN_ID,
		"npc_id": "",
		"name": "VOCÊ",
		"portrait": -1,
		"difficulty": "human",
		"personality": "player",
		"region_id": "",
		"skill": 0.64,
		"is_human": true,
		"seed_order": 0,
		"played": 0,
		"wins": 0,
		"losses": 0,
		"score_for": 0,
		"score_against": 0,
		"opponents_defeated": [],
	}]
	var npc_pool: Array[Dictionary] = GameContent.npcs().duplicate(true)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	_shuffle_with_rng(npc_pool, rng)
	if npc_pool.size() < count - 1:
		return []
	for index in range(count - 1):
		var npc_data: Dictionary = npc_pool[index]
		result.append({
			"id": String(npc_data.id),
			"npc_id": String(npc_data.id),
			"name": String(npc_data.name),
			"portrait": int(npc_data.portrait),
			"difficulty": String(npc_data.difficulty),
			"personality": String(npc_data.personality),
			"region_id": String(npc_data.region_id),
			"skill": _npc_skill(npc_data),
			"is_human": false,
			"seed_order": index + 1,
			"played": 0,
			"wins": 0,
			"losses": 0,
			"score_for": 0,
			"score_against": 0,
			"opponents_defeated": [],
		})
	return result

func _create_groups() -> void:
	var participants: Array = state.participants
	var npc_ids: Array[String] = []
	for participant_data: Dictionary in participants:
		if not bool(participant_data.is_human):
			npc_ids.append(String(participant_data.id))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(state.seed) ^ 0x47524F55
	_shuffle_with_rng(npc_ids, rng)
	var group_count := ceili(float(participants.size()) / float(GROUP_SIZE))
	var groups: Array[Dictionary] = []
	for group_index in range(group_count):
		groups.append({
			"id": _group_name(group_index),
			"name": "GRUPO %s" % _group_name(group_index),
			"participant_ids": [],
			"match_ids": [],
		})
	groups[0].participant_ids.append(HUMAN_ID)
	var npc_cursor := 0
	for group_index in range(group_count):
		while groups[group_index].participant_ids.size() < GROUP_SIZE and npc_cursor < npc_ids.size():
			groups[group_index].participant_ids.append(npc_ids[npc_cursor])
			npc_cursor += 1
	state.groups = groups
	for group_data: Dictionary in groups:
		_generate_group_matches(group_data)

func _generate_group_matches(group_data: Dictionary) -> void:
	var rotation: Array = group_data.participant_ids.duplicate()
	var sequence := 1
	for matchday in range(1, GROUP_SIZE):
		for pair_index in range(floori(float(GROUP_SIZE) / 2.0)):
			var left_index := pair_index
			var right_index := GROUP_SIZE - 1 - pair_index
			var match_id := "group_%s_%02d" % [String(group_data.id).to_lower(), sequence]
			var match_data := _new_match(match_id, "groups", String(group_data.id), String(rotation[left_index]), String(rotation[right_index]))
			match_data.group_matchday = matchday
			state.matches.append(match_data)
			group_data.match_ids.append(match_id)
			sequence += 1
		var last_participant: Variant = rotation.pop_back()
		rotation.insert(1, last_participant)

func _new_match(match_id: String, stage_id: String, group_id: String, player_a: String, player_b: String) -> Dictionary:
	return {
		"match_id": match_id,
		"stage": stage_id,
		"group_id": group_id,
		"player_a": player_a,
		"player_b": player_b,
		"winner_id": "",
		"loser_id": "",
		"score_a": 0,
		"score_b": 0,
		"game_mode": String(state.mode),
		"status": MATCH_PENDING,
		"group_matchday": 0,
		"next_match_id": "",
	}

func _advance_flow() -> void:
	if not is_in_progress():
		return
	if String(state.phase) == "groups":
		_advance_group_phase()
	if is_in_progress() and String(state.phase) == "knockout":
		_advance_knockout_phase()

func _advance_group_phase() -> void:
	var completed_human_matchday := _completed_human_group_matchday()
	_simulate_npc_group_matches_through(completed_human_matchday)
	var pending_human_match := _first_pending_human_group_match()
	if not pending_human_match.is_empty():
		pending_human_match.status = MATCH_READY
		state.current_match_id = String(pending_human_match.match_id)
		human_match_ready.emit(String(pending_human_match.match_id))
		return
	_simulate_npc_group_matches_through(GROUP_SIZE - 1)
	if _first_pending_group_match().is_empty():
		_finish_group_phase()

func _finish_group_phase() -> void:
	var qualifiers: Array[String] = []
	var player_qualified := false
	var groups: Array = state.groups
	for group_data: Dictionary in groups:
		var standings := group_standings(String(group_data.id))
		for index in range(mini(2, standings.size())):
			qualifiers.append(String(standings[index].participant_id))
			if String(standings[index].participant_id) == HUMAN_ID:
				player_qualified = true
		for index in range(standings.size()):
			if String(standings[index].participant_id) == HUMAN_ID:
				state.human_group_position = index + 1
	if not player_qualified:
		state.human_eliminated_stage = "groups"
	var paired_qualifiers := _cross_group_qualifiers(qualifiers)
	state.phase = "knockout"
	_create_knockout_round(paired_qualifiers, _stage_for_entrants(paired_qualifiers.size()))

func _cross_group_qualifiers(qualifiers: Array[String]) -> Array[String]:
	if qualifiers.size() <= 2:
		return qualifiers
	var paired: Array[String] = []
	for index in range(0, qualifiers.size(), 4):
		if index + 3 < qualifiers.size():
			paired.append(qualifiers[index])
			paired.append(qualifiers[index + 3])
			paired.append(qualifiers[index + 2])
			paired.append(qualifiers[index + 1])
	return paired

func _create_knockout_round(participant_ids: Array[String], stage_id: String) -> void:
	var round_match_ids: Array[String] = []
	for index in range(0, participant_ids.size(), 2):
		if index + 1 >= participant_ids.size():
			break
		var match_id := "%s_%02d" % [stage_id, floori(float(index) / 2.0) + 1]
		var match_data := _new_match(match_id, stage_id, "", participant_ids[index], participant_ids[index + 1])
		state.matches.append(match_data)
		round_match_ids.append(match_id)
	state.bracket_rounds.append({"id": stage_id, "label": stage_label(stage_id), "match_ids": round_match_ids})
	state.current_stage = stage_id

func _advance_knockout_phase() -> void:
	while is_in_progress():
		var rounds: Array = state.bracket_rounds
		if rounds.is_empty():
			return
		var current_round: Dictionary = rounds[-1]
		var pending_match := _first_pending_in_round(current_round)
		if not pending_match.is_empty():
			if _match_has_human(pending_match) and String(state.human_eliminated_stage).is_empty():
				pending_match.status = MATCH_READY
				state.current_match_id = String(pending_match.match_id)
				human_match_ready.emit(String(pending_match.match_id))
				return
			_simulate_match(pending_match)
			continue
		var stage_id := String(current_round.id)
		var winners := _round_winners(current_round)
		if stage_id == "final" or winners.size() <= 1:
			state.status = "completed"
			state.phase = "completed"
			state.current_match_id = ""
			state.champion_id = winners[0] if not winners.is_empty() else ""
			tournament_finished.emit(String(state.champion_id))
			return
		var next_stage := _stage_for_entrants(winners.size())
		_create_knockout_round(winners, next_stage)
		_link_rounds(current_round, state.bracket_rounds[-1])

func _link_rounds(previous_round: Dictionary, next_round: Dictionary) -> void:
	var previous_ids: Array = previous_round.match_ids
	var next_ids: Array = next_round.match_ids
	for index in range(previous_ids.size()):
		var previous_match := match_by_id(String(previous_ids[index]))
		var next_index := floori(float(index) / 2.0)
		if next_index < next_ids.size():
			previous_match.next_match_id = String(next_ids[next_index])

func _simulate_match(match_data: Dictionary) -> void:
	var player_a_data := participant(String(match_data.player_a))
	var player_b_data := participant(String(match_data.player_b))
	var skill_a := float(player_a_data.get("skill", 0.5))
	var skill_b := float(player_b_data.get("skill", 0.5))
	var probability_a := clampf(0.5 + (skill_a - skill_b) * 0.72, 0.14, 0.86)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(state.seed) ^ int(hash(String(match_data.match_id))) ^ 0x4D415443
	var winner_is_a := rng.randf() <= probability_a
	var winner_id := String(match_data.player_a) if winner_is_a else String(match_data.player_b)
	var score_a := 1 if winner_is_a else 0
	var score_b := 0 if winner_is_a else 1
	if String(state.mode) == "mode_61":
		var losing_skill := skill_b if winner_is_a else skill_a
		var losing_score := clampi(roundi(22.0 + losing_skill * 38.0 + rng.randf_range(-10.0, 8.0)), 8, 60)
		score_a = 61 if winner_is_a else losing_score
		score_b = losing_score if winner_is_a else 61
	_finish_match(match_data, winner_id, score_a, score_b)

func _finish_match(match_data: Dictionary, winner_id: String, score_a: int, score_b: int) -> void:
	if String(match_data.get("status", "")) == MATCH_FINISHED:
		return
	var player_a_id := String(match_data.player_a)
	var player_b_id := String(match_data.player_b)
	var loser_id := player_b_id if winner_id == player_a_id else player_a_id
	match_data.winner_id = winner_id
	match_data.loser_id = loser_id
	match_data.score_a = maxi(0, score_a)
	match_data.score_b = maxi(0, score_b)
	match_data.status = MATCH_FINISHED
	_update_participant_totals(player_a_id, winner_id == player_a_id, score_a, score_b, player_b_id)
	_update_participant_totals(player_b_id, winner_id == player_b_id, score_b, score_a, player_a_id)

func _update_participant_totals(participant_id: String, won: bool, score_for: int, score_against: int, opponent_id: String) -> void:
	var participant_data := participant(participant_id)
	if participant_data.is_empty():
		return
	participant_data.played = int(participant_data.get("played", 0)) + 1
	participant_data.wins = int(participant_data.get("wins", 0)) + (1 if won else 0)
	participant_data.losses = int(participant_data.get("losses", 0)) + (0 if won else 1)
	participant_data.score_for = int(participant_data.get("score_for", 0)) + score_for
	participant_data.score_against = int(participant_data.get("score_against", 0)) + score_against
	if won:
		var defeated: Array = participant_data.get("opponents_defeated", [])
		defeated.append(opponent_id)

func _standing_entry(standings: Array[Dictionary], participant_id: String) -> Dictionary:
	for entry in standings:
		if String(entry.participant_id) == participant_id:
			return entry
	return {}

func _update_standing_result(entry: Dictionary, won: bool, score_for: int, score_against: int) -> void:
	if entry.is_empty():
		return
	entry.played = int(entry.played) + 1
	entry.wins = int(entry.wins) + (1 if won else 0)
	entry.losses = int(entry.losses) + (0 if won else 1)
	entry.points = int(entry.points) + (int(state.win_points) if won else int(state.loss_points))
	entry.score_for = int(entry.score_for) + score_for
	entry.score_against = int(entry.score_against) + score_against
	entry.performance = int(entry.score_for) - int(entry.score_against)

func _standing_precedes(left: Dictionary, right: Dictionary, group_id: String) -> bool:
	if int(left.points) != int(right.points):
		return int(left.points) > int(right.points)
	if int(left.wins) != int(right.wins):
		return int(left.wins) > int(right.wins)
	var direct_winner := _head_to_head_winner(group_id, String(left.participant_id), String(right.participant_id))
	if not direct_winner.is_empty():
		return direct_winner == String(left.participant_id)
	if int(left.performance) != int(right.performance):
		return int(left.performance) > int(right.performance)
	if int(left.score_for) != int(right.score_for):
		return int(left.score_for) > int(right.score_for)
	if int(left.seed_order) != int(right.seed_order):
		return int(left.seed_order) < int(right.seed_order)
	return String(left.participant_id) < String(right.participant_id)

func _head_to_head_winner(group_id: String, participant_a: String, participant_b: String) -> String:
	for match_data in matches_for_group(group_id):
		if String(match_data.status) != MATCH_FINISHED:
			continue
		var same_pair := (
			(String(match_data.player_a) == participant_a and String(match_data.player_b) == participant_b)
			or (String(match_data.player_a) == participant_b and String(match_data.player_b) == participant_a)
		)
		if same_pair:
			return String(match_data.winner_id)
	return ""

func _first_pending_group_match() -> Dictionary:
	var matches: Array = state.matches
	for match_data: Dictionary in matches:
		if String(match_data.stage) == "groups" and String(match_data.status) == MATCH_PENDING:
			return match_data
	return {}

func _first_pending_human_group_match() -> Dictionary:
	var best_match: Dictionary = {}
	var best_matchday := GROUP_SIZE + 1
	var matches: Array = state.matches
	for match_data: Dictionary in matches:
		if (
			String(match_data.stage) != "groups"
			or not _match_has_human(match_data)
			or String(match_data.status) == MATCH_FINISHED
		):
			continue
		var matchday := int(match_data.get("group_matchday", GROUP_SIZE))
		if matchday < best_matchday:
			best_match = match_data
			best_matchday = matchday
	return best_match

func _completed_human_group_matchday() -> int:
	var completed_matchday := 0
	var matches: Array = state.matches
	for match_data: Dictionary in matches:
		if (
			String(match_data.stage) == "groups"
			and _match_has_human(match_data)
			and String(match_data.status) == MATCH_FINISHED
		):
			completed_matchday = maxi(completed_matchday, int(match_data.get("group_matchday", 0)))
	return completed_matchday

func _simulate_npc_group_matches_through(matchday: int) -> void:
	if matchday <= 0:
		return
	var matches: Array = state.matches
	for match_data: Dictionary in matches:
		if (
			String(match_data.stage) == "groups"
			and not _match_has_human(match_data)
			and String(match_data.status) == MATCH_PENDING
			and int(match_data.get("group_matchday", GROUP_SIZE)) <= matchday
		):
			_simulate_match(match_data)

func _ensure_group_matchdays() -> void:
	if state.is_empty():
		return
	var groups: Array = state.get("groups", [])
	for group_data: Dictionary in groups:
		var participant_ids: Array = group_data.get("participant_ids", [])
		if participant_ids.size() != GROUP_SIZE:
			continue
		var pair_matchdays: Dictionary = {}
		var rotation := participant_ids.duplicate()
		for matchday in range(1, GROUP_SIZE):
			for pair_index in range(floori(float(GROUP_SIZE) / 2.0)):
				var left_id := String(rotation[pair_index])
				var right_id := String(rotation[GROUP_SIZE - 1 - pair_index])
				pair_matchdays[_group_pair_key(left_id, right_id)] = matchday
			var last_participant: Variant = rotation.pop_back()
			rotation.insert(1, last_participant)
		var matches: Array = state.get("matches", [])
		for match_data: Dictionary in matches:
			if String(match_data.get("group_id", "")) != String(group_data.id):
				continue
			var pair_key := _group_pair_key(String(match_data.player_a), String(match_data.player_b))
			match_data.group_matchday = int(pair_matchdays.get(pair_key, 0))

func _group_pair_key(participant_a: String, participant_b: String) -> String:
	return "%s|%s" % [participant_a, participant_b] if participant_a < participant_b else "%s|%s" % [participant_b, participant_a]

func _first_pending_in_round(round_data: Dictionary) -> Dictionary:
	var match_ids: Array = round_data.match_ids
	for match_value: Variant in match_ids:
		var match_data := match_by_id(String(match_value))
		if String(match_data.get("status", "")) == MATCH_PENDING:
			return match_data
	return {}

func _round_winners(round_data: Dictionary) -> Array[String]:
	var winners: Array[String] = []
	var match_ids: Array = round_data.match_ids
	for match_value: Variant in match_ids:
		var match_data := match_by_id(String(match_value))
		if String(match_data.get("status", "")) == MATCH_FINISHED:
			winners.append(String(match_data.winner_id))
	return winners

func _group_finished(group_data: Dictionary) -> bool:
	var match_ids: Array = group_data.get("match_ids", [])
	for match_value: Variant in match_ids:
		if String(match_by_id(String(match_value)).get("status", "")) != MATCH_FINISHED:
			return false
	return not match_ids.is_empty()

func _match_has_human(match_data: Dictionary) -> bool:
	return String(match_data.get("player_a", "")) == HUMAN_ID or String(match_data.get("player_b", "")) == HUMAN_ID

func _stage_for_entrants(entrant_count: int) -> String:
	if entrant_count >= 16:
		return "round_of_16"
	if entrant_count >= 8:
		return "quarterfinal"
	if entrant_count >= 4:
		return "semifinal"
	return "final"

func _npc_skill(npc_data: Dictionary) -> float:
	var base := 0.48
	match String(npc_data.get("difficulty", "normal")):
		"beginner":
			base = 0.34
		"easy":
			base = 0.43
		"normal":
			base = 0.55
		"hard":
			base = 0.70
		"professional":
			base = 0.83
		"master":
			base = 0.94
	return clampf(base + float(int(npc_data.get("rank", 1)) - 1) * 0.012, 0.25, 0.97)

func _shuffle_with_rng(values: Array, rng: RandomNumberGenerator) -> void:
	for index in range(values.size() - 1, 0, -1):
		var swap_index := rng.randi_range(0, index)
		var temporary: Variant = values[index]
		values[index] = values[swap_index]
		values[swap_index] = temporary

func _group_name(index: int) -> String:
	return String.chr(65 + index)

func _valid_state(candidate: Dictionary) -> bool:
	return (
		int(candidate.get("version", 0)) == STATE_VERSION
		and SUPPORTED_MODES.has(String(candidate.get("mode", "")))
		and candidate.get("participants", null) is Array
		and candidate.get("groups", null) is Array
		and candidate.get("matches", null) is Array
		and candidate.get("bracket_rounds", null) is Array
	)

func _persist() -> void:
	if not persistence_enabled:
		return
	var save_service := _save_service()
	if save_service == null:
		return
	var save_data: Dictionary = save_service.get("data")
	save_data.tournament = state.duplicate(true)
	save_service.call("save_now")

func _save_service() -> Node:
	if save_service_override != null and is_instance_valid(save_service_override):
		return save_service_override
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return null
	return tree.root.get_node_or_null("SaveService")
