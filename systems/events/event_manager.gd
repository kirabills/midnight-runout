extends Node
## Orquestra ciclo, estado, progresso e modificadores sem conhecer JSON ou EOS.

const LOCAL_DATA_PROVIDER_SCRIPT := preload("res://systems/events/providers/local_event_data_provider.gd")
const LOCAL_TIME_PROVIDER_SCRIPT := preload("res://systems/events/time/local_time_provider.gd")
const LOCAL_PROGRESS_PROVIDER_SCRIPT := preload("res://systems/events/providers/local_event_progress_provider.gd")
const CHALLENGE_TRACKER_SCRIPT := preload("res://systems/events/challenges/challenge_tracker.gd")
const REWARD_SERVICE_SCRIPT := preload("res://systems/events/rewards/reward_service.gd")
const DEBUG_TOOLS_SCRIPT := preload("res://systems/events/debug/event_debug_tools.gd")

signal events_changed
signal event_started(event_id: String)
signal event_ended(event_id: String)
signal event_updated(event_id: String)
signal challenge_progress_changed(event_id: String, challenge_id: String)
signal challenge_completed(event_id: String, challenge_id: String)
signal reward_available(event_id: String, reward_id: String)
signal reward_claimed(event_id: String, reward_id: String)
signal event_currency_changed(event_id: String, currency_id: String, amount: int)

const STATE_UPCOMING := &"upcoming"
const STATE_ACTIVE := &"active"
const STATE_ENDED := &"ended"
const STATE_DISABLED := &"disabled"
const STORAGE_VERSION := 1
const REFRESH_SECONDS := 30.0

var data_provider: EventDataProvider
var time_provider: EventTimeProvider
var progress_provider: RefCounted
var sync_manager := EventSyncManager.new()
var challenge_tracker := CHALLENGE_TRACKER_SCRIPT.new()
var reward_service: RefCounted = REWARD_SERVICE_SCRIPT.new()
var debug_tools: RefCounted
var authority: StringName = EventSyncManager.AUTHORITY_LOCAL

var _events: Dictionary = {}
var _states: Dictionary = {}
var _refresh_timer: Timer
var _debug_timestamp := -1
var _debug_state_overrides: Dictionary = {}

func _ready() -> void:
	_set_data_provider(LOCAL_DATA_PROVIDER_SCRIPT.new())
	time_provider = LOCAL_TIME_PROVIDER_SCRIPT.new()
	progress_provider = LOCAL_PROGRESS_PROVIDER_SCRIPT.new()
	_ensure_storage()
	load_events()
	if OS.is_debug_build():
		debug_tools = DEBUG_TOOLS_SCRIPT.new(self)
	_refresh_timer = Timer.new()
	_refresh_timer.wait_time = REFRESH_SECONDS
	_refresh_timer.autostart = true
	_refresh_timer.timeout.connect(refresh_events)
	add_child(_refresh_timer)

func configure(provider: EventDataProvider, clock: EventTimeProvider) -> void:
	_set_data_provider(provider)
	time_provider = clock
	_ensure_storage()
	load_events()

func configure_services(progress_store: RefCounted, reward_provider: RefCounted, event_sync: EventSyncManager) -> void:
	if progress_store != null:
		progress_provider = progress_store
	if reward_provider != null:
		reward_service = reward_provider
	if event_sync != null:
		sync_manager = event_sync
	_ensure_storage()

func load_events() -> bool:
	if data_provider == null or time_provider == null:
		push_error("[EventSystem] Provider de dados ou tempo não configurado")
		return false
	var loaded := data_provider.load_events()
	_apply_loaded_events(loaded)
	return not loaded.is_empty()

func _apply_loaded_events(loaded: Array[EventDefinition]) -> void:
	var next_events: Dictionary = {}
	for definition: EventDefinition in loaded:
		if next_events.has(definition.event_id):
			push_error("[EventSystem] event_id duplicado: %s" % definition.event_id)
			continue
		next_events[definition.event_id] = definition
		_ensure_event_progress(definition)
		print("[EventSystem] Loaded: %s" % definition.event_id)
	_events = next_events
	refresh_events()

func _set_data_provider(provider: EventDataProvider) -> void:
	if data_provider != null and data_provider.events_updated.is_connected(_on_provider_events_updated):
		data_provider.events_updated.disconnect(_on_provider_events_updated)
	data_provider = provider
	if data_provider != null and not data_provider.events_updated.is_connected(_on_provider_events_updated):
		data_provider.events_updated.connect(_on_provider_events_updated)

func _on_provider_events_updated(loaded: Array[EventDefinition]) -> void:
	_apply_loaded_events(loaded)

func refresh_events() -> void:
	if time_provider == null:
		return
	var timestamp := current_unix_time()
	var changed := false
	for event_id_value: Variant in _events:
		var event_id := String(event_id_value)
		var definition := _events[event_id] as EventDefinition
		var previous := StringName(_states.get(event_id, STATE_DISABLED))
		var current := _state_at(definition, timestamp)
		_states[event_id] = current
		if previous == current:
			continue
		changed = true
		if current == STATE_ACTIVE:
			print("[EventSystem] Event started: %s" % event_id)
			event_started.emit(event_id)
		elif previous == STATE_ACTIVE:
			print("[EventSystem] Event ended: %s" % event_id)
			event_ended.emit(event_id)
		event_updated.emit(event_id)
	if changed:
		events_changed.emit()

func get_active_events() -> Array[EventDefinition]:
	var result: Array[EventDefinition] = []
	for event_id_value: Variant in _events:
		var event_id := String(event_id_value)
		if StringName(_states.get(event_id, STATE_DISABLED)) == STATE_ACTIVE:
			result.append(_events[event_id] as EventDefinition)
	result.sort_custom(func(left: EventDefinition, right: EventDefinition) -> bool:
		if left.priority == right.priority:
			return left.event_id < right.event_id
		return left.priority > right.priority
	)
	return result

func get_all_events() -> Array[EventDefinition]:
	var result: Array[EventDefinition] = []
	for definition_value: Variant in _events.values():
		result.append(definition_value as EventDefinition)
	result.sort_custom(func(left: EventDefinition, right: EventDefinition) -> bool:
		var left_state := state_for(left.event_id)
		var right_state := state_for(right.event_id)
		var state_order := {STATE_ACTIVE:0, STATE_UPCOMING:1, STATE_ENDED:2, STATE_DISABLED:3}
		var left_order := int(state_order.get(left_state, 4))
		var right_order := int(state_order.get(right_state, 4))
		if left_order == right_order:
			return left.priority > right.priority if left.priority != right.priority else left.event_id < right.event_id
		return left_order < right_order
	)
	return result

func get_event(event_id: String) -> EventDefinition:
	return _events.get(event_id) as EventDefinition

func state_for(event_id: String) -> StringName:
	return StringName(_states.get(event_id, STATE_DISABLED))

func is_event_active(event_id: String) -> bool:
	return state_for(event_id) == STATE_ACTIVE

func current_unix_time() -> int:
	return _debug_timestamp if _debug_timestamp >= 0 else (time_provider.unix_time() if time_provider != null else 0)

func get_schedule_snapshot(event_id: String) -> Dictionary:
	var definition := get_event(event_id)
	if definition == null:
		return {}
	return _schedule_snapshot(definition, current_unix_time())

func get_modifier(modifier_id: String, default_value: Variant = null) -> Variant:
	var active := get_active_events()
	var found := false
	var result: Variant = default_value
	for definition: EventDefinition in active:
		if not definition.modifiers.has(modifier_id):
			continue
		var value: Variant = definition.modifiers[modifier_id]
		var strategies: Dictionary = definition.rules.get("modifier_stacking", {})
		var strategy := String(strategies.get(modifier_id, _default_stacking(modifier_id, value)))
		if not found:
			result = _stack_seed(default_value, strategy, value)
			found = true
		else:
			result = _combine_modifier(result, value, strategy)
	return result if found else default_value

func apply_numeric_modifier(modifier_id: String, base_value: float) -> float:
	var modifier: Variant = get_modifier(modifier_id, 1.0)
	return base_value * float(modifier) if modifier is int or modifier is float else base_value

func get_event_progress(event_id: String) -> Dictionary:
	var definition := get_event(event_id)
	if definition == null:
		return {}
	return _ensure_event_progress(definition).duplicate(true)

func record_gameplay_event(activity_type: StringName, payload: Dictionary, operation_id: String = "", persist: bool = true) -> Array[Dictionary]:
	refresh_events()
	var all_changes: Array[Dictionary] = []
	var timestamp := current_unix_time()
	for definition: EventDefinition in get_active_events():
		var progress := _mutable_event_progress(definition.event_id)
		var scoped_operation_id := "%s:%s" % [operation_id, definition.event_id] if not operation_id.is_empty() else ""
		if not scoped_operation_id.is_empty() and _has_operation(progress, scoped_operation_id):
			continue
		var changes := challenge_tracker.apply_activity(definition, progress, activity_type, payload)
		if changes.is_empty():
			continue
		sync_manager.append_operation(progress, definition.event_id, activity_type, payload, timestamp, scoped_operation_id)
		for change: Dictionary in changes:
			change["event_id"] = definition.event_id
			all_changes.append(change.duplicate(true))
			var challenge_id := String(change.get("challenge_id", ""))
			print("[EventSystem] Challenge progress: %s %d/%d" % [challenge_id, int(change.get("after", 0)), int(change.get("target", 0))])
			challenge_progress_changed.emit(definition.event_id, challenge_id)
			if bool(change.get("completed_now", false)):
				challenge_completed.emit(definition.event_id, challenge_id)
				var reward_id := String(change.get("reward_id", ""))
				if not reward_id.is_empty():
					reward_available.emit(definition.event_id, reward_id)
	if not all_changes.is_empty():
		_commit_progress(persist)
		events_changed.emit()
	return all_changes

func update_challenge(event_id: String, challenge_id: String, amount: int = 1, operation_id: String = "") -> bool:
	var definition := get_event(event_id)
	if definition == null or not is_event_active(event_id):
		return false
	var challenge := definition.challenge_by_id(challenge_id)
	if challenge == null or amount <= 0:
		return false
	var progress := _mutable_event_progress(event_id)
	if not operation_id.is_empty() and _has_operation(progress, operation_id):
		return false
	var values: Dictionary = progress.get("challenge_progress", {})
	var before := clampi(int(values.get(challenge_id, 0)), 0, challenge.target)
	var after := mini(challenge.target, before + amount)
	if after == before:
		return false
	values[challenge_id] = after
	progress["challenge_progress"] = values
	sync_manager.append_operation(progress, event_id, &"challenge_update", {"challenge_id":challenge_id, "amount":amount}, current_unix_time(), operation_id)
	_commit_progress()
	challenge_progress_changed.emit(event_id, challenge_id)
	if before < challenge.target and after >= challenge.target:
		challenge_completed.emit(event_id, challenge_id)
		if not challenge.reward_id.is_empty():
			reward_available.emit(event_id, challenge.reward_id)
	events_changed.emit()
	return true

func claim_reward(event_id: String, reward_id: String) -> Dictionary:
	var definition := get_event(event_id)
	if definition == null:
		return {"ok":false, "reason":"unknown_event"}
	if not is_event_active(event_id) and not bool(definition.rules.get("claim_after_end", false)):
		return {"ok":false, "reason":"event_not_active"}
	var reward := definition.reward_by_id(reward_id)
	if reward == null:
		return {"ok":false, "reason":"unknown_reward"}
	var progress := _mutable_event_progress(event_id)
	var claimed: Array = progress.get("claimed_rewards", [])
	if claimed.has(reward_id):
		return {"ok":false, "reason":"already_claimed"}
	if not _reward_is_available(definition, progress, reward):
		return {"ok":false, "reason":"reward_locked"}
	var operation_id := "event-reward:%s:v%d:%s" % [event_id, definition.version, reward_id]
	var result: Dictionary = reward_service.call("grant", reward, event_id, progress, operation_id)
	if not bool(result.get("ok", false)):
		return result
	claimed.append(reward_id)
	progress["claimed_rewards"] = claimed
	sync_manager.append_operation(progress, event_id, &"reward_claimed", {"reward_id":reward_id}, current_unix_time(), operation_id)
	SaveService.data["cosmetics"] = CosmeticManager.state
	_commit_progress()
	print("[EventSystem] Reward claimed: %s" % reward_id)
	reward_claimed.emit(event_id, reward_id)
	var currency_id := String(result.get("currency_id", ""))
	if not currency_id.is_empty():
		event_currency_changed.emit(event_id, currency_id, int(result.get("amount", 0)))
	events_changed.emit()
	result["reward_id"] = reward_id
	return result

func is_reward_available(event_id: String, reward_id: String) -> bool:
	var definition := get_event(event_id)
	if definition == null:
		return false
	var reward := definition.reward_by_id(reward_id)
	return reward != null and _reward_is_available(definition, _mutable_event_progress(event_id), reward)

func _reward_is_available(definition: EventDefinition, progress: Dictionary, reward: EventReward) -> bool:
	if Array(progress.get("claimed_rewards", [])).has(reward.reward_id):
		return false
	var unlock_rule := String(reward.metadata.get("unlock", "challenge"))
	if unlock_rule == "event_active":
		return is_event_active(definition.event_id)
	var values: Dictionary = progress.get("challenge_progress", {})
	if unlock_rule == "all_challenges":
		for challenge: EventChallenge in definition.challenges:
			if int(values.get(challenge.challenge_id, 0)) < challenge.target:
				return false
		return not definition.challenges.is_empty()
	for challenge: EventChallenge in definition.challenges:
		if challenge.reward_id == reward.reward_id and int(values.get(challenge.challenge_id, 0)) >= challenge.target:
			return true
	return false

func _has_operation(progress: Dictionary, operation_id: String) -> bool:
	for operation_value: Variant in Array(progress.get("operations", [])):
		if operation_value is Dictionary and String(Dictionary(operation_value).get("operation_id", "")) == operation_id:
			return true
	return false

func _mutable_event_progress(event_id: String) -> Dictionary:
	var definition := get_event(event_id)
	return _ensure_event_progress(definition) if definition != null else {}

func _ensure_storage() -> Dictionary:
	var root_value: Variant = progress_provider.load_root() if progress_provider != null else {}
	var root: Dictionary = root_value if root_value is Dictionary else {}
	root["schema_version"] = STORAGE_VERSION
	if root.get("progress", null) is not Dictionary:
		root["progress"] = {}
	if progress_provider != null:
		progress_provider.store_root(root, false)
	return root

func _commit_progress(persist: bool = true) -> bool:
	return progress_provider.store_root(_ensure_storage(), persist) if progress_provider != null else false

func _ensure_event_progress(definition: EventDefinition) -> Dictionary:
	var root := _ensure_storage()
	var progress_by_event: Dictionary = root.get("progress", {})
	var normalized := EventProgress.normalize(
		progress_by_event.get(definition.event_id, {}),
		definition.event_id,
		definition.version,
		current_unix_time(),
	)
	progress_by_event[definition.event_id] = normalized
	root["progress"] = progress_by_event
	if progress_provider != null:
		progress_provider.store_root(root, false)
	return normalized

func _state_at(definition: EventDefinition, timestamp: int) -> StringName:
	if OS.is_debug_build() and _debug_state_overrides.has(definition.event_id):
		return StringName(_debug_state_overrides[definition.event_id])
	if not definition.enabled:
		return STATE_DISABLED
	if timestamp < definition.start_time:
		return STATE_UPCOMING
	if definition.end_time > 0 and timestamp >= definition.end_time:
		return STATE_ENDED
	if String(Dictionary(definition.rules.get("schedule", {})).get("type", "fixed")) == "weekly":
		return StringName(_weekly_schedule_snapshot(definition, timestamp).get("state", STATE_UPCOMING))
	return STATE_ACTIVE

func _schedule_snapshot(definition: EventDefinition, timestamp: int) -> Dictionary:
	var state := _state_at(definition, timestamp)
	if String(Dictionary(definition.rules.get("schedule", {})).get("type", "fixed")) == "weekly" and state != STATE_ENDED and state != STATE_DISABLED:
		return _weekly_schedule_snapshot(definition, timestamp)
	return {
		"state":state,
		"next_start":definition.start_time if state == STATE_UPCOMING else 0,
		"next_end":definition.end_time if state == STATE_ACTIVE else 0,
	}

func _weekly_schedule_snapshot(definition: EventDefinition, timestamp: int) -> Dictionary:
	var schedule: Dictionary = definition.rules.get("schedule", {})
	var utc_offset_seconds := int(schedule.get("utc_offset_seconds", 0))
	var local_timestamp := timestamp + utc_offset_seconds
	var local_datetime := Time.get_datetime_dict_from_unix_time(local_timestamp)
	var weekday := int(local_datetime.get("weekday", 0))
	var target_weekday := clampi(int(schedule.get("weekday", 6)), 0, 6)
	var second_of_day := int(local_datetime.get("hour", 0)) * 3600 + int(local_datetime.get("minute", 0)) * 60 + int(local_datetime.get("second", 0))
	var start_second := clampi(int(schedule.get("start_minute", 0)), 0, 1439) * 60
	var end_second := clampi(int(schedule.get("end_minute", 0)), 1, 1440) * 60
	var local_midnight := local_timestamp - second_of_day
	if weekday == target_weekday and second_of_day >= start_second and second_of_day < end_second:
		return {
			"state":STATE_ACTIVE,
			"next_start":0,
			"next_end":local_midnight + end_second - utc_offset_seconds,
		}
	var days_until := (target_weekday - weekday + 7) % 7
	if days_until == 0 and second_of_day >= end_second:
		days_until = 7
	var next_start := local_midnight + days_until * 86400 + start_second - utc_offset_seconds
	return {
		"state":STATE_UPCOMING,
		"next_start":next_start,
		"next_end":next_start + end_second - start_second,
	}

func _default_stacking(modifier_id: String, value: Variant) -> String:
	if value is bool:
		return "or"
	if modifier_id.ends_with("_multiplier"):
		return "multiply"
	return "override"

func _stack_seed(default_value: Variant, strategy: String, value: Variant) -> Variant:
	match strategy:
		"multiply": return float(default_value) * float(value) if default_value is int or default_value is float else float(value)
		"add": return float(default_value) + float(value) if default_value is int or default_value is float else float(value)
		"max": return maxf(float(default_value), float(value)) if default_value is int or default_value is float else value
		"or": return bool(default_value) or bool(value)
		_: return value

func _combine_modifier(current: Variant, value: Variant, strategy: String) -> Variant:
	match strategy:
		"multiply": return float(current) * float(value)
		"add": return float(current) + float(value)
		"max": return maxf(float(current), float(value))
		"or": return bool(current) or bool(value)
		# Eventos já estão ordenados por prioridade: o primeiro vence override.
		_: return current

func _debug_force_state(event_id: String, forced_state: StringName) -> bool:
	if not OS.is_debug_build() or get_event(event_id) == null or forced_state not in [STATE_UPCOMING, STATE_ACTIVE, STATE_ENDED, STATE_DISABLED]:
		return false
	_debug_state_overrides[event_id] = forced_state
	print("[EventSystem] Debug state: %s -> %s" % [event_id, String(forced_state)])
	refresh_events()
	return true

func _debug_clear_forced_state(event_id: String) -> bool:
	if not OS.is_debug_build() or not _debug_state_overrides.erase(event_id):
		return false
	refresh_events()
	return true

func _debug_simulate_time(timestamp: int) -> bool:
	if not OS.is_debug_build():
		return false
	_debug_timestamp = timestamp
	print("[EventSystem] Debug time: %s" % ("provider" if timestamp < 0 else Time.get_datetime_string_from_unix_time(timestamp, true)))
	refresh_events()
	return true

func _debug_reset_progress(event_id: String) -> bool:
	if not OS.is_debug_build():
		return false
	var definition := get_event(event_id)
	if definition == null:
		return false
	var root := _ensure_storage()
	var progress_by_event: Dictionary = root.get("progress", {})
	progress_by_event[event_id] = EventProgress.empty(event_id, definition.version, current_unix_time())
	root["progress"] = progress_by_event
	if progress_provider != null:
		progress_provider.store_root(root, true)
	events_changed.emit()
	print("[EventSystem] Debug progress reset: %s" % event_id)
	return true

func _debug_add_currency(event_id: String, currency_id: String, amount: int) -> bool:
	if not OS.is_debug_build() or amount <= 0 or currency_id.is_empty() or get_event(event_id) == null:
		return false
	var progress := _mutable_event_progress(event_id)
	var currency: Dictionary = progress.get("event_currency", {})
	currency[currency_id] = int(currency.get(currency_id, 0)) + amount
	progress["event_currency"] = currency
	sync_manager.append_operation(progress, event_id, &"debug_currency", {"currency_id":currency_id, "amount":amount}, current_unix_time())
	_commit_progress()
	event_currency_changed.emit(event_id, currency_id, int(currency[currency_id]))
	events_changed.emit()
	return true
