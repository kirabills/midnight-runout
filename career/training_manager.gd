class_name CareerTrainingManager
extends RefCounted

const TRAINING_LABELS := {
	"precision":"Precisão", "power_control":"Controle de força", "spin":"Efeito",
	"bank_shot":"Tabela", "strategy":"Posicionamento", "defense":"Defesa",
}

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
	state["training_session"] = {}
	return {"attribute":String(session.attribute), "score":score, "bonus":bonus, "fatigue":fatigue}

