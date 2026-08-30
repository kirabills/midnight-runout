class_name CareerEconomyManager
extends RefCounted

static func spend(state: Dictionary, amount: int, category: String) -> bool:
	if amount < 0 or int(state.get("career_credits", 0)) < amount:
		return false
	state["career_credits"] = int(state.get("career_credits", 0)) - amount
	_add_transaction(state, -amount, category)
	return true

static func earn(state: Dictionary, amount: int, category: String) -> void:
	if amount <= 0:
		return
	state["career_credits"] = int(state.get("career_credits", 0)) + amount
	_add_transaction(state, amount, category)

static func settle_match(state: Dictionary, club: Dictionary, won: bool, event_type: String, rules: Dictionary, venue: String = "CASA") -> Dictionary:
	var fan_reputation: int = clampi(int(club.get("fan_reputation", state.get("fan_reputation", 55))), 0, 100)
	var popularity: int = clampi(int(club.get("popularity", 40)), 0, 100)
	var facilities: Dictionary = club.get("facilities", {})
	var arena_level: int = int(facilities.get("arena", 0))
	var attendance: int = roundi(float(CareerConfig.ECONOMY.base_attendance) * (0.54 + float(fan_reputation) / 100.0) * (0.76 + float(popularity) / 180.0) * (1.0 + arena_level * 0.16))
	if venue != "CASA":
		attendance = roundi(float(attendance) * 0.18)
	var tickets: int = attendance * int(CareerConfig.ECONOMY.base_ticket_price) if venue == "CASA" else 0
	var merchandise: int = roundi(float(tickets) * float(CareerConfig.ECONOMY.merchandise_factor) * (0.72 + float(fan_reputation) / 180.0))
	var memberships: int = roundi(float(tickets) * float(CareerConfig.ECONOMY.membership_factor))
	var importance: float = float(rules.get("importance", 1.0))
	var prize: int = roundi(float(CareerConfig.ECONOMY.league_win_prize if won else CareerConfig.ECONOMY.league_loss_prize) * importance)
	if event_type == "tournament" and won:
		prize += int(rules.get("prize", 0))
	elif event_type == "tournament" and not won:
		prize += int(rules.get("runner_prize", 0))
	var sponsor_value: int = roundi(float(Dictionary(state.get("sponsor", {})).get("value", 0)) / 22.0)
	var revenue: int = tickets + merchandise + memberships + prize + sponsor_value
	var payroll_round: int = roundi(float(CareerTransferManager.squad_payroll(state)) / float(CareerConfig.ECONOMY.salary_round_divisor))
	var workshop_level: int = int(facilities.get("workshop", 0))
	var maintenance_discount: float = clampf(float(workshop_level) * 0.07, 0.0, 0.28)
	var maintenance: int = roundi(float((1 + _facility_total(facilities)) * int(CareerConfig.ECONOMY.maintenance_per_level)) * (1.0 - maintenance_discount))
	var travel: int = 0 if venue == "CASA" else roundi(float(CareerConfig.ECONOMY.travel_base) * importance)
	var expenses: int = payroll_round + maintenance + travel
	if revenue > 0:
		earn(state, revenue, "match_revenue")
	var paid_expenses: int = mini(expenses, int(state.get("career_credits", 0)))
	if paid_expenses > 0:
		spend(state, paid_expenses, "match_operations")
	var unpaid: int = expenses - paid_expenses
	state["fan_reputation"] = update_fan_reputation(state, club, won, event_type)
	club["fan_reputation"] = int(state.fan_reputation)
	club["morale"] = clampi(int(club.get("morale", 65)) + (1 if won else (-2 if int(state.fan_reputation) < 35 else -1)), 15, 100)
	club["money"] = int(state.get("career_credits", 0))
	if not Dictionary(state.get("sponsor", {})).is_empty():
		state.sponsor["objective_progress"] = int(Dictionary(state.get("season", {})).get("league_wins", 0))
	return {
		"attendance":attendance, "tickets":tickets, "merchandise":merchandise, "memberships":memberships,
		"prize":prize, "sponsor":sponsor_value, "revenue":revenue, "expenses":expenses,
		"paid_expenses":paid_expenses, "unpaid_expenses":unpaid, "net":revenue - paid_expenses,
		"fan_reputation":int(state.fan_reputation),
	}

static func update_fan_reputation(state: Dictionary, club: Dictionary, won: bool, event_type: String, special: String = "") -> int:
	var current: int = clampi(int(state.get("fan_reputation", club.get("fan_reputation", 55))), 0, 100)
	var delta: int = 2 if won else -1
	if event_type == "tournament":
		delta += 1 if won else -1
	match special:
		"title": delta += 8
		"promotion": delta += 6
		"relegation": delta -= 7
		"star_signing": delta += 3
		"idol_sale": delta -= 4
		"youth_used": delta += 1
		_: pass
	return clampi(current + delta, 0, 100)

static func season_balance(state: Dictionary, club: Dictionary, season_number: int) -> Dictionary:
	var sponsor: Dictionary = state.get("sponsor", {})
	var season_wins: int = int(Dictionary(state.get("season", {})).get("league_wins", 0))
	var sponsor_bonus: int = int(sponsor.get("bonus", 0)) if season_wins >= int(sponsor.get("wins", 999)) else 0
	if sponsor_bonus > 0:
		earn(state, sponsor_bonus, "sponsor_bonus")
	var entry_fee: int = int(Dictionary(Dictionary(state.get("season", {})).get("tier", {})).get("entry_fee", CareerConfig.ECONOMY.season_entry_base))
	var paid_entry: int = mini(entry_fee, int(state.get("career_credits", 0)))
	if paid_entry > 0:
		spend(state, paid_entry, "season_entry")
	club["money"] = int(state.get("career_credits", 0))
	return {"season":season_number, "sponsor_bonus":sponsor_bonus, "entry_fee":paid_entry, "balance":int(state.get("career_credits", 0))}

static func _add_transaction(state: Dictionary, amount: int, category: String) -> void:
	var transactions: Array = state.get("transactions", [])
	transactions.push_front({"amount":amount, "category":category, "season":int(Dictionary(state.get("season", {})).get("number", 1)), "time":int(Time.get_unix_time_from_system())})
	if transactions.size() > CareerConfig.MAX_TRANSACTIONS:
		transactions.resize(CareerConfig.MAX_TRANSACTIONS)
	state["transactions"] = transactions

static func _facility_total(facilities: Dictionary) -> int:
	var total: int = 0
	for level_value: Variant in facilities.values():
		total += int(level_value)
	return total
