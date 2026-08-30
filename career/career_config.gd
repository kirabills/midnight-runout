class_name CareerConfig
extends RefCounted

const STATE_VERSION := 4
const DIVISION_COUNT := 6
const CLUBS_PER_DIVISION := 12
const SQUAD_SIZE := 4
const FREE_AGENT_COUNT := 24
const DIRECT_PROMOTION_COUNT := 3
const PLAYOFF_FIRST_POSITION := 4
const PLAYOFF_LAST_POSITION := 7
const RELEGATION_COUNT := 4
const LEAGUE_WIN_POINTS := 3
const LEAGUE_LOSS_POINTS := 0
const MAX_RECENT_FORM := 5
const MAX_HISTORY_SEASONS := 30
const MAX_TRANSACTIONS := 120
const MAX_MATCH_HISTORY := 240
const MAX_NEWS := 60

const LEAGUE_RULES := {
	"id":"league", "label":"Liga", "best_of":7, "frames_to_win":4,
	"importance":1.0, "win_points":LEAGUE_WIN_POINTS, "loss_points":LEAGUE_LOSS_POINTS,
}

const CUP_STAGE_RULES := {
	"round_of_32":{"label":"Primeira fase", "best_of":5, "frames_to_win":3, "importance":1.08, "prize":9000},
	"round_of_16":{"label":"Oitavas de final", "best_of":7, "frames_to_win":4, "importance":1.16, "prize":16000},
	"quarterfinal":{"label":"Quartas de final", "best_of":7, "frames_to_win":4, "importance":1.24, "prize":28000},
	"semifinal":{"label":"Semifinal", "best_of":9, "frames_to_win":5, "importance":1.36, "prize":52000},
	"final":{"label":"Final", "best_of":11, "frames_to_win":6, "importance":1.52, "prize":110000, "runner_prize":42000},
}

const WORLD_STAGE_RULES := {
	"round_of_16":{"label":"Oitavas de final", "best_of":7, "frames_to_win":4, "importance":1.48, "prize":36000},
	"groups":{"label":"Fase de grupos", "best_of":7, "frames_to_win":4, "importance":1.42, "prize":24000},
	"quarterfinal":{"label":"Quartas de final", "best_of":9, "frames_to_win":5, "importance":1.55, "prize":70000},
	"semifinal":{"label":"Semifinal", "best_of":11, "frames_to_win":6, "importance":1.70, "prize":150000},
	"final":{"label":"Final mundial", "best_of":13, "frames_to_win":7, "importance":1.90, "prize":420000, "runner_prize":175000},
}

const ECONOMY := {
	"base_ticket_price":34,
	"base_attendance":160,
	"league_win_prize":12500,
	"league_loss_prize":2600,
	"travel_base":1800,
	"maintenance_per_level":1450,
	"merchandise_factor":0.18,
	"membership_factor":0.10,
	"season_entry_base":6500,
	"salary_round_divisor":22,
}

const UNDERGROUND := {
	"minimum_bet":1200,
	"maximum_bet":9000,
	"reputation_limit_bonus":175,
	"base_return_multiplier":1.82,
	"risk_chance":0.18,
	"fatigue_min":5,
	"fatigue_max":13,
}

const TRANSFERS := {
	"max_rounds":4,
	"first_window_days":56,
	"second_window_days":35,
	"max_history_entries":24,
	"max_notifications":30,
}

const CLUB_IDENTITIES: Array[Dictionary] = [
	{"name":"Aurora Cue Club", "short":"AUR", "city":"São Paulo", "profile":"youth"},
	{"name":"Veludo da Lapa", "short":"VLP", "city":"São Paulo", "profile":"traditional"},
	{"name":"Estrela do Recôncavo", "short":"ERC", "city":"Salvador", "profile":"emerging"},
	{"name":"Mesa Brava Recife", "short":"MBR", "city":"Recife", "profile":"neighborhood"},
	{"name":"Cerrado Snooker União", "short":"CSU", "city":"Goiânia", "profile":"small"},
	{"name":"Porto Alegre Baize", "short":"PAB", "city":"Porto Alegre", "profile":"veterans"},
	{"name":"Manaus Tacada Livre", "short":"MTL", "city":"Manaus", "profile":"youth"},
	{"name":"Diamante Mineiro", "short":"DMI", "city":"Belo Horizonte", "profile":"historical"},
	{"name":"Fortaleza Breakers", "short":"FBR", "city":"Fortaleza", "profile":"modern"},
	{"name":"Curitiba Sete Tabelas", "short":"CST", "city":"Curitiba", "profile":"defensive"},
	{"name":"Pantanal Precision", "short":"PPR", "city":"Cuiabá", "profile":"small"},
	{"name":"Ilha Verde Academy", "short":"IVA", "city":"Florianópolis", "profile":"academy"},
	{"name":"Círculo Paulista", "short":"CPA", "city":"São Paulo", "profile":"traditional"},
	{"name":"Royal Guanabara", "short":"RGU", "city":"Rio de Janeiro", "profile":"rich"},
	{"name":"Minas Carom Society", "short":"MCS", "city":"Belo Horizonte", "profile":"historical"},
	{"name":"Nordeste Golden Cue", "short":"NGC", "city":"Natal", "profile":"emerging"},
	{"name":"Brasília Capital Break", "short":"BCB", "city":"Brasília", "profile":"modern"},
	{"name":"Belém Amazon Masters", "short":"BAM", "city":"Belém", "profile":"veterans"},
	{"name":"Santos Porto Oito", "short":"SPO", "city":"Santos", "profile":"traditional"},
	{"name":"Campinas Técnica", "short":"CTE", "city":"Campinas", "profile":"academy"},
	{"name":"Vitória Black Rail", "short":"VBR", "city":"Vitória", "profile":"defensive"},
	{"name":"Maceió Atlântico", "short":"MAT", "city":"Maceió", "profile":"small"},
	{"name":"Londrina Linha Fina", "short":"LLF", "city":"Londrina", "profile":"youth"},
	{"name":"Serra Gaúcha Elite", "short":"SGE", "city":"Caxias do Sul", "profile":"rich"},
	{"name":"Buenos Aires Ocho", "short":"BAO", "city":"Buenos Aires", "profile":"traditional"},
	{"name":"Santiago Andes Cue", "short":"SAC", "city":"Santiago", "profile":"modern"},
	{"name":"Montevideo Centenario", "short":"MCE", "city":"Montevidéu", "profile":"historical"},
	{"name":"Lima Pacific Break", "short":"LPB", "city":"Lima", "profile":"emerging"},
	{"name":"Bogotá Altura", "short":"BAL", "city":"Bogotá", "profile":"defensive"},
	{"name":"Caracas Diamante", "short":"CDI", "city":"Caracas", "profile":"veterans"},
	{"name":"Quito Condor Club", "short":"QCC", "city":"Quito", "profile":"youth"},
	{"name":"Asunción Guaraní", "short":"AGU", "city":"Assunção", "profile":"small"},
	{"name":"La Paz Altiplano", "short":"LPA", "city":"La Paz", "profile":"gritty"},
	{"name":"Rosario Crimson Felt", "short":"RCF", "city":"Rosário", "profile":"modern"},
	{"name":"Córdoba Tactical", "short":"CTA", "city":"Córdoba", "profile":"academy"},
	{"name":"Medellín Break House", "short":"MBH", "city":"Medellín", "profile":"rich"},
	{"name":"Lisbon Masters", "short":"LMA", "city":"Lisboa", "profile":"traditional"},
	{"name":"Madrid Breakers", "short":"MDB", "city":"Madri", "profile":"rich"},
	{"name":"Paris Élite", "short":"PEL", "city":"Paris", "profile":"stars"},
	{"name":"Berlin Cue Club", "short":"BCC", "city":"Berlim", "profile":"modern"},
	{"name":"Roma Tavolo Nero", "short":"RTN", "city":"Roma", "profile":"historical"},
	{"name":"Amsterdam Oranje Baize", "short":"AOB", "city":"Amsterdã", "profile":"academy"},
	{"name":"Prague Velvet Union", "short":"PVU", "city":"Praga", "profile":"defensive"},
	{"name":"Vienna Imperial Break", "short":"VIB", "city":"Viena", "profile":"traditional"},
	{"name":"Athens Marble Cue", "short":"AMC", "city":"Atenas", "profile":"veterans"},
	{"name":"Dublin Clover Snooker", "short":"DCS", "city":"Dublin", "profile":"gritty"},
	{"name":"Oslo Northern Lights", "short":"ONL", "city":"Oslo", "profile":"youth"},
	{"name":"Warsaw Steel Rail", "short":"WSR", "city":"Varsóvia", "profile":"emerging"},
	{"name":"Royal London", "short":"RLO", "city":"Londres", "profile":"dominant"},
	{"name":"Manchester Red Baize", "short":"MRB", "city":"Manchester", "profile":"traditional"},
	{"name":"Glasgow Granite Cue", "short":"GGC", "city":"Glasgow", "profile":"gritty"},
	{"name":"Cardiff Dragon Break", "short":"CDB", "city":"Cardiff", "profile":"historical"},
	{"name":"Stockholm Nordic Precision", "short":"SNP", "city":"Estocolmo", "profile":"academy"},
	{"name":"Copenhagen Crown Club", "short":"CCC", "city":"Copenhague", "profile":"rich"},
	{"name":"Helsinki Ice Table", "short":"HIT", "city":"Helsinque", "profile":"defensive"},
	{"name":"Belgrade Black Ball", "short":"BBB", "city":"Belgrado", "profile":"veterans"},
	{"name":"Istanbul Bosphorus Cue", "short":"IBC", "city":"Istambul", "profile":"modern"},
	{"name":"Moscow Red Triangle", "short":"MRT", "city":"Moscou", "profile":"dominant"},
	{"name":"Zurich Alpine Masters", "short":"ZAM", "city":"Zurique", "profile":"stars"},
	{"name":"Brussels Continental", "short":"BCO", "city":"Bruxelas", "profile":"emerging"},
	{"name":"Tokyo Precision", "short":"TPR", "city":"Tóquio", "profile":"dominant"},
	{"name":"Dragões de Xangai", "short":"DXA", "city":"Xangai", "profile":"stars"},
	{"name":"Seoul Phoenix", "short":"SPH", "city":"Seul", "profile":"academy"},
	{"name":"Dubai Golden Cue", "short":"DGC", "city":"Dubai", "profile":"rich"},
	{"name":"Singapore Lion Break", "short":"SLB", "city":"Singapura", "profile":"modern"},
	{"name":"Sydney Harbour Eight", "short":"SHE", "city":"Sydney", "profile":"traditional"},
	{"name":"Toronto Break Club", "short":"TBC", "city":"Toronto", "profile":"veterans"},
	{"name":"New York Skyline Cue", "short":"NYC", "city":"Nova York", "profile":"stars"},
	{"name":"Los Angeles Neon Felt", "short":"LAN", "city":"Los Angeles", "profile":"modern"},
	{"name":"Cape Town Protea", "short":"CTP", "city":"Cidade do Cabo", "profile":"emerging"},
	{"name":"Cairo Nile Masters", "short":"CNM", "city":"Cairo", "profile":"historical"},
	{"name":"Mumbai Monsoon Break", "short":"MMB", "city":"Mumbai", "profile":"youth"},
]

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
