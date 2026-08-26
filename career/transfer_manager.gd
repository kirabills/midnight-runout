class_name CareerTransferManager
extends RefCounted

const MARKET_NAMES: Array[String] = [
	"Bruno Tavares", "Ethan Cole", "Sergio Vidal", "Chen Rui", "Jonas Berg",
	"Caio Nunes", "Milan Petrov", "Hugo Morel", "Akira Tanaka", "Omar Haddad",
]
const NATIONALITIES: Array[String] = ["Brasil", "Inglaterra", "Espanha", "China", "Suécia", "Brasil", "Sérvia", "França", "Japão", "Emirados Árabes"]
const ROLES: Array[String] = ["Finalizador", "Estrategista", "Especialista defensivo", "Controlador", "Jogo de efeito", "Talento em evolução"]
const CLUBS: Array[String] = ["Sem clube", "Royal London", "Madrid Breakers", "Dragões de Xangai", "Berlin Cue Club", "Círculo Paulista", "Paris Élite", "Tokyo Precision"]

static func refresh_market(state: Dictionary) -> Array[Dictionary]:
	var season := Dictionary(state.get("season", {}))
	var season_number := int(season.get("number", 1))
	var week := int(season.get("week", 1))
	var reputation := int(state.get("reputation", 0))
	var club_level := int(Dictionary(state.get("club", {})).get("level", 1))
	var shortlisted: Array = state.get("shortlist", [])
	var market: Array[Dictionary] = []
	for index in range(9):
		var base := clampi(58 + season_number + index * 3 + reputation / 18, 55, 93)
		var athlete := CareerAthleteManager.create_athlete(
			"market_%d_%d_%d" % [season_number, week, index], MARKET_NAMES[index],
			18 + index * 2, NATIONALITIES[index], base, mini(98, base + 6 + (4 if index % 3 == 0 else 0)),
			CareerAthleteManager.PERSONALITIES[index % CareerAthleteManager.PERSONALITIES.size()],
			season_number * 700 + week * 31 + index
		)
		var transfer_status := "free_agent" if index == 0 else ("loan" if index == 1 or index == 6 else "transfer")
		var asking_price := 0 if transfer_status == "free_agent" else roundi(float(athlete.market_value) * (0.075 if transfer_status == "loan" else 0.72 + index * 0.035))
		var asking_salary := roundi(float(athlete.salary) * (1.05 + index * 0.025))
		var interest := clampi(62 + reputation + club_level * 4 - maxi(0, int(athlete.overall) - 64) * 3 + (14 if transfer_status == "free_agent" else 0), 12, 96)
		athlete["current_club"] = CLUBS[index % CLUBS.size()] if transfer_status != "free_agent" else "Sem clube"
		athlete["role"] = ROLES[index % ROLES.size()]
		athlete["transfer_status"] = transfer_status
		athlete["asking_price"] = asking_price
		athlete["asking_salary"] = asking_salary
		athlete["agent_fee"] = maxi(1800, roundi(float(asking_salary) * (1.4 + index * 0.08)))
		athlete["interest"] = interest
		athlete["scout_confidence"] = clampi(58 + int(Dictionary(state.get("staff", {})).get("scout", 1)) * 10 + club_level * 4, 55, 100)
		athlete["listed_reason"] = ["Busca novo projeto", "Espaço reduzido no clube", "Fim de contrato", "Aberto a competir no exterior"][index % 4]
		athlete["shortlisted"] = shortlisted.has(String(athlete.id))
		market.append(athlete)
	state["market"] = market
	state["market_context"] = {"season":season_number, "week":week, "updated":true, "window":"ABERTA" if week <= 4 or week >= 8 else "OBSERVAÇÃO", "scouted":market.size()}
	if Array(state.get("transfer_offers", [])).is_empty():
		_generate_outgoing_offer(state)
	return market

static func negotiation_quote(state: Dictionary, athlete_id: String) -> Dictionary:
	for athlete: Dictionary in state.get("market", []):
		if String(athlete.get("id", "")) != athlete_id:
			continue
		var fee := int(athlete.get("asking_price", athlete.get("market_value", 0)))
		var salary := int(athlete.get("asking_salary", athlete.get("salary", 0)))
		var agent_fee := int(athlete.get("agent_fee", 0))
		var signing_bonus := roundi(float(salary) * (0.55 if String(athlete.get("transfer_status", "transfer")) == "free_agent" else 0.25))
		var upfront := fee + agent_fee + signing_bonus
		return {
			"ok":true, "athlete":athlete, "fee":fee, "salary":salary, "agent_fee":agent_fee,
			"signing_bonus":signing_bonus, "upfront":upfront, "contract_seasons":3,
			"interest":int(athlete.get("interest", 50)),
			"affordable":int(state.get("career_credits", 0)) >= upfront,
		}
	return {"ok":false, "reason":"Atleta indisponível"}

static func sign_athlete(state: Dictionary, athlete_id: String) -> Dictionary:
	var quote := negotiation_quote(state, athlete_id)
	if not bool(quote.get("ok", false)):
		return quote
	if int(quote.interest) < 35:
		return {"ok":false, "reason":"O projeto esportivo ainda não convenceu o atleta", "quote":quote}
	var roster: Array = state.get("roster", [])
	if roster.size() >= 8:
		return {"ok":false, "reason":"Elenco completo: máximo de 8 atletas", "quote":quote}
	if not CareerEconomyManager.spend(state, int(quote.upfront), "transfer_in"):
		return {"ok":false, "reason":"Orçamento insuficiente para taxa, agente e luvas", "cost":int(quote.upfront), "quote":quote}
	var athlete: Dictionary = quote.athlete
	athlete["salary"] = int(quote.salary)
	athlete["contract_seasons"] = int(quote.contract_seasons)
	athlete["current_club"] = String(Dictionary(state.get("club", {})).get("name", "Seu clube"))
	athlete["signed_season"] = int(Dictionary(state.get("season", {})).get("number", 1))
	athlete.erase("asking_price")
	athlete.erase("asking_salary")
	athlete.erase("agent_fee")
	athlete.erase("interest")
	athlete.erase("transfer_status")
	roster.append(athlete)
	state["roster"] = roster
	var market: Array = state.get("market", [])
	market.erase(athlete)
	state["market"] = market
	return {"ok":true, "athlete":athlete, "cost":int(quote.upfront), "quote":quote}

static func toggle_shortlist(state: Dictionary, athlete_id: String) -> bool:
	var shortlist: Array = state.get("shortlist", [])
	if shortlist.has(athlete_id):
		shortlist.erase(athlete_id)
	else:
		shortlist.append(athlete_id)
	state["shortlist"] = shortlist
	for athlete: Dictionary in state.get("market", []):
		if String(athlete.get("id", "")) == athlete_id:
			athlete["shortlisted"] = shortlist.has(athlete_id)
			return true
	return false

static func renew_contract(state: Dictionary, athlete_id: String) -> Dictionary:
	for athlete: Dictionary in state.get("roster", []):
		if String(athlete.get("id", "")) != athlete_id:
			continue
		var new_salary := roundi(float(athlete.get("salary", 1000)) * 1.18)
		var renewal_bonus := new_salary * 2
		if not CareerEconomyManager.spend(state, renewal_bonus, "contract_renewal"):
			return {"ok":false, "reason":"Saldo insuficiente para as luvas", "cost":renewal_bonus}
		athlete["salary"] = new_salary
		athlete["contract_seasons"] = 3
		return {"ok":true, "athlete":athlete, "salary":new_salary, "cost":renewal_bonus}
	return {"ok":false, "reason":"Atleta não encontrado"}

static func respond_to_offer(state: Dictionary, offer_id: String, accept: bool) -> Dictionary:
	var offers: Array = state.get("transfer_offers", [])
	for index in range(offers.size()):
		var offer: Dictionary = offers[index]
		if String(offer.get("id", "")) != offer_id:
			continue
		offers.remove_at(index)
		state["transfer_offers"] = offers
		if not accept:
			return {"ok":true, "accepted":false, "offer":offer}
		var roster: Array = state.get("roster", [])
		if roster.size() <= 1 or String(offer.get("athlete_id", "")) == String(state.get("active_athlete_id", "")):
			return {"ok":false, "reason":"O atleta é indispensável ao elenco atual"}
		for athlete: Dictionary in roster:
			if String(athlete.get("id", "")) == String(offer.athlete_id):
				roster.erase(athlete)
				CareerEconomyManager.earn(state, int(offer.value), "transfer_out")
				return {"ok":true, "accepted":true, "offer":offer, "athlete":athlete}
	return {"ok":false, "reason":"Oferta expirada"}

static func squad_payroll(state: Dictionary) -> int:
	var total := 0
	for athlete: Dictionary in state.get("roster", []):
		total += int(athlete.get("salary", 0))
	return total

static func _generate_outgoing_offer(state: Dictionary) -> void:
	var roster: Array = state.get("roster", [])
	if roster.size() < 2:
		return
	var athlete: Dictionary = roster[1]
	var season_number := int(Dictionary(state.get("season", {})).get("number", 1))
	state["transfer_offers"] = [{
		"id":"offer_%d_%s" % [season_number, String(athlete.id)], "athlete_id":String(athlete.id),
		"athlete_name":String(athlete.name), "club":"Royal London",
		"value":roundi(float(athlete.get("market_value", 50000)) * 1.08),
		"expires_week":int(Dictionary(state.get("season", {})).get("week", 1)) + 2,
		"status":"pending",
	}]
