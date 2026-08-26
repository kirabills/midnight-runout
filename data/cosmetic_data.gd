class_name CosmeticData
extends RefCounted

const CATEGORIES: Array[Dictionary] = [
	{"id":"cue", "label":"TACOS", "slot":"cue"},
	{"id":"table", "label":"MESAS", "slot":"table"},
	{"id":"cloth", "label":"TECIDOS", "slot":"cloth"},
	{"id":"balls", "label":"BOLAS", "slot":"balls"},
	{"id":"effects", "label":"EFEITOS", "slots":["shot_effect", "ball_effect", "pocket_effect", "trajectory"]},
]

const RARITIES := {
	"common":{"label":"COMUM", "color":"#b8bfd0"},
	"uncommon":{"label":"INCOMUM", "color":"#63d58b"},
	"rare":{"label":"RARO", "color":"#58a6ff"},
	"epic":{"label":"ÉPICO", "color":"#bd79ff"},
	"legendary":{"label":"LENDÁRIO", "color":"#f2c451"},
	"mythic":{"label":"MÍTICO", "color":"#ff6f91"},
}

const ITEMS: Array[Dictionary] = [
	# Preserva exatamente a apresentação anterior até o jogador escolher uma skin.
	{"id":"cue_equipment", "name":"Visual do equipamento", "category":"cue", "rarity":"common", "description":"Usa a aparência do taco equipado no sistema original.", "icon":"│", "price":0, "currency":"coins", "unlock":{"type":"default"}, "visual":{"use_equipment":true}, "effects":[], "set_id":""},

	{"id":"table_original", "name":"Mesa do ambiente", "category":"table", "rarity":"common", "description":"Mantém a estrutura visual original de cada ambiente.", "icon":"▭", "price":0, "currency":"coins", "unlock":{"type":"default"}, "visual":{"use_region":true}, "effects":[], "set_id":""},
	{"id":"table_modern", "name":"Mesa Moderna", "category":"table", "rarity":"uncommon", "description":"Chassi grafite com detalhes frios.", "icon":"▭", "price":3800, "currency":"coins", "unlock":{}, "visual":{"rail":"#303848", "accent":"#8fc9e8", "style":"modern"}, "effects":[], "set_id":""},
	{"id":"table_luxury", "name":"Mesa Luxuosa", "category":"table", "rarity":"rare", "description":"Madeira nobre e marcações douradas.", "icon":"▭", "price":7800, "currency":"coins", "unlock":{}, "visual":{"rail":"#5c3525", "accent":"#e6c26a", "style":"luxury"}, "effects":[], "set_id":""},
	{"id":"table_neon", "name":"Mesa Neon", "category":"table", "rarity":"epic", "description":"Chassi escuro com recortes ciano.", "icon":"▭", "price":11800, "currency":"coins", "unlock":{}, "visual":{"rail":"#151a35", "accent":"#35f2ff", "style":"neon"}, "effects":["neon"], "set_id":"neon"},
	{"id":"table_gold", "name":"Mesa Dourada", "category":"table", "rarity":"legendary", "description":"Estrutura cerimonial dourada.", "icon":"▭", "price":16800, "currency":"coins", "unlock":{}, "visual":{"rail":"#735820", "accent":"#ffe08a", "style":"gold"}, "effects":[], "set_id":""},
	{"id":"table_cosmic", "name":"Mesa Cósmica", "category":"table", "rarity":"mythic", "description":"Estrutura violeta com pontos estelares.", "icon":"▭", "price":0, "currency":"achievement", "unlock":{"type":"career_rank", "value":10, "label":"Alcance o Top 10 mundial na Carreira"}, "visual":{"rail":"#24174d", "accent":"#d982ff", "style":"cosmic"}, "effects":["cosmic"], "set_id":"cosmic", "tags":["featured"]},

	{"id":"cloth_original", "name":"Tecido do ambiente", "category":"cloth", "rarity":"common", "description":"Mantém a cor do ambiente escolhido.", "icon":"▰", "price":0, "currency":"coins", "unlock":{"type":"default"}, "visual":{"use_region":true}, "effects":[], "set_id":""},
	{"id":"cloth_green", "name":"Verde Clássico", "category":"cloth", "rarity":"common", "description":"Verde tradicional de salão.", "icon":"▰", "price":1200, "currency":"coins", "unlock":{}, "visual":{"felt":"#16715b", "style":"classic"}, "effects":[], "set_id":""},
	{"id":"cloth_blue", "name":"Azul Profissional", "category":"cloth", "rarity":"uncommon", "description":"Azul limpo para ótima leitura das bolas.", "icon":"▰", "price":2600, "currency":"coins", "unlock":{}, "visual":{"felt":"#176aa0", "style":"classic"}, "effects":[], "set_id":"ice"},
	{"id":"cloth_red", "name":"Vermelho Fogo", "category":"cloth", "rarity":"rare", "description":"Tecido rubro do conjunto Fogo.", "icon":"▰", "price":4800, "currency":"coins", "unlock":{}, "visual":{"felt":"#852f32", "style":"ember"}, "effects":[], "set_id":"fire"},
	{"id":"cloth_black", "name":"Preto Carbono", "category":"cloth", "rarity":"rare", "description":"Carbono escuro com contraste preservado.", "icon":"▰", "price":5200, "currency":"coins", "unlock":{}, "visual":{"felt":"#252b35", "style":"carbon"}, "effects":[], "set_id":""},
	{"id":"cloth_purple", "name":"Roxo Imperial", "category":"cloth", "rarity":"epic", "description":"Roxo profundo de torneio especial.", "icon":"▰", "price":7600, "currency":"coins", "unlock":{}, "visual":{"felt":"#563777", "style":"classic"}, "effects":[], "set_id":"cosmic"},
	{"id":"cloth_neon", "name":"Azul Neon", "category":"cloth", "rarity":"epic", "description":"Azul escuro com acabamento ciano.", "icon":"▰", "price":8600, "currency":"coins", "unlock":{}, "visual":{"felt":"#0c5368", "style":"neon"}, "effects":["neon"], "set_id":"neon"},

	{"id":"balls_classic", "name":"Bolas Clássicas", "category":"balls", "rarity":"common", "description":"Visual original com máxima legibilidade.", "icon":"●", "price":0, "currency":"coins", "unlock":{"type":"default"}, "visual":{"skin":"classic", "tint":"#ffffff", "tint_strength":0.0, "metallic":0.0, "emission":0.0}, "effects":[], "set_id":""},
	{"id":"balls_metal", "name":"Bolas Metálicas", "category":"balls", "rarity":"rare", "description":"Reflexo metálico sutil sem mudar raio ou massa.", "icon":"●", "price":6200, "currency":"coins", "unlock":{}, "visual":{"skin":"metal", "tint":"#cfe1ef", "tint_strength":0.12, "metallic":0.75, "emission":0.0}, "effects":[], "set_id":""},
	{"id":"balls_neon", "name":"Bolas Neon", "category":"balls", "rarity":"epic", "description":"Contorno luminoso com números preservados.", "icon":"●", "price":9800, "currency":"coins", "unlock":{}, "visual":{"skin":"neon", "tint":"#79f7ff", "tint_strength":0.13, "metallic":0.15, "emission":0.34}, "effects":["neon"], "set_id":"neon"},
	{"id":"balls_fire", "name":"Bolas de Fogo", "category":"balls", "rarity":"legendary", "description":"Aura âmbar discreta em qualidade alta.", "icon":"●", "price":14200, "currency":"coins", "unlock":{}, "visual":{"skin":"fire", "tint":"#ffad72", "tint_strength":0.12, "metallic":0.0, "emission":0.30}, "effects":["fire"], "set_id":"fire"},
	{"id":"balls_ice", "name":"Bolas de Gelo", "category":"balls", "rarity":"legendary", "description":"Brilho frio e aparência cristalina.", "icon":"●", "price":14200, "currency":"coins", "unlock":{}, "visual":{"skin":"ice", "tint":"#bcecff", "tint_strength":0.14, "metallic":0.35, "emission":0.24}, "effects":["ice"], "set_id":"ice"},
	{"id":"balls_cosmic", "name":"Bolas Cósmicas", "category":"balls", "rarity":"mythic", "description":"Aura violeta de baixa intensidade.", "icon":"●", "price":21000, "currency":"coins", "unlock":{}, "visual":{"skin":"cosmic", "tint":"#d6a6ff", "tint_strength":0.14, "metallic":0.2, "emission":0.38}, "effects":["cosmic"], "set_id":"cosmic"},

	{"id":"shot_none", "name":"Tacada sem efeito", "category":"shot_effect", "rarity":"common", "description":"Sem partículas cosméticas na tacada.", "icon":"—", "price":0, "currency":"coins", "unlock":{"type":"default"}, "visual":{"effect":"none", "color":"#ffffff"}, "effects":[], "set_id":""},
	{"id":"shot_neon", "name":"Rastro Neon", "category":"shot_effect", "rarity":"epic", "description":"Pulso ciano no instante da tacada.", "icon":"ϟ", "price":7200, "currency":"coins", "unlock":{}, "visual":{"effect":"neon", "color":"#35f2ff"}, "effects":["neon"], "set_id":"neon"},
	{"id":"shot_fire", "name":"Tacada Flamejante", "category":"shot_effect", "rarity":"legendary", "description":"Faíscas âmbar no impacto da branca.", "icon":"🔥", "price":10500, "currency":"coins", "unlock":{}, "visual":{"effect":"fire", "color":"#ff8b35"}, "effects":["fire"], "set_id":"fire"},
	{"id":"shot_ice", "name":"Tacada Congelante", "category":"shot_effect", "rarity":"legendary", "description":"Fragmentos frios desenhados por evento.", "icon":"❄", "price":10500, "currency":"coins", "unlock":{}, "visual":{"effect":"ice", "color":"#bcecff"}, "effects":["ice"], "set_id":"ice"},
	{"id":"shot_cosmic", "name":"Pulso Estelar", "category":"shot_effect", "rarity":"mythic", "description":"Pequenas estrelas na tacada.", "icon":"✧", "price":15800, "currency":"coins", "unlock":{}, "visual":{"effect":"cosmic", "color":"#dc8cff"}, "effects":["cosmic"], "set_id":"cosmic"},

	{"id":"ball_fx_none", "name":"Movimento limpo", "category":"ball_effect", "rarity":"common", "description":"Sem aura adicional nas bolas.", "icon":"○", "price":0, "currency":"coins", "unlock":{"type":"default"}, "visual":{"effect":"none", "color":"#ffffff"}, "effects":[], "set_id":""},
	{"id":"ball_fx_energy", "name":"Aura de Energia", "category":"ball_effect", "rarity":"rare", "description":"Pulso curto em colisões fortes.", "icon":"◎", "price":5200, "currency":"coins", "unlock":{}, "visual":{"effect":"energy", "color":"#75f2ff"}, "effects":["energy"], "set_id":""},

	{"id":"pocket_none", "name":"Caçapa limpa", "category":"pocket_effect", "rarity":"common", "description":"Mantém o efeito original de encaçapamento.", "icon":"◉", "price":0, "currency":"coins", "unlock":{"type":"default"}, "visual":{"effect":"none", "color":"#ffffff"}, "effects":[], "set_id":""},
	{"id":"pocket_stars", "name":"Estrelas", "category":"pocket_effect", "rarity":"rare", "description":"Estrelas discretas ao encaçapar.", "icon":"✦", "price":4900, "currency":"coins", "unlock":{}, "visual":{"effect":"stars", "color":"#ffe08a"}, "effects":["stars"], "set_id":""},
	{"id":"pocket_neon", "name":"Caçapa Neon", "category":"pocket_effect", "rarity":"epic", "description":"Anel ciano acionado somente na caçapa.", "icon":"◉", "price":7200, "currency":"coins", "unlock":{}, "visual":{"effect":"neon", "color":"#35f2ff"}, "effects":["neon"], "set_id":"neon"},
	{"id":"pocket_fire", "name":"Caçapa de Fogo", "category":"pocket_effect", "rarity":"legendary", "description":"Explosão curta de faíscas âmbar.", "icon":"◉", "price":9800, "currency":"coins", "unlock":{}, "visual":{"effect":"fire", "color":"#ff8b35"}, "effects":["fire"], "set_id":"fire"},
	{"id":"pocket_ice", "name":"Caçapa de Gelo", "category":"pocket_effect", "rarity":"legendary", "description":"Fragmentos frios de curta duração.", "icon":"◉", "price":9800, "currency":"coins", "unlock":{}, "visual":{"effect":"ice", "color":"#bcecff"}, "effects":["ice"], "set_id":"ice"},
	{"id":"pocket_cosmic", "name":"Vórtice Cósmico", "category":"pocket_effect", "rarity":"mythic", "description":"Pulso violeta e estrelas leves.", "icon":"◉", "price":14800, "currency":"coins", "unlock":{}, "visual":{"effect":"cosmic", "color":"#dc8cff"}, "effects":["cosmic"], "set_id":"cosmic"},

	{"id":"trajectory_default", "name":"Mira Original", "category":"trajectory", "rarity":"common", "description":"Mantém as cores informativas originais.", "icon":"⌁", "price":0, "currency":"coins", "unlock":{"type":"default"}, "visual":{"glow":"#ffffff", "strength":0.0}, "effects":[], "set_id":""},
	{"id":"trajectory_neon", "name":"Contorno Neon", "category":"trajectory", "rarity":"rare", "description":"Brilho ciano secundário sem esconder estados válidos.", "icon":"⌁", "price":4200, "currency":"coins", "unlock":{}, "visual":{"glow":"#35f2ff", "strength":0.38}, "effects":["neon"], "set_id":"neon"},
	{"id":"trajectory_gold", "name":"Contorno Dourado", "category":"trajectory", "rarity":"epic", "description":"Brilho dourado atrás da mira informativa.", "icon":"⌁", "price":6800, "currency":"coins", "unlock":{}, "visual":{"glow":"#ffe08a", "strength":0.42}, "effects":["gold"], "set_id":""},
]

const SETS: Array[Dictionary] = [
	# `cue_id` aponta para o catálogo de tacos já existente, evitando duplicação.
	{"id":"neon", "name":"KIT NEON", "cue_id":"cue_09", "items":["table_neon", "cloth_neon", "balls_neon", "shot_neon", "pocket_neon", "trajectory_neon"]},
	{"id":"fire", "name":"SET FOGO", "cue_id":"cue_05", "items":["cloth_red", "balls_fire", "shot_fire", "pocket_fire"]},
	{"id":"ice", "name":"SET GELO", "cue_id":"cue_24", "items":["cloth_blue", "balls_ice", "shot_ice", "pocket_ice"]},
	{"id":"cosmic", "name":"SET CÓSMICO", "cue_id":"cue_28", "items":["table_cosmic", "cloth_purple", "balls_cosmic", "shot_cosmic", "pocket_cosmic"]},
]

const DEFAULT_OWNED: Array[String] = ["cue_equipment", "table_original", "cloth_original", "balls_classic", "shot_none", "ball_fx_none", "pocket_none", "trajectory_default"]
const DEFAULT_EQUIPPED := {"cue":"cue_equipment", "table":"table_original", "cloth":"cloth_original", "balls":"balls_classic", "shot_effect":"shot_none", "ball_effect":"ball_fx_none", "pocket_effect":"pocket_none", "trajectory":"trajectory_default"}

static var _by_id: Dictionary = {}

static func item(item_id: String) -> Dictionary:
	_build_index()
	return Dictionary(_by_id.get(item_id, {}))

static func items_for(category: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var category_slots: Array = [category]
	if category == "effects":
		category_slots = ["shot_effect", "ball_effect", "pocket_effect", "trajectory"]
	for definition in ITEMS:
		if category_slots.has(String(definition.category)):
			result.append(definition)
	return result

static func category_for_item(item_id: String) -> String:
	return String(item(item_id).get("category", ""))

static func defaults() -> Dictionary:
	return {
		"version":1,
		"owned":DEFAULT_OWNED.duplicate(),
		"equipped":DEFAULT_EQUIPPED.duplicate(true),
		"effects_enabled":true,
		"quality":"auto",
		"completed_sets":[],
	}

static func rarity_label(rarity_id: String) -> String:
	return String(Dictionary(RARITIES.get(rarity_id, RARITIES.common)).label)

static func rarity_color(rarity_id: String) -> Color:
	return Color(String(Dictionary(RARITIES.get(rarity_id, RARITIES.common)).color))

static func _build_index() -> void:
	if not _by_id.is_empty():
		return
	for definition in ITEMS:
		_by_id[String(definition.id)] = definition
