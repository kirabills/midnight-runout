class_name ProfileTransactionQueue
extends RefCounted

const ALLOWED_OPERATIONS: Array[String] = [
	"ADD_COINS", "REMOVE_COINS", "ADD_ITEM", "REMOVE_ITEM", "CRAFT_ITEM",
	"OPEN_BOX", "CLAIM_REWARD", "EVENT_REWARD", "MATCH_REWARD",
]

var _local_save: LocalProfileSaveService
var _operations: Array[Dictionary] = []

func _init(local_save: LocalProfileSaveService) -> void:
	_local_save = local_save
	_load()

func enqueue(operation: String, item_id: String, amount: int, source: String, player_id: String, device_id: String, payload: Dictionary = {}, requested_transaction_id: String = "") -> Dictionary:
	if operation not in ALLOWED_OPERATIONS or amount < 0:
		return {}
	var transaction_id := requested_transaction_id if not requested_transaction_id.is_empty() else _uuid_v4()
	if contains(transaction_id):
		return {}
	var transaction := {
		"transaction_id":transaction_id,
		"player_id":player_id,
		"operation":operation,
		"item_id":item_id,
		"amount":amount,
		"source":source,
		"created_at":int(Time.get_unix_time_from_system()),
		"device_id":device_id,
		"status":"PENDING",
		"payload":payload.duplicate(true),
	}
	_operations.append(transaction)
	if not _persist():
		_operations.pop_back()
		return {}
	return transaction.duplicate(true)

func pending() -> Array[Dictionary]:
	return _operations.duplicate(true)

func contains(transaction_id: String) -> bool:
	for operation_data: Dictionary in _operations:
		if String(operation_data.get("transaction_id", "")) == transaction_id:
			return true
	return false

func confirm(transaction_ids: Array[String]) -> bool:
	if transaction_ids.is_empty():
		return true
	var remaining: Array[Dictionary] = []
	for operation_data: Dictionary in _operations:
		if not transaction_ids.has(String(operation_data.get("transaction_id", ""))):
			remaining.append(operation_data)
	var previous := _operations
	_operations = remaining
	if _persist():
		return true
	_operations = previous
	return false

func replay_pending(profile: Dictionary) -> Dictionary:
	var result := profile.duplicate(true)
	var applied_ids: Array = result.metadata.get("applied_transaction_ids", [])
	var replayed: Array[String] = []
	var blocked: Array[String] = []
	for operation_data: Dictionary in _operations:
		var transaction_id := String(operation_data.get("transaction_id", ""))
		if applied_ids.has(transaction_id):
			continue
		if not _apply_transaction(result, operation_data):
			blocked.append(transaction_id)
			continue
		applied_ids.append(transaction_id)
		replayed.append(transaction_id)
	result.metadata.applied_transaction_ids = applied_ids.slice(maxi(0, applied_ids.size() - 512))
	if not replayed.is_empty():
		result.metadata.revision = int(result.metadata.get("revision", 0)) + 1
		result.metadata.last_modified = int(Time.get_unix_time_from_system())
	return {"profile":result, "replayed":replayed, "blocked":blocked}

func _apply_transaction(profile: Dictionary, transaction: Dictionary) -> bool:
	var operation := String(transaction.get("operation", ""))
	var item_id := String(transaction.get("item_id", ""))
	var amount := maxi(0, int(transaction.get("amount", 0)))
	var payload: Dictionary = transaction.get("payload", {}) if transaction.get("payload") is Dictionary else {}
	var game_state: Dictionary = profile.game_state
	match operation:
		"ADD_COINS", "MATCH_REWARD":
			profile.economy.coins = int(profile.economy.get("coins", 0)) + amount
			game_state["coins"] = int(game_state.get("coins", 0)) + amount
			if operation == "MATCH_REWARD":
				var matches := maxi(0, int(payload.get("matches", 0)))
				var won := bool(payload.get("won", false))
				var pocketed := maxi(0, int(payload.get("balls_pocketed", 0)))
				profile.statistics.matches_played = int(profile.statistics.get("matches_played", 0)) + matches
				profile.statistics.matches_won = int(profile.statistics.get("matches_won", 0)) + (matches if won else 0)
				profile.statistics.matches_lost = int(profile.statistics.get("matches_lost", 0)) + (0 if won else matches)
				profile.statistics.balls_pocketed = int(profile.statistics.get("balls_pocketed", 0)) + pocketed
				game_state["wins"] = int(game_state.get("wins", 0)) + (matches if won else 0)
				game_state["losses"] = int(game_state.get("losses", 0)) + (0 if won else matches)
				game_state["balls_pocketed"] = int(game_state.get("balls_pocketed", 0)) + pocketed
		"REMOVE_COINS":
			if int(profile.economy.get("coins", 0)) < amount:
				return false
			profile.economy.coins = int(profile.economy.coins) - amount
			game_state["coins"] = maxi(0, int(game_state.get("coins", 0)) - amount)
		"ADD_ITEM", "REMOVE_ITEM":
			if item_id.is_empty():
				return false
			var direction := 1 if operation == "ADD_ITEM" else -1
			var powerups: Dictionary = game_state.get("powerups", {}) if game_state.get("powerups") is Dictionary else {}
			if powerups.has(item_id):
				var next_powerup_count := int(powerups.get(item_id, 0)) + direction * amount
				if next_powerup_count < 0:
					return false
				powerups[item_id] = next_powerup_count
				game_state["powerups"] = powerups
			else:
				var inventory: Dictionary = profile.inventory.cosmetic_items
				var entry: Dictionary = inventory.get(item_id, {"quantity":0, "state":"owned"})
				var next_quantity := int(entry.get("quantity", 0)) + direction * amount
				if next_quantity < 0:
					return false
				if next_quantity == 0:
					inventory.erase(item_id)
				else:
					entry.quantity = next_quantity
					inventory[item_id] = entry
				profile.inventory.cosmetic_items = inventory
		_:
			return false
	profile["game_state"] = game_state
	return true

func _load() -> void:
	_operations.clear()
	var parsed: Variant = null
	for path_value: String in [_local_save.pending_operations_path, _local_save.pending_operations_path + ".backup"]:
		if not FileAccess.file_exists(path_value):
			continue
		var file := FileAccess.open(path_value, FileAccess.READ)
		if file == null:
			continue
		var parser := JSON.new()
		if parser.parse(file.get_as_text()) == OK and parser.data is Dictionary:
			parsed = parser.data
			break
	if not parsed is Dictionary or not parsed.get("operations") is Array:
		return
	var known_ids: Array[String] = []
	for entry: Variant in parsed.operations:
		if not entry is Dictionary:
			continue
		var operation_data: Dictionary = entry
		var transaction_id := String(operation_data.get("transaction_id", ""))
		if transaction_id.is_empty() or known_ids.has(transaction_id):
			continue
		if String(operation_data.get("operation", "")) not in ALLOWED_OPERATIONS:
			continue
		known_ids.append(transaction_id)
		_operations.append(operation_data.duplicate(true))

func _persist() -> bool:
	if not _local_save.ensure_directory():
		return false
	var temporary_path := _local_save.pending_operations_path + ".tmp"
	var backup_path := _local_save.pending_operations_path + ".backup"
	var file := FileAccess.open(temporary_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify({"version":1, "operations":_operations}, "  "))
	file.flush()
	file.close()
	var verify_file := FileAccess.open(temporary_path, FileAccess.READ)
	if verify_file == null:
		return false
	var parser := JSON.new()
	var verify_text := verify_file.get_as_text()
	verify_file.close()
	if parser.parse(verify_text) != OK or not parser.data is Dictionary:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temporary_path))
		return false
	if FileAccess.file_exists(_local_save.pending_operations_path):
		if DirAccess.copy_absolute(ProjectSettings.globalize_path(_local_save.pending_operations_path), ProjectSettings.globalize_path(backup_path)) != OK:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(temporary_path))
			return false
		if DirAccess.remove_absolute(ProjectSettings.globalize_path(_local_save.pending_operations_path)) != OK:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(temporary_path))
			return false
	var rename_error := DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary_path), ProjectSettings.globalize_path(_local_save.pending_operations_path))
	if rename_error == OK:
		return true
	if FileAccess.file_exists(backup_path):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(backup_path), ProjectSettings.globalize_path(_local_save.pending_operations_path))
	return false

func _uuid_v4() -> String:
	var bytes := Crypto.new().generate_random_bytes(16)
	bytes[6] = (bytes[6] & 0x0F) | 0x40
	bytes[8] = (bytes[8] & 0x3F) | 0x80
	var value := bytes.hex_encode()
	return "%s-%s-%s-%s-%s" % [value.substr(0, 8), value.substr(8, 4), value.substr(12, 4), value.substr(16, 4), value.substr(20, 12)]
