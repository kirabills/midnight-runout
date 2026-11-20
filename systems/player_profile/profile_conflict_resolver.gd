class_name ProfileConflictResolver
extends RefCounted

const SENSITIVE_SECTIONS: Array[String] = ["progression", "economy", "statistics", "events"]
const SENSITIVE_INVENTORY_KEYS: Array[String] = ["cue_parts", "crafting_materials", "boxes"]

func resolve(local_profile: Dictionary, cloud_profile: Dictionary, last_common_revision: int) -> Dictionary:
	if not _same_player(local_profile, cloud_profile):
		return _conflict("different_player", local_profile, cloud_profile, last_common_revision)
	for section_name: String in SENSITIVE_SECTIONS:
		if local_profile.get(section_name) != cloud_profile.get(section_name):
			return _conflict("sensitive_%s_diverged" % section_name, local_profile, cloud_profile, last_common_revision)
	for inventory_key: String in SENSITIVE_INVENTORY_KEYS:
		if Dictionary(local_profile.inventory).get(inventory_key) != Dictionary(cloud_profile.inventory).get(inventory_key):
			return _conflict("sensitive_inventory_diverged", local_profile, cloud_profile, last_common_revision)
	# Campaign, consumables, leagues, missions and purchase receipts live in the
	# gameplay save and are not all represented by the canonical summary above.
	var local_game := Dictionary(local_profile.game_state).duplicate(true)
	var cloud_game := Dictionary(cloud_profile.game_state).duplicate(true)
	for key: String in ["settings", "coins", "premium_currency", "wins", "losses", "balls_pocketed", "selected_cue", "unlocked_cues", "cosmetics", "player_profile"]:
		local_game.erase(key)
		cloud_game.erase(key)
	if not PlayerProfile.game_states_equal(local_game, cloud_game):
		return _conflict("gameplay_progress_diverged", local_profile, cloud_profile, last_common_revision)
	var merged := cloud_profile.duplicate(true)
	if local_profile.metadata.has("isolated_transaction_ids"):
		merged.metadata["isolated_transaction_ids"] = Array(local_profile.metadata.isolated_transaction_ids).duplicate()
	merged.settings = local_profile.settings.duplicate(true)
	merged.gameplay = local_profile.gameplay.duplicate(true)
	for inventory_key: String in ["cues", "table_skins", "avatars", "cosmetic_items"]:
		merged.inventory[inventory_key] = _union_owned(
			Dictionary(cloud_profile.inventory).get(inventory_key, {}),
			Dictionary(local_profile.inventory).get(inventory_key, {})
		)
	var cloud_ids: Array = Array(Dictionary(cloud_profile.metadata).get("applied_transaction_ids", [])).duplicate()
	for transaction_id: Variant in Array(Dictionary(local_profile.metadata).get("applied_transaction_ids", [])):
		if not cloud_ids.has(transaction_id):
			cloud_ids.append(transaction_id)
	merged.metadata.applied_transaction_ids = cloud_ids
	merged.metadata.revision = maxi(int(local_profile.metadata.revision), int(cloud_profile.metadata.revision)) + 1
	merged.metadata.last_common_revision = last_common_revision
	merged.metadata.last_modified = int(Time.get_unix_time_from_system())
	merged.metadata.device_id = String(local_profile.metadata.get("installation_id", ""))
	merged.metadata.installation_id = String(local_profile.metadata.get("installation_id", ""))
	merged.metadata.platform = String(local_profile.metadata.get("platform", PlayerProfile.current_platform()))
	merged.game_state = local_profile.game_state.duplicate(true)
	_apply_canonical_to_game_state(merged)
	return {"status":"MERGED", "profile":merged, "reason":"safe_client_fields"}

func _same_player(local_profile: Dictionary, cloud_profile: Dictionary) -> bool:
	var local_id := String(Dictionary(local_profile.identity).get("eos_product_user_id", ""))
	var cloud_id := String(Dictionary(cloud_profile.identity).get("eos_product_user_id", ""))
	return local_id.is_empty() or cloud_id.is_empty() or local_id == cloud_id

func _conflict(reason: String, local_profile: Dictionary, cloud_profile: Dictionary, last_common_revision: int) -> Dictionary:
	return {
		"status":"SYNC_CONFLICT",
		"reason":reason,
		"local_revision":int(local_profile.metadata.get("revision", 0)),
		"cloud_revision":int(cloud_profile.metadata.get("revision", 0)),
		"last_common_revision":last_common_revision,
	}

func _union_owned(first_value: Variant, second_value: Variant) -> Dictionary:
	var result: Dictionary = first_value.duplicate(true) if first_value is Dictionary else {}
	if second_value is Dictionary:
		for item_id: Variant in second_value:
			if not result.has(item_id):
				result[item_id] = second_value[item_id]
	return result

func _apply_canonical_to_game_state(profile: Dictionary) -> void:
	var game_state: Dictionary = profile.game_state
	game_state["coins"] = int(profile.economy.coins)
	game_state["premium_currency"] = int(profile.economy.premium_currency)
	game_state["wins"] = int(profile.statistics.matches_won)
	game_state["losses"] = int(profile.statistics.matches_lost)
	game_state["balls_pocketed"] = int(profile.statistics.balls_pocketed)
	game_state["selected_cue"] = String(profile.gameplay.selected_cue)
	game_state["unlocked_cues"] = Array(Dictionary(profile.inventory.cues).keys())
	var cosmetics: Dictionary = game_state.get("cosmetics", {}) if game_state.get("cosmetics") is Dictionary else {}
	cosmetics["owned"] = Array(Dictionary(profile.inventory.cosmetic_items).keys())
	game_state["cosmetics"] = cosmetics
	profile["game_state"] = game_state
