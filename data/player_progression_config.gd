class_name PlayerProgressionConfig
extends RefCounted

const STATE_VERSION := 2
const MAX_LEVEL := 200
const BASE_XP := 150
const LINEAR_GROWTH := 32.0
const CURVE_GROWTH := 12.0
const CURVE_POWER := 1.4
const PREVIOUS_MAX_LEVEL := 100
const PREVIOUS_BASE_XP := 100
const PREVIOUS_LINEAR_GROWTH := 22.0
const PREVIOUS_CURVE_GROWTH := 8.0
const PREVIOUS_CURVE_POWER := 1.35
const HISTORY_LIMIT := 20
const PROCESSED_EVENT_LIMIT := 160
const MAX_XP_PER_EVENT := 2500
const DEFAULT_LOSS_XP_CAP := 12
const STREAK_BONUS := 5
const MAX_STREAK_BONUS_STEPS := 4
const MAX_TRACKED_XP := 9_000_000_000_000_000_000

const ACTIVITY_XP := {
	"quick_match":{"label":"Partida rápida", "complete":25, "win":35, "loss":20, "per_ball":2, "ball_cap":8, "loss_cap":10},
	"story_match":{"label":"Modo História", "complete":30, "win":40, "loss":20, "per_ball":2, "ball_cap":8, "loss_cap":12},
	"league_match":{"label":"Partida de Liga", "complete":35, "win":50, "loss":30, "per_ball":3, "ball_cap":8, "loss_cap":15},
	"tournament_match":{"label":"Partida de Torneio", "complete":40, "win":50, "loss":25, "per_ball":3, "ball_cap":8, "loss_cap":15},
	"nine_ball":{"label":"Bola 9", "complete":25, "win":35, "loss":20, "per_ball":2, "ball_cap":9, "loss_cap":10},
	"ten_ball":{"label":"Bola 10", "complete":28, "win":38, "loss":20, "per_ball":2, "ball_cap":10, "loss_cap":10},
	"odd_even":{"label":"Par ou Ímpar", "complete":28, "win":36, "loss":20, "per_ball":2, "ball_cap":8, "loss_cap":10},
	"mode_61":{"label":"Modo 61", "complete":30, "win":42, "loss":25, "per_ball":2, "ball_cap":12, "loss_cap":12},
	"time_attack":{"label":"Time Attack", "complete":25, "win":35, "loss":20, "per_ball":2, "ball_cap":10, "loss_cap":10},
	"precision":{"label":"Desafio de Precisão", "complete":25, "win":40, "loss":20, "per_ball":4, "ball_cap":4, "loss_cap":10},
	"trick_shot":{"label":"Trick Shot", "complete":28, "win":45, "loss":20, "per_ball":5, "ball_cap":3, "loss_cap":10},
	"arcade":{"label":"Arcade Combo", "complete":28, "win":42, "loss":20, "per_ball":3, "ball_cap":10, "loss_cap":10},
	"lucky_ball":{"label":"Bola da Sorte", "complete":30, "win":45, "loss":22, "per_ball":3, "ball_cap":15, "loss_cap":12},
}

const TOURNAMENT_STAGE_XP := {
	"groups":40,
	"round_of_16":80,
	"quarterfinal":110,
	"semifinal":160,
	"final":250,
}

const LEAGUE_PROMOTION_XP := 250
const LEAGUE_TITLE_XP := 425
const TOURNAMENT_CHAMPION_XP := 500
const TABLE_CLEAR_XP := 40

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
	{"id":"level_125_badge", "level":125, "type":"badge", "value":"Centenário do Feltro", "label":"Badge Centenário do Feltro"},
	{"id":"level_150_title", "level":150, "type":"title", "value":"Elite da Meia-Noite", "label":"Título Elite da Meia-Noite"},
	{"id":"level_175_badge", "level":175, "type":"badge", "value":"Lenda Imortal", "label":"Badge Lenda Imortal"},
	{"id":"level_200_title", "level":200, "type":"title", "value":"Mestre do Runout", "label":"Título Mestre do Runout"},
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
	if int(source.get("version", 1)) < STATE_VERSION:
		total_xp = _migrate_previous_curve_total_xp(source, total_xp)
	var rebuilt: Dictionary = state_from_total_xp(total_xp)
	result["level"] = rebuilt.level
	result["current_xp"] = rebuilt.current_xp
	result["total_xp"] = rebuilt.total_xp
	result["overflow_xp"] = rebuilt.overflow_xp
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

static func _migrate_previous_curve_total_xp(source: Dictionary, fallback_total_xp: int) -> int:
	if not source.has("level"):
		return fallback_total_xp
	var previous_level: int = clampi(int(source.get("level", 1)), 1, PREVIOUS_MAX_LEVEL)
	var converted_total_xp: int = _total_xp_before_level(previous_level)
	if previous_level >= PREVIOUS_MAX_LEVEL:
		converted_total_xp += maxi(0, int(source.get("overflow_xp", 0)))
	else:
		var previous_required: int = _previous_xp_for_next_level(previous_level)
		var previous_current_xp: int = clampi(int(source.get("current_xp", 0)), 0, previous_required - 1)
		var progress_ratio: float = float(previous_current_xp) / float(previous_required)
		converted_total_xp += roundi(progress_ratio * float(xp_for_next_level(previous_level)))
	return maxi(fallback_total_xp, converted_total_xp)

static func _total_xp_before_level(level: int) -> int:
	var total_xp: int = 0
	for completed_level: int in range(1, clampi(level, 1, MAX_LEVEL)):
		total_xp += xp_for_next_level(completed_level)
	return total_xp

static func _previous_xp_for_next_level(level: int) -> int:
	if level >= PREVIOUS_MAX_LEVEL:
		return 0
	var level_index: float = float(maxi(0, level - 1))
	return maxi(1, roundi(float(PREVIOUS_BASE_XP) + PREVIOUS_LINEAR_GROWTH * level_index + PREVIOUS_CURVE_GROWTH * pow(level_index, PREVIOUS_CURVE_POWER)))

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
