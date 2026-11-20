class_name ProfileSyncAncestry
extends RefCounted

## A newer remote profile can include edits also made locally, such as the same
## daily mission rotation. Use the confirmed base to distinguish them from edits
## unique to this device. Missing or uncertain bases still require a conflict.
static func includes_local_changes(base: Dictionary, local: Dictionary, remote: Dictionary, compare_preferences: bool) -> bool:
	var resolver := ProfileConflictResolver.new()
	if base.is_empty() or String(Dictionary(base.get("identity", {})).get("eos_product_user_id", "")).is_empty() or not resolver._same_player(base, local) or not resolver._same_player(base, remote):
		return false
	return _includes(_gameplay(base, compare_preferences), _gameplay(local, compare_preferences), _gameplay(remote, compare_preferences))

static func _gameplay(profile: Dictionary, compare_preferences: bool) -> Dictionary:
	var game := Dictionary(profile.game_state).duplicate(true)
	if not compare_preferences:
		game.erase("settings")
	else:
		var preferences: Dictionary = game.get("settings", {})
		preferences.erase("cloud_settings_enabled")
	var missions: Variant = game.get("missions")
	if missions is Dictionary:
		missions.erase("last_time")
		_normalize_mission_history(missions)
	return Dictionary(PlayerProfile.normalized_value(game))

static func _normalize_mission_history(missions: Dictionary) -> void:
	var history: Variant = missions.get("history")
	if not history is Dictionary:
		return
	for category: Variant in history:
		var records: Variant = history[category]
		if not records is Array:
			continue
		var by_period: Dictionary = {}
		var valid := true
		for record: Variant in records:
			if not record is Dictionary or not record.get("period") is String or by_period.has(record.period) or not record.get("completed", []) is Array:
				valid = false
				break
			var completed: Dictionary = {}
			for entry: Variant in record.get("completed", []):
				if not entry is String:
					valid = false
					break
				completed[entry] = true
			if not valid:
				break
			var normalized_record: Dictionary = record.duplicate()
			normalized_record["completed"] = completed
			by_period[record.period] = normalized_record
		if valid:
			history[category] = by_period

static func _includes(base: Variant, local: Variant, remote: Variant) -> bool:
	if base == local:
		return true
	if not (base is Dictionary and local is Dictionary and remote is Dictionary):
		return local == remote
	for field: Variant in local:
		if not base.has(field):
			if not remote.has(field):
				return false
			if local[field] is Dictionary:
				if not _includes({}, local[field], remote[field]):
					return false
			elif local[field] != remote[field]:
				return false
		elif not remote.has(field):
			if local[field] != base[field]:
				return false
		elif not _includes(base[field], local[field], remote[field]):
			return false
	for field: Variant in base:
		if not local.has(field) and remote.has(field):
			return false
	return true
