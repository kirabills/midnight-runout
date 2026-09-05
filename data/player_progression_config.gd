class_name PlayerProgressionConfig
extends RefCounted

const STATE_VERSION := 1
const MAX_LEVEL := 100
const BASE_XP := 100
const LINEAR_GROWTH := 22.0
const CURVE_GROWTH := 8.0
const CURVE_POWER := 1.35
const HISTORY_LIMIT := 20
const PROCESSED_EVENT_LIMIT := 160
const MAX_XP_PER_EVENT := 2500
const DEFAULT_LOSS_XP_CAP := 12
const STREAK_BONUS := 10
const MAX_STREAK_BONUS_STEPS := 5
const MAX_TRACKED_XP := 9_000_000_000_000_000_000

const ACTIVITY_XP := {
	"quick_match":{"label":"Partida rápida", "complete":35, "win":65, "loss":20, "per_ball":3, "ball_cap":8, "loss_cap":10},
	"story_match":{"label":"Modo História", "complete":45, "win":75, "loss":20, "per_ball":3, "ball_cap":8, "loss_cap":12},
	"league_match":{"label":"Partida de Liga", "complete":60, "win":90, "loss":30, "per_ball":4, "ball_cap":8, "loss_cap":15},
	"tournament_match":{"label":"Partida de Torneio", "complete":70, "win":80, "loss":25, "per_ball":4, "ball_cap":8, "loss_cap":15},
	"nine_ball":{"label":"Bola 9", "complete":40, "win":70, "loss":20, "per_ball":4, "ball_cap":9, "loss_cap":10},
	"ten_ball":{"label":"Bola 10", "complete":45, "win":75, "loss":20, "per_ball":4, "ball_cap":10, "loss_cap":10},
	"odd_even":{"label":"Par ou Ímpar", "complete":45, "win":70, "loss":20, "per_ball":3, "ball_cap":8, "loss_cap":10},
	"mode_61":{"label":"Modo 61", "complete":50, "win":80, "loss":25, "per_ball":3, "ball_cap":12, "loss_cap":12},
	"time_attack":{"label":"Time Attack", "complete":40, "win":70, "loss":20, "per_ball":3, "ball_cap":10, "loss_cap":10},
	"precision":{"label":"Desafio de Precisão", "complete":40, "win":75, "loss":20, "per_ball":6, "ball_cap":4, "loss_cap":10},
	"trick_shot":{"label":"Trick Shot", "complete":45, "win":85, "loss":20, "per_ball":8, "ball_cap":3, "loss_cap":10},
	"arcade":{"label":"Arcade Combo", "complete":45, "win":80, "loss":20, "per_ball":4, "ball_cap":10, "loss_cap":10},
}

const TOURNAMENT_STAGE_XP := {
	"groups":75,
	"round_of_16":150,
	"quarterfinal":200,
	"semifinal":300,
	"final":500,
}

const LEAGUE_PROMOTION_XP := 500
const LEAGUE_TITLE_XP := 850
const TOURNAMENT_CHAMPION_XP := 1000
const TABLE_CLEAR_XP := 80

const LEVEL_REWARDS: Array[Dictionary] = [
	{"id":"level_2_coins", "level":2, "type":"coins", "amount":300, "label":"300 moedas"},
	{"id":"level_3_pocket", "level":3, "type":"cosmetic", "item_id":"pocket_stars", "label":"Efeito de caçapa Estrelas"},
	{"id":"level_5_title", "level":5, "type":"title", "value":"Talento da Madrugada", "label":"Título Talento da Madrugada"},
	{"id":"level_7_coins", "level":7, "type":"coins", "amount":650, "label":"650 moedas"},
	{"id":"level_10_cloth", "level":10, "type":"cosmetic", "item_id":"cloth_blue", "label":"Tecido Azul Profissional"},
	{"id":"level_15_badge", "level":15, "type":"badge", "value":"Precisão Noturna", "label":"Badge Precisão Noturna"},
	{"id":"level_20_table", "level":20, "type":"cosmetic", "item_id":"table_modern", "label":"Mesa Moderna"},
	{"id":"level_25_effect", "level":25, "type":"cosmetic", "item_id":"trajectory_neon", "label":"Contorno Neon"},
	{"id":"level_30_badge", "level":30, "type":"badge", "value":"Veterano do Circuito", "label":"Badge Veterano do Circuito"},
	{"id":"level_40_coins", "level":40, "type":"coins", "amount":3000, "label":"3.000 moedas"},
	{"id":"level_50_title", "level":50, "type":"title", "value":"Lenda do Feltro", "label":"Título Lenda do Feltro"},
	{"id":"level_65_effect", "level":65, "type":"cosmetic", "item_id":"shot_cosmic", "label":"Pulso Estelar"},
	{"id":"level_80_badge", "level":80, "type":"badge", "value":"Mestre da Meia-Noite", "label":"Badge Mestre da Meia-Noite"},
	{"id":"level_100_title", "level":100, "type":"title", "value":"Ícone do Midnight Runout", "label":"Título Ícone do Midnight Runout"},
]

static func xp_for_next_level(level: int) -> int:
	if level >= MAX_LEVEL:
		return 0
	var level_index: float = float(maxi(0, level - 1))
	return maxi(1, roundi(float(BASE_XP) + LINEAR_GROWTH * level_index + CURVE_GROWTH * pow(level_index, CURVE_POWER)))

static func default_state() -> Dictionary:
	return {
		"version":STATE_VERSION,
		"level":1,
		"current_xp":0,
		"total_xp":0,
		"overflow_xp":0,
		"prestige":0,
		"win_streak":0,
		"activity_counts":{},
		"tournament_titles":0,
		"league_titles":0,
		"recent_xp":[],
		"claimed_rewards":[],
		"unlocked_titles":[],
		"unlocked_badges":[],
		"unlocked_emotes":[],
		"unlocked_customization":[],
		"processed_events":[],
	}

static func normalize(value: Variant, legacy_total_xp: int = 0) -> Dictionary:
	if not value is Dictionary or Dictionary(value).is_empty():
		return state_from_total_xp(legacy_total_xp)
	var source: Dictionary = value
	var result: Dictionary = default_state()
	var total_xp: int = maxi(0, int(source.get("total_xp", legacy_total_xp)))
	var rebuilt: Dictionary = state_from_total_xp(total_xp)
	result["level"] = rebuilt.level
	result["current_xp"] = rebuilt.current_xp
	result["total_xp"] = rebuilt.total_xp
	result["overflow_xp"] = maxi(0, int(source.get("overflow_xp", rebuilt.overflow_xp)))
	result["prestige"] = maxi(0, int(source.get("prestige", 0)))
	result["win_streak"] = maxi(0, int(source.get("win_streak", 0)))
	result["activity_counts"] = Dictionary(source.get("activity_counts", {})).duplicate(true) if source.get("activity_counts", null) is Dictionary else {}
	result["tournament_titles"] = maxi(0, int(source.get("tournament_titles", 0)))
	result["league_titles"] = maxi(0, int(source.get("league_titles", 0)))
	result["recent_xp"] = _bounded_dictionary_array(source.get("recent_xp", []), HISTORY_LIMIT)
	result["claimed_rewards"] = _unique_strings(source.get("claimed_rewards", []), LEVEL_REWARDS.size())
	result["unlocked_titles"] = _unique_strings(source.get("unlocked_titles", []), LEVEL_REWARDS.size())
	result["unlocked_badges"] = _unique_strings(source.get("unlocked_badges", []), LEVEL_REWARDS.size())
	result["unlocked_emotes"] = _unique_strings(source.get("unlocked_emotes", []), LEVEL_REWARDS.size())
	result["unlocked_customization"] = _unique_strings(source.get("unlocked_customization", []), LEVEL_REWARDS.size())
	result["processed_events"] = _unique_strings(source.get("processed_events", []), PROCESSED_EVENT_LIMIT)
	return result

static func state_from_total_xp(total_xp_value: int) -> Dictionary:
	var result: Dictionary = default_state()
	var remaining: int = maxi(0, total_xp_value)
	var level: int = 1
	while level < MAX_LEVEL:
		var required: int = xp_for_next_level(level)
		if remaining < required:
			break
		remaining -= required
		level += 1
	result.level = level
	result.total_xp = maxi(0, total_xp_value)
	if level >= MAX_LEVEL:
		result.current_xp = 0
		result.overflow_xp = remaining
	else:
		result.current_xp = remaining
	return result

static func reward_for_level(level: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for reward: Dictionary in LEVEL_REWARDS:
		if int(reward.get("level", 0)) == level:
			result.append(reward)
	return result

static func next_reward_after(level: int) -> Dictionary:
	for reward: Dictionary in LEVEL_REWARDS:
		if int(reward.get("level", 0)) > level:
			return reward
	return {}

static func _unique_strings(value: Variant, limit: int) -> Array[String]:
	var result: Array[String] = []
	if value is Array:
		for entry: Variant in value:
			var text: String = String(entry)
			if not text.is_empty() and not result.has(text):
				result.append(text)
	if result.size() > limit:
		result = result.slice(result.size() - limit)
	return result

static func _bounded_dictionary_array(value: Variant, limit: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if value is Array:
		for entry: Variant in value:
			if entry is Dictionary:
				result.append(Dictionary(entry).duplicate(true))
				if result.size() >= limit:
					break
	return result
