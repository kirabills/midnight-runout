extends Node

const STORY_STATE := preload("res://data/story_state.gd")
const COSMETIC_DATA := preload("res://data/cosmetic_data.gd")
const PROGRESSION_CONFIG := preload("res://data/player_progression_config.gd")
const CHALLENGE_SAVE_DATA := preload("res://challenge/challenge_save_data.gd")
const RECENT_MATCH_HISTORY := preload("res://systems/player_profile/recent_match_history.gd")

const SAVE_PATH := "user://midnight_runout_save.json"
const TEMP_PATH := "user://midnight_runout_save.tmp"
const BACKUP_PATH := "user://midnight_runout_save.backup.json"
const LEGACY_SAVE_PATH := "user://neon_break_save.json"
const LEGACY_BACKUP_PATH := "user://neon_break_save.backup.json"
const CURRENT_VERSION := 17
const STORY_SLOT_COUNT := 3
const PLAYER_NAME_MAX_LENGTH := 18
const PLAYER_AVATAR_COUNT := 60

var data: Dictionary = {}
var _async_save_in_progress := false
const GAME_SAVE_WORKER := preload("res://systems/player_profile/game_save_worker.gd")
var _save_path: String = SAVE_PATH
var _temp_path: String = TEMP_PATH
var _backup_path: String = BACKUP_PATH
var _storage_scope: String = ""
var _quit_requested: bool = false
var _validation_template: Dictionary = {}

func _ready() -> void:
	_configure_storage_scope()
	data = _load_or_default()
	if not FileAccess.file_exists(_save_path):
		save_now()
	get_tree().auto_accept_quit = false

func _configure_storage_scope() -> void:
	var launch_args: Array = OS.get_cmdline_args() + OS.get_cmdline_user_args()
	var test_script := false
	for argument_value: Variant in launch_args:
		if String(argument_value).replace("\\", "/").trim_prefix("res://").trim_prefix("./").begins_with("tests/"):
			test_script = true
			break
	if test_script:
		_storage_scope = "tests"
	else:
		for argument_value: Variant in launch_args:
			var argument: String = String(argument_value).trim_prefix("--")
			if argument.begins_with("visual-test-") or argument.begins_with("watch-") or argument.ends_with("-smoke"):
				_storage_scope = "automation"
				break
	if _storage_scope.is_empty():
		return
	var stem := "user://midnight_runout_%s" % _storage_scope
	_save_path = "%s_save.json" % stem
	_temp_path = "%s_save.tmp" % stem
	_backup_path = "%s_save.backup.json" % stem
	if test_script:
		_remove_storage_file(_save_path)
		_remove_storage_file(_temp_path)
		_remove_storage_file(_backup_path)

func _remove_storage_file(path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	var absolute_path := ProjectSettings.globalize_path(path)
	var remove_error := DirAccess.remove_absolute(absolute_path)
	if remove_error != OK:
		push_error("Não foi possível limpar o perfil automatizado: %s" % path)

func defaults() -> Dictionary:
	return {
		"version": CURRENT_VERSION,
		"credits": EconomyBalance.STARTING_COINS,
		"coins": EconomyBalance.STARTING_COINS,
		"xp": 0,
		"progression": PROGRESSION_CONFIG.default_state(),
		"missions": {},
		"events": {"schema_version":1, "progress":{}},
		"player_profile": {"name":"Jogador", "avatar":0},
		"wins": 0,
		"losses": 0,
		"challenge_wins": 0,
		"balls_pocketed": 0,
		"recent_matches": [],
		"tutorial_complete": false,
		"mode_61_tutorial_complete": false,
		"unlocked_cues": ["aurora"],
		"selected_cue": "aurora",
		"selected_region": "velvet",
		"powerups": {
			"ball_in_hand": 0,
			"precision_line": 0,
			"control_boost": 0
		},
		"defeated_npcs": [],
		"story": STORY_STATE.defaults(),
		"active_story_slot": 0,
		"story_slots": _default_story_slots(),
		"processed_transactions": [],
		"processed_purchase_tokens": [],
		"billing_profile_id": "",
		"rewarded_ads_claimed": 0,
		"tournament": {},
		"career": {},
		"challenge_mode": CHALLENGE_SAVE_DATA.defaults(),
		"cosmetics": COSMETIC_DATA.defaults(),
		"season_pass": {"season": 1, "xp": 0, "free_claimed": [], "premium_claimed": [], "premium_owned": false},
		"settings": {
			"language": "pt_BR",
			"control_scheme": "simplified",
			"aim_assist": true,
			"vibration": "reduced",
			"graphics": "auto",
			"ai_quality": "high",
			"match_difficulty": "normal",
			"left_handed": false,
			"sensitivity": 1.0,
			"music_enabled": true,
			"music_volume": 0.35,
			"effects_enabled": true,
			"effects_volume": 0.8,
			"ui_volume": 0.75,
			"notifications_enabled": true,
			"cloud_settings_enabled": false,
			"text_scale": 1.0,
			"high_contrast": false,
			"rack_preparation_animation": true
		}
	}

func _load_or_default() -> Dictionary:
	for path in _save_candidates():
		var parsed := AtomicSaveFile.read(path, _is_valid)
		if not parsed.is_empty():
			return _migrate(parsed)
	return defaults()

func _save_candidates() -> Array[String]:
	var candidates: Array[String] = [_save_path, _backup_path]
	if not _storage_scope.is_empty():
		return candidates
	candidates.append(LEGACY_SAVE_PATH)
	candidates.append(LEGACY_BACKUP_PATH)
	var current_user_dir := ProjectSettings.globalize_path("user://").trim_suffix("/").trim_suffix("\\")
	var legacy_user_dir := current_user_dir.get_base_dir().path_join("Neon Break")
	if legacy_user_dir != current_user_dir:
		candidates.append(legacy_user_dir.path_join("neon_break_save.json"))
		candidates.append(legacy_user_dir.path_join("neon_break_save.backup.json"))
	return candidates

func _is_valid(candidate: Dictionary) -> bool:
	if not PlayerProfile.matches_shape(candidate, PlayerProfile.GAME_STATE_SHAPE):
		return false
	if not candidate.get("settings") is Dictionary or not PlayerProfile._valid_integer(candidate.get("version"), 1) or int(candidate.version) > CURRENT_VERSION:
		return false
	if _validation_template.is_empty():
		_validation_template = defaults()
	var template := _validation_template
	for key: Variant in candidate:
		if not template.has(key):
			continue
		var expected: Variant = template[key]
		if expected is Dictionary and not candidate[key] is Dictionary:
			return false
		if expected is Array and not candidate[key] is Array:
			return false
		if expected is int and not PlayerProfile._valid_integer(candidate[key], 0):
			return false
	return true

func _migrate(candidate: Dictionary) -> Dictionary:
	var merged := defaults()
	for key: Variant in candidate:
		if key == "settings":
			for setting: Variant in candidate.settings:
				merged.settings[setting] = candidate.settings[setting]
		elif key == "powerups" and candidate.powerups is Dictionary:
			for powerup_id: Variant in candidate.powerups:
				merged.powerups[powerup_id] = maxi(0, int(candidate.powerups[powerup_id]))
		else:
			merged[key] = candidate[key]
	merged.version = CURRENT_VERSION
	if not candidate.has("coins"):
		merged.coins = int(candidate.get("credits", EconomyBalance.STARTING_COINS))
	merged.progression = PROGRESSION_CONFIG.normalize(candidate.get("progression", {}), int(candidate.get("xp", 0)))
	merged.recent_matches = RECENT_MATCH_HISTORY.normalize(candidate.get("recent_matches", []))
	merged.xp = int(Dictionary(merged.progression).get("total_xp", 0))
	merged.challenge_mode = CHALLENGE_SAVE_DATA.normalize(candidate.get("challenge_mode", {}))
	var legacy_profile_name := "Jogador"
	if candidate.get("career", null) is Dictionary:
		legacy_profile_name = String(Dictionary(candidate.career).get("player_name", legacy_profile_name))
	merged.player_profile = _normalize_player_profile(candidate.get("player_profile", {"name":legacy_profile_name, "avatar":0}))
	for transaction_value: Variant in merged.processed_transactions:
		var transaction_id := String(transaction_value)
		if transaction_id.begins_with("play:"):
			var legacy_token := transaction_id.trim_prefix("play:")
			if not merged.processed_purchase_tokens.has(legacy_token):
				merged.processed_purchase_tokens.append(legacy_token)
	merged.story = STORY_STATE.normalize(merged.get("story", {}))
	# Saves anteriores preservam as vitórias e recebem as pistas equivalentes.
	# A migração é aditiva: nenhum ID de NPC, moeda ou progresso é removido.
	for defeated_id_value in merged.defeated_npcs:
		var defeated_id := String(defeated_id_value)
		var defeated_index := int(defeated_id.trim_prefix("n"))
		if defeated_index >= 0 and defeated_index < 60:
			var clue_id := "miguel_clue_%02d" % defeated_index
			if not merged.story.clues_found.has(clue_id):
				merged.story.clues_found.append(clue_id)
			merged.story.flags["met_%s" % defeated_id] = true
	merged.story.chapter = maxi(int(merged.story.chapter), _chapter_for_defeated(merged.defeated_npcs))
	if candidate.get("story_slots", null) is Array:
		merged.story_slots = _normalize_story_slots(candidate.story_slots)
		merged.active_story_slot = clampi(int(candidate.get("active_story_slot", 0)), 0, STORY_SLOT_COUNT - 1)
		var loaded_slot: Dictionary = merged.story_slots[merged.active_story_slot]
		if bool(loaded_slot.occupied):
			_apply_story_slot_to_data(merged, loaded_slot)
	else:
		merged.active_story_slot = 0
		merged.story_slots = _default_story_slots()
		merged.story_slots[0] = _story_slot_from_data(merged, true)
	return merged

func player_profile() -> Dictionary:
	var normalized: Dictionary = _normalize_player_profile(data.get("player_profile", {}))
	data["player_profile"] = normalized
	return normalized.duplicate(true)

func update_player_profile(player_name: String, avatar_index: int, persist: bool = true) -> bool:
	data["player_profile"] = _normalize_player_profile({"name":player_name, "avatar":avatar_index})
	return save_now() if persist else true

func _normalize_player_profile(value: Variant) -> Dictionary:
	var source: Dictionary = value if value is Dictionary else {}
	var player_name: String = String(source.get("name", "Jogador"))
	player_name = player_name.replace("\n", " ").replace("\r", " ").replace("\t", " ").strip_edges()
	while player_name.contains("  "):
		player_name = player_name.replace("  ", " ")
	if player_name.is_empty():
		player_name = "Jogador"
	return {
		"name":player_name.left(PLAYER_NAME_MAX_LENGTH),
		"avatar":clampi(int(source.get("avatar", 0)), 0, PLAYER_AVATAR_COUNT - 1),
	}

func save_now() -> bool:
	if _async_save_in_progress:
		return false
	_store_active_story_slot()
	data.version = CURRENT_VERSION
	var profile_manager := get_node_or_null("/root/PlayerProfileManager")
	var central_committed := false
	if profile_manager != null and profile_manager.has_method("capture_game_state"):
		if not bool(profile_manager.call("capture_game_state", data)):
			return false
		var profile: Variant = profile_manager.get("current_profile")
		central_committed = profile is Dictionary and not profile.is_empty()
	var mirror_saved := AtomicSaveFile.write(_save_path, data, _is_valid, _backup_path, _temp_path)
	if central_committed and not mirror_saved:
		# Returning failure after the authoritative commit makes callers undo a
		# reward in memory even though its receipt is already durable on disk.
		print("[LOCAL_SAVE] LEGACY_MIRROR_PENDING central_profile_committed=true")
	return central_committed or mirror_saved

func save_now_async() -> bool:
	if _async_save_in_progress:
		return false
	_async_save_in_progress = true
	var profile_manager := get_node_or_null("/root/PlayerProfileManager")
	if profile_manager != null:
		profile_manager.set("_local_commit_in_progress", true)
	# Snapshot staging and profile conversion occupy separate frames.
	await get_tree().process_frame
	_store_active_story_slot()
	data.version = CURRENT_VERSION
	# The profile is immutable while this commit owns the local-save gate.
	var previous_profile: Dictionary = {}
	var local_save: LocalProfileSaveService
	var profile_metadata: Dictionary = {}
	if profile_manager != null:
		previous_profile = profile_manager.get("current_profile")
		local_save = profile_manager.get("local_save")
		var platform: ProfilePlatformService = profile_manager.get("platform_service")
		profile_metadata = {
			"installation_id":String(profile_manager.get("installation_id")),
			"device_id":String(profile_manager.get("installation_id")),
			"platform":platform.platform_name(),
		}
	if _validation_template.is_empty():
		_validation_template = defaults()
	var game_snapshot := data.duplicate(true)
	var thread := Thread.new()
	var paths: Array[String] = [_save_path, _backup_path, _temp_path]
	var callback := GAME_SAVE_WORKER.persist.bind(local_save, previous_profile, game_snapshot, paths, _validation_template.duplicate(true), profile_metadata)
	var started := thread.start(callback, Thread.PRIORITY_LOW)
	var saved := false
	var saved_profile: Dictionary = {}
	if started == OK:
		while thread.is_alive():
			await get_tree().process_frame
		var result: Dictionary = thread.wait_to_finish()
		saved = bool(result.get("ok", false))
		saved_profile = result.get("profile", {})
		if saved and not bool(result.get("mirror_saved", false)):
			print("[LOCAL_SAVE] LEGACY_MIRROR_PENDING central_profile_committed=true")
	_async_save_in_progress = false
	if profile_manager != null:
		profile_manager.set("_local_commit_in_progress", false)
		if saved:
			if not saved_profile.is_empty():
				profile_manager.set("current_profile", saved_profile)
			profile_manager.set("profile_dirty", false)
			profile_manager.emit_signal("profile_changed", profile_manager.call("snapshot"))
			profile_manager.call("request_sync")
	return saved

func record_match(player_won: bool, pocketed: int, reward: int = 75, persist: bool = true, history_details: Dictionary = {}) -> int:
	data.balls_pocketed = int(data.balls_pocketed) + pocketed
	var earned := EconomyBalance.earned_coins(player_won, pocketed, reward if player_won else 0)
	earned = _apply_event_coin_multiplier(earned)
	if player_won:
		data.wins = int(data.wins) + 1
	else:
		data.losses = int(data.losses) + 1
	data.coins = int(data.coins) + earned
	_record_profile_transaction("MATCH_REWARD", "", earned, "MATCH", {
		"won":player_won, "matches":1, "balls_pocketed":pocketed,
	})
	record_recent_match(player_won, pocketed, history_details.merged({"coins":earned}, true), false)
	if persist:
		save_now()
	return earned

func record_challenge(success: bool, pocketed: int, reward: int, persist: bool = true, history_details: Dictionary = {}) -> int:
	data.balls_pocketed = int(data.balls_pocketed) + pocketed
	var earned := EconomyBalance.earned_coins(success, pocketed, reward if success else 0)
	earned = _apply_event_coin_multiplier(earned)
	if success:
		data.challenge_wins = int(data.challenge_wins) + 1
	data.coins = int(data.coins) + earned
	_record_profile_transaction("MATCH_REWARD", "", earned, "CHALLENGE", {
		"won":success, "matches":1, "balls_pocketed":pocketed,
	})
	record_recent_match(success, pocketed, history_details.merged({"coins":earned}, true), false)
	if persist:
		save_now()
	return earned

func recent_matches() -> Array[Dictionary]:
	data.recent_matches = RECENT_MATCH_HISTORY.normalize(data.get("recent_matches", []))
	return Array(data.recent_matches).duplicate(true)

func record_recent_match(player_won: bool, pocketed: int, details: Dictionary = {}, persist: bool = true) -> bool:
	var event_id := String(details.get("event_id", "")).strip_edges()
	if event_id.is_empty():
		event_id = "match:%d:%d" % [Time.get_unix_time_from_system(), Time.get_ticks_usec()]
	var entry := {
		"event_id": event_id,
		"timestamp": int(details.get("timestamp", Time.get_unix_time_from_system())),
		"result": "DRAW" if bool(details.get("draw", false)) else ("WIN" if player_won else "LOSS"),
		"mode_id": String(details.get("mode_id", "match")),
		"mode_label": String(details.get("mode_label", "Partida")),
		"opponent": String(details.get("opponent", "")),
		"player_score": int(details.get("player_score", -1)),
		"opponent_score": int(details.get("opponent_score", -1)),
		"pocketed": maxi(0, pocketed),
		"coins": maxi(0, int(details.get("coins", 0))),
		"online": bool(details.get("online", false)),
	}
	data.recent_matches = RECENT_MATCH_HISTORY.append(data.get("recent_matches", []), entry)
	return save_now() if persist else true

func _apply_event_coin_multiplier(amount: int) -> int:
	var event_manager := get_node_or_null("/root/EventManager")
	if event_manager == null or not event_manager.has_method("apply_numeric_modifier"):
		return amount
	return maxi(0, roundi(float(event_manager.call("apply_numeric_modifier", "coin_multiplier", float(amount)))))

func spend_coins(amount: int, persist: bool = true) -> bool:
	if amount < 0 or int(data.coins) < amount:
		return false
	data.coins = int(data.coins) - amount
	_record_profile_transaction("REMOVE_COINS", "", amount, "GAME")
	return save_now() if persist else true

func record_inventory_change(item_id: String, amount: int, added: bool, source: String = "GAME", persist: bool = true) -> bool:
	if item_id.is_empty() or amount <= 0:
		return false
	_record_profile_transaction("ADD_ITEM" if added else "REMOVE_ITEM", item_id, amount, source)
	return save_now() if persist else true

func grant_coins(amount: int, source: String = "game", transaction_id: String = "") -> bool:
	if amount <= 0:
		return false
	if not transaction_id.is_empty() and data.processed_transactions.has(transaction_id):
		return false
	data.coins = int(data.coins) + amount
	_record_profile_transaction("ADD_COINS", "", amount, source.to_upper(), {}, transaction_id)
	if not transaction_id.is_empty():
		data.processed_transactions.append(transaction_id)
		# Keep the local idempotency list bounded. Production receipts still belong on a server.
		if data.processed_transactions.size() > 120:
			data.processed_transactions.pop_front()
	if source == "rewarded_ad":
		data.rewarded_ads_claimed = int(data.rewarded_ads_claimed) + 1
	return save_now()

func has_processed_transaction(transaction_id: String) -> bool:
	return not transaction_id.is_empty() and data.processed_transactions.has(transaction_id)

func has_processed_purchase_token(purchase_token: String) -> bool:
	return not purchase_token.is_empty() and data.processed_purchase_tokens.has(purchase_token)

func grant_google_play_coins(amount: int, purchase_token: String) -> bool:
	if amount <= 0 or purchase_token.is_empty() or has_processed_purchase_token(purchase_token):
		return false
	data.coins = int(data.coins) + amount
	data.processed_purchase_tokens.append(purchase_token)
	var receipt_digest := purchase_token.sha256_text()
	_record_profile_transaction("ADD_COINS", "", amount, "GOOGLE_PLAY", {"receipt_digest":receipt_digest}, "google-play:%s" % receipt_digest)
	return save_now()

func billing_profile_id() -> String:
	var profile_id := String(data.get("billing_profile_id", ""))
	if not profile_id.is_empty():
		return profile_id
	profile_id = Crypto.new().generate_random_bytes(32).hex_encode()
	data.billing_profile_id = profile_id
	save_now()
	return profile_id

func buy_cue(cue_id: String, price: int) -> bool:
	if data.unlocked_cues.has(cue_id):
		return true
	if not spend_coins(price):
		return false
	data.unlocked_cues.append(cue_id)
	_record_profile_transaction("ADD_ITEM", cue_id, 1, "SHOP")
	save_now()
	return true

func select_cue(cue_id: String) -> bool:
	if not data.unlocked_cues.has(cue_id):
		return false
	data.selected_cue = cue_id
	save_now()
	return true

func buy_powerup(powerup_id: String, price: int) -> bool:
	if not data.powerups.has(powerup_id) or not spend_coins(price):
		return false
	data.powerups[powerup_id] = int(data.powerups[powerup_id]) + 1
	_record_profile_transaction("ADD_ITEM", powerup_id, 1, "SHOP")
	return save_now()

func powerup_count(powerup_id: String) -> int:
	return int(data.get("powerups", {}).get(powerup_id, 0))

func consume_powerup(powerup_id: String) -> bool:
	if powerup_count(powerup_id) <= 0:
		return false
	data.powerups[powerup_id] = powerup_count(powerup_id) - 1
	_record_profile_transaction("REMOVE_ITEM", powerup_id, 1, "MATCH")
	return save_now()

func _record_profile_transaction(operation: String, item_id: String, amount: int, source: String, payload: Dictionary = {}, transaction_id: String = "") -> void:
	var profile_manager := get_node_or_null("/root/PlayerProfileManager")
	if profile_manager != null and profile_manager.has_method("record_transaction"):
		profile_manager.call("record_transaction", operation, item_id, amount, source, payload, transaction_id)

func update_setting(key: String, value: Variant) -> void:
	data.settings[key] = value
	save_now()

func story_state() -> Dictionary:
	data.story = STORY_STATE.normalize(data.get("story", {}))
	return data.story

func active_story_slot_index() -> int:
	return clampi(int(data.get("active_story_slot", 0)), 0, STORY_SLOT_COUNT - 1)

func story_slot_summaries() -> Array[Dictionary]:
	var summaries: Array[Dictionary] = []
	var slots := _normalize_story_slots(data.get("story_slots", []))
	for index in range(STORY_SLOT_COUNT):
		var slot: Dictionary = slots[index]
		var slot_story: Dictionary = STORY_STATE.normalize(slot.get("story", {}))
		summaries.append({
			"index": index,
			"occupied": bool(slot.occupied),
			"active": index == active_story_slot_index(),
			"defeated": Array(slot.defeated_npcs).size(),
			"chapter": int(slot_story.chapter),
			"ending": String(slot_story.ending),
			"region_id": String(slot.selected_region),
			"updated_at": int(slot.updated_at),
		})
	return summaries

func load_story_slot(index: int) -> bool:
	if index < 0 or index >= STORY_SLOT_COUNT:
		return false
	_store_active_story_slot()
	var slots := _normalize_story_slots(data.get("story_slots", []))
	var slot: Dictionary = slots[index]
	if not bool(slot.occupied):
		return false
	data.story_slots = slots
	data.active_story_slot = index
	_apply_story_slot_to_data(data, slot)
	return save_now()

func create_story_slot(index: int) -> bool:
	if index < 0 or index >= STORY_SLOT_COUNT:
		return false
	_store_active_story_slot()
	var slots := _normalize_story_slots(data.get("story_slots", []))
	if bool(slots[index].occupied):
		return false
	data.story_slots = slots
	data.active_story_slot = index
	data.defeated_npcs = []
	data.selected_region = "velvet"
	data.story = STORY_STATE.defaults()
	return save_now()

func apply_story_choice(npc_id: String, option: Dictionary) -> bool:
	if npc_id.is_empty() or option.is_empty():
		return false
	var state := story_state()
	if not STORY_STATE.choice_for(state, npc_id).is_empty():
		return false
	STORY_STATE.apply_choice(state, npc_id, option)
	return save_now()

func record_story_victory(npc_data: Dictionary, region_index: int) -> bool:
	var npc_id := String(npc_data.get("id", ""))
	if npc_id.is_empty():
		return false
	if not data.defeated_npcs.has(npc_id):
		data.defeated_npcs.append(npc_id)
	STORY_STATE.record_victory(story_state(), npc_data, region_index)
	return save_now()

func resolve_story_ending() -> Dictionary:
	var state := story_state()
	var ending_id: String = STORY_STATE.resolve_ending(state)
	save_now()
	var definition: Dictionary = STORY_STATE.ending_definition(ending_id).duplicate(true)
	definition["id"] = ending_id
	return definition

func reset_story_campaign() -> bool:
	data.defeated_npcs = []
	data.selected_region = "velvet"
	data.story = STORY_STATE.reset_campaign(story_state())
	return save_now()

func _default_story_slots() -> Array[Dictionary]:
	var slots: Array[Dictionary] = []
	for _index in range(STORY_SLOT_COUNT):
		slots.append(_empty_story_slot())
	return slots

func _empty_story_slot() -> Dictionary:
	return {
		"occupied": false,
		"selected_region": "velvet",
		"defeated_npcs": [],
		"story": STORY_STATE.defaults(),
		"updated_at": 0,
	}

func _normalize_story_slots(value: Variant) -> Array[Dictionary]:
	var result := _default_story_slots()
	if not value is Array:
		return result
	var source: Array = value
	for index in range(mini(source.size(), STORY_SLOT_COUNT)):
		if not source[index] is Dictionary:
			continue
		var candidate: Dictionary = source[index]
		var defeated: Array = Array(candidate.get("defeated_npcs", [])).duplicate()
		var normalized_story := STORY_STATE.normalize(candidate.get("story", {}))
		normalized_story.chapter = maxi(int(normalized_story.chapter), _chapter_for_defeated(defeated))
		result[index] = {
			"occupied": bool(candidate.get("occupied", false)),
			"selected_region": String(candidate.get("selected_region", "velvet")),
			"defeated_npcs": defeated,
			"story": normalized_story,
			"updated_at": maxi(0, int(candidate.get("updated_at", 0))),
		}
	return result

func _story_slot_from_data(source: Dictionary, occupied: bool = true) -> Dictionary:
	var defeated: Array = Array(source.get("defeated_npcs", [])).duplicate()
	var slot_story := STORY_STATE.normalize(source.get("story", {})).duplicate(true)
	slot_story.chapter = maxi(int(slot_story.chapter), _chapter_for_defeated(defeated))
	return {
		"occupied": occupied,
		"selected_region": String(source.get("selected_region", "velvet")),
		"defeated_npcs": defeated,
		"story": slot_story,
		"updated_at": int(Time.get_unix_time_from_system()),
	}

func _store_active_story_slot() -> void:
	if data.is_empty():
		return
	var slots := _normalize_story_slots(data.get("story_slots", []))
	var index := clampi(int(data.get("active_story_slot", 0)), 0, STORY_SLOT_COUNT - 1)
	var stored_slot: Dictionary = slots[index]
	var next_slot := _story_slot_from_data(data, true)
	var stored_payload := stored_slot.duplicate(true)
	var next_payload := next_slot.duplicate(true)
	stored_payload.erase("updated_at")
	next_payload.erase("updated_at")
	if stored_payload == next_payload:
		next_slot.updated_at = int(stored_slot.get("updated_at", 0))
	slots[index] = next_slot
	data.active_story_slot = index
	data.story_slots = slots

func _apply_story_slot_to_data(target: Dictionary, slot: Dictionary) -> void:
	target.selected_region = String(slot.get("selected_region", "velvet"))
	target.defeated_npcs = Array(slot.get("defeated_npcs", [])).duplicate()
	target.story = STORY_STATE.normalize(slot.get("story", {})).duplicate(true)

func _chapter_for_defeated(defeated_npcs: Array) -> int:
	var chapter := 0
	for npc_id_value in defeated_npcs:
		var index := int(String(npc_id_value).trim_prefix("n"))
		if index < 0 or index >= 60:
			continue
		var content_index := index - 30 if index >= 30 else index
		chapter = maxi(chapter, clampi(floori(float(content_index) / 5.0) + 1, 1, 6))
	return chapter

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_now()
	if what == NOTIFICATION_WM_CLOSE_REQUEST and not _quit_requested:
		_quit_requested = true
		_finish_close_request.call_deferred()

func _finish_close_request() -> void:
	while _async_save_in_progress:
		await get_tree().process_frame
	var audio_service: Node = get_node_or_null("/root/AudioService")
	if audio_service != null and audio_service.has_method("shutdown_music_for_quit"):
		await audio_service.call("shutdown_music_for_quit")
	get_tree().quit()
