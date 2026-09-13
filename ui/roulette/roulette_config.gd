class_name RouletteConfig
extends RefCounted

const SPINS_PER_AD := 3
const DAILY_SPIN_LIMIT := 48
const DAILY_AD_LIMIT := 16
const ALLOW_SPIN_CARRY_OVER := true
const HISTORY_LIMIT := 20
const OPERATION_HISTORY_LIMIT := 128
const MOCK_AD_DURATION_SECONDS := 2.8
const WHEEL_DURATION_SECONDS := 5.2

# Esta e a unica fonte de verdade para premios e probabilidades.
# Os pesos sao relativos e podem ser alterados sem tocar na logica da roleta.
const REWARDS: Array[Dictionary] = [
	{
		"id": "coins_25", "name": "25 moedas", "short_name": "25",
		"type": "currency", "amount": EconomyBalance.ROULETTE_COIN_1, "weight": 36.5,
		"icon": "◉", "rarity": "Comum", "color": Color("#168594")
	},
	{
		"id": "coins_50", "name": "50 moedas", "short_name": "50",
		"type": "currency", "amount": EconomyBalance.ROULETTE_COIN_2, "weight": 28.0,
		"icon": "◉", "rarity": "Comum", "color": Color("#126a77")
	},
	{
		"id": "coins_100", "name": "100 moedas", "short_name": "100",
		"type": "currency", "amount": EconomyBalance.ROULETTE_COIN_3, "weight": 18.0,
		"icon": "◉", "rarity": "Incomum", "color": Color("#277fc0")
	},
	{
		"id": "coins_150", "name": "150 moedas", "short_name": "150",
		"type": "currency", "amount": EconomyBalance.ROULETTE_COIN_4, "weight": 10.0,
		"icon": "◉", "rarity": "Incomum", "color": Color("#3159a7")
	},
	{
		"id": "coins_300", "name": "300 moedas", "short_name": "300",
		"type": "currency", "amount": EconomyBalance.ROULETTE_COIN_5, "weight": 5.0,
		"icon": "◆", "rarity": "Raro", "color": Color("#7550bd")
	},
	{
		"id": "coins_750", "name": "750 moedas", "short_name": "750",
		"type": "currency", "amount": EconomyBalance.ROULETTE_COIN_6, "weight": 2.0,
		"icon": "◆", "rarity": "Muito raro", "color": Color("#a241a5")
	},
	{
		"id": "cosmetic_neon_effect", "name": "Rastro Neon", "short_name": "EFEITO",
		"type": "cosmetic", "amount": 1, "weight": 0.2, "item_id": "shot_neon",
		"icon": "✦", "rarity": "Raro", "color": Color("#cc4f88")
	},
	{
		"id": "special_box", "name": "Caixa especial", "short_name": "CAIXA",
		"type": "loot_box", "amount": 1, "weight": 0.2,
		"contents": ["ball_in_hand", "precision_line", "control_boost"],
		"icon": "▣", "rarity": "Muito raro", "color": Color("#c47836")
	},
	{
		"id": "jackpot", "name": "Jackpot — 2.500 moedas", "short_name": "JACKPOT",
		"type": "jackpot", "amount": EconomyBalance.ROULETTE_JACKPOT, "weight": 0.1,
		"icon": "★", "rarity": "Extremamente raro", "color": Color("#f1c84b")
	}
]

static func reward_by_id(reward_id: String) -> Dictionary:
	for reward in REWARDS:
		if reward.id == reward_id:
			return reward.duplicate(true)
	return {}

static func reward_index(reward_id: String) -> int:
	for index in REWARDS.size():
		if REWARDS[index].id == reward_id:
			return index
	return -1

static func pick_weighted(rng: RandomNumberGenerator) -> Dictionary:
	var total_weight := 0.0
	for reward in REWARDS:
		total_weight += float(reward.weight)
	var roll := rng.randf_range(0.0, total_weight)
	var cursor := 0.0
	for reward in REWARDS:
		cursor += float(reward.weight)
		if roll <= cursor:
			return reward.duplicate(true)
	return REWARDS.back().duplicate(true)
