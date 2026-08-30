class_name CareerSponsorManager
extends RefCounted

static func available_offers(reputation: int, season: int) -> Array[Dictionary]:
	var offers: Array[Dictionary] = []
	var definitions := [
		{"id":"local_felt", "name":"Feltro Central", "short":"FELTRO", "required":0, "tier":1, "value":18000, "wins":3, "palette":["#24b8a6", "#102a35"], "objective":"Vencer 3 partidas"},
		{"id":"carbon_cue", "name":"Carbon Cue", "short":"CARBON", "required":18, "tier":2, "value":42000, "wins":5, "palette":["#ff5f6d", "#2a1424"], "objective":"Vencer 5 partidas"},
		{"id":"world_precision", "name":"World Precision", "short":"WORLD", "required":45, "tier":4, "value":95000, "wins":7, "palette":["#e8b84c", "#111c3b"], "objective":"Vencer 7 partidas"},
		{"id":"apex_global", "name":"Apex Global Tour", "short":"APEX", "required":72, "tier":5, "value":165000, "wins":10, "palette":["#63e6ff", "#35156b"], "objective":"Vencer 10 partidas e disputar a elite"},
	]
	for definition in definitions:
		if reputation >= int(definition.required):
			var offer: Dictionary = definition.duplicate(true)
			offer["season"] = season
			offer["duration"] = 1
			offer["bonus"] = roundi(float(offer.value) * 0.4)
			offers.append(offer)
	return offers

static func sign(state: Dictionary, sponsor_id: String) -> bool:
	var active: Dictionary = state.get("sponsor", {})
	var current_season: int = int(Dictionary(state.get("season", {})).get("number", 1))
	if not active.is_empty() and int(active.get("season", current_season)) == current_season:
		return false
	for offer: Dictionary in state.get("sponsor_offers", []):
		if String(offer.get("id", "")) == sponsor_id:
			state["sponsor"] = offer.duplicate(true)
			state.sponsor["signed_day"] = int(state.get("career_day", 1))
			state.sponsor["objective_progress"] = int(Dictionary(state.get("season", {})).get("league_wins", 0))
			CareerEconomyManager.earn(state, int(offer.value), "sponsor_contract")
			CareerClubManager.update_development(state)
			return true
	return false
