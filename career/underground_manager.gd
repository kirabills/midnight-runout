class_name CareerUndergroundManager
extends RefCounted

const OPPONENT_NAMES: Array[String] = [
	"Nico Fumaça", "Yara Eclipse", "Viktor Sem-Luz", "Salma Navalha", "Kenji Zero", "Dante Corvo",
	"Maya Subsolo", "Omar Três Tabelas", "Lena Vórtice", "Ravi Última Bola", "Inés Mercúrio", "Boone Ferro",
]

static func normalize(value: Dictionary) -> Dictionary:
	var defaults := {
		"reputation":0, "wins":0, "losses":0, "streak":0, "best_streak":0,
		"pending_match":{}, "history":[], "unlocked_opponents":3, "last_risk":{},
	}
	var result: Dictionary = defaults.duplicate(true)
	for key in value:
		result[key] = value[key]
	result["reputation"] = clampi(int(result.get("reputation", 0)), 0, 100)
	result["history"] = Array(result.get("history", []))
	result["pending_match"] = Dictionary(result.get("pending_match", {}))
	return result

static func available_opponents(state: Dictionary) -> Array[Dictionary]:
	var underground: Dictionary = normalize(state.get("underground", {}))
	var reputation: int = int(underground.reputation)
	var unlocked: int = clampi(3 + floori(float(reputation) / 10.0), 3, OPPONENT_NAMES.size())
	underground["unlocked_opponents"] = unlocked
	state["underground"] = underground
	var opponents: Array[Dictionary] = []
	for index in range(unlocked):
		var base: int = clampi(54 + index * 3 + floori(float(reputation) / 9.0), 52, 96)
		var athlete: Dictionary = CareerAthleteManager.create_athlete("underground_%02d" % index, OPPONENT_NAMES[index], 21 + index, "Circuito clandestino", base, mini(99, base + 4), CareerAthleteManager.PERSONALITIES[index % CareerAthleteManager.PERSONALITIES.size()], 88000 + index)
		athlete["reputation"] = 20 + index * 6
		var club: Dictionary = {"id":"underground_club_%02d" % index, "name":["Porão Rubro", "Mesa Eclipse", "Círculo Zero", "Casa Mercúrio"][index % 4], "roster":[athlete], "reputation":20 + index * 6, "prestige":15 + index * 7, "morale":62 + index, "form":[], "squad_quality":base, "injuries":[]}
		var limits: Dictionary = bet_limits(state, index, base)
		opponents.append({
			"id":String(athlete.id), "name":String(athlete.name), "club":club, "athlete":athlete,
			"difficulty":_difficulty_label(base), "overall":base, "min_bet":int(limits.minimum), "max_bet":int(limits.maximum),
			"return_multiplier":float(limits.multiplier), "risk":_risk_label(index, reputation),
		})
	return opponents

static func bet_limits(state: Dictionary, opponent_index: int, opponent_overall: int) -> Dictionary:
	var reputation: int = int(Dictionary(state.get("underground", {})).get("reputation", 0))
	var season_number: int = int(Dictionary(state.get("season", {})).get("number", 1))
	var prestige: int = int(Dictionary(state.get("club", {})).get("prestige", state.get("reputation", 0)))
	var tier: int = 0 if opponent_index < 3 else (1 if opponent_index < 7 else 2)
	var tier_minimum: Array[int] = [1000, 5000, 25000]
	var tier_maximum: Array[int] = [10000, 50000, 250000]
	var minimum: int = tier_minimum[tier] + opponent_index * [250, 900, 2500][tier] + season_number * [50, 250, 1000][tier]
	var progression_factor: float = 0.72 + float(reputation) * 0.008 + float(prestige) * 0.003 + float(maxi(0, season_number - 1)) * 0.06
	var event_factor: float = 1.0 + float(maxi(0, opponent_overall - 55)) * 0.018
	var dynamic_cap: int = roundi(float(tier_maximum[tier]) * progression_factor * event_factor)
	var balance: int = maxi(0, int(state.get("career_credits", 0)))
	var maximum: int = mini(dynamic_cap, balance)
	var player_overall: int = int(_active_athlete(state).get("overall", 60))
	var strength_gap: int = opponent_overall - player_overall
	var multiplier: float = float(CareerConfig.UNDERGROUND.base_return_multiplier) + float(strength_gap) * 0.018 + float(tier) * 0.08
	var step: int = bet_step(maxi(minimum, maximum))
	minimum = _snap_bet(minimum, step)
	maximum = _snap_bet(maximum, step)
	return {"minimum":minimum, "maximum":maximum, "multiplier":clampf(multiplier, 1.35, 2.75), "step":step,
		"can_bet":maximum >= minimum, "tier":["INICIANTE", "INTERMEDIÁRIO", "ELITE"][tier]}

static func bet_step(value: int) -> int:
	if value <= 5000: return 100
	if value <= 25000: return 500
	if value <= 100000: return 1000
	return 5000

static func bet_quote(state: Dictionary, opponent_id: String, selected_bet: int = -1) -> Dictionary:
	var opponents: Array[Dictionary] = available_opponents(state)
	for index in range(opponents.size()):
		var opponent: Dictionary = opponents[index]
		if String(opponent.get("id", "")) != opponent_id:
			continue
		var limits: Dictionary = bet_limits(state, index, int(opponent.overall))
		var bet: int = int(limits.minimum) if selected_bet < 0 else clampi(_snap_bet(selected_bet, int(limits.step)), int(limits.minimum), maxi(int(limits.minimum), int(limits.maximum)))
		var total_return: int = roundi(float(bet) * float(limits.multiplier))
		return {"ok":bool(limits.can_bet), "opponent":opponent, "minimum":int(limits.minimum), "maximum":int(limits.maximum),
			"selected":bet, "step":int(limits.step), "multiplier":float(limits.multiplier), "total_return":total_return,
			"profit":total_return - bet, "balance":int(state.get("career_credits", 0)), "tier":String(limits.tier),
			"reason":"Saldo abaixo da aposta mínima" if not bool(limits.can_bet) else ""}
	return {"ok":false, "reason":"Adversário ainda não foi desbloqueado"}

static func prepare_match(state: Dictionary, opponent_id: String, bet: int, mode: String = "play") -> Dictionary:
	var underground: Dictionary = normalize(state.get("underground", {}))
	if not Dictionary(underground.get("pending_match", {})).is_empty():
		return {"ok":false, "reason":"Já existe um desafio clandestino em andamento"}
	var opponent: Dictionary = {}
	var opponent_index: int = 0
	var opponents: Array[Dictionary] = available_opponents(state)
	for index in range(opponents.size()):
		if String(opponents[index].id) == opponent_id:
			opponent = opponents[index]
			opponent_index = index
			break
	if opponent.is_empty():
		return {"ok":false, "reason":"Adversário ainda não foi desbloqueado"}
	var limits: Dictionary = bet_limits(state, opponent_index, int(opponent.overall))
	if not bool(limits.can_bet) or bet < int(limits.minimum) or bet > int(limits.maximum) or bet > int(state.get("career_credits", 0)):
		return {"ok":false, "reason":"A aposta está fora dos limites permitidos", "limits":limits}
	if not CareerEconomyManager.spend(state, bet, "underground_bet"):
		return {"ok":false, "reason":"Saldo insuficiente para cobrir a aposta"}
	var pending := {
		"id":"underground_s%d_%s_%d" % [int(Dictionary(state.get("season", {})).get("number", 1)), opponent_id, Array(underground.history).size()],
		"opponent_id":opponent_id, "opponent":opponent, "bet":bet, "multiplier":float(limits.multiplier),
		"possible_return":roundi(float(bet) * float(limits.multiplier)), "mode":mode, "status":"in_progress",
		"rules":CareerConfig.match_rules(7, 1.10 + float(opponent_index) * 0.035, "Circuito clandestino"),
	}
	underground["pending_match"] = pending
	state["underground"] = underground
	return {"ok":true, "pending_match":pending}

static func simulate_pending(state: Dictionary) -> Dictionary:
	var underground: Dictionary = normalize(state.get("underground", {}))
	var pending: Dictionary = underground.get("pending_match", {})
	if pending.is_empty():
		return {}
	var player_club: Dictionary = state.get("club", {})
	player_club["roster"] = state.get("roster", [])
	var opponent: Dictionary = pending.opponent
	var result: Dictionary = CareerMatchSimulationManager.simulate_match(player_club, Dictionary(opponent.club), Dictionary(pending.rules), absi(hash(String(pending.id))), {"strategy_a":String(state.get("strategy", "balanced")), "season_progress":0.5})
	return complete_match(state, String(result.winner_id) == String(player_club.get("id", CareerSeasonManager.PLAYER_CLUB_ID)), result)

static func complete_match(state: Dictionary, won: bool, result_value: Dictionary) -> Dictionary:
	var underground: Dictionary = normalize(state.get("underground", {}))
	var pending: Dictionary = underground.get("pending_match", {})
	if pending.is_empty():
		return {}
	var player_id: String = String(Dictionary(state.get("club", {})).get("id", CareerSeasonManager.PLAYER_CLUB_ID))
	var opponent_club_id: String = String(Dictionary(Dictionary(pending.get("opponent", {})).get("club", {})).get("id", "underground_opponent"))
	var submitted: Dictionary = result_value.duplicate(true)
	submitted["winner_id"] = player_id if won else opponent_club_id
	submitted["loser_id"] = opponent_club_id if won else player_id
	submitted["club_a_id"] = player_id
	submitted["club_b_id"] = opponent_club_id
	var result: Dictionary = CareerMatchSimulationManager.legalize_result(submitted, Dictionary(pending.rules), won, absi(hash(String(pending.id))))
	var payout: int = roundi(float(pending.bet) * float(pending.multiplier)) if won else 0
	if payout > 0:
		CareerEconomyManager.earn(state, payout, "underground_winnings")
	underground["wins"] = int(underground.get("wins", 0)) + (1 if won else 0)
	underground["losses"] = int(underground.get("losses", 0)) + (0 if won else 1)
	underground["streak"] = int(underground.get("streak", 0)) + 1 if won else 0
	underground["best_streak"] = maxi(int(underground.get("best_streak", 0)), int(underground.streak))
	underground["reputation"] = clampi(int(underground.get("reputation", 0)) + (3 if won else -1), 0, 100)
	var risk: Dictionary = _roll_risk(state, pending, won)
	underground["last_risk"] = risk
	var record := {"id":String(pending.id), "won":won, "bet":int(pending.bet), "payout":payout, "result":result, "risk":risk, "opponent_id":String(pending.opponent_id), "reputation":int(underground.reputation)}
	var history: Array = underground.get("history", [])
	history.push_front(record)
	if history.size() > 80:
		history.resize(80)
	underground["history"] = history
	underground["pending_match"] = {}
	state["underground"] = underground
	result["won"] = won
	result["bet"] = int(pending.bet)
	result["payout"] = payout
	result["net"] = payout - int(pending.bet)
	result["risk"] = risk
	result["underground_reputation"] = int(underground.reputation)
	return result

static func recover_interrupted_match(state: Dictionary) -> void:
	var underground: Dictionary = normalize(state.get("underground", {}))
	var pending: Dictionary = underground.get("pending_match", {})
	if pending.is_empty():
		return
	CareerEconomyManager.earn(state, int(pending.get("bet", 0)), "underground_bet_refund")
	underground["pending_match"] = {}
	state["underground"] = underground

static func _roll_risk(state: Dictionary, pending: Dictionary, won: bool) -> Dictionary:
	var reputation: int = int(Dictionary(state.get("underground", {})).get("reputation", 0))
	var chance: float = float(CareerConfig.UNDERGROUND.risk_chance) + float(reputation) * 0.0012 + (0.05 if not won else 0.0)
	var roll: float = float(absi(hash("risk:%s:%s" % [String(pending.id), str(won)])) % 10000) / 10000.0
	if roll >= chance:
		return {"occurred":false, "type":"none", "label":"Nenhuma consequência adicional"}
	var types: Array[String] = ["fatigue", "morale", "club_pressure", "unavailable", "financial_penalty"]
	var risk_type: String = types[absi(hash("risk_type:%s" % String(pending.id))) % types.size()]
	var athlete: Dictionary = _active_athlete(state)
	var detail: String = ""
	match risk_type:
		"fatigue":
			var fatigue: int = int(CareerConfig.UNDERGROUND.fatigue_min) + absi(hash(String(pending.id))) % (int(CareerConfig.UNDERGROUND.fatigue_max) - int(CareerConfig.UNDERGROUND.fatigue_min) + 1)
			athlete["fatigue"] = clampi(int(athlete.get("fatigue", 0)) + fatigue, 0, 100)
			athlete["energy"] = 100 - int(athlete.fatigue)
			detail = "Fadiga adicional: +%d" % fatigue
		"morale":
			athlete["morale"] = maxi(15, int(athlete.get("morale", 65)) - 6)
			detail = "A pressão reduziu a moral do atleta"
		"club_pressure":
			state["fan_reputation"] = maxi(0, int(state.get("fan_reputation", 55)) - 2)
			detail = "A diretoria e a torcida souberam do desafio"
		"unavailable":
			athlete["availability"] = "unavailable"
			athlete["unavailable_rounds"] = 1
			detail = "Atleta indisponível por uma rodada"
		"financial_penalty":
			var penalty: int = mini(int(state.get("career_credits", 0)), roundi(float(pending.bet) * 0.22))
			if penalty > 0:
				CareerEconomyManager.spend(state, penalty, "underground_penalty")
			detail = "Penalidade financeira: € %d" % penalty
	return {"occurred":true, "type":risk_type, "label":detail}

static func _active_athlete(state: Dictionary) -> Dictionary:
	var active_id: String = String(state.get("active_athlete_id", ""))
	for athlete: Dictionary in state.get("roster", []):
		if String(athlete.get("id", "")) == active_id:
			return athlete
	return Dictionary(Array(state.get("roster", []))[0]) if not Array(state.get("roster", [])).is_empty() else {}

static func _difficulty_label(overall: int) -> String:
	if overall < 62: return "ACESSÍVEL"
	if overall < 72: return "COMPETITIVO"
	if overall < 82: return "DIFÍCIL"
	if overall < 90: return "BRUTAL"
	return "LENDÁRIO"

static func _risk_label(index: int, reputation: int) -> String:
	var score: int = index * 7 + floori(float(reputation) / 4.0)
	if score < 22: return "BAIXO"
	if score < 48: return "MÉDIO"
	if score < 72: return "ALTO"
	return "EXTREMO"

static func _snap_bet(value: int, step: int) -> int:
	return roundi(float(value) / float(maxi(1, step))) * maxi(1, step)
