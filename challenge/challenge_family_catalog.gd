class_name ChallengeFamilyCatalog
extends RefCounted

const FAMILY_IDS: Array[String] = ["precision", "cue_control", "time_control", "sequence", "bank", "spin_control"]

const FAMILIES: Array[Dictionary] = [
	{"id":"precision", "name":"Corte Cirúrgico", "icon":"◎", "category":"Precisão", "verb":"encaçapar por uma linha limpa", "accent":"#23d8e6"},
	{"id":"cue_control", "name":"Zona da Branca", "icon":"◌", "category":"Posicionamento", "verb":"encaçapar e posicionar a branca", "accent":"#58e39b"},
	{"id":"time_control", "name":"Ritmo de Mesa", "icon":"◷", "category":"Pressão", "verb":"manter o relógio vivo", "accent":"#ffb84d"},
	{"id":"sequence", "name":"Rota Numerada", "icon":"◆", "category":"Estratégia", "verb":"construir a sequência correta", "accent":"#9b7cff"},
	{"id":"bank", "name":"Entre Tabelas", "icon":"◇", "category":"Geometria", "verb":"usar a tabela com propósito", "accent":"#69a7ff"},
	{"id":"spin_control", "name":"Efeito Preciso", "icon":"↻", "category":"Controle", "verb":"aplicar efeito e controlar a saída", "accent":"#f15bb5"},
]

# Cada gramática descreve relações de mesa curadas. O gerador varia alvos e
# tolerâncias dentro dessas bases; jitter isolado não cria uma nova gramática.
const GRAMMARS: Array[Dictionary] = [
	{"id":"precision_horizon", "family":"precision", "name":"Fio do Horizonte", "cue":[205.0,250.0], "slots":[[720.0,82.0],[820.0,250.0],[720.0,418.0],[535.0,125.0],[535.0,375.0],[875.0,105.0]], "blockers":[[470.0,250.0],[650.0,185.0],[650.0,315.0]]},
	{"id":"precision_diagonal", "family":"precision", "name":"Diagonal de Vidro", "cue":[230.0,390.0], "slots":[[760.0,90.0],[850.0,225.0],[640.0,165.0],[540.0,330.0],[780.0,390.0],[890.0,405.0]], "blockers":[[460.0,245.0],[660.0,285.0],[735.0,205.0]]},
	{"id":"precision_corridor", "family":"precision", "name":"Corredor Estreito", "cue":[175.0,250.0], "slots":[[825.0,75.0],[825.0,425.0],[690.0,250.0],[555.0,110.0],[555.0,390.0],[875.0,250.0]], "blockers":[[430.0,205.0],[430.0,295.0],[735.0,330.0]]},
	{"id":"precision_open_corner", "family":"precision", "name":"Canto Aberto", "cue":[260.0,130.0], "slots":[[790.0,405.0],[845.0,250.0],[650.0,355.0],[515.0,235.0],[720.0,105.0],[885.0,110.0]], "blockers":[[470.0,330.0],[625.0,235.0],[760.0,315.0]]},
	{"id":"precision_half_moon", "family":"precision", "name":"Meia-lua", "cue":[245.0,250.0], "slots":[[500.0,90.0],[665.0,105.0],[805.0,185.0],[805.0,315.0],[665.0,395.0],[500.0,410.0]], "blockers":[[515.0,250.0],[660.0,250.0],[760.0,250.0]]},

	{"id":"cue_anchor", "family":"cue_control", "name":"Âncora Central", "cue":[210.0,250.0], "slots":[[760.0,95.0],[760.0,405.0],[845.0,250.0],[590.0,125.0],[590.0,375.0],[700.0,250.0]], "blockers":[[495.0,175.0],[495.0,325.0],[675.0,330.0]], "zones":[[500.0,250.0],[620.0,250.0],[430.0,125.0]]},
	{"id":"cue_short_return", "family":"cue_control", "name":"Retorno Curto", "cue":[250.0,365.0], "slots":[[780.0,95.0],[835.0,245.0],[680.0,150.0],[560.0,320.0],[760.0,405.0],[885.0,390.0]], "blockers":[[500.0,220.0],[650.0,285.0],[735.0,220.0]], "zones":[[420.0,360.0],[560.0,250.0],[445.0,125.0]]},
	{"id":"cue_crossing", "family":"cue_control", "name":"Travessia Limpa", "cue":[225.0,145.0], "slots":[[790.0,405.0],[840.0,245.0],[675.0,350.0],[545.0,175.0],[735.0,95.0],[890.0,115.0]], "blockers":[[455.0,285.0],[620.0,235.0],[745.0,300.0]], "zones":[[420.0,390.0],[580.0,365.0],[520.0,250.0]]},
	{"id":"cue_side_exit", "family":"cue_control", "name":"Saída Lateral", "cue":[205.0,250.0], "slots":[[800.0,90.0],[800.0,410.0],[675.0,250.0],[535.0,110.0],[535.0,390.0],[870.0,250.0]], "blockers":[[460.0,250.0],[625.0,175.0],[625.0,325.0]], "zones":[[475.0,105.0],[475.0,395.0],[600.0,250.0]]},
	{"id":"cue_position_arc", "family":"cue_control", "name":"Arco de Posição", "cue":[255.0,250.0], "slots":[[485.0,95.0],[650.0,115.0],[790.0,205.0],[790.0,350.0],[610.0,405.0],[455.0,350.0]], "blockers":[[530.0,250.0],[675.0,250.0],[745.0,145.0]], "zones":[[440.0,210.0],[610.0,330.0],[720.0,250.0]]},

	{"id":"time_double_pulse", "family":"time_control", "name":"Pulso Duplo", "cue":[225.0,250.0], "slots":[[485.0,115.0],[485.0,385.0],[670.0,105.0],[670.0,395.0],[840.0,180.0],[840.0,320.0]], "blockers":[[560.0,250.0],[745.0,250.0],[760.0,365.0]]},
	{"id":"time_sweep", "family":"time_control", "name":"Varredura Rápida", "cue":[215.0,385.0], "slots":[[455.0,335.0],[575.0,265.0],[695.0,195.0],[815.0,125.0],[830.0,365.0],[610.0,405.0]], "blockers":[[500.0,155.0],[660.0,320.0],[760.0,250.0]]},
	{"id":"time_cross_clock", "family":"time_control", "name":"Relógio Cruzado", "cue":[240.0,250.0], "slots":[[505.0,100.0],[505.0,400.0],[680.0,165.0],[680.0,335.0],[850.0,100.0],[850.0,400.0]], "blockers":[[560.0,250.0],[760.0,250.0],[765.0,335.0]]},
	{"id":"time_cascade", "family":"time_control", "name":"Cascata Noturna", "cue":[235.0,125.0], "slots":[[470.0,105.0],[585.0,185.0],[700.0,265.0],[815.0,345.0],[860.0,105.0],[515.0,395.0]], "blockers":[[480.0,260.0],[625.0,350.0],[755.0,155.0]]},
	{"id":"time_final_sprint", "family":"time_control", "name":"Arrancada Final", "cue":[195.0,250.0], "slots":[[430.0,85.0],[555.0,150.0],[680.0,215.0],[805.0,280.0],[855.0,405.0],[600.0,395.0]], "blockers":[[465.0,315.0],[650.0,105.0],[760.0,390.0]]},

	{"id":"sequence_stair", "family":"sequence", "name":"Escada de Neon", "cue":[205.0,390.0], "slots":[[430.0,345.0],[535.0,285.0],[640.0,225.0],[745.0,165.0],[850.0,105.0],[855.0,385.0]], "blockers":[[485.0,135.0],[635.0,360.0],[780.0,300.0]]},
	{"id":"sequence_zigzag", "family":"sequence", "name":"Zigue-zague", "cue":[205.0,250.0], "slots":[[430.0,115.0],[560.0,385.0],[690.0,115.0],[820.0,385.0],[525.0,250.0],[755.0,250.0]], "blockers":[[455.0,300.0],[625.0,250.0],[790.0,165.0]]},
	{"id":"sequence_fork", "family":"sequence", "name":"Bifurcação", "cue":[245.0,250.0], "slots":[[505.0,250.0],[625.0,125.0],[625.0,375.0],[770.0,105.0],[770.0,395.0],[865.0,250.0]], "blockers":[[565.0,185.0],[565.0,315.0],[720.0,250.0]]},
	{"id":"sequence_horseshoe", "family":"sequence", "name":"Ferradura", "cue":[250.0,250.0], "slots":[[475.0,105.0],[650.0,90.0],[815.0,155.0],[815.0,345.0],[650.0,410.0],[475.0,395.0]], "blockers":[[525.0,250.0],[680.0,250.0],[760.0,250.0]]},
	{"id":"sequence_numbered_lane", "family":"sequence", "name":"Corredor Numerado", "cue":[180.0,250.0], "slots":[[430.0,165.0],[530.0,335.0],[630.0,165.0],[730.0,335.0],[830.0,165.0],[875.0,385.0]], "blockers":[[480.0,250.0],[680.0,250.0],[810.0,260.0]]},

	{"id":"bank_side_echo", "family":"bank", "name":"Eco Lateral", "cue":[235.0,170.0], "slots":[[675.0,330.0],[800.0,125.0],[800.0,375.0],[535.0,250.0],[680.0,120.0],[845.0,250.0]], "blockers":[[450.0,250.0],[610.0,250.0],[745.0,250.0]]},
	{"id":"bank_corner_return", "family":"bank", "name":"Retorno de Canto", "cue":[245.0,375.0], "slots":[[760.0,105.0],[845.0,250.0],[690.0,390.0],[555.0,145.0],[805.0,405.0],[520.0,330.0]], "blockers":[[475.0,260.0],[635.0,255.0],[750.0,320.0]]},
	{"id":"bank_mirror", "family":"bank", "name":"Mesa Espelhada", "cue":[220.0,250.0], "slots":[[720.0,100.0],[720.0,400.0],[855.0,185.0],[855.0,315.0],[560.0,115.0],[560.0,385.0]], "blockers":[[465.0,250.0],[650.0,250.0],[790.0,250.0]]},
	{"id":"bank_double_rail", "family":"bank", "name":"Trilho Duplo", "cue":[210.0,135.0], "slots":[[790.0,370.0],[850.0,110.0],[650.0,390.0],[545.0,245.0],[730.0,120.0],[875.0,255.0]], "blockers":[[465.0,205.0],[625.0,275.0],[760.0,300.0]]},
	{"id":"bank_closed_angle", "family":"bank", "name":"Ângulo Fechado", "cue":[260.0,250.0], "slots":[[820.0,85.0],[820.0,415.0],[690.0,250.0],[525.0,100.0],[525.0,400.0],[875.0,250.0]], "blockers":[[460.0,250.0],[610.0,180.0],[610.0,320.0]]},

	{"id":"spin_precise_stop", "family":"spin_control", "name":"Freio Preciso", "cue":[225.0,250.0], "slots":[[760.0,90.0],[760.0,410.0],[845.0,250.0],[600.0,125.0],[600.0,375.0],[700.0,250.0]], "blockers":[[500.0,170.0],[500.0,330.0],[680.0,330.0]], "zones":[[520.0,250.0],[625.0,250.0],[440.0,250.0]]},
	{"id":"spin_long_draw", "family":"spin_control", "name":"Puxada Longa", "cue":[230.0,250.0], "slots":[[835.0,90.0],[835.0,410.0],[720.0,250.0],[565.0,115.0],[565.0,385.0],[885.0,250.0]], "blockers":[[475.0,175.0],[475.0,325.0],[650.0,335.0]], "zones":[[380.0,250.0],[470.0,250.0],[560.0,250.0]]},
	{"id":"spin_controlled_follow", "family":"spin_control", "name":"Avanço Controlado", "cue":[205.0,250.0], "slots":[[585.0,105.0],[585.0,395.0],[700.0,250.0],[825.0,110.0],[825.0,390.0],[880.0,250.0]], "blockers":[[450.0,160.0],[450.0,340.0],[765.0,335.0]], "zones":[[790.0,250.0],[725.0,160.0],[725.0,340.0]]},
	{"id":"spin_lateral_release", "family":"spin_control", "name":"Desvio Lateral", "cue":[240.0,365.0], "slots":[[770.0,95.0],[835.0,245.0],[665.0,155.0],[550.0,325.0],[785.0,405.0],[885.0,390.0]], "blockers":[[485.0,220.0],[630.0,285.0],[740.0,220.0]], "zones":[[455.0,120.0],[560.0,250.0],[650.0,380.0]]},
	{"id":"spin_control_arc", "family":"spin_control", "name":"Arco de Controle", "cue":[250.0,250.0], "slots":[[485.0,90.0],[650.0,115.0],[790.0,205.0],[790.0,350.0],[610.0,405.0],[460.0,350.0]], "blockers":[[530.0,250.0],[675.0,250.0],[745.0,145.0]], "zones":[[440.0,205.0],[610.0,325.0],[720.0,250.0]]},
]

static func family_data(family_id: String) -> Dictionary:
	for family: Dictionary in FAMILIES:
		if String(family.get("id", "")) == family_id:
			return family
	return FAMILIES[0]

static func grammars_for(family_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for grammar: Dictionary in GRAMMARS:
		if String(grammar.get("family", "")) == family_id:
			result.append(grammar)
	return result

static func grammar_data(grammar_id: String) -> Dictionary:
	for grammar: Dictionary in GRAMMARS:
		if String(grammar.get("id", "")) == grammar_id:
			return grammar
	return GRAMMARS[0]

