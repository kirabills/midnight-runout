class_name CareerClubManager
extends RefCounted

const FACILITIES := {
	"training":{"label":"Centro de treino", "base_cost":18000},
	"academy":{"label":"Academia", "base_cost":24000},
	"analysis":{"label":"Análise", "base_cost":21000},
	"recovery":{"label":"Recuperação", "base_cost":19000},
	"arena":{"label":"Arena", "base_cost":42000},
}

static func upgrade(state: Dictionary, facility_id: String) -> Dictionary:
	if not FACILITIES.has(facility_id):
		return {"ok":false, "reason":"Instalação inválida"}
	var club: Dictionary = state.get("club", {})
	var facilities: Dictionary = club.get("facilities", {})
	var level := int(facilities.get(facility_id, 0))
	if level >= 5:
		return {"ok":false, "reason":"Nível máximo"}
	var cost := int(FACILITIES[facility_id].base_cost) * (level + 1)
	if not CareerEconomyManager.spend(state, cost, "club_upgrade"):
		return {"ok":false, "reason":"Créditos insuficientes", "cost":cost}
	facilities[facility_id] = level + 1
	club["facilities"] = facilities
	club["level"] = clampi(1 + floori(float(_facility_total(facilities)) / 4.0), 1, 5)
	state["club"] = club
	return {"ok":true, "cost":cost, "level":level + 1, "facility":facility_id}

static func _facility_total(facilities: Dictionary) -> int:
	var total := 0
	for value in facilities.values():
		total += int(value)
	return total

