class_name CareerBoardManager
extends RefCounted

const STATUS_LABELS := {
	"critical":"Em risco", "concerned":"Preocupada", "stable":"Estável",
	"satisfied":"Satisfeita", "delighted":"Muito satisfeita",
}

static func normalize_state(state: Dictionary) -> void:
	state["coach_reputation"] = clampi(int(state.get("coach_reputation", 5)), 0, 100)
	var board: Dictionary = Dictionary(state.get("board", {})).duplicate(true)
	board["confidence"] = clampi(int(board.get("confidence", 55)), 0, 100)
	board["season"] = maxi(1, int(board.get("season", Dictionary(state.get("season", {})).get("number", 1))))
	board["objectives"] = Array(board.get("objectives", []))
	board["history"] = Array(board.get("history", []))
	board["last_evaluation_day"] = maxi(0, int(board.get("last_evaluation_day", 0)))
	if Array(board.objectives).is_empty():
		board["objectives"] = create_objectives(state)
	_update_status(board)
	state["board"] = board
	state["club_decisions"] = Array(state.get("club_decisions", []))
	state["decision_history"] = Array(state.get("decision_history", []))

static func create_objectives(state: Dictionary) -> Array[Dictionary]:
	var reputation: int = int(state.get("reputation", 0))
	var season_number: int = maxi(1, int(Dictionary(state.get("season", {})).get("number", 1)))
	var wins_target: int = clampi(4 + floori(float(reputation) / 22.0), 4, 8)
	var facility_total: int = _facility_total(Dictionary(Dictionary(state.get("club", {})).get("facilities", {})))
	return [
		{"id":"wins_s%d" % season_number, "type":"wins", "label":"Vencer %d partidas de liga" % wins_target, "target":wins_target, "progress":0, "mandatory":true, "completed":false},
		{"id":"finance_s%d" % season_number, "type":"finance", "label":"Encerrar com caixa mínimo de € 30.000", "target":30000, "progress":int(state.get("career_credits", 0)), "mandatory":true, "completed":false},
		{"id":"facility_s%d" % season_number, "type":"facility", "label":"Entregar uma melhoria de instalação", "target":facility_total + 1, "progress":facility_total, "mandatory":false, "completed":false},
	]

static func refresh(state: Dictionary) -> Dictionary:
	var board: Dictionary = state.get("board", {})
	var objectives: Array = board.get("objectives", [])
	var completed_count := 0
	for objective: Dictionary in objectives:
		var progress := 0
		match String(objective.get("type", "")):
			"wins": progress = int(Dictionary(state.get("season", {})).get("league_wins", 0))
			"finance": progress = int(state.get("career_credits", 0))
			"facility": progress = _facility_total(Dictionary(Dictionary(state.get("club", {})).get("facilities", {})))
		objective["progress"] = progress
		objective["completed"] = progress >= int(objective.get("target", 1))
		completed_count += 1 if bool(objective.completed) else 0
	board["objectives"] = objectives
	_update_status(board)
	state["board"] = board
	return {"completed":completed_count, "total":objectives.size(), "confidence":int(board.confidence), "status":String(board.status)}

static func after_match(state: Dictionary, won: bool) -> void:
	var board: Dictionary = state.get("board", {})
	board["confidence"] = clampi(int(board.get("confidence", 55)) + (2 if won else -1), 0, 100)
	state["coach_reputation"] = clampi(int(state.get("coach_reputation", 5)) + (2 if won else 0), 0, 100)
	state["board"] = board
	refresh(state)

static func finalize_season(state: Dictionary) -> Dictionary:
	refresh(state)
	var board: Dictionary = state.get("board", {})
	var mandatory_failed := 0
	var completed := 0
	var objective_total: int = Array(board.get("objectives", [])).size()
	for objective: Dictionary in board.get("objectives", []):
		if bool(objective.get("completed", false)):
			completed += 1
		elif bool(objective.get("mandatory", false)):
			mandatory_failed += 1
	var delta: int = completed * 5 - mandatory_failed * 9
	board["confidence"] = clampi(int(board.get("confidence", 55)) + delta, 0, 100)
	state["coach_reputation"] = clampi(int(state.get("coach_reputation", 5)) + completed * 3 - mandatory_failed * 2, 0, 100)
	var history: Array = board.get("history", [])
	history.push_front({"season":int(board.get("season", 1)), "completed":completed, "total":objective_total, "confidence":int(board.confidence)})
	if history.size() > 12:
		history.resize(12)
	board["history"] = history
	board["season"] = int(Dictionary(state.get("season", {})).get("number", 1)) + 1
	board["objectives"] = []
	_update_status(board)
	state["board"] = board
	return {"completed":completed, "failed":mandatory_failed, "total":objective_total, "confidence":int(board.confidence), "delta":delta}

static func begin_new_season(state: Dictionary) -> void:
	var board: Dictionary = state.get("board", {})
	board["season"] = int(Dictionary(state.get("season", {})).get("number", 1))
	board["objectives"] = create_objectives(state)
	board["last_evaluation_day"] = 0
	state["board"] = board
	refresh(state)

static func process_day(state: Dictionary, current_day: int) -> Array[Dictionary]:
	refresh(state)
	var board: Dictionary = state.get("board", {})
	if current_day - int(board.get("last_evaluation_day", 0)) >= 14:
		board["last_evaluation_day"] = current_day
		state["board"] = board
	if not Array(state.get("club_decisions", [])).is_empty() or current_day < 8 or current_day % 15 != 0:
		return []
	var decision := _story_decision(state, current_day)
	state["club_decisions"] = [decision]
	return [{"type":"club_story", "day":current_day, "title":String(decision.title), "body":String(decision.body)}]

static func respond_decision(state: Dictionary, decision_id: String, choice_id: String) -> Dictionary:
	var pending: Array = state.get("club_decisions", [])
	for index in range(pending.size()):
		var decision: Dictionary = pending[index]
		if String(decision.get("id", "")) != decision_id:
			continue
		for choice: Dictionary in decision.get("choices", []):
			if String(choice.get("id", "")) != choice_id:
				continue
			var cost: int = int(choice.get("cost", 0))
			if cost > 0 and not CareerEconomyManager.spend(state, cost, "club_decision"):
				return {"ok":false, "reason":"Caixa insuficiente"}
			state["coach_reputation"] = clampi(int(state.get("coach_reputation", 5)) + int(choice.get("coach_reputation", 0)), 0, 100)
			state["reputation"] = clampi(int(state.get("reputation", 0)) + int(choice.get("club_reputation", 0)), 0, 100)
			var board: Dictionary = state.get("board", {})
			board["confidence"] = clampi(int(board.get("confidence", 55)) + int(choice.get("board_confidence", 0)), 0, 100)
			state["board"] = board
			for athlete: Dictionary in state.get("roster", []):
				athlete["morale"] = clampi(int(athlete.get("morale", 65)) + int(choice.get("morale", 0)), 15, 100)
			pending.remove_at(index)
			state["club_decisions"] = pending
			var history: Array = state.get("decision_history", [])
			history.push_front({"decision":decision_id, "choice":choice_id, "day":int(state.get("career_day", 1)), "result":String(choice.get("result", "Decisão registrada."))})
			if history.size() > 20:
				history.resize(20)
			state["decision_history"] = history
			_update_status(board)
			return {"ok":true, "title":String(decision.title), "result":String(choice.get("result", "Decisão registrada."))}
	return {"ok":false, "reason":"Decisão não está mais disponível"}

static func status_label(board: Dictionary) -> String:
	return String(STATUS_LABELS.get(String(board.get("status", "stable")), "Estável"))

static func _story_decision(state: Dictionary, current_day: int) -> Dictionary:
	var variant: int = absi(hash("club_story:%d:%s" % [current_day, String(Dictionary(state.get("club", {})).get("name", "clube"))])) % 3
	if variant == 0:
		return {"id":"champion_%d" % current_day, "title":"Um antigo campeão visita a sede", "body":"A equipe quer transformar a visita em uma clínica aberta para jovens e torcedores.", "choices":[
			{"id":"host", "label":"ORGANIZAR CLÍNICA  •  € 2.500", "cost":2500, "morale":3, "coach_reputation":2, "club_reputation":1, "board_confidence":1, "result":"A visita lotou o salão e inspirou o elenco."},
			{"id":"routine", "label":"MANTER A ROTINA", "cost":0, "morale":0, "coach_reputation":0, "club_reputation":0, "board_confidence":0, "result":"O clube preservou o planejamento do dia."},
		]}
	if variant == 1:
		return {"id":"maintenance_%d" % current_day, "title":"A oficina pede manutenção preventiva", "body":"O técnico encontrou desgaste nas tabelas antes que ele afete o treino.", "choices":[
			{"id":"repair", "label":"AUTORIZAR MANUTENÇÃO  •  € 4.000", "cost":4000, "morale":2, "coach_reputation":1, "club_reputation":0, "board_confidence":2, "result":"As mesas voltaram a responder com consistência."},
			{"id":"delay", "label":"ADIAR O SERVIÇO", "cost":0, "morale":-2, "coach_reputation":0, "club_reputation":0, "board_confidence":-1, "result":"A equipe aceitou, mas reclamou das condições de treino."},
		]}
	return {"id":"media_%d" % current_day, "title":"O patrocinador propõe um dia de mídia", "body":"A exposição ajuda o clube, mas interrompe parte da recuperação do elenco.", "choices":[
		{"id":"accept", "label":"ABRIR O CLUBE À IMPRENSA", "cost":0, "morale":-1, "coach_reputation":1, "club_reputation":2, "board_confidence":1, "result":"A marca e o clube ganharam espaço no noticiário."},
		{"id":"protect", "label":"PROTEGER A PREPARAÇÃO", "cost":0, "morale":2, "coach_reputation":1, "club_reputation":0, "board_confidence":0, "result":"O elenco valorizou a prioridade dada ao trabalho."},
	]}

static func _update_status(board: Dictionary) -> void:
	var confidence: int = int(board.get("confidence", 55))
	board["status"] = "critical" if confidence < 25 else ("concerned" if confidence < 45 else ("stable" if confidence < 65 else ("satisfied" if confidence < 85 else "delighted")))

static func _facility_total(facilities: Dictionary) -> int:
	var total := 0
	for value: Variant in facilities.values():
		total += int(value)
	return total
