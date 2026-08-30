class_name CareerTransferManager
extends RefCounted

const MAX_ROSTER_SIZE := 8
const MIN_ROSTER_SIZE := 3
const MAX_ROUNDS := 4
const TERMINAL_STATUSES: Array[String] = ["completed", "rejected", "closed", "cancelled", "lost"]

static func refresh_market(state: Dictionary) -> Array[Dictionary]:
	normalize_negotiations(state)
	var season: Dictionary = state.get("season", {})
	var season_number: int = int(season.get("number", 1))
	var week: int = int(season.get("week", 1))
	var player_id: String = String(Dictionary(season.get("world", {})).get("player_club_id", CareerSeasonManager.PLAYER_CLUB_ID))
	var shortlist: Array = state.get("shortlist", [])
	var candidates: Array[Dictionary] = []
	for athlete: Dictionary in CareerSeasonManager.all_athletes(season):
		if String(athlete.get("club_id", "")) == player_id:
			continue
		if int(athlete.get("contract_seasons", 0)) <= 1 or String(athlete.get("club_id", "")).is_empty() or absi(hash("listed:%s:%d" % [String(athlete.id), season_number])) % 100 < 34:
			candidates.append(athlete)
	candidates.sort_custom(func(left: Dictionary, right: Dictionary) -> bool:
		return absi(hash("market:%s:%d:%d" % [String(left.id), season_number, week])) < absi(hash("market:%s:%d:%d" % [String(right.id), season_number, week]))
	)
	var market: Array[Dictionary] = []
	for index in range(mini(12, candidates.size())):
		var source: Dictionary = candidates[index]
		source["market_value"] = CareerAthleteManager.calculate_market_value(source)
		var club_id: String = String(source.get("club_id", ""))
		var selling_club: Dictionary = CareerSeasonManager.club_by_id(season, club_id)
		var free_agent: bool = club_id.is_empty()
		var asking_price: int = 0 if free_agent else roundi(float(source.market_value) * (0.88 + float(absi(hash("ask:%s:%d" % [String(source.id), season_number])) % 31) / 100.0))
		var asking_salary: int = roundi(float(source.get("salary", 1000)) * (1.06 + float(index % 5) * 0.04))
		var snapshot: Dictionary = source.duplicate(true)
		snapshot["current_club"] = "Sem clube" if free_agent else String(selling_club.get("name", "Clube"))
		snapshot["transfer_status"] = "free_agent" if free_agent else "transfer"
		snapshot["asking_price"] = asking_price
		snapshot["asking_salary"] = asking_salary
		snapshot["agent_fee"] = maxi(1800, roundi(float(asking_salary) * 1.55))
		snapshot["interest"] = _player_interest(source, state, asking_salary, 3)
		snapshot["scout_confidence"] = clampi(58 + int(Dictionary(state.get("staff", {})).get("scout", 1)) * 9, 55, 100)
		snapshot["shortlisted"] = shortlist.has(String(source.id))
		var existing: Dictionary = negotiation_by_athlete(state, String(source.id))
		snapshot["competing_bids"] = Array(existing.get("competing_bids", _competing_bids(state, source, asking_price, asking_salary, index))).duplicate(true)
		snapshot["negotiation_status"] = String(existing.get("status", "available"))
		snapshot["listed_reason"] = ["Busca novo projeto", "Clube aceita negociar", "Contrato perto do fim", "Disputa por espaço no elenco"][index % 4]
		market.append(snapshot)
	state["market"] = market
	var window: Dictionary = transfer_window_info(state)
	state["market_context"] = {"season":season_number, "week":week, "day":current_day(state), "updated":true, "window":String(window.label), "window_open":bool(window.open), "days_remaining":int(window.days_remaining), "scouted":market.size()}
	_generate_outgoing_offer(state)
	return market

static func normalize_negotiations(state: Dictionary) -> void:
	var day: int = current_day(state)
	var normalized: Array = []
	for value: Variant in state.get("negotiations", []):
		if not value is Dictionary:
			continue
		var negotiation: Dictionary = Dictionary(value)
		negotiation["owner"] = String(negotiation.get("owner", "player"))
		negotiation["status"] = _migrate_status(String(negotiation.get("status", "preparing_proposal")))
		negotiation["phase"] = String(negotiation.get("phase", "contract" if String(negotiation.status).contains("player") or String(negotiation.status).contains("contract") else "club"))
		negotiation["round"] = clampi(int(negotiation.get("round", 0)), 0, MAX_ROUNDS)
		negotiation["contract_round"] = clampi(int(negotiation.get("contract_round", 0)), 0, MAX_ROUNDS)
		negotiation["created_day"] = maxi(1, int(negotiation.get("created_day", day)))
		negotiation["updated_day"] = maxi(1, int(negotiation.get("updated_day", negotiation.created_day)))
		negotiation["response_due_day"] = maxi(0, int(negotiation.get("response_due_day", 0)))
		for key: String in ["history", "competing_bids"]:
			negotiation[key] = Array(negotiation.get(key, []))
		for key: String in ["player_offer", "contract_offer", "counter_offer", "contract_counter", "athlete"]:
			negotiation[key] = Dictionary(negotiation.get(key, {}))
		if String(negotiation.owner) == "ai" and String(negotiation.status) in TERMINAL_STATUSES and day - int(negotiation.updated_day) > 60:
			continue
		normalized.append(negotiation)
	state["negotiations"] = normalized
	state["career_day"] = day
	state["career_notifications"] = Array(state.get("career_notifications", []))

static func current_day(state: Dictionary) -> int:
	var week: int = maxi(1, int(Dictionary(state.get("season", {})).get("week", 1)))
	return maxi(int(state.get("career_day", 0)), (week - 1) * 7 + 1)

static func transfer_window_info(state: Dictionary) -> Dictionary:
	var day: int = current_day(state)
	var total_days: int = maxi(91, Array(Dictionary(state.get("season", {})).get("event_queue", [])).size() * 7)
	var first_end: int = int(CareerConfig.TRANSFERS.first_window_days)
	var second_start: int = maxi(first_end + 1, total_days - int(CareerConfig.TRANSFERS.second_window_days) + 1)
	if day <= first_end:
		return {"open":true, "label":"ABERTA", "days_remaining":first_end - day + 1, "closes_day":first_end}
	if day >= second_start and day <= total_days:
		return {"open":true, "label":"ABERTA", "days_remaining":total_days - day + 1, "closes_day":total_days}
	return {"open":false, "label":"OBSERVAÇÃO", "days_remaining":maxi(0, second_start - day), "closes_day":total_days}

static func negotiation_quote(state: Dictionary, athlete_id: String) -> Dictionary:
	var athlete: Dictionary = _market_athlete(state, athlete_id)
	var negotiation: Dictionary = negotiation_by_athlete(state, athlete_id)
	if athlete.is_empty():
		athlete = Dictionary(negotiation.get("athlete", {}))
	if athlete.is_empty():
		return {"ok":false, "reason":"Atleta indisponível"}
	var fee_range: Dictionary = proposal_range(state, athlete)
	var salary: int = int(athlete.get("asking_salary", athlete.get("salary", 0)))
	var agent_fee: int = int(athlete.get("agent_fee", maxi(1800, roundi(float(salary) * 1.55))))
	var signing_bonus: int = roundi(float(salary) * (0.62 if String(athlete.get("transfer_status", "transfer")) == "free_agent" else 0.28))
	var selected_fee: int = int(Dictionary(negotiation.get("counter_offer", {})).get("fee", fee_range.recommended))
	var competing: Array = negotiation.get("competing_bids", athlete.get("competing_bids", []))
	return {
		"ok":true, "athlete":athlete, "fee":selected_fee, "market_value":int(fee_range.market_value),
		"minimum_fee":int(fee_range.minimum), "maximum_fee":int(fee_range.maximum), "fee_step":int(fee_range.step),
		"salary":salary, "minimum_salary":int(fee_range.minimum_salary), "maximum_salary":int(fee_range.maximum_salary), "salary_step":int(fee_range.salary_step),
		"minimum_bonus":int(fee_range.minimum_bonus), "maximum_bonus":int(fee_range.maximum_bonus), "bonus_step":int(fee_range.bonus_step),
		"agent_fee":agent_fee, "signing_bonus":signing_bonus, "upfront":selected_fee + agent_fee + signing_bonus, "contract_seasons":3,
		"interest":int(athlete.get("interest", 50)), "affordable":int(fee_range.maximum) >= int(fee_range.minimum) and int(state.get("career_credits", 0)) >= int(fee_range.minimum) + agent_fee,
		"competing_bids":Array(competing), "negotiation":negotiation, "window":transfer_window_info(state),
	}

static func proposal_range(state: Dictionary, athlete: Dictionary) -> Dictionary:
	var free_agent: bool = String(athlete.get("transfer_status", "transfer")) == "free_agent" or String(athlete.get("club_id", "")).is_empty()
	var market_value: int = maxi(0, int(athlete.get("market_value", CareerAthleteManager.calculate_market_value(athlete))))
	var reputation: float = float(int(athlete.get("reputation", athlete.get("overall", 50)))) / 100.0
	var potential_gap: int = maxi(0, int(athlete.get("potential", athlete.get("overall", 50))) - int(athlete.get("overall", 50)))
	var age: int = int(athlete.get("age", 25))
	var form: int = int(athlete.get("form", 70))
	var contract: int = maxi(0, int(athlete.get("contract_seasons", 0)))
	var competing_count: int = Array(athlete.get("competing_bids", [])).size()
	var seller: Dictionary = CareerSeasonManager.club_by_id(state.get("season", {}), String(athlete.get("club_id", "")))
	var seller_money: int = int(seller.get("money", 0))
	var seller_need: float = clampf(1.0 - float(seller_money) / maxf(1.0, float(market_value) * 8.0), 0.0, 1.0)
	var importance: float = _athlete_importance(athlete, seller)
	var demand: float = reputation * 0.12 + float(potential_gap) * 0.008 + float(maxi(0, form - 65)) * 0.003 + float(competing_count) * 0.09
	var age_discount: float = float(maxi(0, age - 31)) * 0.025
	var contract_adjustment: float = -0.13 if contract <= 1 else (0.08 if contract >= 4 else 0.0)
	var minimum_factor: float = 0.85 + importance * 0.08 + demand * 0.12 + contract_adjustment - seller_need * 0.11 - age_discount
	var maximum_factor: float = 1.35 + importance * 0.28 + demand * 0.42 + float(competing_count) * 0.10 + maxf(0.0, contract_adjustment)
	var step: int = adaptive_step(market_value)
	var minimum: int = 0 if free_agent else _snap_amount(maxi(step, roundi(float(market_value) * clampf(minimum_factor, 0.62, 1.28))), step)
	var raw_maximum: int = 0 if free_agent else _snap_amount(maxi(minimum, roundi(float(market_value) * clampf(maximum_factor, 1.12, 2.75))), step)
	var maximum: int = mini(raw_maximum, _snap_amount(maxi(0, int(state.get("career_credits", 0))), step))
	var recommended: int = 0 if free_agent else (clampi(_snap_amount(int(athlete.get("asking_price", market_value)), step), minimum, maximum) if maximum >= minimum else minimum)
	var base_salary: int = maxi(500, int(athlete.get("asking_salary", athlete.get("salary", 1000))))
	var salary_step: int = adaptive_step(base_salary)
	var minimum_salary: int = _snap_amount(maxi(500, roundi(float(base_salary) * 0.82)), salary_step)
	var maximum_salary: int = _snap_amount(roundi(float(base_salary) * (1.65 + float(competing_count) * 0.08)), salary_step)
	var bonus_step: int = adaptive_step(base_salary * 2)
	return {"market_value":market_value, "minimum":minimum, "maximum":maximum, "raw_maximum":raw_maximum, "recommended":recommended, "step":step,
		"minimum_salary":minimum_salary, "maximum_salary":maximum_salary, "salary_step":salary_step, "minimum_bonus":0,
		"maximum_bonus":_snap_amount(base_salary * 4, bonus_step), "bonus_step":bonus_step, "importance":importance, "seller_need":seller_need, "demand":demand}

static func adaptive_step(value: int) -> int:
	if value < 10000: return 100
	if value < 50000: return 500
	if value < 250000: return 1000
	if value < 1000000: return 5000
	if value < 5000000: return 10000
	if value < 20000000: return 50000
	return 100000

static func offer_quality(fee: int, quote: Dictionary) -> String:
	var minimum: int = int(quote.get("minimum_fee", 0))
	var maximum: int = maxi(minimum + 1, int(quote.get("maximum_fee", minimum + 1)))
	var position: float = float(fee - minimum) / float(maximum - minimum)
	if position < 0.16: return "OFERTA MUITO BAIXA"
	if position < 0.38: return "ABAIXO DO ESPERADO"
	if position < 0.62: return "OFERTA RAZOÁVEL"
	if position < 0.84: return "OFERTA COMPETITIVA"
	return "OFERTA MUITO ATRAENTE"

static func start_negotiation(state: Dictionary, athlete_id: String) -> Dictionary:
	normalize_negotiations(state)
	var quote: Dictionary = negotiation_quote(state, athlete_id)
	if not bool(quote.get("ok", false)): return quote
	var existing: Dictionary = negotiation_by_athlete(state, athlete_id)
	if not existing.is_empty(): return {"ok":true, "negotiation":existing, "quote":quote}
	if not bool(quote.get("affordable", false)):
		return {"ok":false, "reason":"Saldo insuficiente para a proposta mínima e a comissão do agente.", "quote":quote}
	var window: Dictionary = transfer_window_info(state)
	if not bool(window.open): return {"ok":false, "reason":"A janela está fechada; o atleta pode continuar sendo observado.", "window":window}
	var athlete: Dictionary = quote.athlete
	var free_agent: bool = String(athlete.get("transfer_status", "transfer")) == "free_agent"
	var day: int = current_day(state)
	var negotiation: Dictionary = {"id":"neg_%s_s%d_d%d" % [athlete_id, int(Dictionary(state.get("season", {})).get("number", 1)), day],
		"owner":"player", "athlete_id":athlete_id, "athlete":athlete.duplicate(true), "club_id":String(athlete.get("club_id", "")),
		"club_name":String(athlete.get("current_club", "Sem clube")), "status":"preparing_contract" if free_agent else "preparing_proposal",
		"phase":"contract" if free_agent else "club", "round":0, "contract_round":0, "player_offer":{}, "contract_offer":{},
		"seller_response":"waiting", "athlete_response":"waiting", "counter_offer":{}, "contract_counter":{},
		"competing_bids":Array(quote.get("competing_bids", [])).duplicate(true), "history":[], "created_day":day, "updated_day":day,
		"response_due_day":0, "waiting_since_day":0}
	_add_history(negotiation, day, "system", "Negociação iniciada", {})
	var negotiations: Array = state.get("negotiations", [])
	negotiations.append(negotiation)
	state["negotiations"] = negotiations
	quote["negotiation"] = negotiation
	return {"ok":true, "negotiation":negotiation, "quote":quote}

static func submit_offer(state: Dictionary, athlete_id: String, fee: int, salary: int = 0, contract_seasons: int = 3) -> Dictionary:
	var started: Dictionary = start_negotiation(state, athlete_id)
	if not bool(started.get("ok", false)): return started
	var quote: Dictionary = negotiation_quote(state, athlete_id)
	var negotiation: Dictionary = negotiation_by_athlete(state, athlete_id)
	if not bool(transfer_window_info(state).open):
		return {"ok":false, "reason":"A janela de transferências está fechada.", "negotiation":negotiation}
	if String(negotiation.get("phase", "club")) == "contract":
		return submit_contract_offer(state, athlete_id, salary if salary > 0 else int(quote.salary), contract_seasons, int(quote.signing_bonus), "rotation")
	if String(negotiation.get("status", "")) not in ["preparing_proposal", "counter_offer_received"]:
		return {"ok":false, "reason":"A proposta já foi enviada e aguarda resposta.", "negotiation":negotiation}
	var minimum: int = int(quote.minimum_fee)
	var maximum: int = int(quote.maximum_fee)
	if fee < minimum or fee > maximum or fee > int(state.get("career_credits", 0)):
		return {"ok":false, "reason":"A proposta deve respeitar a faixa e o saldo disponíveis.", "minimum":minimum, "maximum":maximum}
	var safe_fee: int = clampi(_snap_amount(fee, int(quote.fee_step)), minimum, maximum)
	var day: int = current_day(state)
	negotiation["round"] = int(negotiation.get("round", 0)) + 1
	negotiation["player_offer"] = {"fee":safe_fee}
	negotiation["status"] = "awaiting_club_response"
	negotiation["phase"] = "club"
	negotiation["seller_response"] = "waiting"
	negotiation["counter_offer"] = {}
	negotiation["waiting_since_day"] = day
	negotiation["updated_day"] = day
	negotiation["response_due_day"] = day + _response_delay(state, negotiation, safe_fee, quote, false)
	_add_history(negotiation, day, "player", "Proposta enviada ao clube", {"fee":safe_fee})
	return {"ok":true, "completed":false, "status":"awaiting_club_response", "reason":"Proposta enviada. Aguardando resposta do clube.", "response_due_day":int(negotiation.response_due_day), "negotiation":negotiation}

static func submit_contract_offer(state: Dictionary, athlete_id: String, salary: int, contract_seasons: int, bonus: int, role: String) -> Dictionary:
	var negotiation: Dictionary = negotiation_by_athlete(state, athlete_id)
	var quote: Dictionary = negotiation_quote(state, athlete_id)
	if negotiation.is_empty() or not bool(quote.get("ok", false)): return {"ok":false, "reason":"Negociação indisponível"}
	if not bool(transfer_window_info(state).open): return {"ok":false, "reason":"A janela de transferências está fechada.", "negotiation":negotiation}
	if String(negotiation.get("status", "")) not in ["preparing_contract", "contract_counter_received"]:
		return {"ok":false, "reason":"O contrato não pode ser alterado neste momento.", "negotiation":negotiation}
	var safe_salary: int = clampi(_snap_amount(salary, int(quote.salary_step)), int(quote.minimum_salary), int(quote.maximum_salary))
	var safe_bonus: int = clampi(_snap_amount(bonus, int(quote.bonus_step)), int(quote.minimum_bonus), int(quote.maximum_bonus))
	var safe_contract: int = clampi(contract_seasons, 1, 5)
	var safe_role: String = role if role in ["prospect", "rotation", "important", "star"] else "rotation"
	var immediate_cost: int = int(Dictionary(negotiation.get("player_offer", {})).get("fee", 0)) + int(quote.agent_fee) + safe_bonus
	if immediate_cost > int(state.get("career_credits", 0)): return {"ok":false, "reason":"Saldo insuficiente para taxa, agente e bônus.", "cost":immediate_cost}
	var day: int = current_day(state)
	negotiation["contract_round"] = int(negotiation.get("contract_round", 0)) + 1
	negotiation["contract_offer"] = {"salary":safe_salary, "contract_seasons":safe_contract, "bonus":safe_bonus, "role":safe_role}
	negotiation["status"] = "awaiting_player_response"
	negotiation["phase"] = "contract"
	negotiation["athlete_response"] = "waiting"
	negotiation["contract_counter"] = {}
	negotiation["waiting_since_day"] = day
	negotiation["updated_day"] = day
	negotiation["response_due_day"] = day + _response_delay(state, negotiation, safe_salary, quote, true)
	_add_history(negotiation, day, "player", "Contrato oferecido ao atleta", negotiation.contract_offer)
	return {"ok":true, "completed":false, "status":"awaiting_player_response", "reason":"Contrato enviado. Aguardando resposta do atleta.", "response_due_day":int(negotiation.response_due_day), "negotiation":negotiation}

static func close_negotiation(state: Dictionary, athlete_id: String) -> Dictionary:
	var negotiation: Dictionary = negotiation_by_athlete(state, athlete_id)
	if negotiation.is_empty(): return {"ok":false, "reason":"Negociação não encontrada"}
	negotiation["status"] = "closed"
	negotiation["updated_day"] = current_day(state)
	_add_history(negotiation, current_day(state), "player", "Negociação encerrada", {})
	return {"ok":true, "negotiation":negotiation}

static func advance_day(state: Dictionary, days: int = 1) -> Array[Dictionary]:
	normalize_negotiations(state)
	var notifications: Array[Dictionary] = []
	for _index in range(clampi(days, 1, 30)):
		state["career_day"] = current_day(state) + 1
		var total_days: int = maxi(91, Array(Dictionary(state.get("season", {})).get("event_queue", [])).size() * 7)
		if current_day(state) == int(CareerConfig.TRANSFERS.first_window_days) + 1 or current_day(state) == total_days + 1:
			for deadline_notice: Dictionary in close_open_negotiations(state, "A janela fechou antes da conclusão do acordo."):
				notifications.append(deadline_notice)
		_update_competing_bids(state)
		for pending_notice: Dictionary in process_pending(state, current_day(state)):
			notifications.append(pending_notice)
		_schedule_ai_negotiation(state)
	return notifications

static func close_open_negotiations(state: Dictionary, reason: String) -> Array[Dictionary]:
	var notifications: Array[Dictionary] = []
	var day: int = current_day(state)
	for negotiation: Dictionary in state.get("negotiations", []):
		if String(negotiation.get("owner", "player")) != "player" or String(negotiation.get("status", "")) in TERMINAL_STATUSES:
			continue
		negotiation["status"] = "closed"
		negotiation["phase"] = "closed"
		negotiation["response_due_day"] = 0
		negotiation["updated_day"] = day
		_add_history(negotiation, day, "system", reason, {})
		var deadline_notice: Dictionary = {"id":"deadline_%s_%d" % [String(negotiation.id), day], "day":day, "category":"transfer",
			"athlete_id":String(negotiation.athlete_id), "title":"NEGOCIAÇÃO ENCERRADA", "body":reason, "read":false}
		_push_notification(state, deadline_notice)
		notifications.append(deadline_notice)
	return notifications

static func process_pending(state: Dictionary, day_value: int = -1) -> Array[Dictionary]:
	normalize_negotiations(state)
	var day: int = current_day(state) if day_value < 0 else day_value
	var notifications: Array[Dictionary] = []
	for negotiation: Dictionary in state.get("negotiations", []):
		if int(negotiation.get("response_due_day", 0)) <= 0 or int(negotiation.response_due_day) > day:
			continue
		if String(negotiation.get("owner", "player")) == "ai":
			_process_ai_response(state, negotiation, day)
			continue
		var result: Dictionary = {}
		if String(negotiation.get("status", "")) == "awaiting_club_response":
			result = _process_seller_response(state, negotiation, day)
		elif String(negotiation.get("status", "")) == "awaiting_player_response":
			result = _process_player_response(state, negotiation, day)
		if result.is_empty():
			continue
		var response_notice: Dictionary = {"id":"transfer_%s_%d_%s" % [String(negotiation.id), day, String(negotiation.status)], "day":day,
			"category":"transfer", "athlete_id":String(negotiation.athlete_id), "title":String(result.get("title", "NOVA RESPOSTA DE TRANSFERÊNCIA")),
			"body":String(result.get("body", "A negociação foi atualizada.")), "read":false}
		_push_notification(state, response_notice)
		notifications.append(response_notice)
	return notifications

static func _process_seller_response(state: Dictionary, negotiation: Dictionary, day: int) -> Dictionary:
	var athlete: Dictionary = Dictionary(negotiation.get("athlete", {}))
	var quote: Dictionary = negotiation_quote(state, String(negotiation.athlete_id))
	var offered: int = int(Dictionary(negotiation.get("player_offer", {})).get("fee", 0))
	var threshold: int = _seller_threshold(state, negotiation, quote)
	var minimum: int = int(quote.get("minimum_fee", 0))
	var rounds: int = int(negotiation.get("round", 0))
	negotiation["response_due_day"] = 0
	negotiation["updated_day"] = day
	if offered >= threshold:
		negotiation["seller_response"] = "accepted"
		negotiation["status"] = "preparing_contract"
		negotiation["phase"] = "contract"
		_add_history(negotiation, day, "seller", "Proposta aceita pelo clube", {"fee":offered})
		return {"title":"PROPOSTA ACEITA", "body":"%s aceitou € %s por %s. Agora negocie o contrato." % [String(negotiation.club_name), str(offered), String(athlete.get("name", "o atleta"))]}
	if offered < roundi(float(minimum) * 0.92) or rounds >= MAX_ROUNDS:
		negotiation["seller_response"] = "rejected"
		negotiation["status"] = "rejected"
		negotiation["phase"] = "closed"
		_add_history(negotiation, day, "seller", "Proposta recusada", {"fee":offered})
		return {"title":"PROPOSTA RECUSADA", "body":"%s encerrou as conversas por %s." % [String(negotiation.club_name), String(athlete.get("name", "o atleta"))]}
	var step: int = int(quote.get("fee_step", 1000))
	var counter: int = clampi(_snap_amount(maxi(threshold, roundi(float(offered + threshold) * 0.5)), step), minimum, int(quote.get("maximum_fee", threshold)))
	negotiation["seller_response"] = "counter"
	negotiation["counter_offer"] = {"fee":counter}
	negotiation["status"] = "counter_offer_received"
	_add_history(negotiation, day, "seller", "Contraproposta recebida", {"fee":counter})
	return {"title":"CONTRAPROPOSTA RECEBIDA", "body":"%s solicita € %s por %s." % [String(negotiation.club_name), str(counter), String(athlete.get("name", "o atleta"))]}

static func _process_player_response(state: Dictionary, negotiation: Dictionary, day: int) -> Dictionary:
	var athlete: Dictionary = Dictionary(negotiation.get("athlete", {}))
	var offer: Dictionary = negotiation.get("contract_offer", {})
	var quote: Dictionary = negotiation_quote(state, String(negotiation.athlete_id))
	var requested_salary: int = int(athlete.get("asking_salary", athlete.get("salary", 1000)))
	var offered_salary: int = int(offer.get("salary", 0))
	var bonus: int = int(offer.get("bonus", 0))
	var seasons: int = int(offer.get("contract_seasons", 1))
	var role_score: int = int({"prospect":0, "rotation":6, "important":12, "star":18}.get(String(offer.get("role", "rotation")), 6))
	var interest: int = _player_interest(athlete, state, offered_salary, seasons) + role_score + roundi(float(bonus) / maxf(1.0, float(requested_salary)) * 5.0)
	var target: int = 82 + Array(negotiation.get("competing_bids", [])).size() * 4
	negotiation["response_due_day"] = 0
	negotiation["updated_day"] = day
	if interest >= target:
		negotiation["athlete_response"] = "accepted"
		var fee: int = int(Dictionary(negotiation.get("player_offer", {})).get("fee", 0))
		var completion: Dictionary = _complete_transfer(state, athlete, fee, offered_salary, seasons, bonus, String(offer.get("role", "rotation")))
		if not bool(completion.get("ok", false)):
			negotiation["status"] = "closed"
			_add_history(negotiation, day, "system", String(completion.get("reason", "Acordo não concluído")), {})
			return {"title":"NEGOCIAÇÃO ENCERRADA", "body":String(completion.get("reason", "Não foi possível concluir o contrato."))}
		negotiation["status"] = "completed"
		negotiation["phase"] = "completed"
		negotiation["completion"] = completion
		_add_history(negotiation, day, "athlete", "Contrato aceito", offer)
		return {"title":"CONTRATO FECHADO", "body":"%s assinou por %d temporadas." % [String(athlete.get("name", "O atleta")), seasons]}
	if int(negotiation.get("contract_round", 0)) >= MAX_ROUNDS or interest < 34:
		negotiation["athlete_response"] = "rejected"
		negotiation["status"] = "rejected"
		negotiation["phase"] = "closed"
		_add_history(negotiation, day, "athlete", "Contrato recusado", {})
		return {"title":"CONTRATO RECUSADO", "body":"%s decidiu não seguir com a transferência." % String(athlete.get("name", "O atleta"))}
	var salary_step: int = int(quote.get("salary_step", 100))
	var counter_salary: int = clampi(_snap_amount(maxi(roundi(float(requested_salary) * 1.08), roundi(float(offered_salary) * 1.08)), salary_step), int(quote.minimum_salary), int(quote.maximum_salary))
	var counter_bonus: int = clampi(maxi(bonus, requested_salary), int(quote.minimum_bonus), int(quote.maximum_bonus))
	var counter_seasons: int = maxi(seasons, 3 if int(athlete.get("age", 25)) < 30 else 2)
	var counter_role: String = "important" if int(athlete.get("overall", 0)) >= CareerClubManager.squad_quality({"roster":state.get("roster", []), "squad_quality":60}) - 2 else "rotation"
	negotiation["athlete_response"] = "counter"
	negotiation["contract_counter"] = {"salary":counter_salary, "bonus":counter_bonus, "contract_seasons":counter_seasons, "role":counter_role}
	negotiation["status"] = "contract_counter_received"
	_add_history(negotiation, day, "athlete", "Contraproposta de contrato", negotiation.contract_counter)
	return {"title":"CONTRAPROPOSTA DO ATLETA", "body":"%s pediu ajustes em salário, bônus ou papel no elenco." % String(athlete.get("name", "O atleta"))}

static func sign_athlete(state: Dictionary, athlete_id: String) -> Dictionary:
	var started: Dictionary = start_negotiation(state, athlete_id)
	if not bool(started.get("ok", false)): return started
	var quote: Dictionary = negotiation_quote(state, athlete_id)
	return submit_offer(state, athlete_id, int(quote.fee))

static func toggle_shortlist(state: Dictionary, athlete_id: String) -> bool:
	var shortlist: Array = state.get("shortlist", [])
	if shortlist.has(athlete_id): shortlist.erase(athlete_id)
	else: shortlist.append(athlete_id)
	state["shortlist"] = shortlist
	for athlete: Dictionary in state.get("market", []):
		if String(athlete.get("id", "")) == athlete_id:
			athlete["shortlisted"] = shortlist.has(athlete_id)
			return true
	return false

static func renew_contract(state: Dictionary, athlete_id: String) -> Dictionary:
	for athlete: Dictionary in state.get("roster", []):
		if String(athlete.get("id", "")) != athlete_id: continue
		var new_salary: int = roundi(float(athlete.get("salary", 1000)) * (1.12 + float(int(athlete.get("form", 70))) / 700.0))
		var renewal_bonus: int = new_salary * 2
		if _player_interest(athlete, state, new_salary, 3) + 12 < 45: return {"ok":false, "reason":"O atleta quer avaliar outros projetos"}
		if not CareerEconomyManager.spend(state, renewal_bonus, "contract_renewal"): return {"ok":false, "reason":"Saldo insuficiente para as luvas", "cost":renewal_bonus}
		athlete["salary"] = new_salary
		athlete["contract_seasons"] = 3
		return {"ok":true, "athlete":athlete, "salary":new_salary, "cost":renewal_bonus}
	return {"ok":false, "reason":"Atleta não encontrado"}

static func respond_to_offer(state: Dictionary, offer_id: String, accept: bool) -> Dictionary:
	var offers: Array = state.get("transfer_offers", [])
	for index in range(offers.size()):
		var offer: Dictionary = offers[index]
		if String(offer.get("id", "")) != offer_id: continue
		offers.remove_at(index)
		state["transfer_offers"] = offers
		if not accept: return {"ok":true, "accepted":false, "offer":offer}
		var roster: Array = state.get("roster", [])
		if roster.size() <= MIN_ROSTER_SIZE or String(offer.get("athlete_id", "")) == String(state.get("active_athlete_id", "")):
			return {"ok":false, "reason":"O atleta é indispensável ao elenco atual"}
		for athlete: Dictionary in roster:
			if String(athlete.get("id", "")) != String(offer.athlete_id): continue
			roster.erase(athlete)
			state["roster"] = roster
			var buyer: Dictionary = CareerSeasonManager.club_by_id(state.season, String(offer.get("club_id", "")))
			if not buyer.is_empty():
				var buyer_roster: Array = buyer.get("roster", [])
				athlete["club_id"] = String(buyer.id)
				athlete["current_club"] = String(buyer.name)
				buyer_roster.append(athlete)
				buyer["roster"] = buyer_roster
				buyer["squad_quality"] = CareerClubManager.squad_quality(buyer)
			CareerEconomyManager.earn(state, int(offer.value), "transfer_out")
			return {"ok":true, "accepted":true, "offer":offer, "athlete":athlete}
	return {"ok":false, "reason":"Oferta expirada"}

static func squad_payroll(state: Dictionary) -> int:
	var total: int = 0
	for athlete: Dictionary in state.get("roster", []): total += int(athlete.get("salary", 0))
	return total

static func negotiation_by_athlete(state: Dictionary, athlete_id: String) -> Dictionary:
	for negotiation: Dictionary in state.get("negotiations", []):
		if String(negotiation.get("owner", "player")) == "player" and String(negotiation.get("athlete_id", "")) == athlete_id and String(negotiation.get("status", "")) not in TERMINAL_STATUSES:
			return negotiation
	return {}

static func player_negotiations(state: Dictionary, include_closed: bool = true) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for negotiation: Dictionary in state.get("negotiations", []):
		if String(negotiation.get("owner", "player")) != "player": continue
		if not include_closed and String(negotiation.get("status", "")) in TERMINAL_STATUSES: continue
		result.append(negotiation)
	result.sort_custom(func(left: Dictionary, right: Dictionary) -> bool: return int(left.get("updated_day", 0)) > int(right.get("updated_day", 0)))
	return result

static func process_ai_market(state: Dictionary, season_number: int) -> Array[Dictionary]:
	normalize_negotiations(state)
	var scheduled: Array[Dictionary] = []
	for index in range(3):
		var negotiation: Dictionary = _schedule_ai_negotiation(state, season_number + index)
		if not negotiation.is_empty(): scheduled.append(negotiation)
	return scheduled

static func _schedule_ai_negotiation(state: Dictionary, salt: int = 0) -> Dictionary:
	var season: Dictionary = state.get("season", {})
	var world: Dictionary = season.get("world", {})
	var free_agents: Array = world.get("free_agents", [])
	if free_agents.is_empty(): return {}
	var day: int = current_day(state)
	if (day + salt) % 3 != 0: return {}
	var clubs: Array[Dictionary] = CareerSeasonManager.all_clubs(season)
	if clubs.size() <= 1: return {}
	var player_id: String = String(world.get("player_club_id", CareerSeasonManager.PLAYER_CLUB_ID))
	var candidate: Dictionary = free_agents[absi(hash("ai_candidate:%d:%d" % [day, salt])) % free_agents.size()]
	for existing: Dictionary in state.get("negotiations", []):
		if String(existing.get("owner", "")) == "ai" and String(existing.get("athlete_id", "")) == String(candidate.get("id", "")) and String(existing.get("status", "")) not in TERMINAL_STATUSES: return {}
	var buyer: Dictionary = {}
	var start: int = absi(hash("ai_buyer:%s:%d" % [String(candidate.id), day + salt])) % clubs.size()
	for offset in range(clubs.size()):
		var club: Dictionary = clubs[(start + offset) % clubs.size()]
		if String(club.get("id", "")) != player_id and int(club.get("money", 0)) >= int(candidate.get("salary", 1000)) * 2:
			buyer = club
			break
	if buyer.is_empty(): return {}
	var salary: int = roundi(float(candidate.get("salary", 1000)) * (1.04 + float((day + salt) % 8) * 0.02))
	var negotiation: Dictionary = {"id":"ai_neg_%s_%s_d%d" % [String(buyer.id), String(candidate.id), day], "owner":"ai", "buyer_id":String(buyer.id),
		"athlete_id":String(candidate.id), "athlete":candidate.duplicate(true), "club_id":"", "club_name":"Sem clube", "status":"awaiting_player_response", "phase":"contract",
		"round":0, "contract_round":1, "player_offer":{}, "contract_offer":{"salary":salary, "contract_seasons":2 + (day % 3), "bonus":salary, "role":"rotation"},
		"counter_offer":{}, "contract_counter":{}, "competing_bids":[], "history":[], "created_day":day, "updated_day":day, "waiting_since_day":day,
		"response_due_day":day + 1 + absi(hash(String(candidate.id))) % 3}
	_add_history(negotiation, day, "ai_club", "Proposta da IA enviada", negotiation.contract_offer)
	var negotiations: Array = state.get("negotiations", [])
	negotiations.append(negotiation)
	state["negotiations"] = negotiations
	return negotiation

static func _process_ai_response(state: Dictionary, negotiation: Dictionary, day: int) -> void:
	if String(negotiation.get("status", "")) != "awaiting_player_response": return
	var athlete: Dictionary = negotiation.get("athlete", {})
	var offer: Dictionary = negotiation.get("contract_offer", {})
	var buyer: Dictionary = CareerSeasonManager.club_by_id(state.season, String(negotiation.get("buyer_id", "")))
	if buyer.is_empty():
		negotiation["status"] = "closed"
		return
	var salary: int = int(offer.get("salary", 0))
	var requested: int = int(athlete.get("salary", 1000))
	if salary < roundi(float(requested) * 1.08) and int(negotiation.get("contract_round", 1)) < 3:
		negotiation["contract_round"] = int(negotiation.get("contract_round", 1)) + 1
		negotiation["contract_offer"] = {"salary":roundi(float(salary) * 1.10), "contract_seasons":int(offer.get("contract_seasons", 3)), "bonus":maxi(requested, int(offer.get("bonus", 0))), "role":"important"}
		negotiation["response_due_day"] = day + 1 + absi(hash("ai_retry:%s:%d" % [String(negotiation.id), day])) % 2
		negotiation["updated_day"] = day
		_add_history(negotiation, day, "athlete", "Atleta pediu melhores condições", negotiation.contract_offer)
		return
	var free_agents: Array = Dictionary(state.season.world).get("free_agents", [])
	var actual: Dictionary = {}
	for candidate: Dictionary in free_agents:
		if String(candidate.get("id", "")) == String(athlete.get("id", "")):
			actual = candidate
			break
	if actual.is_empty():
		negotiation["status"] = "lost"
		return
	var roster: Array = buyer.get("roster", [])
	var released: Dictionary = {}
	if roster.size() >= CareerConfig.SQUAD_SIZE:
		for roster_athlete: Dictionary in roster:
			if released.is_empty() or int(roster_athlete.get("overall", 0)) < int(released.get("overall", 0)): released = roster_athlete
		if int(actual.get("overall", 0)) <= int(released.get("overall", 0)):
			negotiation["status"] = "rejected"
			return
		roster.erase(released)
		released["club_id"] = ""
		released["current_club"] = "Sem clube"
		released["contract_seasons"] = 0
		free_agents.append(released)
	free_agents.erase(actual)
	actual["club_id"] = String(buyer.id)
	actual["current_club"] = String(buyer.name)
	actual["salary"] = salary
	actual["contract_seasons"] = int(offer.get("contract_seasons", 3))
	roster.append(actual)
	buyer["roster"] = roster
	buyer["money"] = maxi(0, int(buyer.money) - salary - int(offer.get("bonus", 0)))
	buyer["squad_quality"] = CareerClubManager.squad_quality(buyer)
	Dictionary(state.season.world)["free_agents"] = free_agents
	negotiation["status"] = "completed"
	negotiation["response_due_day"] = 0
	negotiation["updated_day"] = day
	_add_history(negotiation, day, "athlete", "Contrato com clube da IA concluído", {})

static func _complete_transfer(state: Dictionary, market_athlete: Dictionary, fee: int, salary: int, contract_seasons: int, bonus: int = -1, role: String = "rotation") -> Dictionary:
	var roster: Array = state.get("roster", [])
	if roster.size() >= MAX_ROSTER_SIZE: return {"ok":false, "reason":"Elenco completo: máximo de %d atletas" % MAX_ROSTER_SIZE}
	var agent_fee: int = int(market_athlete.get("agent_fee", maxi(1800, salary)))
	var signing_bonus: int = roundi(float(salary) * 0.30) if bonus < 0 else maxi(0, bonus)
	var upfront: int = fee + agent_fee + signing_bonus
	if not CareerEconomyManager.spend(state, upfront, "transfer_in"): return {"ok":false, "reason":"Orçamento insuficiente para taxa, agente e bônus", "cost":upfront}
	var actual: Dictionary = _actual_athlete(state, String(market_athlete.id))
	if actual.is_empty(): actual = CareerAthleteManager.normalize(market_athlete)
	_remove_from_current_club(state, actual)
	actual["salary"] = salary
	actual["contract_seasons"] = contract_seasons
	actual["expected_role"] = role
	actual["club_id"] = String(Dictionary(state.get("season", {})).get("world", {}).get("player_club_id", CareerSeasonManager.PLAYER_CLUB_ID))
	actual["current_club"] = String(Dictionary(state.get("club", {})).get("name", "Seu clube"))
	var history: Array = actual.get("club_history", [])
	if not history.has(String(actual.club_id)): history.append(String(actual.club_id))
	actual["club_history"] = history
	roster.append(actual)
	state["roster"] = roster
	var player_club: Dictionary = CareerSeasonManager.club_by_id(state.season, String(actual.club_id))
	if not player_club.is_empty(): player_club["roster"] = roster
	var market: Array = state.get("market", [])
	for candidate: Dictionary in market.duplicate():
		if String(candidate.get("id", "")) == String(actual.id): market.erase(candidate)
	state["market"] = market
	var career_history: Dictionary = state.get("history", {})
	var largest_transfer: Dictionary = career_history.get("largest_transfer", {})
	if fee > int(largest_transfer.get("fee", 0)):
		career_history["largest_transfer"] = {"season":int(Dictionary(state.get("season", {})).get("number", 1)), "athlete_id":String(actual.id), "athlete_name":String(actual.name), "fee":fee, "from_club":String(market_athlete.get("current_club", "Sem clube")), "to_club":String(Dictionary(state.get("club", {})).get("name", "Seu clube"))}
	state["history"] = career_history
	return {"ok":true, "athlete":actual, "cost":upfront, "fee":fee, "salary":salary, "bonus":signing_bonus, "contract_seasons":contract_seasons, "role":role}

static func _actual_athlete(state: Dictionary, athlete_id: String) -> Dictionary:
	for athlete: Dictionary in CareerSeasonManager.all_athletes(state.get("season", {})):
		if String(athlete.get("id", "")) == athlete_id: return athlete
	return {}

static func _remove_from_current_club(state: Dictionary, athlete: Dictionary) -> void:
	var club_id: String = String(athlete.get("club_id", ""))
	if club_id.is_empty():
		var world: Dictionary = Dictionary(state.get("season", {})).get("world", {})
		var free_agents: Array = world.get("free_agents", [])
		free_agents.erase(athlete)
		world["free_agents"] = free_agents
		return
	var club: Dictionary = CareerSeasonManager.club_by_id(state.season, club_id)
	if not club.is_empty():
		var roster: Array = club.get("roster", [])
		roster.erase(athlete)
		club["roster"] = roster
		club["squad_quality"] = CareerClubManager.squad_quality(club)

static func _market_athlete(state: Dictionary, athlete_id: String) -> Dictionary:
	for athlete: Dictionary in state.get("market", []):
		if String(athlete.get("id", "")) == athlete_id: return athlete
	return {}

static func _player_interest(athlete: Dictionary, state: Dictionary, offered_salary: int, contract_seasons: int) -> int:
	var club: Dictionary = state.get("club", {})
	var season: Dictionary = state.get("season", {})
	var division: Dictionary = CareerSeasonManager.player_division(season)
	var division_index: int = int(division.get("tier_index", 0))
	var squad_quality: int = CareerClubManager.squad_quality({"roster":state.get("roster", []), "squad_quality":60})
	var role_chance: int = 18 if int(athlete.get("overall", 50)) >= squad_quality - 3 else 4
	var salary_ratio: float = float(offered_salary) / maxf(1.0, float(athlete.get("salary", offered_salary)))
	var interest: int = 22 + roundi(salary_ratio * 19.0) + floori(float(club.get("reputation", state.get("reputation", 0))) / 3.0)
	interest += division_index * 5 + floori(float(club.get("prestige", 0)) / 5.0) + role_chance + mini(8, contract_seasons * 2)
	interest += 7 if _club_in_active_tournament(season, String(club.get("id", CareerSeasonManager.PLAYER_CLUB_ID))) else 0
	interest += floori(float(club.get("morale", 65)) / 12.0)
	return clampi(interest, 8, 96)

static func _club_in_active_tournament(season: Dictionary, club_id: String) -> bool:
	for tournament: Dictionary in season.get("tournaments", []):
		if String(tournament.get("status", "")) == "active" and Array(tournament.get("participants", [])).has(club_id): return true
	return false

static func _competing_bids(state: Dictionary, athlete: Dictionary, asking_price: int, asking_salary: int, salt: int) -> Array[Dictionary]:
	var bids: Array[Dictionary] = []
	var season: Dictionary = state.get("season", {})
	var clubs: Array[Dictionary] = CareerSeasonManager.all_clubs(season)
	var player_id: String = String(Dictionary(season.get("world", {})).get("player_club_id", CareerSeasonManager.PLAYER_CLUB_ID))
	for index in range(clubs.size()):
		var club: Dictionary = clubs[(index + salt * 7) % clubs.size()]
		if String(club.get("id", "")) == player_id or int(club.get("money", 0)) < asking_price: continue
		if absi(hash("bid:%s:%s:%d" % [String(athlete.id), String(club.id), int(season.get("number", 1))])) % 100 >= 14: continue
		bids.append({"club_id":String(club.id), "club":String(club.name), "fee":roundi(float(asking_price) * (0.88 + float(index % 25) / 100.0)),
			"salary":roundi(float(asking_salary) * (0.94 + float(index % 18) / 100.0)), "status":"active", "updated_day":current_day(state)})
		if bids.size() >= 3: break
	return bids

static func _seller_threshold(state: Dictionary, negotiation: Dictionary, quote: Dictionary) -> int:
	var athlete: Dictionary = negotiation.get("athlete", {})
	var seller: Dictionary = CareerSeasonManager.club_by_id(state.season, String(athlete.get("club_id", "")))
	var value_range: Dictionary = proposal_range(state, athlete)
	var threshold: float = lerpf(float(value_range.minimum), float(value_range.maximum), 0.42 + float(value_range.importance) * 0.16)
	if _has_replacement(athlete, seller): threshold *= 0.94
	threshold *= 1.0 - float(value_range.seller_need) * 0.08
	var buyer_reputation: int = int(Dictionary(state.get("club", {})).get("reputation", state.get("reputation", 0)))
	var reputation_gap: int = int(seller.get("reputation", 0)) - buyer_reputation
	threshold *= clampf(1.0 + float(reputation_gap) * 0.0015, 0.94, 1.10)
	if _club_in_active_tournament(state.season, String(seller.get("id", ""))): threshold *= 1.04
	var season_progress: float = float(current_day(state)) / maxf(91.0, float(Array(Dictionary(state.get("season", {})).get("event_queue", [])).size() * 7))
	if season_progress > 0.72: threshold *= 0.98
	var player_id: String = String(Dictionary(state.season.world).get("player_club_id", CareerSeasonManager.PLAYER_CLUB_ID))
	if Array(seller.get("rivals", [])).has(player_id): threshold *= 1.14
	for bid: Dictionary in negotiation.get("competing_bids", []):
		if String(bid.get("status", "active")) == "active": threshold = maxf(threshold, float(int(bid.get("fee", 0))) * 0.98)
	return clampi(_snap_amount(roundi(threshold), int(quote.get("fee_step", 1000))), int(quote.get("minimum_fee", 0)), int(quote.get("maximum_fee", roundi(threshold))))

static func _athlete_importance(athlete: Dictionary, club: Dictionary) -> float:
	if club.is_empty(): return 0.0
	var roster: Array = club.get("roster", [])
	if roster.is_empty(): return 0.5
	var better: int = 0
	for teammate: Dictionary in roster:
		if int(teammate.get("overall", 0)) > int(athlete.get("overall", 0)): better += 1
	return clampf(1.0 - float(better) / maxf(1.0, float(roster.size())), 0.0, 1.0)

static func _has_replacement(athlete: Dictionary, club: Dictionary) -> bool:
	for teammate: Dictionary in club.get("roster", []):
		if String(teammate.get("id", "")) != String(athlete.get("id", "")) and int(teammate.get("overall", 0)) >= int(athlete.get("overall", 0)) - 4: return true
	return false

static func _response_delay(state: Dictionary, negotiation: Dictionary, offered_value: int, quote: Dictionary, contract_phase: bool) -> int:
	var athlete: Dictionary = negotiation.get("athlete", {})
	var competing: int = Array(negotiation.get("competing_bids", [])).size()
	var importance: float = _athlete_importance(athlete, CareerSeasonManager.club_by_id(state.season, String(athlete.get("club_id", ""))))
	var base: int = 1 + absi(hash("response:%s:%d:%s" % [String(negotiation.id), int(negotiation.get("round", 0)) + int(negotiation.get("contract_round", 0)), str(contract_phase)])) % 3
	if importance > 0.72: base += 1
	if competing >= 2: base += 1
	if float(proposal_range(state, athlete).seller_need) > 0.65: base = maxi(1, base - 1)
	var window: Dictionary = transfer_window_info(state)
	if bool(window.open) and int(window.days_remaining) <= 3: base = maxi(1, base - 1)
	if not contract_phase and offered_value >= roundi(float(int(quote.get("market_value", 0))) * 1.18): base = maxi(1, base - 1)
	return clampi(base, 1, 5)

static func _update_competing_bids(state: Dictionary) -> void:
	var day: int = current_day(state)
	for negotiation: Dictionary in state.get("negotiations", []):
		if String(negotiation.get("owner", "player")) != "player" or String(negotiation.get("status", "")) in TERMINAL_STATUSES: continue
		for bid: Dictionary in negotiation.get("competing_bids", []):
			if String(bid.get("status", "active")) != "active" or day - int(bid.get("updated_day", day)) < 2: continue
			var market_value: int = int(Dictionary(negotiation.get("athlete", {})).get("market_value", 0))
			if market_value > 0 and int(bid.get("fee", 0)) > roundi(float(market_value) * 1.60) and absi(hash("bid_leave:%s:%d" % [String(bid.get("club_id", "")), day])) % 4 == 0:
				bid["status"] = "withdrawn"
				bid["updated_day"] = day
				continue
			var increase: int = adaptive_step(int(bid.get("fee", 0))) * (1 + absi(hash("bid_raise:%s:%d" % [String(bid.get("club_id", "")), day])) % 3)
			bid["fee"] = int(bid.get("fee", 0)) + increase
			bid["updated_day"] = day

static func _push_notification(state: Dictionary, notice: Dictionary) -> void:
	var notifications: Array = state.get("career_notifications", [])
	for existing: Dictionary in notifications:
		if String(existing.get("id", "")) == String(notice.id): return
	notifications.push_front(notice)
	if notifications.size() > int(CareerConfig.TRANSFERS.max_notifications): notifications.resize(int(CareerConfig.TRANSFERS.max_notifications))
	state["career_notifications"] = notifications

static func _add_history(negotiation: Dictionary, day: int, actor: String, label: String, values: Dictionary) -> void:
	var history: Array = negotiation.get("history", [])
	history.append({"day":day, "actor":actor, "label":label, "values":values.duplicate(true)})
	if history.size() > int(CareerConfig.TRANSFERS.max_history_entries): history.pop_front()
	negotiation["history"] = history

static func _snap_amount(value: int, step: int) -> int:
	var safe_step: int = maxi(1, step)
	return roundi(float(value) / float(safe_step)) * safe_step

static func _migrate_status(status: String) -> String:
	return {"scouting":"preparing_proposal", "countered":"counter_offer_received", "player_rejected":"rejected", "failed":"closed",
		"seller_accepted":"preparing_contract", "contract":"preparing_contract"}.get(status, status)

static func _generate_outgoing_offer(state: Dictionary) -> void:
	var existing: Array = state.get("transfer_offers", [])
	if not existing.is_empty(): return
	var roster: Array = state.get("roster", [])
	if roster.size() <= MIN_ROSTER_SIZE: return
	var athlete: Dictionary = roster[-1]
	var season_number: int = int(Dictionary(state.get("season", {})).get("number", 1))
	var clubs: Array[Dictionary] = CareerSeasonManager.all_clubs(state.get("season", {}))
	if clubs.is_empty(): return
	var player_id: String = String(Dictionary(Dictionary(state.get("season", {})).get("world", {})).get("player_club_id", CareerSeasonManager.PLAYER_CLUB_ID))
	var buyer: Dictionary = {}
	var start_index: int = absi(hash("buyer:%s:%d" % [String(athlete.id), season_number])) % clubs.size()
	for offset in range(clubs.size()):
		var candidate: Dictionary = clubs[(start_index + offset) % clubs.size()]
		if String(candidate.get("id", "")) != player_id:
			buyer = candidate
			break
	if buyer.is_empty(): return
	state["transfer_offers"] = [{"id":"offer_%d_%s" % [season_number, String(athlete.id)], "athlete_id":String(athlete.id),
		"athlete_name":String(athlete.name), "club_id":String(buyer.get("id", "")), "club":String(buyer.get("name", "Clube interessado")),
		"value":roundi(float(CareerAthleteManager.calculate_market_value(athlete)) * 1.04),
		"expires_week":int(Dictionary(state.get("season", {})).get("week", 1)) + 2, "status":"pending"}]
