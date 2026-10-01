class_name RecentMatchHistory
extends RefCounted

const LIMIT := 20
const VALID_RESULTS: Array[String] = ["WIN", "LOSS", "DRAW"]

static func append(history_value: Variant, entry_value: Dictionary) -> Array[Dictionary]:
	var history := normalize(history_value)
	var normalized_entries := normalize([entry_value])
	if normalized_entries.is_empty():
		return history
	var entry: Dictionary = normalized_entries[0]
	var event_id := String(entry.event_id)
	for index in range(history.size() - 1, -1, -1):
		if String(history[index].event_id) == event_id:
			history.remove_at(index)
	history.push_front(entry)
	if history.size() > LIMIT:
		history.resize(LIMIT)
	return history

static func normalize(value: Variant) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var known_ids: Array[String] = []
	if not value is Array:
		return result
	for entry_value: Variant in value:
		if not entry_value is Dictionary:
			continue
		var source: Dictionary = entry_value
		var event_id := String(source.get("event_id", "")).strip_edges().left(96)
		var outcome := String(source.get("result", "")).to_upper()
		if event_id.is_empty() or known_ids.has(event_id) or outcome not in VALID_RESULTS:
			continue
		known_ids.append(event_id)
		result.append({
			"event_id": event_id,
			"timestamp": maxi(0, int(source.get("timestamp", 0))),
			"result": outcome,
			"mode_id": String(source.get("mode_id", "match")).strip_edges().left(48),
			"mode_label": String(source.get("mode_label", "Partida")).strip_edges().left(48),
			"opponent": String(source.get("opponent", "")).strip_edges().left(24),
			"player_score": maxi(-1, int(source.get("player_score", -1))),
			"opponent_score": maxi(-1, int(source.get("opponent_score", -1))),
			"pocketed": maxi(0, int(source.get("pocketed", 0))),
			"coins": maxi(0, int(source.get("coins", 0))),
			"online": bool(source.get("online", false)),
		})
		if result.size() >= LIMIT:
			break
	return result
