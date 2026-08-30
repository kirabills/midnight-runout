extends SceneTree

var failures: Array[String] = []

func _init() -> void:
	_test_transfer_flow()
	_test_deadline_and_save()
	_test_betting_selector()
	if failures.is_empty():
		print("Negotiation and underground selector tests: PASS")
		quit(0)
		return
	for failure: String in failures:
		push_error(failure)
	quit(1)

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func _state(seed_value: int = 701) -> Dictionary:
	var roster: Array[Dictionary] = CareerAthleteManager.starter_roster()
	var season: Dictionary = CareerSeasonManager.create_season(1, 45, seed_value, {"name":"Clube Teste", "money":8000000, "roster":roster})
	return {"career_credits":8000000, "career_day":1, "career_notifications":[], "transactions":[], "reputation":45, "fan_reputation":60,
		"season":season, "club":CareerSeasonManager.club_by_id(season, CareerSeasonManager.PLAYER_CLUB_ID), "staff":{"scout":3}, "roster":roster,
		"active_athlete_id":String(roster[0].id), "market":[], "shortlist":[], "negotiations":[], "transfer_offers":[], "underground":{}}

func _transfer_target(state: Dictionary, excluded_id: String = "") -> Dictionary:
	for athlete: Dictionary in state.market:
		if String(athlete.id) != excluded_id and String(athlete.transfer_status) == "transfer":
			return athlete
	return {}

func _test_transfer_flow() -> void:
	var state: Dictionary = _state()
	CareerTransferManager.refresh_market(state)
	var target: Dictionary = _transfer_target(state)
	_expect(not target.is_empty(), "No club transfer target was generated")
	if target.is_empty(): return
	var quote: Dictionary = CareerTransferManager.negotiation_quote(state, String(target.id))
	_expect(int(quote.minimum_fee) <= int(quote.fee) and int(quote.fee) <= int(quote.maximum_fee), "Invalid proposal range")
	_expect(not bool(CareerTransferManager.submit_offer(state, String(target.id), int(quote.minimum_fee) - int(quote.fee_step)).ok), "Below-minimum offer accepted")
	var sent: Dictionary = CareerTransferManager.submit_offer(state, String(target.id), int(quote.maximum_fee))
	_expect(bool(sent.ok) and String(sent.status) == "awaiting_club_response", "Club offer was not queued")
	_expect(int(sent.response_due_day) > int(state.career_day), "Club response was immediate")
	CareerTransferManager.advance_day(state, 6)
	var negotiation: Dictionary = CareerTransferManager.negotiation_by_athlete(state, String(target.id))
	_expect(String(negotiation.get("status", "")) == "preparing_contract", "Maximum offer did not reach contract phase")
	if String(negotiation.get("status", "")) != "preparing_contract": return
	quote = CareerTransferManager.negotiation_quote(state, String(target.id))
	var contract: Dictionary = CareerTransferManager.submit_contract_offer(state, String(target.id), int(quote.maximum_salary), 5, int(quote.maximum_bonus), "star")
	_expect(bool(contract.ok) and String(contract.status) == "awaiting_player_response", "Contract was not queued")
	CareerTransferManager.advance_day(state, 6)
	_expect(CareerTransferManager.negotiation_by_athlete(state, String(target.id)).is_empty(), "Accepted/rejected negotiation remained active")
	_expect(not Array(state.career_notifications).is_empty(), "No transfer notification was produced")

func _test_deadline_and_save() -> void:
	var state: Dictionary = _state(702)
	CareerTransferManager.refresh_market(state)
	var target: Dictionary = _transfer_target(state)
	if target.is_empty(): return
	state["career_day"] = int(CareerConfig.TRANSFERS.first_window_days)
	var quote: Dictionary = CareerTransferManager.negotiation_quote(state, String(target.id))
	var sent: Dictionary = CareerTransferManager.submit_offer(state, String(target.id), int(quote.minimum_fee))
	var json_value: Variant = JSON.parse_string(JSON.stringify(state))
	_expect(json_value is Dictionary, "Negotiation state failed JSON round-trip")
	var restored: Dictionary = Dictionary(json_value)
	CareerTransferManager.normalize_negotiations(restored)
	_expect(int(Dictionary(Array(restored.negotiations)[0]).response_due_day) == int(sent.response_due_day), "Pending response deadline changed after load")
	CareerTransferManager.advance_day(restored, 1)
	_expect(CareerTransferManager.negotiation_by_athlete(restored, String(target.id)).is_empty(), "Transfer survived window deadline")

func _test_betting_selector() -> void:
	var state: Dictionary = _state(703)
	var opponents: Array[Dictionary] = CareerUndergroundManager.available_opponents(state)
	var opponent: Dictionary = opponents[0]
	var quote: Dictionary = CareerUndergroundManager.bet_quote(state, String(opponent.id))
	_expect(bool(quote.ok) and int(quote.minimum) <= int(quote.selected) and int(quote.selected) <= int(quote.maximum), "Invalid bet range")
	_expect(int(quote.total_return) == roundi(float(quote.selected) * float(quote.multiplier)), "Incorrect possible return")
	_expect(int(quote.profit) == int(quote.total_return) - int(quote.selected), "Incorrect potential profit")
	_expect(not bool(CareerUndergroundManager.prepare_match(state, String(opponent.id), int(quote.minimum) - int(quote.step)).ok), "Below-minimum bet accepted")
	_expect(not bool(CareerUndergroundManager.prepare_match(state, String(opponent.id), int(quote.maximum) + int(quote.step)).ok), "Above-maximum bet accepted")
	_expect(bool(CareerUndergroundManager.prepare_match(state, String(opponent.id), int(quote.maximum), "watch").ok), "Maximum valid bet rejected")
	var result: Dictionary = CareerUndergroundManager.simulate_pending(state)
	_expect(not result.is_empty() and int(result.bet) == int(quote.maximum), "Bet settlement lost the selected amount")
