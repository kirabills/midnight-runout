class_name CareerTrainingManager
extends RefCounted

const TRAINING_LABELS := {
	"precision":"Precisão", "power_control":"Controle de força", "spin":"Efeito",
	"bank_shot":"Ataque e tabelas", "strategy":"Estratégia", "defense":"Defesa",
	"consistency":"Consistência", "emotional_control":"Preparação mental",
}

const LOADS := {
	"light":{"label":"Leve", "fatigue":3, "progress":18, "morale":1, "cost":600},
	"balanced":{"label":"Equilibrada", "fatigue":7, "progress":32, "morale":0, "cost":1200},
	"intense":{"label":"Intensa", "fatigue":14, "progress":48, "morale":-2, "cost":2200},
}

static func normalize_state(state: Dictionary) -> void:
	var activities: Array[Dictionary] = []
	for value: Variant in Array(state.get("training_activities", [])):
		if value is not Dictionary:
			continue
		var activity: Dictionary = Dictionary(value).duplicate(true)
		if not TRAINING_LABELS.has(String(activity.get("attribute", ""))) or not LOADS.has(String(activity.get("load", ""))):
			continue
		activity["day"] = maxi(1, int(activity.get("day", int(state.get("career_day", 1)) + 1)))
		activity["status"] = String(activity.get("status", "scheduled"))
		activities.append(activity)
	state["training_activities"] = activities
	state["training_history"] = Array(state.get("training_history", []))

static func schedule_individual(state: Dictionary, athlete_id: String, attribute: String, training_load: String) -> Dictionary:
	if not TRAINING_LABELS.has(attribute) or not LOADS.has(training_load):
		return {"ok":false, "reason":"Plano de treino inválido"}
	var athlete := _athlete_by_id(state, athlete_id)
	if athlete.is_empty():
		return {"ok":false, "reason":"Atleta não encontrado"}
	if _has_activity_on_day(state, athlete_id, int(state.get("career_day", 1)) + 1):
		return {"ok":false, "reason":"O atleta já possui atividade amanhã"}
	var load_data: Dictionary = LOADS[training_load]
	var cost: int = int(load_data.cost)
	if not CareerEconomyManager.spend(state, cost, "individual_training"):
		return {"ok":false, "reason":"Orçamento insuficiente", "cost":cost}
	var activity := {
		"id":"training_%s_%d" % [athlete_id, int(state.get("career_day", 1)) + 1],
		"type":"individual", "athlete_id":athlete_id, "athlete_name":String(athlete.name),
		"attribute":attribute, "load":training_load, "cost":cost,
		"day":int(state.get("career_day", 1)) + 1, "status":"scheduled",
	}
	var activities: Array = state.get("training_activities", [])
	activities.append(activity)
	state["training_activities"] = activities
	return {"ok":true, "activity":activity, "cost":cost}

static func schedule_team(state: Dictionary, attribute: String, training_load: String) -> Dictionary:
	if not TRAINING_LABELS.has(attribute) or not LOADS.has(training_load):
		return {"ok":false, "reason":"Plano de treino inválido"}
	var day: int = int(state.get("career_day", 1)) + 1
	for activity: Dictionary in state.get("training_activities", []):
		if int(activity.get("day", 0)) == day:
			return {"ok":false, "reason":"Já existem atividades do elenco amanhã"}
	var load_data: Dictionary = LOADS[training_load]
	var roster_size: int = Array(state.get("roster", [])).size()
	var cost: int = int(load_data.cost) * maxi(2, roster_size) / 2
	if not CareerEconomyManager.spend(state, cost, "team_training"):
		return {"ok":false, "reason":"Orçamento insuficiente", "cost":cost}
	var activity := {
		"id":"team_training_%d" % day, "type":"team", "athlete_id":"team", "athlete_name":"Elenco",
		"attribute":attribute, "load":training_load, "cost":cost, "day":day, "status":"scheduled",
	}
	var activities: Array = state.get("training_activities", [])
	activities.append(activity)
	state["training_activities"] = activities
	return {"ok":true, "activity":activity, "cost":cost}

static func process_day(state: Dictionary, current_day: int) -> Array[Dictionary]:
	var notifications: Array[Dictionary] = []
	var remaining: Array[Dictionary] = []
	for activity: Dictionary in state.get("training_activities", []):
		if String(activity.get("status", "scheduled")) != "scheduled" or int(activity.get("day", current_day + 1)) > current_day:
			remaining.append(activity)
			continue
		var targets: Array[Dictionary] = []
		if String(activity.get("type", "individual")) == "team":
			for athlete: Dictionary in state.get("roster", []):
				targets.append(athlete)
		else:
			var target := _athlete_by_id(state, String(activity.get("athlete_id", "")))
			if not target.is_empty():
				targets.append(target)
		var improved_names: Array[String] = []
		for athlete: Dictionary in targets:
			if _apply_development(state, athlete, String(activity.attribute), String(activity.load)):
				improved_names.append(String(athlete.name))
		activity["status"] = "completed"
		activity["completed_day"] = current_day
		var history: Array = state.get("training_history", [])
		history.push_front(activity.duplicate(true))
		if history.size() > 30:
			history.resize(30)
		state["training_history"] = history
		notifications.append({
			"type":"training_complete", "day":current_day, "title":"Treino concluído",
			"body":"%s trabalhou %s com carga %s%s." % [String(activity.athlete_name), String(TRAINING_LABELS[activity.attribute]), String(LOADS[activity.load].label).to_lower(), " e evoluiu" if not improved_names.is_empty() else ""],
		})
	state["training_activities"] = remaining
	return notifications

static func _apply_development(state: Dictionary, athlete: Dictionary, attribute: String, training_load: String) -> bool:
	var load_data: Dictionary = LOADS[training_load]
	var facilities: Dictionary = Dictionary(state.get("club", {})).get("facilities", {})
	var training_level: int = int(facilities.get("training", 0))
	var recovery_level: int = int(facilities.get("recovery", 0))
	var player_area_level: int = int(facilities.get("player_area", 0))
	var overall: int = CareerAthleteManager.calculate_overall(athlete)
	var potential: int = int(athlete.get("potential", overall))
	var growth_room: int = maxi(0, potential - overall)
	var progress: Dictionary = Dictionary(athlete.get("development_progress", {})).duplicate(true)
	var specialization: String = String(Dictionary(state.get("club_business", {})).get("specialization", "hybrid"))
	var specialization_bonus: float = 1.08 if specialization == "competitive" else 1.0
	var gained: int = roundi(float(load_data.progress) * (1.0 + training_level * 0.11) * (0.55 + float(growth_room) / 28.0) * specialization_bonus)
	progress[attribute] = int(progress.get(attribute, 0)) + maxi(4, gained)
	var improved := false
	while int(progress[attribute]) >= 100 and int(athlete.get(attribute, 50)) < potential:
		progress[attribute] = int(progress[attribute]) - 100
		athlete[attribute] = int(athlete.get(attribute, 50)) + 1
		improved = true
	athlete["development_progress"] = progress
	var fatigue_gain: int = maxi(1, int(load_data.fatigue) - recovery_level)
	athlete["fatigue"] = clampi(int(athlete.get("fatigue", 0)) + fatigue_gain, 0, 100)
	athlete["energy"] = 100 - int(athlete.fatigue)
	var morale_delta: int = int(load_data.morale) + (1 if player_area_level >= 2 else 0)
	if training_load == "intense" and int(athlete.fatigue) >= 72:
		morale_delta -= 3
	athlete["morale"] = clampi(int(athlete.get("morale", 65)) + morale_delta, 15, 100)
	athlete["confidence"] = clampi(int(athlete.get("confidence", 65)) + (2 if improved else 0), 20, 100)
	athlete["overall"] = CareerAthleteManager.calculate_overall(athlete)
	athlete["market_value"] = CareerAthleteManager.calculate_market_value(athlete)
	return improved

static func _athlete_by_id(state: Dictionary, athlete_id: String) -> Dictionary:
	for athlete: Dictionary in state.get("roster", []):
		if String(athlete.get("id", "")) == athlete_id:
			return athlete
	return {}

static func _has_activity_on_day(state: Dictionary, athlete_id: String, day: int) -> bool:
	for activity: Dictionary in state.get("training_activities", []):
		if int(activity.get("day", 0)) != day:
			continue
		if String(activity.get("type", "")) == "team" or String(activity.get("athlete_id", "")) == athlete_id:
			return true
	return false

static func begin_session(state: Dictionary, attribute: String) -> bool:
	if not TRAINING_LABELS.has(attribute) or not Dictionary(state.get("training_session", {})).is_empty():
		return false
	state["training_session"] = {"attribute":attribute, "pocketed":0, "shots":0, "started_at":int(Time.get_unix_time_from_system())}
	return true

static func record_pocket(state: Dictionary, ball_number: int) -> void:
	var session: Dictionary = state.get("training_session", {})
	if session.is_empty() or ball_number == 0:
		return
	session["pocketed"] = int(session.get("pocketed", 0)) + 1

static func finish_session(state: Dictionary, athlete: Dictionary, manual_score: int = -1) -> Dictionary:
	var session: Dictionary = state.get("training_session", {})
	if session.is_empty():
		return {}
	var score := manual_score
	if score < 0:
		score = clampi(45 + int(session.get("pocketed", 0)) * 9, 0, 100)
	var bonus := clampi(floori(float(score) / 20.0), 1, 5)
	var fatigue := 4 + bonus * 2
	var bonuses: Dictionary = athlete.get("temporary_bonuses", {})
	bonuses[String(session.attribute)] = maxi(int(bonuses.get(String(session.attribute), 0)), bonus)
	athlete["temporary_bonuses"] = bonuses
	athlete["fatigue"] = clampi(int(athlete.get("fatigue", 0)) + fatigue, 0, 100)
	athlete["energy"] = 100 - int(athlete.fatigue)
	var training_level: int = int(Dictionary(Dictionary(state.get("club", {})).get("facilities", {})).get("training", 0))
	var progress: Dictionary = Dictionary(athlete.get("development_progress", {})).duplicate(true)
	var progress_gain: int = 12 + roundi(float(score) * 0.18) + training_level * 3
	progress[String(session.attribute)] = int(progress.get(String(session.attribute), 0)) + progress_gain
	var permanent_gain := 0
	if int(progress[String(session.attribute)]) >= 100 and int(athlete.get(String(session.attribute), 50)) < int(athlete.get("potential", athlete.get("overall", 50))):
		progress[String(session.attribute)] = int(progress[String(session.attribute)]) - 100
		athlete[String(session.attribute)] = int(athlete.get(String(session.attribute), 50)) + 1
		athlete["overall"] = CareerAthleteManager.calculate_overall(athlete)
		permanent_gain = 1
	athlete["development_progress"] = progress
	state["training_session"] = {}
	return {"attribute":String(session.attribute), "score":score, "bonus":bonus, "fatigue":fatigue, "progress":progress_gain, "permanent_gain":permanent_gain}
