extends Node

signal changed
signal completed(title: String, achievement: bool)

const Catalog := preload("res://data/mission_catalog.gd")
const Eligibility := preload("res://data/mission_eligibility.gd")
const STATE_VERSION := 3
const SELECTION := {"daily":4, "weekly":4, "monthly":3}
const HISTORY_LIMITS := {"daily":14, "weekly":10, "monthly":8}
const PROCESSED_EVENT_LIMIT := 220

var state: Dictionary = {}
var catalog: Array[Dictionary] = Catalog.definitions()
var clock_override: int = -1
var persistence_enabled := true
var eligibility_activity_override: Variant = null
var _reset_timer: Timer

func _ready() -> void:
	_connect_profile_reload()
	var saved: Variant = SaveService.data.get("missions", {})
	state = saved.duplicate(true) if saved is Dictionary else {}
	refresh()
	_reset_timer = Timer.new()
	_reset_timer.one_shot = true
	_reset_timer.timeout.connect(_on_boundary)
	add_child(_reset_timer)
	_schedule_boundary()

func _connect_profile_reload() -> void:
	if not is_inside_tree():
		return
	var profile_manager := get_node_or_null("/root/PlayerProfileManager")
	var callback := Callable(self, "_reload_from_profile")
	if profile_manager != null and not profile_manager.is_connected(&"runtime_profile_applied", callback):
		profile_manager.connect(&"runtime_profile_applied", callback)

func _reload_from_profile(_game_state: Dictionary) -> void:
	var saved: Variant = SaveService.data.get("missions", {})
	state = saved.duplicate(true) if saved is Dictionary else {}
	refresh()
	changed.emit()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and is_node_ready():
		_on_boundary()

func now() -> int:
	return clock_override if clock_override >= 0 else int(Time.get_unix_time_from_system())

func refresh() -> bool:
	_normalize_root()
	var timestamp := maxi(now(), int(state.get("last_time", 0)))
	state.last_time = timestamp
	var date := Time.get_datetime_dict_from_unix_time(timestamp)
	var day := floori(float(timestamp) / 86400.0)
	var keys := {
		"daily":str(day), "weekly":str(floori(float(day + 3) / 7.0)),
		"monthly":"%04d-%02d" % [int(date.year), int(date.month)], "achievements":"lifetime",
	}
	var did_reset := false
	for category: String in keys:
		var bucket: Variant = state.get(category, {})
		if not bucket is Dictionary or String(bucket.get("period", "")) != keys[category]:
			if category != "achievements" and bucket is Dictionary and not String(bucket.get("period", "")).is_empty():
				_archive_period(category, bucket)
			state[category] = _new_bucket(category, keys[category])
			did_reset = true
		else:
			_normalize_bucket(category, bucket)
	SaveService.data.missions = state
	if did_reset and persistence_enabled:
		SaveService.save_now()
	if did_reset:
		changed.emit()
	return did_reset

func entries(category: String) -> Array[Dictionary]:
	if category == "achievements":
		var achievements: Array[Dictionary] = []
		for definition: Dictionary in catalog:
			if definition.category == category:
				achievements.append(definition)
		return achievements
	var result: Array[Dictionary] = []
	for value: Variant in Array(Dictionary(state.get(category, {})).get("selected", [])):
		if value is Dictionary:
			result.append(Dictionary(value))
	return result

func definition_by_id(id: String) -> Dictionary:
	for definition: Dictionary in catalog:
		if String(definition.id) == id:
			return definition
	return {}

func progress(definition: Dictionary) -> int:
	var bucket: Dictionary = state.get(String(definition.category), {})
	var value: Variant = Dictionary(bucket.get("progress", {})).get(String(definition.id), 0)
	return clampi(int(value) if value is float or value is int else 0, 0, int(definition.target))

func is_claimed(definition: Dictionary) -> bool:
	return Array(Dictionary(state.get(String(definition.category), {})).get("claimed", [])).has(String(definition.id))

func record_activity(activity: String, source_context: Dictionary) -> Array[Dictionary]:
	var changes: Array[Dictionary] = []
	var event_id := String(source_context.get("event_id", ""))
	if not Eligibility.is_supported_activity(activity) or event_id.is_empty() or not bool(source_context.get("completed", false)):
		return changes
	refresh()
	var processed: Array = state["processed_events"]
	if not event_id.is_empty() and processed.has(event_id):
		return changes
	if not event_id.is_empty():
		processed.append(event_id)
		if processed.size() > PROCESSED_EVENT_LIMIT:
			processed.pop_front()
	var context := source_context.duplicate(true)
	context.activity = activity
	context.matches = 1
	context.wins = 1 if bool(context.get("won", false)) else 0
	context.player_balls = maxi(int(context.get("player_balls", 0)), int(context.get("pocketed", 0)))
	for category: String in ["daily", "weekly", "monthly", "achievements"]:
		var bucket: Dictionary = state[category]
		for definition: Dictionary in entries(category):
			var before := progress(definition)
			var after := _advance(definition, bucket, context, before)
			bucket.progress[definition.id] = after
			if after != before:
				var complete := after >= int(definition.target)
				var concealed := bool(definition.get("secret", false)) and not complete
				changes.append({
					"id":String(definition.id),
					"category":category,
					"title":"Conquista secreta" if concealed else String(definition.title),
					"before":before,
					"after":after,
					"target":int(definition.target),
					"completed":complete,
					"achievement":category == "achievements",
					"reward":reward_label(definition) if complete else "",
				})
			if before < int(definition.target) and after >= int(definition.target):
				_record_completion(definition)
				completed.emit(String(definition.title), category == "achievements")
	SaveService.data.missions = state
	changed.emit()
	return changes

func claim(id: String, expected_period: String) -> Dictionary:
	refresh()
	for category: String in ["daily", "weekly", "monthly", "achievements"]:
		for definition: Dictionary in entries(category):
			if String(definition.id) != id:
				continue
			if String(state[category].period) != expected_period or is_claimed(definition) or progress(definition) < int(definition.target):
				return {"ok":false, "message":"Recompensa indisponível ou período encerrado."}
			return _claim_definition(category, definition, expected_period)
	return {"ok":false, "message":"Objetivo não encontrado."}

func reward_label(definition: Dictionary) -> String:
	return String(Dictionary(definition.get("reward", {})).get("label", "Recompensa"))

func library_counts() -> Dictionary:
	var result := {"daily":0, "weekly":0, "monthly":0, "achievements":0}
	for definition: Dictionary in catalog:
		result[definition.category] = int(result[definition.category]) + 1
	return result

func available_activities() -> Array[String]:
	return Eligibility.available_activities(eligibility_activity_override)

func is_definition_eligible(definition: Dictionary) -> bool:
	return Eligibility.is_definition_eligible(definition, available_activities())

func _normalize_root() -> void:
	state.version = STATE_VERSION
	if not state.has("history") or not state.get("history") is Dictionary:
		state["history"] = {}
	for category: String in ["daily", "weekly", "monthly"]:
		if not Dictionary(state["history"]).has(category) or not state["history"].get(category) is Array:
			state["history"][category] = []
	if not state.has("completed_semantics") or not state.get("completed_semantics") is Array:
		state["completed_semantics"] = []
	if not state.has("processed_events") or not state.get("processed_events") is Array:
		state["processed_events"] = []

func _normalize_bucket(category: String, bucket: Dictionary) -> void:
	for key: String in ["progress", "streaks", "sets"]:
		if not bucket.has(key) or not bucket[key] is Dictionary:
			bucket[key] = {}
	if not bucket.has("claimed") or not bucket["claimed"] is Array:
		bucket["claimed"] = []
	if category != "achievements" and (not bucket.has("selected") or not bucket["selected"] is Array or Array(bucket["selected"]).is_empty()):
		bucket["selected"] = _build_rotation(category, String(bucket.get("period", "")))
	if category != "achievements" and not bucket.has("eligibility_signature"):
		# Uma rotação antiga continua intacta até o próximo período. Isso preserva
		# seu progresso em vez de trocar objetivos silenciosamente durante a migração.
		bucket["eligibility_signature"] = Eligibility.signature(available_activities())

func _new_bucket(category: String, period: String) -> Dictionary:
	return {
		"period":period, "progress":{}, "claimed":[], "streaks":{}, "sets":{},
		"selected":[] if category == "achievements" else _build_rotation(category, period),
		"eligibility_signature":"" if category == "achievements" else Eligibility.signature(available_activities()),
	}

func _build_rotation(category: String, period: String) -> Array[Dictionary]:
	var curated: Array[Dictionary] = []
	for definition: Dictionary in catalog:
		if definition.category == category:
			curated.append(definition)
	var generated: Array[Dictionary] = Catalog.generated_candidates(category, period)
	var activities := available_activities()
	curated = Eligibility.filter_definitions(curated, activities)
	generated = Eligibility.filter_definitions(generated, activities)
	_sort_deterministic(curated, category + ":" + period + ":curated")
	_sort_deterministic(generated, category + ":" + period + ":generated")
	var selected: Array[Dictionary] = []
	var recent_semantics := _recent_values(category, "semantics")
	for semantic: Variant in Array(state.get("completed_semantics", [])).slice(0, 20):
		if not recent_semantics.has(semantic):
			recent_semantics.append(semantic)
	var recent_ids := _recent_values(category, "ids")
	var last_tags := _last_period_values(category, "tags")
	var last_rewards := _last_period_values(category, "rewards")
	var last_difficulties := _last_period_values(category, "difficulties")
	_pick_diverse(curated, selected, int(SELECTION[category]) - 1, recent_ids, recent_semantics, last_tags, last_rewards, last_difficulties)
	_pick_diverse(generated, selected, int(SELECTION[category]), recent_ids, recent_semantics, last_tags, last_rewards, last_difficulties)
	if selected.size() < int(SELECTION[category]):
		var universal: Array[Dictionary] = []
		for candidate: Dictionary in curated + generated:
			if Eligibility.is_universal(candidate):
				universal.append(candidate)
		_pick_diverse(universal, selected, int(SELECTION[category]), [], [], [], [], [])
	if selected.size() < int(SELECTION[category]):
		_pick_diverse(curated + generated, selected, int(SELECTION[category]), [], [], [], [], [])
	return selected

func _pick_diverse(candidates: Array[Dictionary], selected: Array[Dictionary], limit: int, recent_ids: Array, recent_semantics: Array, last_tags: Array, last_rewards: Array, last_difficulties: Array) -> void:
	for candidate: Dictionary in candidates:
		if selected.size() >= limit:
			return
		if recent_ids.has(candidate.id) or recent_semantics.has(candidate.semantic):
			continue
		if selected.any(func(value: Dictionary) -> bool: return value.id == candidate.id or value.semantic == candidate.semantic):
			continue
		var primary_tag := String(Array(candidate.tags).front()) if not Array(candidate.tags).is_empty() else ""
		if not primary_tag.is_empty() and last_tags.has(primary_tag):
			continue
		if not primary_tag.is_empty() and selected.any(func(value: Dictionary) -> bool: return Array(value.tags).has(primary_tag)):
			continue
		var reward_type := String(Dictionary(candidate.reward).type)
		if last_rewards.count(reward_type) >= 2:
			continue
		var same_rewards := selected.filter(func(value: Dictionary) -> bool: return String(Dictionary(value.reward).type) == reward_type).size()
		if same_rewards >= 2:
			continue
		var difficulty := String(candidate.difficulty)
		if last_difficulties.count(difficulty) >= 2:
			continue
		var same_difficulty := selected.filter(func(value: Dictionary) -> bool: return String(value.difficulty) == difficulty).size()
		if same_difficulty >= 2:
			continue
		selected.append(candidate.duplicate(true))

func _sort_deterministic(values: Array[Dictionary], order_seed: String) -> void:
	values.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return posmod((order_seed + String(a.id)).hash(), 2147483647) < posmod((order_seed + String(b.id)).hash(), 2147483647)
	)

func _recent_values(category: String, key: String) -> Array:
	var result: Array = []
	var history: Array = state["history"].get(category, [])
	var lookback := mini(history.size(), 7 if category == "daily" else 4)
	for index: int in range(lookback):
		for value: Variant in Array(Dictionary(history[index]).get(key, [])):
			if not result.has(value):
				result.append(value)
	return result

func _last_period_values(category: String, key: String) -> Array:
	var history: Array = state["history"].get(category, [])
	if history.is_empty():
		return []
	return Array(Dictionary(history.front()).get(key, [])).duplicate()

func _archive_period(category: String, bucket: Dictionary) -> void:
	var record := {"period":String(bucket.get("period", "")), "ids":[], "semantics":[], "tags":[], "rewards":[], "difficulties":[], "completed":[]}
	for value: Variant in Array(bucket.get("selected", [])):
		if not value is Dictionary:
			continue
		var definition: Dictionary = value
		record.ids.append(String(definition.id))
		record.semantics.append(String(definition.semantic))
		record.rewards.append(String(Dictionary(definition.reward).type))
		record.difficulties.append(String(definition.difficulty))
		for tag: Variant in Array(definition.tags):
			if not record.tags.has(tag):
				record.tags.append(tag)
		if int(Dictionary(bucket.get("progress", {})).get(definition.id, 0)) >= int(definition.target):
			record.completed.append(String(definition.semantic))
	var history: Array = state["history"][category]
	history.push_front(record)
	if history.size() > int(HISTORY_LIMITS[category]):
		history.resize(int(HISTORY_LIMITS[category]))

func _requirements_met(requirements: Dictionary, context: Dictionary) -> bool:
	if requirements.has("won") and bool(context.get("won", false)) != bool(requirements.won):
		return false
	if requirements.has("activity_in") and not Array(requirements.activity_in).has(String(context.activity)):
		return false
	if requirements.has("game_mode_in") and not Array(requirements.game_mode_in).has(String(context.get("game_mode", ""))):
		return false
	for key: String in Dictionary(requirements.get("min", {})):
		if float(context.get(key, 0)) < float(requirements.min[key]):
			return false
	for key: String in Dictionary(requirements.get("max", {})):
		if float(context.get(key, 0)) > float(requirements.max[key]):
			return false
	for key: String in Dictionary(requirements.get("equals", {})):
		if context.get(key) != requirements.equals[key]:
			return false
	return true

func _advance(definition: Dictionary, bucket: Dictionary, context: Dictionary, before: int) -> int:
	var kind := String(definition.kind)
	var requirements: Dictionary = definition.requirements
	if kind == "set":
		var required_values: Array = requirements.get("collect", [])
		var collected: Array = bucket.sets.get(definition.id, [])
		var value := String(context.activity)
		if definition.metric == "won_activity" and not bool(context.get("won", false)):
			return collected.size()
		if required_values.has(value) and not collected.has(value):
			collected.append(value)
		bucket.sets[definition.id] = collected
		return mini(int(definition.target), collected.size())
	if not _requirements_met(requirements, context):
		if kind == "streak":
			bucket.streaks[definition.id] = 0
		return before
	var metric_value := maxi(0, int(context.get(String(definition.metric), 0)))
	match kind:
		"sum": return mini(int(definition.target), before + metric_value)
		"count": return mini(int(definition.target), before + 1)
		"best": return mini(int(definition.target), maxi(before, metric_value))
		"streak":
			var current := int(bucket.streaks.get(definition.id, 0)) + 1
			bucket.streaks[definition.id] = current
			return mini(int(definition.target), maxi(before, current))
	return before

func _record_completion(definition: Dictionary) -> void:
	var completed_semantics: Array = state["completed_semantics"]
	completed_semantics.push_front(String(definition.semantic))
	if completed_semantics.size() > 120:
		completed_semantics.resize(120)

func _claim_definition(category: String, definition: Dictionary, period: String) -> Dictionary:
	var save_snapshot := SaveService.data.duplicate(true)
	var progression_snapshot := ProgressionManager.state.duplicate(true)
	var cosmetic_snapshot := CosmeticManager.state.duplicate(true)
	state[category].claimed.append(String(definition.id))
	var transaction_id := "mission:%s:%s" % [period, String(definition.id)]
	var reward: Dictionary = definition.reward
	if not _apply_reward(reward, transaction_id):
		_restore_claim_snapshots(save_snapshot, progression_snapshot, cosmetic_snapshot)
		return {"ok":false, "message":"A recompensa não pôde ser aplicada."}
	SaveService.data.missions = state
	SaveService.data.progression = ProgressionManager.state
	SaveService.data.xp = ProgressionManager.total_xp()
	SaveService.data.cosmetics = CosmeticManager.state
	var transactions: Array = SaveService.data.processed_transactions
	if not transactions.has(transaction_id):
		transactions.append(transaction_id)
		if transactions.size() > 120:
			transactions.pop_front()
	if persistence_enabled and not SaveService.save_now():
		_restore_claim_snapshots(save_snapshot, progression_snapshot, cosmetic_snapshot)
		return {"ok":false, "message":"Não foi possível salvar. Tente novamente."}
	changed.emit()
	return {"ok":true, "message":"Recompensa recebida: %s." % reward_label(definition)}

func _apply_reward(reward: Dictionary, transaction_id: String) -> bool:
	match String(reward.get("type", "")):
		"coins": SaveService.data.coins = int(SaveService.data.coins) + maxi(0, int(reward.get("amount", 0)))
		"xp": return bool(ProgressionManager.award_bonus_xp("Missões", int(reward.get("amount", 0)), transaction_id, false).get("ok", false))
		"bundle":
			SaveService.data.coins = int(SaveService.data.coins) + maxi(0, int(reward.get("coins", 0)))
			return bool(ProgressionManager.award_bonus_xp("Missões", int(reward.get("xp", 0)), transaction_id, false).get("ok", false))
		"title": return _append_progression_unlock("unlocked_titles", String(reward.get("value", "")))
		"badge": return _append_progression_unlock("unlocked_badges", String(reward.get("value", "")))
		"cosmetic": return CosmeticManager.grant(String(reward.get("item_id", "")), false)
		_: return false
	return true

func _append_progression_unlock(key: String, value: String) -> bool:
	if value.is_empty():
		return false
	var values: Array = ProgressionManager.state.get(key, [])
	if not values.has(value):
		values.append(value)
	ProgressionManager.state[key] = values
	return true

func _restore_claim_snapshots(save_snapshot: Dictionary, progression_snapshot: Dictionary, cosmetic_snapshot: Dictionary) -> void:
	SaveService.data = save_snapshot
	state = Dictionary(save_snapshot.get("missions", {})).duplicate(true)
	ProgressionManager.state = progression_snapshot
	CosmeticManager.state = cosmetic_snapshot

func _on_boundary() -> void:
	refresh()
	_schedule_boundary()

func _schedule_boundary() -> void:
	if _reset_timer != null:
		_reset_timer.start(float(86400 - posmod(now(), 86400)) + 0.1)
