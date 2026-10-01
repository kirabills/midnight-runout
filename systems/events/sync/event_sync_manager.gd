class_name EventSyncManager
extends RefCounted
## Journal local para futura sincronização HYBRID/SERVER_AUTHORITATIVE.

const AUTHORITY_LOCAL := &"local"
const AUTHORITY_HYBRID := &"hybrid"
const AUTHORITY_SERVER := &"server_authoritative"

var authority: StringName = AUTHORITY_LOCAL

func append_operation(progress: Dictionary, event_id: String, operation_type: StringName, payload: Dictionary, timestamp: int, requested_id: String = "") -> String:
	var revision := int(progress.get("revision", 0)) + 1
	var operation_id := requested_id if not requested_id.is_empty() else "%s:%s:%d:%d" % [event_id, String(operation_type), timestamp, revision]
	var operations: Array = progress.get("operations", [])
	operations.append({
		"operation_id":operation_id,
		"event_id":event_id,
		"type":String(operation_type),
		"timestamp":timestamp,
		"revision":revision,
		"payload":payload.duplicate(true),
	})
	if operations.size() > EventProgress.OPERATION_LIMIT:
		operations.pop_front()
	progress["operations"] = operations
	progress["revision"] = revision
	progress["last_update"] = timestamp
	return operation_id

func merge_progress(local_progress: Dictionary, remote_progress: Dictionary) -> Dictionary:
	# Política segura para progresso monotônico: maior valor por objetivo/moeda e
	# união de resgates/operações. Um adapter de servidor poderá substituir isso.
	var merged := local_progress.duplicate(true)
	for bucket_name: String in ["challenge_progress", "event_currency", "event_inventory"]:
		var bucket: Dictionary = merged.get(bucket_name, {})
		for key_value: Variant in Dictionary(remote_progress.get(bucket_name, {})):
			var key := String(key_value)
			bucket[key] = maxi(int(bucket.get(key, 0)), int(Dictionary(remote_progress.get(bucket_name, {}))[key_value]))
		merged[bucket_name] = bucket
	var claimed: Array = merged.get("claimed_rewards", [])
	for reward_value: Variant in Array(remote_progress.get("claimed_rewards", [])):
		if not claimed.has(reward_value):
			claimed.append(reward_value)
	merged["claimed_rewards"] = claimed
	merged["revision"] = maxi(int(merged.get("revision", 0)), int(remote_progress.get("revision", 0)))
	merged["last_update"] = maxi(int(merged.get("last_update", 0)), int(remote_progress.get("last_update", 0)))
	return merged
