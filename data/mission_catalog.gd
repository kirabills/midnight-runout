class_name MissionCatalog
extends RefCounted

const CONTENT := preload("res://data/mission_content.gd")

const MODE_CONTEXTS: Array[Dictionary] = [
	{"id":"any", "label":"em atividades válidas", "short":"Circuito", "requirements":{}},
	{"id":"quick", "label":"em Partidas Rápidas", "short":"Duelo", "requirements":{"activity_in":["quick_match"]}},
	{"id":"story", "label":"no Modo História", "short":"História", "requirements":{"activity_in":["story_match"]}},
	{"id":"league", "label":"na Liga Competitiva", "short":"Liga", "requirements":{"activity_in":["league_match"]}},
	{"id":"tournament", "label":"em Torneios", "short":"Torneio", "requirements":{"activity_in":["tournament_match"]}},
	{"id":"nine", "label":"no Bola 9", "short":"Bola 9", "requirements":{"activity_in":["nine_ball"]}},
	{"id":"ten", "label":"no Bola 10", "short":"Bola 10", "requirements":{"activity_in":["ten_ball"]}},
	{"id":"odd_even", "label":"no Par ou Ímpar", "short":"Paridade", "requirements":{"activity_in":["odd_even"]}},
	{"id":"sixty_one", "label":"no Modo 61", "short":"61", "requirements":{"activity_in":["mode_61"]}},
	{"id":"clock", "label":"no Time Attack", "short":"Cronômetro", "requirements":{"activity_in":["time_attack"]}},
	{"id":"precision", "label":"no Desafio de Precisão", "short":"Precisão", "requirements":{"activity_in":["precision"]}},
	{"id":"trick", "label":"no Trick Shot", "short":"Trick Shot", "requirements":{"activity_in":["trick_shot"]}},
	{"id":"arcade", "label":"no Arcade Combo", "short":"Arcade", "requirements":{"activity_in":["arcade"]}},
	{"id":"lucky", "label":"no Bola da Sorte", "short":"Sorte", "requirements":{"activity_in":["lucky_ball"]}},
	{"id":"challenge", "label":"no Circuito Infinito", "short":"Circuito Infinito", "requirements":{"activity_in":["challenge"]}},
]

const GENERATED_OBJECTIVES: Array[Dictionary] = [
	{"id":"legal", "title":"Linha Limpa", "metric":"legal_shots", "tag":"consistencia", "text":"Execute %d tacadas legais %s"},
	{"id":"score", "title":"Conversão", "metric":"scoring_shots", "tag":"precisao", "text":"Converta %d tacadas em encaçapadas válidas %s"},
	{"id":"banks", "title":"Ângulo Vivo", "metric":"bank_pots", "tag":"tabela", "text":"Encaçape %d bolas após elas tocarem uma tabela %s"},
	{"id":"kicks", "title":"Rota Indireta", "metric":"kick_pots", "tag":"tabela", "text":"Converta %d tacadas em que a branca toca a tabela antes da primeira bola %s"},
	{"id":"spin", "title":"Giro Aplicado", "metric":"spin_pots", "tag":"efeito", "text":"Encaçape %d bolas usando efeito perceptível na branca %s"},
	{"id":"power", "title":"Pulso Firme", "metric":"power_pots", "tag":"potencia", "text":"Encaçape %d bolas com força de tacada alta %s"},
	{"id":"soft", "title":"Peso de Seda", "metric":"soft_pots", "tag":"controle", "text":"Encaçape %d bolas com força baixa %s"},
	{"id":"center", "title":"Centro de Comando", "metric":"center_control_shots", "tag":"posicionamento", "text":"Finalize %d tacadas de pontuação deixando a branca na zona central %s"},
	{"id":"multi", "title":"Mesa Aberta", "metric":"multi_ball_shots", "tag":"sequencia", "text":"Converta %d tacadas com duas ou mais bolas encaçapadas %s"},
	{"id":"break", "title":"Saída Produtiva", "metric":"break_pots", "tag":"quebra", "text":"Encaçape %d bolas em saídas legais %s"},
	{"id":"rails", "title":"Leitura de Tabelas", "metric":"rail_contacts", "tag":"tabela", "text":"Some %d contatos de bolas numeradas com as tabelas %s"},
	{"id":"dry", "title":"Tranca Legal", "metric":"dry_shots", "tag":"defesa", "text":"Execute %d tacadas legais sem encaçapar, levando a jogada até uma tabela %s"},
	{"id":"balls", "title":"Produção de Mesa", "metric":"player_balls", "tag":"finalizacao", "text":"Encaçape %d bolas %s"},
]

const GENERATED_RESTRICTIONS: Array[Dictionary] = [
	{"id":"open", "suffix":".", "requirements":{}},
	{"id":"clean", "suffix":", em partidas nas quais você não cometa faltas.", "requirements":{"max":{"fouls":0}}},
	{"id":"safe_cue", "suffix":", sem encaçapar a branca nessas partidas.", "requirements":{"max":{"scratches":0}}},
	{"id":"victory", "suffix":", contando somente partidas vencidas.", "requirements":{"won":true}},
]

static func definitions() -> Array[Dictionary]:
	var result: Array[Dictionary] = CONTENT.all()
	for definition: Dictionary in result:
		if not definition.has("reward"):
			definition.reward = reward_for(String(definition.category), String(definition.difficulty), String(definition.id).hash())
	return result

static func generated_candidates(category: String, period: String, amount: int = 64) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var category_index := ["daily", "weekly", "monthly"].find(category)
	if category_index < 0:
		return result
	var total_combinations := generated_combination_count()
	var start := posmod((category + ":" + period).hash(), total_combinations)
	var stride := 97
	for offset: int in range(amount * 2):
		var combination := posmod(start + offset * stride, total_combinations)
		var tier := combination % 3
		combination = floori(float(combination) / 3.0)
		var restriction: Dictionary = GENERATED_RESTRICTIONS[combination % GENERATED_RESTRICTIONS.size()]
		combination = floori(float(combination) / float(GENERATED_RESTRICTIONS.size()))
		var context: Dictionary = MODE_CONTEXTS[combination % MODE_CONTEXTS.size()]
		combination = floori(float(combination) / float(MODE_CONTEXTS.size()))
		var objective: Dictionary = GENERATED_OBJECTIVES[combination % GENERATED_OBJECTIVES.size()]
		if not _combination_is_valid(objective, context, restriction):
			continue
		var target := _generated_target(String(objective.metric), category_index, tier)
		var requirements: Dictionary = Dictionary(context.requirements).duplicate(true)
		_merge_requirements(requirements, restriction.requirements)
		var difficulty: String = ["easy", "medium", "hard"][tier]
		var semantic := "gen:%s:%s:%s" % [objective.id, context.id, restriction.id]
		result.append({
			"id":"gen_%s_%s_%s_%s_%d" % [category, objective.id, context.id, restriction.id, tier],
			"category":category, "title":"%s · %s" % [objective.title, context.short],
			"description":(String(objective.text) % [target, context.label]) + String(restriction.suffix),
			"kind":"sum", "metric":objective.metric, "target":target,
			"requirements":requirements, "tags":[objective.tag, context.id, "generated"],
			"semantic":semantic, "difficulty":difficulty,
			"reward":reward_for(category, difficulty, semantic.hash()), "generated":true,
		})
		if result.size() >= amount:
			break
	return result

static func generated_combination_count() -> int:
	return GENERATED_OBJECTIVES.size() * MODE_CONTEXTS.size() * GENERATED_RESTRICTIONS.size() * 3

static func generated_valid_combination_count() -> int:
	var count := 0
	for objective: Dictionary in GENERATED_OBJECTIVES:
		for context: Dictionary in MODE_CONTEXTS:
			for restriction: Dictionary in GENERATED_RESTRICTIONS:
				if _combination_is_valid(objective, context, restriction):
					count += 3
	return count

static func reward_for(category: String, difficulty: String, reward_seed: int) -> Dictionary:
	var tier: int = int({"easy":0, "medium":1, "hard":2, "master":3}.get(difficulty, 1))
	var coin_table: Array = {"daily":[18, 25, 34, 42], "weekly":[90, 125, 170, 220], "monthly":[260, 360, 480, 650], "achievements":[40, 75, 130, 220]}.get(category, [20, 30, 40, 50])
	var xp_table: Array = {"daily":[8, 12, 18, 24], "weekly":[35, 55, 80, 110], "monthly":[100, 150, 220, 320], "achievements":[20, 35, 60, 100]}.get(category, [10, 20, 30, 40])
	var base_coins := int(coin_table[tier])
	var base_xp := int(xp_table[tier])
	match posmod(reward_seed, 3):
		0: return {"type":"coins", "amount":base_coins, "label":"%d moedas" % base_coins}
		1: return {"type":"xp", "amount":base_xp, "label":"%d XP" % base_xp}
		_: return {"type":"bundle", "coins":roundi(base_coins * 0.65), "xp":roundi(base_xp * 0.65), "label":"%d moedas + %d XP" % [roundi(base_coins * 0.65), roundi(base_xp * 0.65)]}

static func _generated_target(metric: String, category_index: int, tier: int) -> int:
	var bases: Dictionary = {"legal_shots":8, "scoring_shots":3, "bank_pots":1, "kick_pots":1, "spin_pots":2, "power_pots":2, "soft_pots":2, "center_control_shots":2, "multi_ball_shots":1, "break_pots":1, "rail_contacts":8, "dry_shots":2, "player_balls":6}
	var periods: int = [1, 5, 16][category_index]
	return maxi(1, int(bases.get(metric, 2)) * periods + tier * maxi(1, floori(float(periods) / 2.0)))

static func _combination_is_valid(objective: Dictionary, context: Dictionary, restriction: Dictionary) -> bool:
	if context.id in ["clock", "precision", "trick", "arcade", "lucky", "challenge"] and objective.id in ["break", "dry"]:
		return false
	if objective.id == "kicks" and context.id == "clock":
		return false
	if objective.id == "dry" and restriction.id == "victory":
		return false
	return true

static func _merge_requirements(target: Dictionary, addition: Dictionary) -> void:
	for key: String in addition:
		if addition[key] is Dictionary and target.get(key, {}) is Dictionary:
			var merged: Dictionary = Dictionary(target.get(key, {})).duplicate(true)
			merged.merge(addition[key], true)
			target[key] = merged
		else:
			target[key] = addition[key]
