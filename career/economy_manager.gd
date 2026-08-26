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

static func _add_transaction(state: Dictionary, amount: int, category: String) -> void:
	var transactions: Array = state.get("transactions", [])
	transactions.push_front({"amount":amount, "category":category, "season":int(Dictionary(state.get("season", {})).get("number", 1)), "time":int(Time.get_unix_time_from_system())})
	if transactions.size() > 50:
		transactions.resize(50)
	state["transactions"] = transactions

