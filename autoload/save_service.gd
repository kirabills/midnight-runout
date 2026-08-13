extends Node

const SAVE_PATH := "user://midnight_runout_save.json"
const TEMP_PATH := "user://midnight_runout_save.tmp"
const BACKUP_PATH := "user://midnight_runout_save.backup.json"
const LEGACY_SAVE_PATH := "user://neon_break_save.json"
const LEGACY_BACKUP_PATH := "user://neon_break_save.backup.json"
const CURRENT_VERSION := 6

var data: Dictionary = {}

func _ready() -> void:
	data = _load_or_default()
	if not FileAccess.file_exists(SAVE_PATH):
		save_now()
	get_tree().auto_accept_quit = false

func defaults() -> Dictionary:
	return {
		"version": CURRENT_VERSION,
		"credits": EconomyBalance.STARTING_COINS,
		"coins": EconomyBalance.STARTING_COINS,
		"xp": 0,
		"wins": 0,
		"losses": 0,
		"challenge_wins": 0,
		"balls_pocketed": 0,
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
		"processed_transactions": [],
		"processed_purchase_tokens": [],
		"billing_profile_id": "",
		"rewarded_ads_claimed": 0,
		"tournament": {},
		"settings": {
			"language": "pt_BR",
			"control_scheme": "simplified",
			"aim_assist": true,
			"vibration": "reduced",
			"graphics": "medium",
			"ai_quality": "high",
			"match_difficulty": "normal",
			"left_handed": false,
			"sensitivity": 1.0
		}
	}

func _load_or_default() -> Dictionary:
	for path in _save_candidates():
		if not FileAccess.file_exists(path):
			continue
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null:
			continue
		var parsed: Variant = JSON.parse_string(file.get_as_text())
		if parsed is Dictionary and _is_valid(parsed):
			return _migrate(parsed)
	return defaults()

func _save_candidates() -> Array[String]:
	var candidates: Array[String] = [SAVE_PATH, BACKUP_PATH, LEGACY_SAVE_PATH, LEGACY_BACKUP_PATH]
	var current_user_dir := ProjectSettings.globalize_path("user://").trim_suffix("/").trim_suffix("\\")
	var legacy_user_dir := current_user_dir.get_base_dir().path_join("Neon Break")
	if legacy_user_dir != current_user_dir:
		candidates.append(legacy_user_dir.path_join("neon_break_save.json"))
		candidates.append(legacy_user_dir.path_join("neon_break_save.backup.json"))
	return candidates

func _is_valid(candidate: Dictionary) -> bool:
	return candidate.has("version") and candidate.has("settings") and candidate["settings"] is Dictionary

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
	for transaction_value: Variant in merged.processed_transactions:
		var transaction_id := String(transaction_value)
		if transaction_id.begins_with("play:"):
			var legacy_token := transaction_id.trim_prefix("play:")
			if not merged.processed_purchase_tokens.has(legacy_token):
				merged.processed_purchase_tokens.append(legacy_token)
	return merged

func save_now() -> bool:
	data.version = CURRENT_VERSION
	var file := FileAccess.open(TEMP_PATH, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data, "  "))
	file.close()
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.copy_absolute(SAVE_PATH, BACKUP_PATH)
	var result := DirAccess.rename_absolute(TEMP_PATH, SAVE_PATH)
	return result == OK

func record_match(player_won: bool, pocketed: int, reward: int = 75) -> void:
	data.balls_pocketed = int(data.balls_pocketed) + pocketed
	if player_won:
		data.wins = int(data.wins) + 1
		data.xp = int(data.xp) + 100
		data.coins = int(data.coins) + EconomyBalance.earned_coins(true, pocketed, reward)
	else:
		data.losses = int(data.losses) + 1
		data.xp = int(data.xp) + 25
		data.coins = int(data.coins) + EconomyBalance.earned_coins(false, pocketed, 0)
	save_now()

func record_challenge(success: bool, pocketed: int, reward: int) -> void:
	data.balls_pocketed = int(data.balls_pocketed) + pocketed
	data.xp = int(data.xp) + (60 if success else 15)
	if success:
		data.challenge_wins = int(data.challenge_wins) + 1
		data.coins = int(data.coins) + EconomyBalance.earned_coins(true, pocketed, reward)
	else:
		data.coins = int(data.coins) + EconomyBalance.earned_coins(false, pocketed, 0)
	save_now()

func spend_coins(amount: int) -> bool:
	if amount < 0 or int(data.coins) < amount:
		return false
	data.coins = int(data.coins) - amount
	save_now()
	return true

func grant_coins(amount: int, source: String = "game", transaction_id: String = "") -> bool:
	if amount <= 0:
		return false
	if not transaction_id.is_empty() and data.processed_transactions.has(transaction_id):
		return false
	data.coins = int(data.coins) + amount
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
	return save_now()

func powerup_count(powerup_id: String) -> int:
	return int(data.get("powerups", {}).get(powerup_id, 0))

func consume_powerup(powerup_id: String) -> bool:
	if powerup_count(powerup_id) <= 0:
		return false
	data.powerups[powerup_id] = powerup_count(powerup_id) - 1
	return save_now()

func update_setting(key: String, value: Variant) -> void:
	data.settings[key] = value
	save_now()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_now()
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		get_tree().quit()
