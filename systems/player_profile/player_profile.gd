class_name PlayerProfile
extends RefCounted

const SAVE_VERSION := 1
const REQUIRED_SECTIONS: Array[String] = [
	"identity", "progression", "economy", "statistics", "gameplay",
	"inventory", "events", "settings", "metadata", "game_state",
]
const GAME_STATE_SHAPE := {
	"selected_cue":"", "selected_region":"", "preferred_game_mode":"",
	"unlocked_cues":[""], "defeated_npcs":[""],
	"processed_transactions":[""], "processed_purchase_tokens":[""],
	"progression":{"level":1, "current_xp":0, "total_xp":0, "prestige":0, "win_streak":0},
	"player_profile":{"name":"", "avatar":0},
	"cosmetics":{"owned":[""], "equipped":{}},
	"events":{"progress":{}},
	"powerups":{"ball_in_hand":0, "precision_line":0, "control_boost":0},
	"settings":{
		"music_enabled":true, "music_volume":0.0, "effects_enabled":true,
		"effects_volume":0.0, "ui_volume":0.0, "sensitivity":1.0, "text_scale":1.0,
		"graphics":"", "language":"", "control_scheme":"", "vibration":"",
		"ai_quality":"", "match_difficulty":"", "aim_assist":true, "left_handed":false,
		"notifications_enabled":true, "cloud_settings_enabled":false,
		"high_contrast":false, "rack_preparation_animation":true,
	},
}

static func create_default(installation_id: String, platform_name: String, game_state: Dictionary = {}) -> Dictionary:
	var timestamp := int(Time.get_unix_time_from_system())
	var profile := {
		"identity": {
			"player_id": installation_id,
			"eos_product_user_id": "",
			"login_provider": "GUEST",
			"display_name": "Jogador",
			"created_at": timestamp,
			"last_login": 0,
		},
		"progression": {"level":1, "xp":0, "total_xp":0, "prestige":0},
		"economy": {"coins":0, "premium_currency":0},
		"statistics": {
			"matches_played":0, "matches_won":0, "matches_lost":0,
			"win_streak":0, "best_win_streak":0, "balls_pocketed":0,
			"fouls":0, "perfect_matches":0, "total_play_time":0,
		},
		"gameplay": {
			"preferred_game_mode":"eight_ball", "selected_cue":"aurora",
			"selected_table":"table_classic", "selected_avatar":"0",
		},
		"inventory": {
			"cues":{}, "cue_parts":{}, "table_skins":{}, "avatars":{},
			"cosmetic_items":{}, "crafting_materials":{}, "boxes":{},
		},
		"events": {
			"active_events":[], "event_progress":{}, "claimed_rewards":[],
			"completed_events":[],
		},
		"settings": {
			"audio":{}, "graphics":{}, "controls":{}, "gameplay_preferences":{},
		},
		"metadata": {
			"save_version":SAVE_VERSION, "revision":0, "last_modified":timestamp,
			"last_sync":0, "device_id":installation_id,
			"installation_id":installation_id, "platform":platform_name,
			"last_common_revision":-1, "applied_transaction_ids":[],
		},
		"game_state": game_state.duplicate(true),
	}
	var result := refresh_from_game_state(profile, game_state, false)
	if _has_meaningful_progress(game_state):
		result.metadata.revision = 1
	return result

static func normalize(value: Variant, installation_id: String, platform_name: String, fallback_game_state: Dictionary = {}) -> Dictionary:
	if not value is Dictionary:
		return create_default(installation_id, platform_name, fallback_game_state)
	var source: Dictionary = value
	var result := create_default(installation_id, platform_name, fallback_game_state)
	for section_name: String in REQUIRED_SECTIONS:
		var section_value: Variant = source.get(section_name)
		if section_value is Dictionary:
			_merge_dictionary(result[section_name], section_value)
	result.metadata.save_version = SAVE_VERSION
	result.metadata.revision = maxi(0, int(result.metadata.get("revision", 0)))
	result.metadata.last_modified = maxi(0, int(result.metadata.get("last_modified", 0)))
	result.metadata.last_sync = maxi(0, int(result.metadata.get("last_sync", 0)))
	result.metadata.last_common_revision = int(result.metadata.get("last_common_revision", -1))
	result.metadata.device_id = String(result.metadata.get("device_id", installation_id))
	result.metadata.installation_id = String(result.metadata.get("installation_id", result.metadata.device_id))
	result.metadata.platform = _valid_platform(String(result.metadata.get("platform", platform_name)), platform_name)
	# Pending operations may outnumber the confirmed history window during long
	# offline sessions. Never discard their deduplication IDs while loading.
	result.metadata.applied_transaction_ids = _unique_strings(result.metadata.get("applied_transaction_ids", []), 0)
	result.identity.player_id = String(result.identity.get("player_id", installation_id))
	result.identity.eos_product_user_id = String(result.identity.get("eos_product_user_id", ""))
	var provider := String(result.identity.get("login_provider", "GUEST")).to_upper()
	result.identity.login_provider = provider if provider in ["GUEST", "EPIC", "GOOGLE"] else "GUEST"
	result.identity.display_name = _display_name(String(result.identity.get("display_name", "Jogador")))
	return refresh_from_game_state(result, Dictionary(result.game_state), false)

static func refresh_from_game_state(profile: Dictionary, game_state: Dictionary, increment_revision: bool = true) -> Dictionary:
	var result := profile.duplicate(true)
	result["game_state"] = game_state.duplicate(true)
	var legacy_profile: Dictionary = game_state.get("player_profile", {}) if game_state.get("player_profile") is Dictionary else {}
	result.identity.display_name = _display_name(String(legacy_profile.get("name", result.identity.get("display_name", "Jogador"))))
	var progression_state: Dictionary = game_state.get("progression", {}) if game_state.get("progression") is Dictionary else {}
	result.progression.level = maxi(1, int(progression_state.get("level", result.progression.get("level", 1))))
	result.progression.xp = maxi(0, int(progression_state.get("current_xp", result.progression.get("xp", 0))))
	result.progression.total_xp = maxi(0, int(progression_state.get("total_xp", game_state.get("xp", result.progression.get("total_xp", 0)))))
	result.progression.prestige = maxi(0, int(progression_state.get("prestige", result.progression.get("prestige", 0))))
	result.economy.coins = maxi(0, int(game_state.get("coins", result.economy.get("coins", 0))))
	result.economy.premium_currency = maxi(0, int(game_state.get("premium_currency", result.economy.get("premium_currency", 0))))
	var wins := maxi(0, int(game_state.get("wins", result.statistics.get("matches_won", 0))))
	var losses := maxi(0, int(game_state.get("losses", result.statistics.get("matches_lost", 0))))
	result.statistics.matches_won = wins
	result.statistics.matches_lost = losses
	result.statistics.matches_played = maxi(wins + losses, int(result.statistics.get("matches_played", 0)))
	result.statistics.balls_pocketed = maxi(0, int(game_state.get("balls_pocketed", result.statistics.get("balls_pocketed", 0))))
	result.statistics.win_streak = maxi(0, int(progression_state.get("win_streak", result.statistics.get("win_streak", 0))))
	result.statistics.best_win_streak = maxi(int(result.statistics.get("best_win_streak", 0)), int(result.statistics.win_streak))
	result.gameplay.selected_cue = String(game_state.get("selected_cue", result.gameplay.get("selected_cue", "aurora")))
	result.gameplay.selected_avatar = str(clampi(int(legacy_profile.get("avatar", result.gameplay.get("selected_avatar", 0))), 0, 999))
	result.inventory.cues = _ids_to_inventory(game_state.get("unlocked_cues", []))
	result.inventory.cosmetic_items = _cosmetics_to_inventory(game_state.get("cosmetics", {}))
	var event_root: Dictionary = game_state.get("events", {}) if game_state.get("events") is Dictionary else {}
	result.events.event_progress = Dictionary(event_root.get("progress", {})).duplicate(true) if event_root.get("progress") is Dictionary else {}
	var legacy_settings: Dictionary = game_state.get("settings", {}) if game_state.get("settings") is Dictionary else {}
	result.settings.audio = {
		"music_enabled":bool(legacy_settings.get("music_enabled", true)),
		"music_volume":float(legacy_settings.get("music_volume", 0.35)),
		"effects_enabled":bool(legacy_settings.get("effects_enabled", true)),
		"effects_volume":float(legacy_settings.get("effects_volume", 0.8)),
		"ui_volume":float(legacy_settings.get("ui_volume", 0.75)),
	}
	result.settings.graphics = {
		"quality":String(legacy_settings.get("graphics", "auto")),
		"text_scale":float(legacy_settings.get("text_scale", 1.0)),
		"high_contrast":bool(legacy_settings.get("high_contrast", false)),
		"rack_preparation_animation":bool(legacy_settings.get("rack_preparation_animation", true)),
	}
	result.settings.controls = {
		"scheme":String(legacy_settings.get("control_scheme", "simplified")),
		"aim_assist":bool(legacy_settings.get("aim_assist", true)),
		"vibration":String(legacy_settings.get("vibration", "reduced")),
		"left_handed":bool(legacy_settings.get("left_handed", false)),
		"sensitivity":float(legacy_settings.get("sensitivity", 1.0)),
	}
	result.settings.gameplay_preferences = {
		"language":String(legacy_settings.get("language", "pt_BR")),
		"match_difficulty":String(legacy_settings.get("match_difficulty", "normal")),
		"ai_quality":String(legacy_settings.get("ai_quality", "high")),
		"notifications_enabled":bool(legacy_settings.get("notifications_enabled", true)),
		"cloud_settings_enabled":bool(legacy_settings.get("cloud_settings_enabled", false)),
	}
	if increment_revision:
		result.metadata.revision = int(result.metadata.get("revision", 0)) + 1
		result.metadata.last_modified = int(Time.get_unix_time_from_system())
		result.metadata.device_id = String(result.metadata.get("installation_id", ""))
		result.metadata.platform = current_platform()
	return result

static func validate(profile: Variant) -> Dictionary:
	if not profile is Dictionary:
		return {"ok":false, "error":"profile_not_dictionary"}
	for section_name: String in REQUIRED_SECTIONS:
		if not profile.get(section_name) is Dictionary:
			return {"ok":false, "error":"missing_or_invalid_%s" % section_name}
	var metadata: Dictionary = profile.metadata
	if not _valid_integer(metadata.get("save_version"), 1) or int(metadata.save_version) > SAVE_VERSION or not _valid_integer(metadata.get("revision"), 0):
		return {"ok":false, "error":"invalid_metadata"}
	if not metadata.get("installation_id") is String or String(metadata.installation_id).is_empty():
		return {"ok":false, "error":"missing_installation_id"}
	if String(metadata.get("platform", "")) not in ["WINDOWS", "ANDROID"]:
		return {"ok":false, "error":"invalid_platform"}
	if not metadata.get("applied_transaction_ids", []) is Array:
		return {"ok":false, "error":"invalid_transaction_history"}
	for entry: Variant in metadata.get("applied_transaction_ids", []):
		if not entry is String:
			return {"ok":false, "error":"invalid_transaction_id"}
	if not metadata.get("isolated_transaction_ids", []) is Array:
		return {"ok":false, "error":"invalid_isolated_transaction_history"}
	for entry: Variant in metadata.get("isolated_transaction_ids", []):
		if not entry is String:
			return {"ok":false, "error":"invalid_isolated_transaction_id"}
	for field: String in ["player_id", "eos_product_user_id", "display_name", "login_provider"]:
		if profile.identity.has(field) and not profile.identity[field] is String:
			return {"ok":false, "error":"invalid_identity_%s" % field}
	for section_name: String in ["economy", "progression", "statistics"]:
		for field: Variant in profile[section_name]:
			if not _valid_integer(profile[section_name][field], 0):
				return {"ok":false, "error":"invalid_%s_%s" % [section_name, field]}
	for field: String in ["coins", "premium_currency"]:
		if not profile.economy.has(field):
			return {"ok":false, "error":"missing_economy_%s" % field}
	for field: String in ["level", "xp", "total_xp", "prestige"]:
		if not profile.progression.has(field):
			return {"ok":false, "error":"missing_progression_%s" % field}
	for field: String in ["preferred_game_mode", "selected_cue", "selected_table", "selected_avatar"]:
		if not profile.gameplay.get(field) is String:
			return {"ok":false, "error":"invalid_gameplay_%s" % field}
	for section_name: String in ["settings", "inventory"]:
		for field: Variant in profile[section_name]:
			if not profile[section_name][field] is Dictionary:
				return {"ok":false, "error":"invalid_%s_%s" % [section_name, field]}
	var game_state: Dictionary = profile.game_state
	if not matches_shape(game_state, GAME_STATE_SHAPE):
		return {"ok":false, "error":"invalid_game_state_nested_shape"}
	for field: String in ["settings", "story", "powerups", "progression", "missions", "player_profile", "cosmetics", "career", "tournament", "challenge_mode", "season_pass", "events"]:
		if game_state.has(field) and not game_state[field] is Dictionary:
			return {"ok":false, "error":"invalid_game_state_%s" % field}
	for field: String in ["unlocked_cues", "defeated_npcs", "story_slots", "processed_transactions", "processed_purchase_tokens", "recent_matches"]:
		if game_state.has(field) and not game_state[field] is Array:
			return {"ok":false, "error":"invalid_game_state_%s" % field}
	for field: String in ["coins", "credits", "xp", "wins", "losses", "balls_pocketed", "challenge_wins", "version"]:
		if game_state.has(field) and not _valid_integer(game_state[field], 0):
			return {"ok":false, "error":"invalid_game_state_%s" % field}
	return {"ok":true, "error":""}

## Only fields already present are checked, so earlier saves can still migrate.
static func matches_shape(value: Dictionary, template: Dictionary) -> bool:
	for field: Variant in template:
		if not value.has(field):
			continue
		var expected: Variant = template[field]
		var actual: Variant = value[field]
		if expected is Dictionary:
			if not actual is Dictionary or not matches_shape(actual, expected):
				return false
		elif expected is Array:
			if not actual is Array:
				return false
			if not expected.is_empty():
				for entry: Variant in actual:
					if typeof(entry) != typeof(expected[0]):
						return false
		elif expected is int:
			if not _valid_integer(actual, -9007199254740991):
				return false
		elif expected is float:
			if not (actual is int or actual is float) or not is_finite(float(actual)):
				return false
		elif typeof(actual) != typeof(expected):
			return false
	return true

static func _valid_integer(value: Variant, minimum: int) -> bool:
	if not (value is int or value is float):
		return false
	var number := float(value)
	return is_finite(number) and number >= minimum and number <= 9007199254740991.0 and number == floor(number)

static func bind_eos_identity(profile: Dictionary, product_user_id: String, display_name: String = "", provider: String = "GUEST") -> Dictionary:
	var result := profile.duplicate(true)
	if product_user_id.is_empty():
		return result
	result.identity.eos_product_user_id = product_user_id
	result.identity.player_id = product_user_id
	var normalized_provider := provider.to_upper()
	result.identity.login_provider = normalized_provider if normalized_provider in ["GUEST", "EPIC", "GOOGLE"] else "GUEST"
	if not display_name.strip_edges().is_empty():
		result.identity.display_name = _display_name(display_name)
	result.identity.last_login = int(Time.get_unix_time_from_system())
	return result

static func current_platform() -> String:
	return "ANDROID" if OS.has_feature("android") else "WINDOWS"

static func semantically_equal(left: Variant, right: Variant) -> bool:
	return normalized_value(left) == normalized_value(right)

static func game_states_equal(left: Dictionary, right: Dictionary) -> bool:
	# A changed scalar proves inequality without walking every league fixture.
	# int/float values still compare numerically; the full compatibility path
	# below remains responsible for unchanged saves and old JSON representations.
	for key: String in ["coins", "premium_currency", "xp", "wins", "losses", "balls_pocketed"]:
		if left.get(key) != right.get(key):
			return false
	var left_career: Dictionary = left.get("career", {}) if left.get("career") is Dictionary else {}
	var right_career: Dictionary = right.get("career", {}) if right.get("career") is Dictionary else {}
	for key: String in ["number", "current_round", "phase", "finished"]:
		if Dictionary(left_career.get("season", {})).get(key) != Dictionary(right_career.get("season", {})).get(key):
			return false
	for key: String in ["match_id", "frame_index", "player_frames", "opponent_frames"]:
		if Dictionary(left_career.get("pending_match", {})).get(key) != Dictionary(right_career.get("pending_match", {})).get(key):
			return false
	var normalized_left := left.duplicate(true)
	var normalized_right := right.duplicate(true)
	# MissionManager advances this anti-clock-rollback marker during startup.
	# It is local bookkeeping, not gameplay progress that warrants a new cloud revision.
	var left_missions: Variant = normalized_left.get("missions")
	if left_missions is Dictionary:
		left_missions.erase("last_time")
	var right_missions: Variant = normalized_right.get("missions")
	if right_missions is Dictionary:
		right_missions.erase("last_time")
	return semantically_equal(normalized_left, normalized_right)

static func normalized_value(value: Variant) -> Variant:
	if value is Dictionary:
		var normalized_dictionary: Dictionary = {}
		for key: Variant in value:
			normalized_dictionary[key] = normalized_value(value[key])
		return normalized_dictionary
	if value is Array:
		var normalized_array: Array = []
		normalized_array.resize(value.size())
		for index: int in range(value.size()):
			normalized_array[index] = normalized_value(value[index])
		return normalized_array
	if value is float:
		var numeric_value := float(value)
		if numeric_value == floor(numeric_value):
			return int(numeric_value)
	return value

static func _merge_dictionary(target: Dictionary, source: Dictionary) -> void:
	for key: Variant in source:
		if target.get(key) is Dictionary and source[key] is Dictionary:
			_merge_dictionary(target[key], source[key])
		else:
			target[key] = source[key]

static func _valid_platform(value: String, fallback: String) -> String:
	return value if value in ["WINDOWS", "ANDROID"] else fallback

static func _display_name(value: String) -> String:
	var clean := value.replace("\n", " ").replace("\r", " ").replace("\t", " ").strip_edges()
	while clean.contains("  "):
		clean = clean.replace("  ", " ")
	return "Jogador" if clean.is_empty() else clean.left(18)

static func _unique_strings(value: Variant, limit: int) -> Array[String]:
	var result: Array[String] = []
	var seen: Dictionary = {}
	if value is Array:
		for entry: Variant in value:
			var text_value := String(entry)
			if not text_value.is_empty() and not seen.has(text_value):
				result.append(text_value)
				seen[text_value] = true
	if limit > 0 and result.size() > limit:
		result = result.slice(result.size() - limit)
	return result

static func retain_transaction_ids(applied: Array, pending: Array[String]) -> Array[String]:
	var pending_set: Dictionary = {}
	for transaction_id: String in pending:
		pending_set[transaction_id] = true
	var pending_applied: Array[String] = []
	var confirmed: Array[String] = []
	for transaction_id: String in _unique_strings(applied, 0):
		if pending_set.has(transaction_id):
			pending_applied.append(transaction_id)
		else:
			confirmed.append(transaction_id)
	confirmed = confirmed.slice(maxi(0, confirmed.size() - 512))
	pending_applied.append_array(confirmed)
	return pending_applied

static func _ids_to_inventory(value: Variant) -> Dictionary:
	var result := {}
	if value is Array:
		for entry: Variant in value:
			var item_id := String(entry)
			if not item_id.is_empty():
				result[item_id] = {"quantity":1, "state":"owned"}
	return result

static func _cosmetics_to_inventory(value: Variant) -> Dictionary:
	if not value is Dictionary:
		return {}
	return _ids_to_inventory(Dictionary(value).get("owned", []))

static func _has_meaningful_progress(game_state: Dictionary) -> bool:
	if game_state.is_empty():
		return false
	var progression_state: Dictionary = game_state.get("progression", {}) if game_state.get("progression") is Dictionary else {}
	return int(game_state.get("wins", 0)) > 0 \
		or int(game_state.get("losses", 0)) > 0 \
		or int(game_state.get("balls_pocketed", 0)) > 0 \
		or int(progression_state.get("total_xp", game_state.get("xp", 0))) > 0 \
		or not Array(game_state.get("defeated_npcs", [])).is_empty() \
		or not Array(game_state.get("processed_transactions", [])).is_empty() \
		or Array(game_state.get("unlocked_cues", [])).size() > 1 \
		or String(game_state.get("selected_cue", "aurora")) != "aurora" \
		or not Dictionary(game_state.get("career", {})).is_empty() \
		or not Dictionary(game_state.get("tournament", {})).is_empty()
