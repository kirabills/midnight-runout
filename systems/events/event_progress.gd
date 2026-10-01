class_name EventProgress
extends RefCounted
## Normalização serializável do progresso local e do journal de sincronização.

const STATE_VERSION := 1
const OPERATION_LIMIT := 200

static func empty(event_id: String, event_version: int, timestamp: int) -> Dictionary:
	return {
		"schema_version":STATE_VERSION,
		"event_id":event_id,
		"event_version":maxi(1, event_version),
		"challenge_progress":{},
		"challenge_state":{},
		"claimed_rewards":[],
		"event_currency":{},
		"event_inventory":{},
		"last_update":maxi(0, timestamp),
		"revision":0,
		"operations":[],
	}

static func normalize(value: Variant, event_id: String, event_version: int, timestamp: int) -> Dictionary:
	var source: Dictionary = value if value is Dictionary else {}
	var result := empty(event_id, event_version, timestamp)
	result.challenge_progress = _non_negative_dictionary(source.get("challenge_progress", {}))
	result.challenge_state = Dictionary(source.get("challenge_state", {})).duplicate(true) if source.get("challenge_state", {}) is Dictionary else {}
	result.event_currency = _non_negative_dictionary(source.get("event_currency", {}))
	result.event_inventory = _non_negative_dictionary(source.get("event_inventory", {}))
	result.claimed_rewards = _unique_strings(source.get("claimed_rewards", []))
	result.last_update = maxi(0, int(source.get("last_update", timestamp)))
	result.revision = maxi(0, int(source.get("revision", 0)))
	var operations: Array = source.get("operations", []) if source.get("operations", []) is Array else []
	for operation_value: Variant in operations.slice(maxi(0, operations.size() - OPERATION_LIMIT)):
		if operation_value is Dictionary and not String(Dictionary(operation_value).get("operation_id", "")).is_empty():
			result.operations.append(Dictionary(operation_value).duplicate(true))
	return result

static func _non_negative_dictionary(value: Variant) -> Dictionary:
	var result: Dictionary = {}
	if value is not Dictionary:
		return result
	for key_value: Variant in Dictionary(value):
		var key := String(key_value)
		if not key.is_empty():
			result[key] = maxi(0, int(Dictionary(value)[key_value]))
	return result

static func _unique_strings(value: Variant) -> Array[String]:
	var result: Array[String] = []
	if value is not Array:
		return result
	for item_value: Variant in Array(value):
		var item := String(item_value)
		if not item.is_empty() and not result.has(item):
			result.append(item)
	return result
