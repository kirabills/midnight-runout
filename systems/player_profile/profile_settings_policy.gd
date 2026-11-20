class_name ProfileSettingsPolicy
extends RefCounted

static func preferences(profile: Dictionary) -> Dictionary:
	return Dictionary(Dictionary(profile.get("game_state", {})).get("settings", {})).duplicate(true)

static func enabled(profile: Dictionary) -> bool:
	return bool(preferences(profile).get("cloud_settings_enabled", false))

static func adopt(cloud: Dictionary, local: Dictionary) -> Dictionary:
	var result := cloud.duplicate(true)
	var local_preferences := preferences(local)
	var cloud_preferences := preferences(cloud)
	var settings := cloud_preferences if enabled(local) and not cloud_preferences.is_empty() else local_preferences
	if settings.is_empty():
		return result
	# Consent is local to this installation and must never be toggled remotely.
	settings["cloud_settings_enabled"] = enabled(local)
	result.game_state["settings"] = settings
	result["settings"] = PlayerProfile.refresh_from_game_state(result, result.game_state, false).settings
	return result

static func upload(profile: Dictionary, existing_cloud: Dictionary) -> Dictionary:
	var result := profile.duplicate(true)
	Dictionary(result.get("metadata", {})).erase("isolated_transaction_ids")
	if not enabled(profile):
		result["settings"] = {}
		result.game_state.erase("settings")
		# A device opting out must not erase preferences shared by another device.
		if existing_cloud.has("settings"):
			result["settings"] = Dictionary(existing_cloud.settings).duplicate(true)
		var existing_preferences := preferences(existing_cloud)
		if not existing_preferences.is_empty():
			result.game_state["settings"] = existing_preferences
	strip_consent(result)
	return result

static func strip_consent(profile: Dictionary) -> void:
	var game_state: Dictionary = profile.get("game_state", {})
	var settings: Dictionary = game_state.get("settings", {})
	settings.erase("cloud_settings_enabled")
	var canonical: Dictionary = profile.get("settings", {})
	var gameplay_preferences: Dictionary = canonical.get("gameplay_preferences", {})
	gameplay_preferences.erase("cloud_settings_enabled")

static func comparable(profile: Dictionary, compare_preferences: bool) -> Dictionary:
	var result := profile.duplicate(true)
	Dictionary(result.get("metadata", {})).erase("isolated_transaction_ids")
	if not compare_preferences:
		result.erase("settings")
		Dictionary(result.get("game_state", {})).erase("settings")
	strip_consent(result)
	return result
