class_name CareerConfig
extends RefCounted

const STATE_VERSION := 7
const DIVISION_COUNT := 6
const PLAYERS_PER_DIVISION := 12
const DIRECT_PROMOTION_COUNT := 3
const PLAYOFF_FIRST_POSITION := 4
const PLAYOFF_LAST_POSITION := 7
const RELEGATION_COUNT := 4
const LEAGUE_WIN_POINTS := 3
const LEAGUE_LOSS_POINTS := 0
const MAX_RECENT_FORM := 5
const MAX_HISTORY_SEASONS := 30
const DUPLICATE_COSMETIC_COINS := 350

const LEAGUE_RULES := {
	"id":"league", "label":"Liga", "best_of":3, "frames_to_win":2,
	"importance":1.0, "win_points":LEAGUE_WIN_POINTS, "loss_points":LEAGUE_LOSS_POINTS,
}

const DIVISION_NAMES: Array[String] = [
	"Circuito Regional", "Circuito Estadual", "Circuito Nacional",
	"Circuito Continental", "Circuito Mundial", "Elite Mundial",
]

const DIVISION_REWARDS: Array[Dictionary] = [
	{"completion_coins":200, "promotion_coins":350, "champion_coins":550, "champion_cosmetic":"cloth_green", "cosmetic_label":"Tecido Verde Clássico", "tournament_circuit":"Circuito Aberto"},
	{"completion_coins":300, "promotion_coins":500, "champion_coins":750, "champion_cosmetic":"cloth_blue", "cosmetic_label":"Tecido Azul Profissional", "tournament_circuit":"Circuito Estadual"},
	{"completion_coins":450, "promotion_coins":700, "champion_coins":1000, "champion_cosmetic":"table_modern", "cosmetic_label":"Mesa Moderna", "tournament_circuit":"Circuito Nacional"},
	{"completion_coins":600, "promotion_coins":950, "champion_coins":1400, "champion_cosmetic":"trajectory_gold", "cosmetic_label":"Contorno Dourado", "tournament_circuit":"Masters Continental"},
	{"completion_coins":800, "promotion_coins":1250, "champion_coins":1800, "champion_cosmetic":"cloth_purple", "cosmetic_label":"Tecido Roxo Imperial", "tournament_circuit":"Masters Mundial"},
	{"completion_coins":1100, "promotion_coins":0, "champion_coins":2500, "champion_cosmetic":"table_gold", "cosmetic_label":"Mesa Dourada", "tournament_circuit":"Elite Mundial"},
]

const PERSONALITY_LABELS := {
	"strategic":"ESTRATEGISTA", "aggressive":"AGRESSIVO",
	"defensive":"DEFENSIVO", "unpredictable":"IMPREVISÍVEL",
}

const PERSONALITY_SUMMARIES := {
	"strategic":"Planeja sequências e equilibra ataque com segurança.",
	"aggressive":"Aceita riscos maiores e procura encerrar frames cedo.",
	"defensive":"Protege posições e força erros antes de atacar.",
	"unpredictable":"Alterna ritmo, efeitos e escolhas de risco.",
}

const FIRST_NAMES: Array[String] = [
	"Lucas", "Mateo", "Gabriel", "Rafael", "Caio", "Miguel", "Bruno", "Enzo", "Davi", "Tomás",
	"Oliver", "Ethan", "Liam", "Noah", "Arthur", "Hugo", "Milan", "Luka", "Amir", "Omar",
	"Wei", "Rui", "Jin", "Kenji", "Akira", "Haruto", "Min-jun", "Ji-ho", "Sergio", "Diego",
	"Thiago", "Nicolás", "Javier", "Marco", "Lorenzo", "Jonas", "Erik", "Nils", "Louis", "Karim",
]

const LAST_NAMES: Array[String] = [
	"Andrade", "Rojas", "Silva", "Costa", "Nunes", "Mendes", "Tavares", "Lima", "Souza", "Martins",
	"Cole", "Bennett", "Wilson", "Fischer", "Morel", "Petrov", "Haddad", "Zhang", "Chen", "Sato",
	"Tanaka", "Kim", "Park", "Vidal", "Navarro", "Ramos", "Conti", "Bianchi", "Berg", "Lindström",
	"Dubois", "Laurent", "Kovač", "Jovanović", "Demir", "Khan", "Patel", "Mensah", "Okafor", "Campbell",
]

const NATIONALITIES: Array[String] = [
	"Brasil", "Argentina", "Uruguai", "Chile", "Inglaterra", "Escócia", "Espanha", "Portugal",
	"França", "Alemanha", "Itália", "Sérvia", "Suécia", "China", "Japão", "Coreia do Sul",
	"Índia", "Egito", "Canadá", "Austrália",
]

static func match_rules(best_of: int, importance: float = 1.0, label: String = "Partida") -> Dictionary:
	var normalized_best_of: int = maxi(1, best_of if best_of % 2 == 1 else best_of + 1)
	return {
		"id":label.to_snake_case(), "label":label, "best_of":normalized_best_of,
		"frames_to_win":floori(float(normalized_best_of) / 2.0) + 1, "importance":importance,
		"win_points":LEAGUE_WIN_POINTS, "loss_points":LEAGUE_LOSS_POINTS,
	}

static func division_reward(tier: int) -> Dictionary:
	return DIVISION_REWARDS[clampi(tier, 0, DIVISION_REWARDS.size() - 1)].duplicate(true)

static func tournament_circuit(tier: int) -> String:
	return String(division_reward(tier).get("tournament_circuit", "Circuito Aberto"))

static func season_rewards(tier: int, outcome: Dictionary, season_number: int) -> Array[Dictionary]:
	var definition: Dictionary = division_reward(tier)
	var prefix := "league_s%03d" % maxi(1, season_number)
	var rewards: Array[Dictionary] = [{
		"id":"%s_completion" % prefix, "type":"coins",
		"amount":int(definition.get("completion_coins", 0)), "label":"Temporada concluída",
	}]
	if bool(outcome.get("promoted", false)):
		rewards.append({
			"id":"%s_promotion" % prefix, "type":"coins",
			"amount":int(definition.get("promotion_coins", 0)), "label":"Bônus de promoção",
		})
	if bool(outcome.get("champion", false)):
		rewards.append({
			"id":"%s_champion" % prefix, "type":"coins",
			"amount":int(definition.get("champion_coins", 0)), "label":"Bônus de campeão",
		})
		rewards.append({
			"id":"%s_cosmetic" % prefix, "type":"cosmetic",
			"item_id":String(definition.get("champion_cosmetic", "")),
			"label":String(definition.get("cosmetic_label", "Recompensa visual")),
		})
	return rewards

static func personality_label(personality: Variant) -> String:
	return String(PERSONALITY_LABELS.get(String(personality), "ESTRATEGISTA"))

static func personality_summary(personality: Variant) -> String:
	return String(PERSONALITY_SUMMARIES.get(String(personality), PERSONALITY_SUMMARIES.strategic))

static func zone_legend(tier: int, competitor_count: int = PLAYERS_PER_DIVISION) -> String:
	var parts: Array[String] = []
	if tier < DIVISION_COUNT - 1:
		parts.append("1–%d promoção direta" % DIRECT_PROMOTION_COUNT)
		parts.append("%d–%d playoffs" % [PLAYOFF_FIRST_POSITION, PLAYOFF_LAST_POSITION])
	else:
		parts.append("1º lugar campeão da Elite")
	if tier > 0:
		parts.append("%d–%d rebaixamento" % [competitor_count - RELEGATION_COUNT + 1, competitor_count])
	return "  •  ".join(parts)
