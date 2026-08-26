class_name CareerAthleteManager
extends RefCounted

const ATTRIBUTE_KEYS: Array[String] = [
	"precision", "power_control", "spin", "bank_shot", "defense",
	"strategy", "consistency", "emotional_control",
]
const PERSONALITIES: Array[String] = [
	"ambicioso", "leal", "trabalhador", "temperamental", "frio", "confiante", "instável",
]

static func create_athlete(athlete_id: String, name: String, age: int, nationality: String, base: int, potential: int, personality: String, seed_value: int = 1) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var athlete := {
		"id": athlete_id,
		"name": name,
		"age": age,
		"nationality": nationality,
		"potential": clampi(potential, base, 99),
		"precision": clampi(base + rng.randi_range(-3, 4), 35, 99),
		"power_control": clampi(base + rng.randi_range(-4, 3), 35, 99),
		"spin": clampi(base + rng.randi_range(-5, 5), 35, 99),
		"bank_shot": clampi(base + rng.randi_range(-5, 5), 35, 99),
		"defense": clampi(base + rng.randi_range(-5, 5), 35, 99),
		"strategy": clampi(base + rng.randi_range(-4, 4), 35, 99),
		"consistency": clampi(base + rng.randi_range(-4, 4), 35, 99),
		"emotional_control": clampi(base + rng.randi_range(-5, 5), 35, 99),
		"form": 70,
		"confidence": 65,
		"energy": 92,
		"fatigue": 8,
		"salary": maxi(800, base * base * 3),
		"market_value": maxi(12000, base * base * base * 2),
		"personality": personality if PERSONALITIES.has(personality) else "trabalhador",
		"contract_seasons": 2,
		"temporary_bonuses": {},
		"matches": 0,
		"wins": 0,
	}
	athlete["overall"] = calculate_overall(athlete)
	return athlete

static func starter_roster() -> Array[Dictionary]:
	return [
		create_athlete("athlete_lucas", "Lucas Andrade", 23, "Brasil", 66, 82, "trabalhador", 1701),
		create_athlete("athlete_mateo", "Mateo Rojas", 28, "Argentina", 63, 72, "leal", 2802),
	]

static func calculate_overall(athlete: Dictionary) -> int:
	var weighted := (
		float(athlete.get("precision", 50)) * 0.22
		+ float(athlete.get("power_control", 50)) * 0.14
		+ float(athlete.get("spin", 50)) * 0.12
		+ float(athlete.get("bank_shot", 50)) * 0.10
		+ float(athlete.get("defense", 50)) * 0.12
		+ float(athlete.get("strategy", 50)) * 0.13
		+ float(athlete.get("consistency", 50)) * 0.10
		+ float(athlete.get("emotional_control", 50)) * 0.07
	)
	return clampi(roundi(weighted), 1, 99)

static func effective_attributes(athlete: Dictionary) -> Dictionary:
	var effective := athlete.duplicate(true)
	var bonuses: Dictionary = athlete.get("temporary_bonuses", {})
	for key in ATTRIBUTE_KEYS:
		var form_modifier := roundi((float(athlete.get("form", 70)) - 70.0) * 0.08)
		var confidence_modifier := roundi((float(athlete.get("confidence", 65)) - 65.0) * 0.06)
		var fatigue_penalty := roundi(float(athlete.get("fatigue", 0)) * 0.09)
		effective[key] = clampi(int(athlete.get(key, 50)) + int(bonuses.get(key, 0)) + form_modifier + confidence_modifier - fatigue_penalty, 25, 99)
	effective["overall"] = calculate_overall(effective)
	return effective

static func clear_temporary_bonuses(athlete: Dictionary) -> void:
	athlete["temporary_bonuses"] = {}

static func apply_match_result(athlete: Dictionary, won: bool, importance: float = 1.0) -> void:
	athlete["matches"] = int(athlete.get("matches", 0)) + 1
	if won:
		athlete["wins"] = int(athlete.get("wins", 0)) + 1
	athlete["confidence"] = clampi(int(athlete.get("confidence", 65)) + roundi((4.0 if won else -3.0) * importance), 20, 100)
	athlete["form"] = clampi(roundi(lerpf(float(athlete.get("form", 70)), 82.0 if won else 55.0, 0.12)), 20, 100)
	athlete["fatigue"] = clampi(int(athlete.get("fatigue", 0)) + roundi(8.0 * importance), 0, 100)
	athlete["energy"] = 100 - int(athlete["fatigue"])
	clear_temporary_bonuses(athlete)

static func develop(athlete: Dictionary, facility_level: int, staff_level: int) -> void:
	var overall := calculate_overall(athlete)
	var potential := int(athlete.get("potential", overall))
	if overall >= potential or int(athlete.get("age", 30)) >= 34:
		return
	var growth_chance := clampf(0.22 + facility_level * 0.06 + staff_level * 0.04, 0.0, 0.72)
	var deterministic := float(absi(hash("%s:%d:%d" % [String(athlete.get("id", "")), int(athlete.get("matches", 0)), facility_level])) % 1000) / 1000.0
	if deterministic > growth_chance:
		return
	var weakest := ATTRIBUTE_KEYS[0]
	for key in ATTRIBUTE_KEYS:
		if int(athlete.get(key, 50)) < int(athlete.get(weakest, 50)):
			weakest = key
	athlete[weakest] = mini(potential, int(athlete.get(weakest, 50)) + 1)
	athlete["overall"] = calculate_overall(athlete)

