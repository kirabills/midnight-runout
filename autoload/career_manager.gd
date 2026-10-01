extends Node

signal career_changed
signal match_prepared

const STATE_VERSION := CareerConfig.STATE_VERSION

var state: Dictionary = {}
var persistence_enabled := true

func _ready() -> void:
	_connect_profile_reload()
	var saved: Variant = SaveService.data.get("career", {})
	state = _normalize(saved if saved is Dictionary else {})
	SaveService.data["career"] = state

func _connect_profile_reload() -> void:
	if not is_inside_tree():
		return
	var profile_manager := get_node_or_null("/root/PlayerProfileManager")
	var callback := Callable(self, "_reload_from_profile")
	if profile_manager != null and not profile_manager.is_connected(&"runtime_profile_applied", callback):
		profile_manager.connect(&"runtime_profile_applied", callback)

func _reload_from_profile(_game_state: Dictionary) -> void:
	var saved: Variant = SaveService.data.get("career", {})
	state = _normalize(saved if saved is Dictionary else {})
	SaveService.data["career"] = state
	career_changed.emit()

func has_career() -> bool:
	return bool(state.get("created", false)) and not Dictionary(state.get("season", {})).is_empty()

func create_career(player_name: String = "Você") -> bool:
	if has_career():
		return false
	var normalized_name: String = player_name.strip_edges()
	if normalized_name.is_empty():
		normalized_name = "Você"
	state = _default_state()
	state["created"] = true
	state["player_name"] = normalized_name
	state["season"] = CareerSeasonManager.create_season(1, int(state.get("seed", 31771)), normalized_name)
	_sync_ranking_position()
	_persist_changed()
	return true

func reset_career() -> void:
	state = _default_state()
	_persist_changed()

func update_player_name(player_name: String, persist: bool = true) -> bool:
	var normalized_name: String = player_name.strip_edges().left(SaveService.PLAYER_NAME_MAX_LENGTH)
	if normalized_name.is_empty():
		normalized_name = "Jogador"
	state["player_name"] = normalized_name
	if has_career():
		var season: Dictionary = state.get("season", {})
		var competitors: Dictionary = Dictionary(Dictionary(season.get("world", {})).get("competitors", {}))
		if competitors.has(CareerSeasonManager.PLAYER_ID):
			Dictionary(competitors[CareerSeasonManager.PLAYER_ID])["name"] = normalized_name
	if persist:
		_persist_changed()
	else:
		_sync_save_without_persist()
	return true

func _sync_save_without_persist() -> void:
	state["version"] = STATE_VERSION
	SaveService.data["career"] = state
	career_changed.emit()

func next_match() -> Dictionary:
	if not has_career():
		return {}
	var base_match: Dictionary = CareerSeasonManager.next_match(Dictionary(state.get("season", {})))
	if base_match.is_empty():
		return {}
	var player_is_a: bool = String(base_match.get("player_a_id", "")) == CareerSeasonManager.PLAYER_ID
	var opponent_id: String = String(base_match.get("player_b_id", "")) if player_is_a else String(base_match.get("player_a_id", ""))
	var opponent: Dictionary = CareerSeasonManager.competitor_by_id(Dictionary(state.get("season", {})), opponent_id)
	var result: Dictionary = base_match.duplicate(true)
	result["opponent"] = opponent.duplicate(true)
	result["opponent_id"] = opponent_id
	result["opponent_name"] = String(opponent.get("name", "Adversário"))
	result["competition"] = String(Dictionary(state.get("season", {})).get("competition", "Liga Mundial"))
	result["stage"] = "Rodada %d" % int(base_match.get("round", 1))
	result["venue"] = "CASA" if player_is_a else "FORA"
	result["location"] = "Mesa oficial"
	result["stakes"] = CareerSeasonManager.match_stakes(Dictionary(state.get("season", {})), base_match)
	return result

func prepare_match() -> Dictionary:
	var match_data: Dictionary = next_match()
	if match_data.is_empty():
		return {}
	state["pending_match"] = {
		"match_id":String(match_data.get("id", "")), "started_at":int(Time.get_unix_time_from_system()),
	}
	_persist_changed()
	match_prepared.emit()
	return {"match":match_data, "opponent":Dictionary(match_data.get("opponent", {}))}

func simulate_next_match() -> Dictionary:
	var match_data: Dictionary = next_match()
	if match_data.is_empty():
		return {}
	var season: Dictionary = state.get("season", {})
	var competitor_a: Dictionary = CareerSeasonManager.competitor_by_id(season, String(match_data.get("player_a_id", "")))
	var competitor_b: Dictionary = CareerSeasonManager.competitor_by_id(season, String(match_data.get("player_b_id", "")))
	var seed_value: int = int(season.get("seed", 1)) ^ absi(hash(String(match_data.get("id", ""))))
	var simulation: Dictionary = CareerMatchSimulationManager.simulate_match(competitor_a, competitor_b, Dictionary(match_data.get("rules", {})), seed_value)
	var player_is_a: bool = String(match_data.get("player_a_id", "")) == CareerSeasonManager.PLAYER_ID
	var player_won: bool = String(simulation.get("winner_id", "")) == CareerSeasonManager.PLAYER_ID
	var player_frames: int = int(simulation.get("player_a_frames", 0)) if player_is_a else int(simulation.get("player_b_frames", 0))
	var opponent_frames: int = int(simulation.get("player_b_frames", 0)) if player_is_a else int(simulation.get("player_a_frames", 0))
	var settled: Dictionary = _settle_match(player_won, {"player_frames":player_frames, "opponent_frames":opponent_frames, "mode":"simulated"})
	settled["win_probability"] = float(simulation.get("win_probability", 0.5)) if player_is_a else 1.0 - float(simulation.get("win_probability", 0.5))
	return settled

func complete_real_match(won: bool, player_score: int = 1, opponent_score: int = 0) -> Dictionary:
	return _settle_match(won, {
		"player_frames":player_score, "opponent_frames":opponent_score, "mode":"play",
	})

func recover_interrupted_match() -> void:
	if Dictionary(state.get("pending_match", {})).is_empty():
		return
	state["pending_match"] = {}
	_persist_changed()

func start_next_season() -> bool:
	if not has_career():
		return false
	var current_season: Dictionary = state.get("season", {})
	if not bool(current_season.get("finished", false)):
		return false
	if not bool(current_season.get("finalized", false)):
		_finish_season()
	state["season"] = CareerSeasonManager.create_next_season(current_season, String(state.get("player_name", "Você")), int(state.get("seed", 31771)) + int(current_season.get("number", 1)) * 104729)
	state["pending_match"] = {}
	_persist_changed()
	return true

func summary() -> Dictionary:
	if not has_career():
		return {}
	var season: Dictionary = state.get("season", {})
	var division: Dictionary = CareerSeasonManager.player_division(season)
	var standings_rows: Array[Dictionary] = CareerSeasonManager.standings(season)
	var player_row: Dictionary = {}
	for row: Dictionary in standings_rows:
		if bool(row.get("player", false)):
			player_row = row
			break
	return {
		"player":CareerSeasonManager.competitor_by_id(season, CareerSeasonManager.PLAYER_ID),
		"season":season, "division":division, "standing":player_row,
		"competitive_context":CareerSeasonManager.competitive_context(season),
		"match":next_match(), "ranking":state.get("ranking", {}), "history":state.get("history", []),
	}

func _settle_match(won: bool, result_value: Dictionary) -> Dictionary:
	var match_data: Dictionary = next_match()
	if match_data.is_empty():
		return {}
	var opponent: Dictionary = match_data.get("opponent", {})
	var player: Dictionary = CareerSeasonManager.competitor_by_id(Dictionary(state.get("season", {})), CareerSeasonManager.PLAYER_ID)
	if not CareerSeasonManager.record_result(Dictionary(state.get("season", {})), won, result_value):
		return {}
	var ranking_result: Dictionary = CareerRankingManager.update_after_match(state, player, won, int(opponent.get("overall", 55)))
	state["pending_match"] = {}
	var season_finished: bool = bool(Dictionary(state.get("season", {})).get("finished", false))
	var season_outcome: Dictionary = {}
	if season_finished:
		season_outcome = _finish_season()
	_persist_changed()
	return {
		"won":won, "player_score":int(result_value.get("player_frames", 0)),
		"opponent_score":int(result_value.get("opponent_frames", 0)),
		"ranking_delta":int(ranking_result.get("delta", 0)), "season_finished":season_finished,
		"season_outcome":season_outcome,
		"competitive_context":CareerSeasonManager.competitive_context(Dictionary(state.get("season", {}))),
	}

func _finish_season() -> Dictionary:
	var season: Dictionary = state.get("season", {})
	if bool(season.get("finalized", false)):
		return Dictionary(Dictionary(season.get("final_report", {})).get("player", {})).duplicate(true)
	var report: Dictionary = CareerSeasonManager.finalize_season(season)
	var outcome: Dictionary = Dictionary(report.get("player", {})).duplicate(true)
	var rewards: Array[Dictionary] = _grant_season_rewards(outcome, int(outcome.get("tier", 0)), int(season.get("number", 1)))
	outcome["rewards"] = rewards.duplicate(true)
	outcome["tournament_circuit"] = CareerConfig.tournament_circuit(int(outcome.get("tier", 0)))
	report["player"] = outcome.duplicate(true)
	season["final_report"] = report
	var history: Array = state.get("history", [])
	history.push_front(outcome.duplicate(true))
	if history.size() > CareerConfig.MAX_HISTORY_SEASONS:
		history.resize(CareerConfig.MAX_HISTORY_SEASONS)
	state["history"] = history
	return outcome

func _grant_season_rewards(outcome: Dictionary, tier: int, season_number: int) -> Array[Dictionary]:
	var delivered: Array[Dictionary] = []
	var claimed: Array = state.get("claimed_season_rewards", [])
	for reward: Dictionary in CareerConfig.season_rewards(tier, outcome, season_number):
		var reward_id: String = String(reward.get("id", ""))
		if reward_id.is_empty() or claimed.has(reward_id):
			continue
		var delivered_reward: Dictionary = reward.duplicate(true)
		match String(reward.get("type", "")):
			"coins":
				var amount: int = maxi(0, int(reward.get("amount", 0)))
				SaveService.data["coins"] = int(SaveService.data.get("coins", 0)) + amount
			"cosmetic":
				var item_id: String = String(reward.get("item_id", ""))
				var already_owned: bool = CosmeticManager.is_owned(item_id)
				if not CosmeticManager.grant(item_id, false):
					continue
				if already_owned:
					SaveService.data["coins"] = int(SaveService.data.get("coins", 0)) + CareerConfig.DUPLICATE_COSMETIC_COINS
					delivered_reward = {
						"id":reward_id, "type":"coins", "amount":CareerConfig.DUPLICATE_COSMETIC_COINS,
						"label":"Item visual já possuído — bônus de coleção",
					}
			_:
				continue
		claimed.append(reward_id)
		delivered.append(delivered_reward)
	state["claimed_season_rewards"] = claimed
	SaveService.data["cosmetics"] = CosmeticManager.state
	return delivered

func _normalize(value: Dictionary) -> Dictionary:
	if value.is_empty():
		return _default_state()
	var season: Dictionary = value.get("season", {})
	var world: Dictionary = season.get("world", {})
	if Dictionary(world.get("competitors", {})).has(CareerSeasonManager.PLAYER_ID):
		var normalized: Dictionary = _default_state()
		normalized["created"] = bool(value.get("created", true))
		normalized["player_name"] = String(value.get("player_name", "Você"))
		normalized["seed"] = int(value.get("seed", 31771))
		normalized["season"] = season.duplicate(true)
		Dictionary(normalized["season"])["version"] = STATE_VERSION
		normalized["ranking"] = Dictionary(value.get("ranking", normalized.get("ranking", {}))).duplicate(true)
		normalized["history"] = Array(value.get("history", [])).duplicate(true)
		normalized["claimed_season_rewards"] = Array(value.get("claimed_season_rewards", [])).duplicate()
		normalized["pending_match"] = {}
		return normalized
	return _migrate_legacy(value)

func _migrate_legacy(value: Dictionary) -> Dictionary:
	var migrated: Dictionary = _default_state()
	if not bool(value.get("created", false)) and Dictionary(value.get("season", {})).is_empty():
		return migrated
	var legacy_season: Dictionary = value.get("season", {})
	var player_name := "Você"
	var legacy_roster: Array = value.get("roster", [])
	if not legacy_roster.is_empty() and legacy_roster[0] is Dictionary:
		player_name = String(Dictionary(legacy_roster[0]).get("name", player_name))
	migrated["created"] = true
	migrated["player_name"] = player_name
	migrated["seed"] = int(legacy_season.get("seed", value.get("seed", 31771)))
	var season_number: int = maxi(1, int(legacy_season.get("number", 1)))
	var new_season: Dictionary = CareerSeasonManager.create_season(season_number, int(migrated.get("seed", 31771)), player_name)
	var legacy_tier: int = _legacy_player_tier(legacy_season)
	_move_player_to_tier(new_season, legacy_tier)
	new_season = CareerSeasonManager.create_next_season({
		"number":season_number - 1, "finalized":true, "world":new_season.get("world", {}),
	}, player_name, int(migrated.get("seed", 31771))) if season_number > 1 else _rebuild_current_season(new_season, season_number, int(migrated.get("seed", 31771)), player_name)
	var wins: int = maxi(0, int(legacy_season.get("league_wins", legacy_season.get("wins", 0))))
	var losses: int = maxi(0, int(legacy_season.get("league_losses", legacy_season.get("losses", 0))))
	CareerSeasonManager.apply_legacy_progress(new_season, wins, losses)
	migrated["season"] = new_season
	var legacy_ranking: Dictionary = value.get("ranking", {})
	migrated["ranking"] = {
		"points":maxi(0, int(legacy_ranking.get("points", 120))),
		"position":maxi(1, int(legacy_ranking.get("position", 72))),
		"best_position":maxi(1, int(legacy_ranking.get("best_position", legacy_ranking.get("position", 72)))),
	}
	var legacy_history: Dictionary = value.get("history", {})
	if legacy_history.get("seasons", null) is Array:
		migrated["history"] = Array(legacy_history.get("seasons", [])).duplicate(true)
	return migrated

func _legacy_player_tier(legacy_season: Dictionary) -> int:
	var legacy_world: Dictionary = legacy_season.get("world", {})
	var legacy_player_id: String = String(legacy_world.get("player_club_id", "player_club"))
	for division_value: Variant in legacy_world.get("divisions", []):
		if not division_value is Dictionary:
			continue
		var division: Dictionary = division_value
		if Array(division.get("club_ids", [])).has(legacy_player_id):
			return clampi(int(division.get("tier", 0)), 0, CareerConfig.DIVISION_COUNT - 1)
	return 0

func _move_player_to_tier(season: Dictionary, target_tier: int) -> void:
	if target_tier <= 0:
		return
	var player: Dictionary = CareerSeasonManager.competitor_by_id(season, CareerSeasonManager.PLAYER_ID)
	var target_division_id := "division_%d" % (target_tier + 1)
	var swap: Dictionary = {}
	for competitor: Dictionary in CareerSeasonManager.all_competitors(season):
		if String(competitor.get("division_id", "")) == target_division_id:
			swap = competitor
			break
	if swap.is_empty():
		return
	swap["division_id"] = "division_1"
	player["division_id"] = target_division_id

func _rebuild_current_season(source: Dictionary, season_number: int, seed_value: int, player_name: String) -> Dictionary:
	return CareerSeasonManager.create_next_season({
		"number":season_number - 1, "finalized":true, "world":source.get("world", {}),
	}, player_name, seed_value)

func _sync_ranking_position() -> void:
	var ranked: Array[Dictionary] = CareerRankingManager.rebuild_rankings(Dictionary(state.get("season", {})))
	for index in range(ranked.size()):
		if String(ranked[index].get("id", "")) == CareerSeasonManager.PLAYER_ID:
			state["ranking"] = {"points":int(ranked[index].get("ranking_points", 120)), "position":index + 1, "best_position":index + 1}
			return

func _default_state() -> Dictionary:
	return {
		"version":STATE_VERSION, "created":false, "player_name":"Você", "seed":31771,
		"season":{}, "ranking":{"points":120, "position":72, "best_position":72},
		"history":[], "claimed_season_rewards":[], "pending_match":{},
	}

func _persist_changed() -> void:
	state["version"] = STATE_VERSION
	SaveService.data["career"] = state
	if persistence_enabled:
		SaveService.save_now()
	career_changed.emit()
