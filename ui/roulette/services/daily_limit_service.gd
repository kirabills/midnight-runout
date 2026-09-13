class_name DailyLimitService
extends RefCounted

signal counters_changed
signal daily_reset

var save_data: SaveDataService
var allow_spin_carry_over := RouletteConfig.ALLOW_SPIN_CARRY_OVER

func _init(service: SaveDataService) -> void:
	save_data = service

func ensure_current_day() -> void:
	var today := Time.get_date_string_from_system()
	var now := int(Time.get_unix_time_from_system())
	var last_seen := int(save_data.state.get("last_seen_unix", 0))
	var changed := false
	if str(save_data.state.last_daily_date).is_empty():
		save_data.state.last_daily_date = today
		changed = true
	elif str(save_data.state.last_daily_date) != today and now >= last_seen:
		save_data.state.daily_spins_earned = 0
		save_data.state.daily_ads_watched = 0
		save_data.state.last_daily_date = today
		if not allow_spin_carry_over:
			save_data.state.available_spins = 0
		changed = true
		daily_reset.emit()
	if now > last_seen:
		save_data.state.last_seen_unix = now
		changed = true
	if changed:
		save_data.save_state()
		counters_changed.emit()

func can_receive_ad_reward() -> bool:
	ensure_current_day()
	return (
		int(save_data.state.daily_ads_watched) < RouletteConfig.DAILY_AD_LIMIT
		and int(save_data.state.daily_spins_earned) + RouletteConfig.SPINS_PER_AD <= RouletteConfig.DAILY_SPIN_LIMIT
	)

func complete_ad(operation_id: String) -> bool:
	ensure_current_day()
	if operation_id.is_empty() or operation_id in save_data.state.processed_ad_ids:
		return false
	if not can_receive_ad_reward():
		return false
	save_data.state.processed_ad_ids.append(operation_id)
	_trim_operation_list(save_data.state.processed_ad_ids)
	save_data.state.daily_ads_watched += 1
	save_data.state.daily_spins_earned += RouletteConfig.SPINS_PER_AD
	save_data.state.available_spins += RouletteConfig.SPINS_PER_AD
	save_data.save_state()
	counters_changed.emit()
	return true

func get_status() -> Dictionary:
	ensure_current_day()
	return {
		"available_spins": int(save_data.state.available_spins),
		"daily_spins_earned": int(save_data.state.daily_spins_earned),
		"daily_ads_watched": int(save_data.state.daily_ads_watched),
		"at_limit": not can_receive_ad_reward()
	}

func _trim_operation_list(list: Array) -> void:
	while list.size() > RouletteConfig.OPERATION_HISTORY_LIMIT:
		list.pop_front()

