extends Node

signal xp_awarded(result: Dictionary)
signal level_up(level: int, rewards: Array[Dictionary])
signal progression_changed(snapshot: Dictionary)

var state: Dictionary = {}
var persistence_enabled := true

func _ready() -> void:
	_connect_profile_reload()
	var original: Dictionary = Dictionary(SaveService.data.get("progression", {})).duplicate(true)
	state = PlayerProgressionConfig.normalize(original, int(SaveService.data.get("xp", 0)))
	SaveService.data["progression"] = state
	SaveService.data["xp"] = int(state.get("total_xp", 0))
	var migration_rewards: Array[Dictionary] = _grant_unclaimed_rewards_through_level(int(state.get("level", 1)))
	if persistence_enabled and (original != state or not migration_rewards.is_empty()):
		SaveService.save_now()

func _connect_profile_reload() -> void:
	if not is_inside_tree():
		return
	var profile_manager := get_node_or_null("/root/PlayerProfileManager")
	var callback := Callable(self, "_reload_from_profile")
	if profile_manager != null and not profile_manager.is_connected(&"runtime_profile_applied", callback):
		profile_manager.connect(&"runtime_profile_applied", callback)

func _reload_from_profile(_game_state: Dictionary) -> void:
	state = PlayerProgressionConfig.normalize(SaveService.data.get("progression", {}), int(SaveService.data.get("xp", 0)))
	_sync_save_data()
	progression_changed.emit(snapshot())

func reset_for_tests(initial_total_xp: int = 0) -> void:
	state = PlayerProgressionConfig.state_from_total_xp(initial_total_xp)
	SaveService.data["progression"] = state
	SaveService.data["xp"] = int(state.total_xp)

func award_activity(activity_id: String, context: Dictionary, event_id: String, persist: bool = true) -> Dictionary:
	if not PlayerProgressionConfig.ACTIVITY_XP.has(activity_id):
		return {"ok":false, "reason":"unknown_activity", "xp_awarded":0}
	if event_id.is_empty():
		return {"ok":false, "reason":"missing_event_id", "xp_awarded":0}
	if not bool(context.get("completed", false)) or int(context.get("actions", 0)) <= 0:
		return {"ok":false, "reason":"incomplete_activity", "xp_awarded":0}
	var processed_events: Array = state.get("processed_events", [])
	if processed_events.has(event_id):
		return {"ok":false, "reason":"duplicate_event", "xp_awarded":0}
	var definition: Dictionary = PlayerProgressionConfig.ACTIVITY_XP[activity_id]
	var won: bool = bool(context.get("won", false))
	var activity_counts: Dictionary = state.get("activity_counts", {})
	activity_counts[activity_id] = int(activity_counts.get(activity_id, 0)) + 1
	state["activity_counts"] = activity_counts
	var pocketed: int = clampi(int(context.get("pocketed", 0)), 0, int(definition.get("ball_cap", 0)))
	var amount: int = int(definition.get("complete", 0))
	amount += int(definition.get("win", 0)) if won else int(definition.get("loss", 0))
	amount += pocketed * int(definition.get("per_ball", 0))
	var bonuses: Array[String] = []
	if won:
		state["win_streak"] = int(state.get("win_streak", 0)) + 1
		var streak_steps: int = mini(maxi(0, int(state.win_streak) - 1), PlayerProgressionConfig.MAX_STREAK_BONUS_STEPS)
		if streak_steps > 0:
			amount += streak_steps * PlayerProgressionConfig.STREAK_BONUS
			bonuses.append("Sequência de %d vitórias" % int(state.win_streak))
	else:
		state["win_streak"] = 0
	if won and bool(context.get("table_clear", false)):
		amount += PlayerProgressionConfig.TABLE_CLEAR_XP
		bonuses.append("Mesa limpa")
	if activity_id == "tournament_match" and won:
		var stage: String = String(context.get("stage", "groups"))
		var stage_bonus: int = int(PlayerProgressionConfig.TOURNAMENT_STAGE_XP.get(stage, 0))
		amount += stage_bonus
		if stage_bonus > 0:
			bonuses.append("Avanço: %s" % stage.replace("_", " ").capitalize())
		if bool(context.get("champion", false)):
			amount += PlayerProgressionConfig.TOURNAMENT_CHAMPION_XP
			state["tournament_titles"] = int(state.get("tournament_titles", 0)) + 1
			bonuses.append("Campeão do torneio")
	if activity_id == "league_match" and won:
		if bool(context.get("promoted", false)):
			amount += PlayerProgressionConfig.LEAGUE_PROMOTION_XP
			bonuses.append("Promoção de divisão")
		if bool(context.get("league_champion", false)):
			amount += PlayerProgressionConfig.LEAGUE_TITLE_XP
			state["league_titles"] = int(state.get("league_titles", 0)) + 1
			bonuses.append("Título da Liga")
	if not won:
		amount = mini(amount, maxi(1, int(definition.get("loss_cap", PlayerProgressionConfig.DEFAULT_LOSS_XP_CAP))))
	var event_manager := get_node_or_null("/root/EventManager")
	if event_manager != null and event_manager.has_method("apply_numeric_modifier"):
		amount = roundi(float(event_manager.call("apply_numeric_modifier", "xp_multiplier", float(amount))))
	amount = clampi(amount, 1, PlayerProgressionConfig.MAX_XP_PER_EVENT)
	processed_events.append(event_id)
	if processed_events.size() > PlayerProgressionConfig.PROCESSED_EVENT_LIMIT:
		processed_events.pop_front()
	state["processed_events"] = processed_events
	var missions := get_node_or_null("/root/MissionManager")
	var mission_progress: Array[Dictionary] = []
	if missions != null:
		var mission_context := context.duplicate(true)
		mission_context.event_id = event_id
		var mission_result: Variant = missions.call("record_activity", activity_id, mission_context)
		if mission_result is Array:
			for change: Variant in mission_result:
				if change is Dictionary:
					mission_progress.append(Dictionary(change).duplicate(true))
	var result: Dictionary = _add_xp(amount)
	result["ok"] = true
	result["activity_id"] = activity_id
	result["source"] = String(definition.get("label", activity_id))
	result["bonuses"] = bonuses
	result["event_id"] = event_id
	result["mission_progress"] = mission_progress
	_record_history(result)
	_sync_save_data()
	if persist and persistence_enabled:
		SaveService.save_now()
	xp_awarded.emit(result.duplicate(true))
	progression_changed.emit(snapshot())
	return result

func award_bonus_xp(source: String, amount: int, event_id: String, persist: bool = true) -> Dictionary:
	if event_id.is_empty():
		return {"ok":false, "reason":"missing_event_id", "xp_awarded":0}
	var processed_events: Array = state.get("processed_events", [])
	if processed_events.has(event_id):
		return {"ok":false, "reason":"duplicate_event", "xp_awarded":0}
	var safe_amount: int = clampi(amount, 1, PlayerProgressionConfig.MAX_XP_PER_EVENT)
	processed_events.append(event_id)
	if processed_events.size() > PlayerProgressionConfig.PROCESSED_EVENT_LIMIT:
		processed_events.pop_front()
	state["processed_events"] = processed_events
	var result: Dictionary = _add_xp(safe_amount)
	result["ok"] = true
	result["activity_id"] = "challenge_mode"
	result["source"] = source.left(48) if not source.is_empty() else "Desafio infinito"
	result["bonuses"] = []
	result["event_id"] = event_id
	_record_history(result)
	_sync_save_data()
	if persist and persistence_enabled:
		SaveService.save_now()
	xp_awarded.emit(result.duplicate(true))
	progression_changed.emit(snapshot())
	return result

func snapshot() -> Dictionary:
	var result: Dictionary = state.duplicate(true)
	var level: int = int(state.get("level", 1))
	var required: int = PlayerProgressionConfig.xp_for_next_level(level)
	result["xp_required"] = required
	result["xp_remaining"] = maxi(0, required - int(state.get("current_xp", 0))) if required > 0 else 0
	result["progress_ratio"] = clampf(float(state.get("current_xp", 0)) / float(required), 0.0, 1.0) if required > 0 else 1.0
	result["max_level"] = PlayerProgressionConfig.MAX_LEVEL
	result["next_reward"] = PlayerProgressionConfig.next_reward_after(level)
	return result

func level_value() -> int:
	return int(state.get("level", 1))

func total_xp() -> int:
	return int(state.get("total_xp", 0))

func _add_xp(amount: int) -> Dictionary:
	var old_level: int = int(state.get("level", 1))
	var old_current_xp: int = int(state.get("current_xp", 0))
	var level: int = old_level
	var current_xp: int = old_current_xp
	var reached_levels: Array[int] = []
	var granted_rewards: Array[Dictionary] = []
	var rewards_by_level: Dictionary = {}
	state["total_xp"] = mini(PlayerProgressionConfig.MAX_TRACKED_XP, int(state.get("total_xp", 0)) + amount)
	if level >= PlayerProgressionConfig.MAX_LEVEL:
		state["overflow_xp"] = mini(PlayerProgressionConfig.MAX_TRACKED_XP, int(state.get("overflow_xp", 0)) + amount)
	else:
		current_xp += amount
		while level < PlayerProgressionConfig.MAX_LEVEL:
			var required: int = PlayerProgressionConfig.xp_for_next_level(level)
			if current_xp < required:
				break
			current_xp -= required
			level += 1
			reached_levels.append(level)
			var level_rewards: Array[Dictionary] = _grant_level_rewards(level)
			granted_rewards.append_array(level_rewards)
			rewards_by_level[level] = level_rewards.duplicate(true)
		if level >= PlayerProgressionConfig.MAX_LEVEL:
			state["overflow_xp"] = mini(PlayerProgressionConfig.MAX_TRACKED_XP, int(state.get("overflow_xp", 0)) + current_xp)
			current_xp = 0
	state["level"] = level
	state["current_xp"] = current_xp
	for reached_level: int in reached_levels:
		var emitted_rewards: Array[Dictionary] = []
		for reward_value: Variant in rewards_by_level.get(reached_level, []):
			if reward_value is Dictionary:
				emitted_rewards.append(Dictionary(reward_value).duplicate(true))
		level_up.emit(reached_level, emitted_rewards)
	return {
		"xp_awarded":amount,
		"old_level":old_level,
		"old_current_xp":old_current_xp,
		"new_level":level,
		"new_current_xp":current_xp,
		"levels_gained":reached_levels,
		"rewards":granted_rewards,
	}

func _grant_unclaimed_rewards_through_level(level: int) -> Array[Dictionary]:
	var granted: Array[Dictionary] = []
	for reward: Dictionary in PlayerProgressionConfig.LEVEL_REWARDS:
		if int(reward.get("level", 0)) <= level:
			var delivered: Dictionary = _grant_reward(reward)
			if not delivered.is_empty():
				granted.append(delivered)
	_sync_save_data()
	return granted

func _grant_level_rewards(level: int) -> Array[Dictionary]:
	var granted: Array[Dictionary] = []
	for reward: Dictionary in PlayerProgressionConfig.reward_for_level(level):
		var delivered: Dictionary = _grant_reward(reward)
		if not delivered.is_empty():
			granted.append(delivered)
	return granted

func _grant_reward(reward: Dictionary) -> Dictionary:
	var reward_id: String = String(reward.get("id", ""))
	var claimed: Array = state.get("claimed_rewards", [])
	if reward_id.is_empty() or claimed.has(reward_id):
		return {}
	var reward_type: String = String(reward.get("type", ""))
	match reward_type:
		"coins":
			SaveService.data["coins"] = int(SaveService.data.get("coins", 0)) + maxi(0, int(reward.get("amount", 0)))
		"cosmetic":
			CosmeticManager.grant(String(reward.get("item_id", "")), false)
		"title":
			_append_unique("unlocked_titles", String(reward.get("value", "")))
		"badge":
			_append_unique("unlocked_badges", String(reward.get("value", "")))
		"emote":
			_append_unique("unlocked_emotes", String(reward.get("value", "")))
		"customization":
			_append_unique("unlocked_customization", String(reward.get("value", "")))
		_:
			return {}
	claimed.append(reward_id)
	state["claimed_rewards"] = claimed
	return reward.duplicate(true)

func _append_unique(key: String, value: String) -> void:
	if value.is_empty():
		return
	var values: Array = state.get(key, [])
	if not values.has(value):
		values.append(value)
	state[key] = values

func _record_history(result: Dictionary) -> void:
	var history: Array = state.get("recent_xp", [])
	history.push_front({
		"xp":int(result.get("xp_awarded", 0)),
		"source":String(result.get("source", "Atividade concluída")),
		"bonuses":Array(result.get("bonuses", [])).duplicate(),
		"timestamp":int(Time.get_unix_time_from_system()),
	})
	if history.size() > PlayerProgressionConfig.HISTORY_LIMIT:
		history.resize(PlayerProgressionConfig.HISTORY_LIMIT)
	state["recent_xp"] = history

func _sync_save_data() -> void:
	SaveService.data["progression"] = state
	SaveService.data["xp"] = int(state.get("total_xp", 0))
	SaveService.data["cosmetics"] = CosmeticManager.state
