class_name ChallengeContent
extends RefCounted

const TYPES: Array[Dictionary] = [
	{"id":"precision", "name":"Precisão", "icon":"◎", "objective":"Encaçape os alvos com poucas tacadas."},
	{"id":"trick_shot", "name":"Trick Shot", "icon":"◇", "objective":"Use a tabela para concluir a jogada."},
	{"id":"puzzle", "name":"Puzzle", "icon":"◆", "objective":"Descubra a sequência correta dos alvos."},
	{"id":"time", "name":"Contra o tempo", "icon":"◷", "objective":"Limpe a mesa antes do relógio zerar."},
	{"id":"clear_table", "name":"Limpa-mesa", "icon":"●", "objective":"Encaçape todas as bolas do desafio."},
	{"id":"combo", "name":"Sequência", "icon":"×", "objective":"Encaçape pelo menos um alvo em cada tacada."},
	{"id":"spin_master", "name":"Mestre do efeito", "icon":"↻", "objective":"Conclua usando efeito lateral ou vertical."},
	{"id":"one_shot", "name":"Tacada única", "icon":"✦", "objective":"Resolva toda a mesa em uma tacada."},
	{"id":"risk", "name":"Alto risco", "icon":"!", "objective":"Regras mais duras por recompensas maiores."},
	{"id":"boss", "name":"Chefe do setor", "icon":"♛", "objective":"Supere a prova final para avançar."},
	{"id":"pocket_target", "name":"Caçapa marcada", "icon":"◎", "objective":"Use somente a caçapa destacada."},
	{"id":"cue_target", "name":"Percurso da branca", "icon":"◌", "objective":"Leve a branca à caçapa marcada sem atingir os obstáculos estáticos."},
	{"id":"power_control", "name":"Controle de força", "icon":"◉", "objective":"Encaçape os alvos sem levar a branca à tabela."},
]

const TEMPLATES: Array[Dictionary] = [
	{"id":"direct_lane", "tags":["direct"], "cue":[220.0, 250.0], "slots":[[650.0, 105.0], [690.0, 250.0], [650.0, 395.0], [470.0, 150.0], [470.0, 350.0], [800.0, 250.0], [850.0, 105.0], [850.0, 395.0]]},
	{"id":"corner_fan", "tags":["direct", "sequence"], "cue":[260.0, 250.0], "slots":[[760.0, 82.0], [760.0, 418.0], [520.0, 105.0], [520.0, 395.0], [850.0, 185.0], [850.0, 315.0], [620.0, 200.0], [620.0, 300.0]]},
	{"id":"bank_lane", "tags":["bank"], "cue":[235.0, 170.0], "slots":[[675.0, 330.0], [800.0, 125.0], [800.0, 375.0], [535.0, 250.0], [680.0, 120.0], [680.0, 400.0], [845.0, 250.0], [470.0, 390.0]]},
	{"id":"zigzag", "tags":["sequence"], "cue":[205.0, 250.0], "slots":[[430.0, 115.0], [560.0, 385.0], [690.0, 115.0], [820.0, 385.0], [525.0, 250.0], [755.0, 250.0], [865.0, 115.0], [390.0, 385.0]]},
	{"id":"center_gate", "tags":["precision"], "cue":[210.0, 250.0], "slots":[[520.0, 250.0], [700.0, 110.0], [700.0, 390.0], [845.0, 250.0], [570.0, 105.0], [570.0, 395.0], [770.0, 210.0], [770.0, 290.0]]},
	{"id":"wide_arc", "tags":["spin"], "cue":[250.0, 250.0], "slots":[[480.0, 90.0], [650.0, 115.0], [790.0, 205.0], [790.0, 350.0], [610.0, 405.0], [460.0, 350.0], [850.0, 100.0], [850.0, 420.0]]},
	{"id":"split_choice", "tags":["direct"], "cue":[250.0, 250.0], "slots":[[610.0, 120.0], [610.0, 380.0], [790.0, 120.0], [790.0, 380.0], [535.0, 250.0], [835.0, 250.0], [700.0, 210.0], [700.0, 290.0]]},
	{"id":"long_table", "tags":["precision", "bank"], "cue":[175.0, 250.0], "slots":[[820.0, 75.0], [820.0, 425.0], [650.0, 250.0], [490.0, 100.0], [490.0, 400.0], [860.0, 250.0], [650.0, 110.0], [650.0, 390.0]]},
]

const MODIFIERS: Array[Dictionary] = [
	{"id":"no_guide", "name":"Sem guia", "description":"A trajetória auxiliar fica oculta.", "risk":0.16},
	{"id":"order_required", "name":"Ordem obrigatória", "description":"Acerte primeiro o menor alvo ativo.", "risk":0.20},
	{"id":"bank_required", "name":"Tabela obrigatória", "description":"Encaçape um alvo que tabelou, ou tabelando a branca antes do primeiro contato.", "risk":0.18},
	{"id":"spin_required", "name":"Efeito obrigatório", "description":"Encaçape um alvo numa tacada com efeito, sem falta.", "risk":0.14},
	{"id":"no_scratch", "name":"Branca protegida", "description":"Uma falta com a branca encerra a prova.", "risk":0.16},
	{"id":"protected_obstacles", "name":"Obstáculos protegidos", "description":"Não atinja os obstáculos estáticos marcados.", "risk":0.18},
	{"id":"no_obstacle_contact", "name":"Não tocar", "description":"Nenhuma bola pode atingir os obstáculos estáticos marcados em vermelho.", "risk":0.20},
	{"id":"no_cue_rail", "name":"Branca sem tabela", "description":"A bola branca não pode tocar as tabelas.", "risk":0.18},
	{"id":"no_rails", "name":"Sem tabelas", "description":"Nenhuma bola pode tocar uma tabela.", "risk":0.22},
	{"id":"pot_each_shot", "name":"Sem perder a sequência", "description":"Encaçape pelo menos um alvo em cada tacada.", "risk":0.16},
	{"id":"exactly_one", "name":"Uma por vez", "description":"Encaçape exatamente um alvo a cada tacada.", "risk":0.18},
]

static func pocket_name(index: int) -> String:
	var names: Array[String] = ["superior esquerda", "superior central", "superior direita", "inferior esquerda", "inferior central", "inferior direita"]
	return names[clampi(index, 0, 5)]

static func category(type_id: String) -> String:
	match type_id:
		"trick_shot", "bank": return "Geometria"
		"spin_master", "spin_control": return "Controle"
		"cue_control": return "Posicionamento"
		"time_control": return "Pressão"
		"sequence": return "Estratégia"
		"power_control", "one_shot", "clear_table", "time": return "Força"
	return "Precisão"

static func hint(type_id: String) -> String:
	match type_id:
		"bank": return "Use os marcadores da tabela para comparar o ângulo de entrada com o de saída."
		"spin_control": return "Efeito abaixo puxa, acima acompanha e lateral altera a saída; use somente o necessário."
		"cue_control": return "Escolha o ponto de impacto pensando na posição final da branca, não apenas na encaçapada."
		"time_control": return "Decida o próximo alvo enquanto as bolas param e preserve uma linha segura."
		"sequence": return "Planeje duas bolas à frente e deixe uma linha simples para o próximo número."
		"trick_shot": return "Planeje uma tabela antes de encaçapar: a branca pode tabelar antes de atingir o alvo, ou o próprio alvo pode tabelar. Uma batida depois da encaçapada não conta."
		"spin_master": return "Use o ponto de impacto abaixo do centro para puxar a branca, acima para seguir, e nas laterais para alterar a saída da tabela. Encaçape um alvo na mesma tacada."
		"puzzle": return "Comece pelo menor número e prepare a posição da branca para o próximo. A ordem vale tanto para o primeiro contato quanto para as encaçapadas."
		"combo": return "Prefira uma bola por tacada e deixe a branca com uma linha livre para continuar. Uma tacada sem alvo encerra a sequência."
		"cue_target": return "Nesta prova, a branca é o alvo: encaçapá-la na caçapa marcada é permitido. Mire no centro da abertura e não encoste nos obstáculos."
		"power_control": return "Use pouca força. Depois do contato, a branca também precisa parar antes da tabela."
		"pocket_target": return "A caçapa destacada é a única permitida. Alinhe o alvo com ela antes de escolher a força."
		"one_shot": return "Ajuste a mira fina antes de puxar o taco. Mais força não garante uma encaçapada."
		"time": return "Escolha a próxima bola enquanto a mesa se move. O relógio para ao pausar, mas continua durante a tacada."
	return "Planeje a trajetória do alvo e onde a branca vai parar. Os círculos vermelhos indicam restrições; consulte o objetivo antes de jogar."

const THEME_COLORS: Array[String] = ["#23d8e6", "#9b7cff", "#f15bb5", "#ffb84d", "#58e39b", "#69a7ff", "#e97171", "#bded62"]
const SECTOR_PREFIXES: Array[String] = ["Galeria", "Câmara", "Circuito", "Salão", "Abismo", "Observatório", "Arquivo", "Terminal"]
const SECTOR_SUFFIXES: Array[String] = ["Ciano", "Violeta", "Fantasma", "Solar", "Esmeralda", "Orbital", "Carmesim", "Infinito"]

static func type_data(type_id: String) -> Dictionary:
	for entry: Dictionary in TYPES:
		if String(entry.id) == type_id:
			return entry
	return TYPES[0]

static func modifier_data(modifier_id: String) -> Dictionary:
	for entry: Dictionary in MODIFIERS:
		if String(entry.id) == modifier_id:
			return entry
	return {}

static func sector_theme(seed_value: int, sector: int) -> Dictionary:
	var index: int = posmod(hash("%d:theme:%d" % [seed_value, sector]), THEME_COLORS.size())
	var prefix_index: int = posmod(sector - 1, SECTOR_PREFIXES.size())
	var suffix_index: int = posmod(index + floori(float(sector - 1) / float(SECTOR_PREFIXES.size())), SECTOR_SUFFIXES.size())
	return {
		"name":"%s %s" % [SECTOR_PREFIXES[prefix_index], SECTOR_SUFFIXES[suffix_index]],
		"color":THEME_COLORS[index],
	}
