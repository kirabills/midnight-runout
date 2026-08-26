class_name CareerSponsorManager
extends RefCounted

static func available_offers(reputation: int, season: int) -> Array[Dictionary]:
	var offers: Array[Dictionary] = []
	var definitions := [
		{"id":"local_felt", "name":"Feltro Central", "required":0, "value":18000, "wins":3},
		{"id":"carbon_cue", "name":"Carbon Cue", "required":18, "value":42000, "wins":5},
		{"id":"world_precision", "name":"World Precision", "required":45, "value":95000, "wins":7},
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
	for offer: Dictionary in state.get("sponsor_offers", []):
		if String(offer.get("id", "")) == sponsor_id:
			state["sponsor"] = offer.duplicate(true)
			CareerEconomyManager.earn(state, int(offer.value), "sponsor_contract")
			return true
	return false

