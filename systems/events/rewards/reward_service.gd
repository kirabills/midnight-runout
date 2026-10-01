class_name EventRewardService
extends "res://systems/events/providers/event_reward_provider.gd"
## Entrega recompensas pelos serviços existentes, com IDs transacionais estáveis.

func grant(reward: EventReward, event_id: String, progress: Dictionary, operation_id: String) -> Dictionary:
	return _grant_definition(reward.to_dictionary(), event_id, progress, operation_id)

func _grant_definition(definition: Dictionary, event_id: String, progress: Dictionary, operation_id: String) -> Dictionary:
	var reward_type := StringName(String(definition.get("reward_type", "")).to_snake_case())
	var amount := maxi(0, int(definition.get("amount", 0)))
	var item_id := String(definition.get("item_id", ""))
	match reward_type:
		&"coins":
			if SaveService.has_processed_transaction(operation_id):
				return {"ok":true, "already_applied":true}
			return {"ok":SaveService.grant_coins(amount, "event", operation_id), "coins":amount}
		&"xp":
			if Array(ProgressionManager.state.get("processed_events", [])).has(operation_id):
				return {"ok":true, "already_applied":true}
			var xp_result := ProgressionManager.award_bonus_xp("Evento", amount, operation_id, false)
			return {"ok":bool(xp_result.get("ok", false)), "xp":int(xp_result.get("xp_awarded", 0))}
		&"box":
			var boxes: Dictionary = progress.get("event_inventory", {})
			var box_id := item_id if not item_id.is_empty() else "standard_box"
			boxes[box_id] = int(boxes.get(box_id, 0)) + maxi(1, amount)
			progress["event_inventory"] = boxes
			return {"ok":true, "item_id":box_id, "amount":maxi(1, amount)}
		&"cue":
			if item_id.is_empty() or not _cue_exists(item_id):
				return {"ok":false, "reason":"invalid_cue"}
			var unlocked: Array = SaveService.data.get("unlocked_cues", [])
			if not unlocked.has(item_id):
				unlocked.append(item_id)
				SaveService.data["unlocked_cues"] = unlocked
			return {"ok":true, "item_id":item_id}
		&"cosmetic", &"table_skin":
			return {"ok":CosmeticManager.grant(item_id, false), "item_id":item_id}
		&"event_currency":
			var currency: Dictionary = progress.get("event_currency", {})
			var currency_id := item_id if not item_id.is_empty() else String(Dictionary(definition.get("metadata", {})).get("currency_id", "event_currency"))
			currency[currency_id] = int(currency.get(currency_id, 0)) + amount
			progress["event_currency"] = currency
			return {"ok":true, "currency_id":currency_id, "amount":int(currency[currency_id])}
		&"bundle":
			var delivered: Array[Dictionary] = []
			var items: Array = definition.get("items", []) if definition.get("items", []) is Array else []
			for index: int in range(items.size()):
				if items[index] is not Dictionary:
					return {"ok":false, "reason":"invalid_bundle_item", "delivered":delivered}
				var child := _grant_definition(Dictionary(items[index]), event_id, progress, "%s:%d" % [operation_id, index])
				if not bool(child.get("ok", false)):
					return {"ok":false, "reason":"bundle_item_failed", "delivered":delivered}
				delivered.append(child)
			return {"ok":true, "delivered":delivered}
		_:
			return {"ok":false, "reason":"unsupported_reward_type"}

func _cue_exists(item_id: String) -> bool:
	for cue_data: Dictionary in GameContent.cues():
		if String(cue_data.get("id", "")) == item_id:
			return true
	return false
