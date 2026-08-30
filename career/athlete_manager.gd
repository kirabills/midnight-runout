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
		"club_id": "",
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
		"morale": 65,
		"confidence": 65,
		"energy": 92,
		"fatigue": 8,
		"salary": maxi(800, base * base * 3),
		"market_value": maxi(12000, base * base * base * 2),
		"personality": personality if PERSONALITIES.has(personality) else "trabalhador",
		"role":"Profissional",
		"experience":clampi((age - 16) * 4, 5, 98),
		"reputation":clampi(base - 35, 5, 95),
		"contract_seasons": 2,
		"temporary_bonuses": {},
		"matches": 0,
		"wins": 0,
		"losses": 0,
		"frames_won": 0,
		"frames_lost": 0,
		"win_streak": 0,
		"best_win_streak": 0,
		"titles": 0,
		"finals": 0,
		"ranking_points": maxi(40, base * 3),
		"ranking_bonus":0,
		"ranking_position": 999,
		"best_ranking": 999,
		"seasons": 0,
		"club_history": [],
		"match_history": [],
		"availability":"available",
		"unavailable_rounds":0,
	}
	athlete["positioning"] = int(athlete.strategy)
	athlete["overall"] = calculate_overall(athlete)
	return athlete

static func starter_roster() -> Array[Dictionary]:
	return [
		create_athlete("athlete_lucas", "Lucas Andrade", 23, "Brasil", 66, 82, "trabalhador", 1701),
		create_athlete("athlete_mateo", "Mateo Rojas", 28, "Argentina", 63, 72, "leal", 2802),
		create_athlete("athlete_helena", "Helena Costa", 20, "Brasil", 61, 86, "ambicioso", 3903),
		create_athlete("athlete_omar", "Omar Haddad", 31, "Líbano", 65, 69, "frio", 4104),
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

static func normalize(athlete: Dictionary) -> Dictionary:
	var normalized: Dictionary = athlete.duplicate(true)
	var defaults: Dictionary = create_athlete(
		String(normalized.get("id", "athlete_migrated")), String(normalized.get("name", "Atleta")),
		int(normalized.get("age", 24)), String(normalized.get("nationality", "Brasil")),
		int(normalized.get("overall", 60)), int(normalized.get("potential", normalized.get("overall", 60))),
		String(normalized.get("personality", "trabalhador")), absi(hash(String(normalized.get("id", "athlete_migrated"))))
	)
	for key in defaults:
		if not normalized.has(key):
			normalized[key] = defaults[key]
	normalized["overall"] = calculate_overall(normalized)
	normalized["positioning"] = int(normalized.get("positioning", normalized.get("strategy", 50)))
	normalized["energy"] = clampi(int(normalized.get("energy", 100 - int(normalized.get("fatigue", 0)))), 0, 100)
	normalized["market_value"] = calculate_market_value(normalized)
	return normalized

static func generate_athlete(athlete_id: String, club_id: String, division_index: int, slot: int, seed_value: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var level_floor: int = 48 + division_index * 6
	var base: int = clampi(level_floor + rng.randi_range(-4, 8) + (3 if slot == 0 else 0), 42, 94)
	var age: int = rng.randi_range(17, 36)
	var potential_bonus: int = rng.randi_range(4, 15) if age <= 23 else rng.randi_range(0, 7)
	var first_name: String = CareerConfig.FIRST_NAMES[absi(hash("first:%s" % athlete_id)) % CareerConfig.FIRST_NAMES.size()]
	var last_name: String = CareerConfig.LAST_NAMES[absi(hash("last:%s" % athlete_id)) % CareerConfig.LAST_NAMES.size()]
	var nationality: String = CareerConfig.NATIONALITIES[absi(hash("nation:%s" % club_id)) % CareerConfig.NATIONALITIES.size()]
	var athlete: Dictionary = create_athlete(
		athlete_id, "%s %s" % [first_name, last_name], age, nationality, base,
		clampi(base + potential_bonus, base, 99), PERSONALITIES[absi(hash(athlete_id)) % PERSONALITIES.size()], seed_value
	)
	athlete["club_id"] = club_id
	athlete["experience"] = clampi((age - 16) * 4 + rng.randi_range(-4, 8), 5, 98)
	athlete["reputation"] = clampi(base - 35 + division_index * 3, 5, 95)
	athlete["role"] = ["Finalizador", "Estrategista", "Defensivo", "Controlador"][slot % 4]
	athlete["salary"] = maxi(900, roundi(float(base * base) * (2.0 + division_index * 0.55)))
	athlete["market_value"] = calculate_market_value(athlete)
	athlete["club_history"] = [club_id]
	return athlete

static func apply_match_result(athlete: Dictionary, won: bool, importance: float = 1.0, frames_for: int = 0, frames_against: int = 0, opponent_id: String = "", competition_id: String = "league") -> void:
	athlete["matches"] = int(athlete.get("matches", 0)) + 1
	if won:
		athlete["wins"] = int(athlete.get("wins", 0)) + 1
		athlete["win_streak"] = int(athlete.get("win_streak", 0)) + 1
		athlete["best_win_streak"] = maxi(int(athlete.get("best_win_streak", 0)), int(athlete.win_streak))
	else:
		athlete["losses"] = int(athlete.get("losses", 0)) + 1
		athlete["win_streak"] = 0
	athlete["frames_won"] = int(athlete.get("frames_won", 0)) + maxi(0, frames_for)
	athlete["frames_lost"] = int(athlete.get("frames_lost", 0)) + maxi(0, frames_against)
	athlete["confidence"] = clampi(int(athlete.get("confidence", 65)) + roundi((4.0 if won else -3.0) * importance), 20, 100)
	athlete["morale"] = clampi(int(athlete.get("morale", 65)) + roundi((3.0 if won else -2.0) * importance), 15, 100)
	athlete["form"] = clampi(roundi(lerpf(float(athlete.get("form", 70)), 82.0 if won else 55.0, 0.12)), 20, 100)
	athlete["fatigue"] = clampi(int(athlete.get("fatigue", 0)) + roundi(8.0 * importance), 0, 100)
	athlete["energy"] = 100 - int(athlete["fatigue"])
	var history: Array = athlete.get("match_history", [])
	history.push_front({"won":won, "frames_for":frames_for, "frames_against":frames_against, "opponent_id":opponent_id, "competition_id":competition_id})
	if history.size() > CareerConfig.MAX_MATCH_HISTORY:
		history.resize(CareerConfig.MAX_MATCH_HISTORY)
	athlete["match_history"] = history
	athlete["market_value"] = calculate_market_value(athlete)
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
	athlete["market_value"] = calculate_market_value(athlete)

static func process_new_season(athlete: Dictionary, facility_level: int, staff_level: int, season_number: int) -> Dictionary:
	athlete["age"] = int(athlete.get("age", 20)) + 1
	athlete["seasons"] = int(athlete.get("seasons", 0)) + 1
	athlete["contract_seasons"] = maxi(0, int(athlete.get("contract_seasons", 1)) - 1)
	athlete["fatigue"] = maxi(0, int(athlete.get("fatigue", 0)) - 28)
	athlete["energy"] = 100 - int(athlete.fatigue)
	athlete["form"] = clampi(roundi(lerpf(float(athlete.get("form", 70)), 70.0, 0.45)), 35, 90)
	athlete["morale"] = clampi(roundi(lerpf(float(athlete.get("morale", 65)), 65.0, 0.30)), 25, 95)
	var age: int = int(athlete.age)
	var retired: bool = age >= 40 or (age >= 36 and absi(hash("retire:%s:%d" % [String(athlete.id), season_number])) % 100 < (age - 35) * 16)
	if not retired and age <= 27:
		develop(athlete, facility_level, staff_level)
	elif not retired and age >= 33:
		var decline_count: int = 1 + (1 if age >= 37 else 0)
		for index in range(decline_count):
			var key: String = ATTRIBUTE_KEYS[absi(hash("decline:%s:%d:%d" % [String(athlete.id), season_number, index])) % ATTRIBUTE_KEYS.size()]
			athlete[key] = maxi(35, int(athlete.get(key, 50)) - 1)
	athlete["overall"] = calculate_overall(athlete)
	athlete["market_value"] = calculate_market_value(athlete)
	return {"retired":retired, "athlete_id":String(athlete.get("id", ""))}

static func calculate_market_value(athlete: Dictionary) -> int:
	var overall: int = calculate_overall(athlete)
	var age: int = int(athlete.get("age", 25))
	var potential: int = int(athlete.get("potential", overall))
	var form: int = int(athlete.get("form", 70))
	var reputation: int = int(athlete.get("reputation", maxi(5, overall - 40)))
	var contract: int = int(athlete.get("contract_seasons", 1))
	var age_factor: float = 1.20 if age <= 22 else (1.0 if age <= 29 else maxf(0.42, 1.0 - float(age - 29) * 0.075))
	var potential_factor: float = 1.0 + maxf(0.0, float(potential - overall)) * 0.045
	var form_factor: float = clampf(0.72 + float(form) / 230.0, 0.78, 1.18)
	var reputation_factor: float = 0.82 + float(reputation) / 260.0
	var contract_factor: float = 0.76 + minf(4.0, float(contract)) * 0.09
	return maxi(8000, roundi(float(overall * overall * overall) * 1.72 * age_factor * potential_factor * form_factor * reputation_factor * contract_factor))
