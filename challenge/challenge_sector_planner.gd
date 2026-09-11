class_name ChallengeSectorPlanner
extends RefCounted

const FAMILY_CATALOG := preload("res://challenge/challenge_family_catalog.gd")

const ROUTES: Array[Dictionary] = [
	{"id":"control", "name":"Controle", "label":"CONTROLE", "risk":1.0, "reward":1.0, "color":"#58e39b"},
	{"id":"technique", "name":"Técnica", "label":"TÉCNICA", "risk":1.16, "reward":1.20, "color":"#9b7cff"},
	{"id":"pressure", "name":"Pressão", "label":"PRESSÃO", "risk":1.30, "reward":1.35, "color":"#ffb84d"},
]

const ROLES: Array[String] = ["introdução", "prática", "variação", "combinação", "decisão", "preparação", "exame"]

static func plan(run_seed: int, sector: int) -> Dictionary:
	var family_index: int = posmod(sector - 1, FAMILY_CATALOG.FAMILY_IDS.size())
	var primary: String = FAMILY_CATALOG.FAMILY_IDS[family_index]
	var support_a: String = FAMILY_CATALOG.FAMILY_IDS[posmod(family_index + 2, FAMILY_CATALOG.FAMILY_IDS.size())]
	var support_b: String = FAMILY_CATALOG.FAMILY_IDS[posmod(family_index + 4, FAMILY_CATALOG.FAMILY_IDS.size())]
	var cycle_step: int = posmod(sector - 1, 4)
	var rule_ids: Array[String] = ["steady_line", "clean_streak", "position_bonus", "pulse_clock"]
	var rule_id: String = rule_ids[posmod(hash("%d:sector-rule:%d" % [run_seed, sector]), rule_ids.size())]
	var theme: Dictionary = ChallengeContent.sector_theme(run_seed, sector)
	return {
		"primary_family":primary,
		"support_families":[support_a, support_b],
		"cycle_step":cycle_step,
		"cycle_name":["INTRODUÇÃO", "DESENVOLVIMENTO", "COMBINAÇÃO", "EXAME"][cycle_step],
		"rule_id":rule_id,
		"rule_name":rule_name(rule_id),
		"rule_description":rule_description(rule_id),
		"theme":theme,
	}

static func node_plan(sector_plan: Dictionary, layer: int, column: int, count: int, kind: String) -> Dictionary:
	var route_index: int = 1 if count <= 1 else roundi(float(column) * 2.0 / float(count - 1))
	route_index = clampi(route_index, 0, ROUTES.size() - 1)
	var route: Dictionary = ROUTES[route_index]
	var primary: String = String(sector_plan.get("primary_family", "precision"))
	var supports: Array = sector_plan.get("support_families", ["sequence", "spin_control"])
	var family_id: String = primary
	if layer == 2 and route_index != 1:
		family_id = String(supports[0 if route_index == 0 else 1])
	elif layer == 3:
		family_id = String(supports[column % maxi(1, supports.size())])
	elif layer == 5 and route_index == 0:
		family_id = String(supports[0])
	if kind == "boss":
		family_id = primary
	var support_family := ""
	if kind == "boss" and not supports.is_empty():
		support_family = String(supports[int(sector_plan.get("cycle_step", 0)) % supports.size()])
	return {
		"route_id":String(route.get("id", "technique")),
		"route_name":String(route.get("name", "Técnica")),
		"route_label":String(route.get("label", "TÉCNICA")),
		"route_color":String(route.get("color", "#9b7cff")),
		"route_risk":float(route.get("risk", 1.0)),
		"route_reward":float(route.get("reward", 1.0)),
		"role":ROLES[clampi(layer, 0, ROLES.size() - 1)],
		"family_id":family_id,
		"support_family":support_family,
		"sector_rule":String(sector_plan.get("rule_id", "steady_line")),
		"cycle_step":int(sector_plan.get("cycle_step", 0)),
	}

static func route_data(route_id: String) -> Dictionary:
	for route: Dictionary in ROUTES:
		if String(route.get("id", "")) == route_id:
			return route
	return ROUTES[1]

static func rule_name(rule_id: String) -> String:
	return {
		"steady_line":"Linha de Ouro",
		"clean_streak":"Mesa Impecável",
		"position_bonus":"Saída Valiosa",
		"pulse_clock":"Pulso do Relógio",
	}.get(rule_id, "Linha de Ouro")

static func rule_description(rule_id: String) -> String:
	return {
		"steady_line":"Concluir sem falta preserva o bônus integral do setor.",
		"clean_streak":"Cada tacada limpa fortalece a pontuação de domínio.",
		"position_bonus":"A posição final da branca vale pontuação adicional.",
		"pulse_clock":"Encaçapadas limpas recuperam tempo nas provas cronometradas.",
	}.get(rule_id, "Concluir sem falta preserva o bônus integral do setor.")
