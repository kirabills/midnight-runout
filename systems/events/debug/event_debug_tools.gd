class_name EventDebugTools
extends RefCounted
## API disponível somente em builds debug; não participa do fluxo de produção.

var _manager: Node

func _init(manager: Node) -> void:
	_manager = manager

func force_start_event(event_id: String) -> bool:
	return _manager.call("_debug_force_state", event_id, _manager.STATE_ACTIVE) if _allowed() else false

func force_end_event(event_id: String) -> bool:
	return _manager.call("_debug_force_state", event_id, _manager.STATE_ENDED) if _allowed() else false

func clear_forced_state(event_id: String) -> bool:
	return _manager.call("_debug_clear_forced_state", event_id) if _allowed() else false

func reset_event_progress(event_id: String) -> bool:
	return _manager.call("_debug_reset_progress", event_id) if _allowed() else false

func complete_challenge(event_id: String, challenge_id: String) -> bool:
	if not _allowed():
		return false
	var definition := _manager.call("get_event", event_id) as EventDefinition
	if definition == null:
		return false
	var challenge := definition.challenge_by_id(challenge_id)
	if challenge == null:
		return false
	var progress: Dictionary = _manager.call("get_event_progress", event_id)
	var current := int(Dictionary(progress.get("challenge_progress", {})).get(challenge_id, 0))
	return bool(_manager.call("update_challenge", event_id, challenge_id, maxi(0, challenge.target - current), "debug-complete:%s:%d" % [challenge_id, Time.get_ticks_usec()]))

func add_event_currency(event_id: String, currency_id: String, amount: int) -> bool:
	return _manager.call("_debug_add_currency", event_id, currency_id, amount) if _allowed() else false

func claim_reward(event_id: String, reward_id: String) -> Dictionary:
	return _manager.call("claim_reward", event_id, reward_id) if _allowed() else {"ok":false, "reason":"debug_only"}

func simulate_date(iso_utc: String) -> bool:
	if not _allowed():
		return false
	var timestamp := int(Time.get_unix_time_from_datetime_string(iso_utc))
	return bool(_manager.call("_debug_simulate_time", timestamp)) if timestamp > 0 else false

func clear_simulated_date() -> bool:
	return _manager.call("_debug_simulate_time", -1) if _allowed() else false

func reload_event_config() -> bool:
	return bool(_manager.call("load_events")) if _allowed() else false

func _allowed() -> bool:
	return OS.is_debug_build() and _manager != null
