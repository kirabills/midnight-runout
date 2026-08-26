class_name CareerScoutingManager
extends RefCounted

static func scout_youth(state: Dictionary) -> Dictionary:
	var academy_level := int(Dictionary(Dictionary(state.get("club", {})).get("facilities", {})).get("academy", 0))
	var cost := maxi(2500, 7000 - academy_level * 750)
	if not CareerEconomyManager.spend(state, cost, "youth_scouting"):
		return {"ok":false, "reason":"Créditos insuficientes", "cost":cost}
	var discoveries: Array = state.get("academy", [])
	var index := discoveries.size()
	var base := 55 + academy_level * 2 + (index % 6)
	var athlete := CareerAthleteManager.create_athlete("youth_%d_%d" % [int(Dictionary(state.get("season", {})).get("number", 1)), index], ["Gabriel Silva", "Tomás Lima", "Enzo Martins", "Davi Souza"][index % 4], 16 + (index % 3), "Brasil", base, clampi(82 + academy_level * 2 + (index % 5), 82, 96), "ambicioso" if index % 2 == 0 else "trabalhador", 9400 + index)
	athlete["scouting_range"] = {"overall_min":int(athlete.overall) - 3, "overall_max":int(athlete.overall) + 2, "potential_min":int(athlete.potential) - 4, "potential_max":int(athlete.potential) + 2}
	discoveries.append(athlete)
	state["academy"] = discoveries
	return {"ok":true, "athlete":athlete, "cost":cost}

