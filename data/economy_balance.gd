class_name EconomyBalance
extends RefCounted

# Curva de progressão longa: o taco inicial continua plenamente competitivo,
# enquanto cada compra funciona como uma conquista duradoura.
const STARTING_COINS := 100
const STORY_RANK_STEP := 15
const WIN_BALL_BONUS := 4
const LOSS_BALL_BONUS := 2
const REMATCH_REWARD_RATE := 0.25

# Roleta recompensada: com os pesos atuais, a média direta é 88,625 moedas por
# giro (265,875 por anúncio). Isso mantém a roleta útil sem substituir partidas,
# história ou a progressão longa dos equipamentos.
const ROULETTE_COIN_1 := 25
const ROULETTE_COIN_2 := 50
const ROULETTE_COIN_3 := 100
const ROULETTE_COIN_4 := 150
const ROULETTE_COIN_5 := 300
const ROULETTE_COIN_6 := 750
const ROULETTE_JACKPOT := 2500
const ROULETTE_DUPLICATE_COSMETIC_COINS := 250

const DISTRICT_COMPLETION_BONUSES: Array[int] = [300, 450, 650, 900, 1250, 1800]

const QUICK_MATCH_REWARDS := {
	# Partida Rápida é repetível e não deve superar a progressão da história.
	# A dificuldade ainda aumenta bem o prêmio, mas sem permitir farm excessivo.
	&"beginner": 20,
	&"easy": 30,
	&"normal": 45,
	&"hard": 70,
	&"professional": 110,
	&"master": 200,
}

static func cue_price(index: int) -> int:
	if index <= 0:
		return 0
	return 2500 + index * 450 + index * index * 25 + index * index * index * 2

static func rematch_reward(original_reward: int) -> int:
	return maxi(25, roundi(float(original_reward) * REMATCH_REWARD_RATE))

static func quick_match_reward(difficulty: StringName) -> int:
	return int(QUICK_MATCH_REWARDS.get(difficulty, QUICK_MATCH_REWARDS[&"normal"]))

static func district_completion_bonus(region_index: int) -> int:
	return DISTRICT_COMPLETION_BONUSES[clampi(region_index, 0, DISTRICT_COMPLETION_BONUSES.size() - 1)]

static func earned_coins(player_won: bool, pocketed: int, base_reward: int) -> int:
	return (base_reward if player_won else 0) + maxi(0, pocketed) * (WIN_BALL_BONUS if player_won else LOSS_BALL_BONUS)
