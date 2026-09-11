class_name ProceduralChallengeGenerator
extends RefCounted

const MAX_GENERATION_ATTEMPTS := 24
const FAMILY_CATALOG := preload("res://challenge/challenge_family_catalog.gd")
const SECTOR_PLANNER := preload("res://challenge/challenge_sector_planner.gd")
const NOVELTY := preload("res://challenge/challenge_novelty.gd")
const METRICS := preload("res://challenge/challenge_metrics.gd")

static func generate(seed_value: int, sector: int, layer: int, kind: String, recent_fingerprints: Array = [], requested_plan: Dictionary = {}) -> Dictionary:
	for attempt in range(MAX_GENERATION_ATTEMPTS):
		var candidate_seed: int = seed_value + attempt * 7919
		var candidate: Dictionary = _build(candidate_seed, sector, layer, kind, requested_plan)
		var validation: Dictionary = ChallengeValidator.validate(candidate)
		if bool(validation.get("valid", false)) and NOVELTY.acceptable(candidate, recent_fingerprints):
			candidate["generation_attempt"] = attempt
			return candidate
	var fallback: Dictionary = _safe_fallback(seed_value, sector, layer, kind, requested_plan)
	fallback["generation_attempt"] = MAX_GENERATION_ATTEMPTS
	return fallback

static func daily_seed(date_key: String) -> int:
	return absi(hash("midnight-runout:daily:%s" % date_key))

static func _build(seed_value: int, sector: int, layer: int, kind: String, requested_plan: Dictionary = {}) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(hash("challenge-mastery:%d" % seed_value))
	var node_plan: Dictionary = requested_plan.duplicate(true)
	if node_plan.is_empty():
		var sector_plan: Dictionary = SECTOR_PLANNER.plan(seed_value, sector)
		var fallback_route: int = posmod(hash("%d:route" % seed_value), SECTOR_PLANNER.ROUTES.size())
		node_plan = SECTOR_PLANNER.node_plan(sector_plan, layer, fallback_route, 3, kind)
	var family_id: String = String(node_plan.get("family_id", "precision"))
	if family_id not in FAMILY_CATALOG.FAMILY_IDS:
		family_id = "precision"
	var route_id: String = String(node_plan.get("route_id", "control"))
	var difficulty: Dictionary = ChallengeDifficulty.for_node(sector, layer, kind, seed_value, route_id, family_id)
	var support_family: String = String(node_plan.get("support_family", ""))
	if kind == "boss" and support_family == "time_control" and int(difficulty.get("time_limit", 0)) <= 0:
		difficulty["time_limit"] = maxi(45, 78 - int(difficulty.get("pressure", 3)) * 5)
	var grammars: Array[Dictionary] = FAMILY_CATALOG.grammars_for(family_id)
	var grammar: Dictionary = grammars[rng.randi_range(0, grammars.size() - 1)]
	var ball_count: int = int(difficulty.get("ball_count", 2))
	var target_numbers: Array[int] = _pick_target_numbers(rng, ball_count)
	var balls: Array[Dictionary] = []
	var slots: Array = grammar.get("slots", [])
	for index in range(ball_count):
		var slot: Array = slots[index % slots.size()]
		var jitter := Vector2(rng.randf_range(-4.0, 4.0), rng.randf_range(-4.0, 4.0))
		balls.append({"number":target_numbers[index], "target":true, "position":[float(slot[0]) + jitter.x, float(slot[1]) + jitter.y]})
	var obstacle_count: int = int(difficulty.get("obstacle_count", 1))
	var obstacles: Array[Dictionary] = _build_static_obstacles(rng, grammar.get("blockers", []), obstacle_count)
	var modifiers: Array[String] = _family_modifiers(family_id, route_id, int(difficulty.get("modifier_count", 0)), obstacle_count, support_family if kind == "boss" else "")
	var sector_rule: String = String(node_plan.get("sector_rule", "steady_line"))
	var target_zone: Dictionary = _target_zone(rng, grammar, family_id, difficulty, route_id)
	var require_target_zone: bool = family_id in ["cue_control", "spin_control"]
	if target_zone.is_empty() and support_family == "cue_control":
		target_zone = _required_control_zone(rng, difficulty, route_id)
		require_target_zone = true
	var bonus_zone: Dictionary = _bonus_zone(rng, sector_rule, target_zone)
	var required_pocket := -1
	var time_bonus_per_pot := 0.0
	if family_id == "time_control":
		time_bonus_per_pot = 4.0 + (2.0 if route_id == "control" else (1.0 if route_id == "technique" else 0.0))
	elif support_family == "time_control":
		time_bonus_per_pot = 3.0
	elif sector_rule == "pulse_clock" and int(difficulty.get("time_limit", 0)) > 0:
		time_bonus_per_pot = 3.0
	var objective: String = _objective_text(family_id, target_numbers, target_zone, int(difficulty.get("shot_limit", 1)), time_bonus_per_pot)
	if kind == "boss" and not support_family.is_empty():
		objective += " " + _support_requirement_text(support_family)
	var failure_condition: String = _failure_condition(family_id, route_id)
	if kind == "boss" and support_family == "cue_control":
		failure_condition += " A branca também precisa terminar dentro da zona."
	elif kind == "boss" and support_family == "time_control":
		failure_condition += " O relógio também encerra o exame."
	var star_criteria: Array[String] = _star_criteria(family_id, difficulty, target_zone)
	if require_target_zone and family_id not in ["cue_control", "spin_control"]:
		star_criteria[0] = String(star_criteria[0]) + " e terminar dentro da zona"
	var family: Dictionary = FAMILY_CATALOG.family_data(family_id)
	var route: Dictionary = SECTOR_PLANNER.route_data(route_id)
	var risk_multiplier: float = float(route.get("risk", 1.0))
	if kind == "elite":
		risk_multiplier += 0.16
	elif kind == "boss":
		risk_multiplier += 0.30
	var bounded_sector: int = mini(maxi(sector - 1, 0), 12)
	var base_reward: int = roundi((20.0 + bounded_sector * 2.5 + layer * 1.5) * float(route.get("reward", 1.0)))
	var xp_reward: int = roundi((9.0 + bounded_sector * 1.2 + layer) * float(route.get("reward", 1.0)))
	if kind == "elite":
		base_reward = roundi(base_reward * 1.35)
		xp_reward = roundi(xp_reward * 1.25)
	elif kind == "boss":
		base_reward = roundi(base_reward * 1.75)
		xp_reward = roundi(xp_reward * 1.55)
	var display_name: String = String(grammar.get("name", family.get("name", "Desafio")))
	if kind == "boss":
		display_name = "Exame Final • %s" % display_name
	var challenge: Dictionary = {
		"seed":seed_value, "sector":sector, "layer":layer, "kind":kind,
		"type":family_id, "family_id":family_id, "family_name":String(family.get("name", "Corte Cirúrgico")),
		"support_family":support_family,
		"name":display_name, "icon":String(family.get("icon", "◎")), "objective":objective,
		"category":String(family.get("category", "Precisão")), "hint":_hint(family_id),
		"role":String(node_plan.get("role", "prática")), "route_id":route_id,
		"route_name":String(node_plan.get("route_name", route.get("name", "Controle"))),
		"route_label":String(node_plan.get("route_label", route.get("label", "CONTROLE"))),
		"route_color":String(node_plan.get("route_color", route.get("color", "#58e39b"))),
		"sector_rule":sector_rule, "sector_rule_name":SECTOR_PLANNER.rule_name(sector_rule),
		"sector_rule_description":SECTOR_PLANNER.rule_description(sector_rule),
		"required_pocket":required_pocket, "rules_version":5,
		"grammar":String(grammar.get("id", "precision_horizon")), "template":String(grammar.get("id", "precision_horizon")),
		"difficulty":difficulty, "rating":float(difficulty.get("rating", 1.0)),
		"shot_limit":int(difficulty.get("shot_limit", 3)), "time_limit":int(difficulty.get("time_limit", 0)),
		"time_bonus_per_pot":time_bonus_per_pot, "par_shots":int(difficulty.get("par_shots", ball_count + 1)),
		"perfect_shots":int(difficulty.get("perfect_shots", ball_count)), "modifiers":modifiers,
		"risk_multiplier":snappedf(risk_multiplier, 0.01), "failure_condition":failure_condition,
		"star_criteria":star_criteria,
		"reward":{"coins":base_reward, "xp":xp_reward},
		"layout":{"cue":Array(grammar.get("cue", [220.0, 250.0])).duplicate(), "balls":balls, "obstacles":obstacles},
		"target_zone":target_zone, "require_target_zone":require_target_zone, "bonus_zone":bonus_zone,
		"target_numbers":target_numbers, "obstacle_count":obstacles.size(),
	}
	challenge["signature"] = NOVELTY.fingerprint(challenge)
	challenge["semantic_key"] = NOVELTY.semantic_key(challenge)
	return challenge

static func _family_modifiers(family_id: String, route_id: String, requested_count: int, obstacle_count: int, support_family: String = "") -> Array[String]:
	var result: Array[String] = []
	match family_id:
		"sequence": result.append("order_required")
		"bank": result.append("bank_required")
		"spin_control": result.append("spin_required")
	if route_id == "pressure" and family_id in ["time_control", "sequence"] and not result.has("pot_each_shot"):
		result.append("pot_each_shot")
	elif route_id == "technique" and family_id == "precision" and requested_count > result.size():
		result.append("no_guide")
	if obstacle_count > 0 and (support_family == "precision" or (route_id == "technique" and family_id == "precision")) and result.size() < 2:
		result.append("no_obstacle_contact")
	var support_modifier: String = {
		"sequence":"order_required",
		"bank":"bank_required",
		"spin_control":"spin_required",
	}.get(support_family, "")
	if not support_modifier.is_empty() and not result.has(support_modifier):
		result.append(support_modifier)
	while result.size() > 2:
		result.pop_back()
	return result

static func _target_zone(rng: RandomNumberGenerator, grammar: Dictionary, family_id: String, difficulty: Dictionary, route_id: String) -> Dictionary:
	if family_id not in ["cue_control", "spin_control"]:
		return {}
	var zones: Array = grammar.get("zones", [])
	if zones.is_empty():
		return {}
	var center: Array = zones[rng.randi_range(0, zones.size() - 1)]
	var execution: int = int(difficulty.get("execution", 1))
	var route_adjust: float = 8.0 if route_id == "technique" else (16.0 if route_id == "pressure" else 0.0)
	var radius: float = clampf(122.0 - execution * 8.0 - route_adjust, 62.0, 112.0)
	return {"center":Array(center).duplicate(), "radius":snappedf(radius, 1.0), "color":"#58e39b"}

static func _bonus_zone(rng: RandomNumberGenerator, sector_rule: String, target_zone: Dictionary) -> Dictionary:
	if sector_rule != "position_bonus" or not target_zone.is_empty():
		return {}
	var centers: Array[Array] = [[430.0, 130.0], [430.0, 370.0], [610.0, 250.0]]
	return {"center":centers[rng.randi_range(0, centers.size() - 1)].duplicate(), "radius":105.0, "color":"#f6c85f"}

static func _required_control_zone(rng: RandomNumberGenerator, difficulty: Dictionary, route_id: String) -> Dictionary:
	var centers: Array[Array] = [[430.0, 140.0], [430.0, 360.0], [590.0, 250.0]]
	var route_adjust: float = 8.0 if route_id == "technique" else (14.0 if route_id == "pressure" else 0.0)
	var radius: float = clampf(120.0 - float(difficulty.get("execution", 1)) * 7.0 - route_adjust, 64.0, 112.0)
	return {"center":centers[rng.randi_range(0, centers.size() - 1)].duplicate(), "radius":snappedf(radius, 1.0), "color":"#58e39b"}

static func _objective_text(family_id: String, targets: Array[int], target_zone: Dictionary, shot_limit: int, time_bonus: float) -> String:
	var target_text := _number_list(targets)
	match family_id:
		"cue_control": return "Encaçape %s e faça a branca repousar dentro da zona verde." % target_text
		"time_control": return "Limpe %s antes do relógio; cada alvo devolve %.0fs." % [target_text, time_bonus]
		"sequence": return "Encaçape %s em ordem crescente e preserve a sequência." % target_text
		"bank": return "Encaçape %s usando uma tabela válida durante a prova." % target_text
		"spin_control": return "Use efeito em uma encaçapada e conduza a branca à zona verde."
	if not target_zone.is_empty():
		return "Encaçape %s e termine com a branca na zona indicada." % target_text
	return "Encaçape %s em até %d tacadas, desviando dos obstáculos estáticos." % [target_text, shot_limit]

static func _hint(family_id: String) -> String:
	return {
		"precision":"Leia primeiro a linha do alvo até a caçapa e ajuste a espessura do contato antes da força.",
		"cue_control":"Escolha o ponto de impacto pensando na posição final da branca, não apenas na encaçapada.",
		"time_control":"Decida o próximo alvo enquanto as bolas param; uma linha segura vale mais que uma correção apressada.",
		"sequence":"Planeje duas bolas à frente e deixe uma linha simples para o próximo número.",
		"bank":"Use os marcadores da tabela para comparar o ângulo de entrada com o de saída.",
		"spin_control":"Efeito abaixo puxa, acima acompanha e lateral altera a saída; use somente o necessário.",
	}.get(family_id, "Planeje a linha e a posição final da branca antes de executar.")

static func _failure_condition(family_id: String, route_id: String) -> String:
	if route_id == "pressure":
		return "O relógio, uma tacada vazia ou uma falta pode encerrar a prova."
	return {
		"cue_control":"A prova falha se a branca terminar fora da zona ou as tacadas acabarem.",
		"time_control":"A prova falha quando o relógio zera.",
		"sequence":"A prova falha ao quebrar a ordem ou terminar uma tacada sem encaçapar.",
		"bank":"A conclusão exige pelo menos uma encaçapada com tabela válida.",
		"spin_control":"A conclusão exige efeito real e a branca dentro da zona.",
	}.get(family_id, "A prova falha por falta grave ou quando as tacadas acabam.")

static func _support_requirement_text(support_family: String) -> String:
	return {
		"precision":"Não toque nos obstáculos estáticos durante o trecho de precisão.",
		"cue_control":"Depois da última bola, faça a branca repousar na zona verde.",
		"time_control":"Cada encaçapada recupera 3s enquanto o relógio avança.",
		"sequence":"Respeite também a ordem crescente dos alvos.",
		"bank":"Confirme ao menos uma encaçapada com tabela válida.",
		"spin_control":"Confirme ao menos uma encaçapada usando efeito real.",
	}.get(support_family, "Aplique também a técnica de apoio indicada.")

static func _star_criteria(family_id: String, difficulty: Dictionary, target_zone: Dictionary) -> Array[String]:
	var par_shots: int = int(difficulty.get("par_shots", 3))
	var perfect_shots: int = int(difficulty.get("perfect_shots", 2))
	if family_id in ["cue_control", "spin_control"]:
		var radius: float = float(target_zone.get("radius", 90.0))
		return ["Concluir dentro da zona", "Parar a até %.0f cm do centro em até %d tacadas" % [radius * 0.65 * METRICS.TABLE_UNIT_TO_CM, par_shots], "Parar a até %.0f cm do centro em até %d tacadas, sem falta" % [radius * 0.32 * METRICS.TABLE_UNIT_TO_CM, perfect_shots]]
	if family_id == "time_control":
		var limit: int = int(difficulty.get("time_limit", 60))
		return ["Limpar antes do relógio", "Preservar pelo menos %.0fs" % (float(limit) * 0.18), "Preservar pelo menos %.0fs, sem falta" % (float(limit) * 0.36)]
	if family_id == "bank":
		return ["Concluir com tabela válida", "Usar a tabela em até %d tacadas" % par_shots, "Usar a tabela em até %d tacadas, sem falta" % perfect_shots]
	if family_id == "sequence":
		return ["Concluir na ordem", "Concluir em até %d tacadas" % par_shots, "Concluir em até %d tacadas com sequência x3 e sem falta" % perfect_shots]
	return ["Concluir o contrato", "Concluir em até %d tacadas" % par_shots, "Concluir em até %d tacadas, sem falta" % perfect_shots]

static func _pick_target_numbers(rng: RandomNumberGenerator, count: int) -> Array[int]:
	var pool: Array[int] = []
	for number in range(1, 13):
		pool.append(number)
	for index in range(pool.size() - 1, 0, -1):
		var swap_index: int = rng.randi_range(0, index)
		var temporary: int = pool[index]
		pool[index] = pool[swap_index]
		pool[swap_index] = temporary
	var result: Array[int] = []
	for index in range(mini(count, pool.size())):
		result.append(pool[index])
	result.sort()
	return result

static func _build_static_obstacles(rng: RandomNumberGenerator, blocker_slots: Array, count: int) -> Array[Dictionary]:
	var obstacles: Array[Dictionary] = []
	for index in range(mini(count, blocker_slots.size())):
		var slot: Array = blocker_slots[index]
		var jitter := Vector2(rng.randf_range(-3.0, 3.0), rng.randf_range(-3.0, 3.0))
		obstacles.append({"id":"bumper_%d" % (index + 1), "type":"static_bumper", "position":[float(slot[0]) + jitter.x, float(slot[1]) + jitter.y], "radius":18.0})
	return obstacles

static func _number_list(numbers: Array[int]) -> String:
	var labels: Array[String] = []
	for number: int in numbers:
		labels.append("bola %d" % number)
	return ", ".join(labels)

static func _safe_fallback(seed_value: int, sector: int, layer: int, kind: String, requested_plan: Dictionary = {}) -> Dictionary:
	var node_plan: Dictionary = requested_plan.duplicate(true)
	var route_id: String = String(node_plan.get("route_id", "control"))
	var difficulty: Dictionary = ChallengeDifficulty.for_node(sector, layer, kind, seed_value, route_id, "precision")
	difficulty["ball_count"] = 2
	difficulty["obstacle_count"] = 1
	difficulty["shot_limit"] = 4
	difficulty["par_shots"] = 3
	difficulty["perfect_shots"] = 2
	var sector_rule: String = String(node_plan.get("sector_rule", "steady_line"))
	var challenge: Dictionary = {
		"seed":seed_value, "sector":sector, "layer":layer, "kind":kind,
		"type":"precision", "family_id":"precision", "family_name":"Corte Cirúrgico",
		"name":"Linha de Segurança", "icon":"◎", "category":"Precisão",
		"objective":"Encaçape as bolas 3 e 7 em até quatro tacadas.", "hint":_hint("precision"),
		"role":String(node_plan.get("role", "prática")), "route_id":route_id,
		"route_name":String(node_plan.get("route_name", "Controle")), "route_label":String(node_plan.get("route_label", "CONTROLE")),
		"route_color":String(node_plan.get("route_color", "#58e39b")), "sector_rule":sector_rule,
		"sector_rule_name":SECTOR_PLANNER.rule_name(sector_rule), "sector_rule_description":SECTOR_PLANNER.rule_description(sector_rule),
		"required_pocket":-1, "rules_version":5, "grammar":"safe_fallback", "template":"safe_fallback",
		"difficulty":difficulty, "rating":float(difficulty.get("rating", 1.0)), "shot_limit":4, "time_limit":0,
		"time_bonus_per_pot":0.0, "par_shots":3, "perfect_shots":2, "modifiers":[], "risk_multiplier":1.0,
		"failure_condition":"A prova falha por falta grave ou quando as tacadas acabam.", "star_criteria":_star_criteria("precision", difficulty, {}),
		"reward":{"coins":mini(55, 20 + sector * 2), "xp":mini(28, 9 + sector)},
		"layout":{"cue":[220.0,250.0], "balls":[{"number":3,"target":true,"position":[760.0,105.0]},{"number":7,"target":true,"position":[760.0,395.0]}], "obstacles":[{"id":"bumper_1", "type":"static_bumper", "position":[520.0,250.0], "radius":18.0}]},
		"target_zone":{}, "require_target_zone":false, "bonus_zone":{}, "target_numbers":[3,7], "obstacle_count":1,
	}
	challenge["signature"] = NOVELTY.fingerprint(challenge)
	challenge["semantic_key"] = NOVELTY.semantic_key(challenge)
	return challenge
