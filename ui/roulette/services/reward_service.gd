class_name RewardService
extends RefCounted

signal reward_granted(reward: Dictionary)

var save_data: SaveDataService

func _init(service: SaveDataService) -> void:
	save_data = service

func grant_once(spin_id: String, reward: Dictionary) -> bool:
	if spin_id.is_empty() or reward.is_empty():
		return false
	if spin_id in save_data.state.awarded_spin_ids:
		return false
	var transaction_id := "roulette:%s" % spin_id
	if SaveService.has_processed_transaction(transaction_id):
		_record_awarded(spin_id, reward)
		return true
	var game_reward_applied := false
	match str(reward.type):
		"currency", "jackpot":
			game_reward_applied = SaveService.grant_coins(int(reward.amount), "roulette", transaction_id)
		"cosmetic":
			var item_id := str(reward.get("item_id", ""))
			if item_id.is_empty() or CosmeticData.item(item_id).is_empty():
				return false
			if CosmeticManager.is_owned(item_id):
				game_reward_applied = SaveService.grant_coins(
					EconomyBalance.ROULETTE_DUPLICATE_COSMETIC_COINS,
					"roulette_duplicate_cosmetic",
					transaction_id
				)
				reward["delivery_detail"] = "+%d moedas por item repetido" % EconomyBalance.ROULETTE_DUPLICATE_COSMETIC_COINS
			else:
				game_reward_applied = CosmeticManager.grant(item_id, false)
				if game_reward_applied:
					save_data.state.inventory[item_id] = int(save_data.state.inventory.get(item_id, 0)) + 1
					_record_game_transaction(transaction_id)
			if game_reward_applied:
				reward["delivered_item_id"] = item_id
		"loot_box":
			var content_id := str(reward.get("content_id", ""))
			if not SaveService.data.powerups.has(content_id):
				return false
			SaveService.data.powerups[content_id] = int(SaveService.data.powerups[content_id]) + 1
			save_data.state.inventory[content_id] = int(save_data.state.inventory.get(content_id, 0)) + 1
			reward["delivered_item_id"] = content_id
			_record_game_transaction(transaction_id)
			game_reward_applied = true
		_:
			return false
	if not game_reward_applied:
		return false
	_record_awarded(spin_id, reward)
	return true

func _record_awarded(spin_id: String, reward: Dictionary) -> void:
	save_data.state.awarded_spin_ids.append(spin_id)
	while save_data.state.awarded_spin_ids.size() > RouletteConfig.OPERATION_HISTORY_LIMIT:
		save_data.state.awarded_spin_ids.pop_front()
	save_data.save_state()
	reward_granted.emit(reward)

func _record_game_transaction(transaction_id: String) -> void:
	if not SaveService.data.processed_transactions.has(transaction_id):
		SaveService.data.processed_transactions.append(transaction_id)
		while SaveService.data.processed_transactions.size() > 120:
			SaveService.data.processed_transactions.pop_front()
	SaveService.data.cosmetics = CosmeticManager.state
	SaveService.save_now()
