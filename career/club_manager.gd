class_name CareerClubManager
extends RefCounted

const MAX_FACILITY_LEVEL := 5
const FACILITIES := {
	"arena":{"label":"Salão principal", "short":"SALÃO", "base_cost":42000, "base_days":6, "benefit":"Mesas, público, renda e prestígio"},
	"reception":{"label":"Recepção", "short":"RECEPÇÃO", "base_cost":12500, "base_days":3, "benefit":"Atendimento, filas e primeira impressão"},
	"bar":{"label":"Bar", "short":"BAR", "base_cost":22000, "base_days":5, "benefit":"Bebidas, alimentos e receita social"},
	"shop":{"label":"Loja do clube", "short":"LOJA", "base_cost":25000, "base_days":5, "benefit":"Produtos, acessórios e margem comercial"},
	"storage":{"label":"Depósito e estoque", "short":"ESTOQUE", "base_cost":14000, "base_days":4, "benefit":"Capacidade de estoque e menos rupturas"},
	"vip":{"label":"Área VIP", "short":"VIP", "base_cost":48000, "base_days":7, "benefit":"Clientes premium e maior disposição a pagar"},
	"events":{"label":"Área de eventos", "short":"EVENTOS", "base_cost":56000, "base_days":8, "benefit":"Torneios, reservas e grandes públicos"},
	"training":{"label":"Centro de treinamento", "short":"TREINO", "base_cost":18000, "base_days":5, "benefit":"Evolução e mais sessões"},
	"analysis":{"label":"Sala de análise", "short":"ANÁLISE", "base_cost":21000, "base_days":5, "benefit":"Preparação, estratégia e scouting"},
	"recovery":{"label":"Academia e preparação", "short":"PREPARAÇÃO", "base_cost":19000, "base_days":5, "benefit":"Recuperação e resistência"},
	"workshop":{"label":"Oficina", "short":"OFICINA", "base_cost":16000, "base_days":4, "benefit":"Manutenção de mesas e tacos"},
	"player_area":{"label":"Área dos jogadores", "short":"JOGADORES", "base_cost":17000, "base_days":4, "benefit":"Moral, satisfação e descanso"},
	"office":{"label":"Escritório do treinador", "short":"ESCRITÓRIO", "base_cost":20000, "base_days":5, "benefit":"Gestão, relatórios e mais obras"},
	"trophy_room":{"label":"Sala de troféus", "short":"TROFÉUS", "base_cost":26000, "base_days":6, "benefit":"Prestígio, memória e patrocinadores"},
	"academy":{"label":"Núcleo de jovens", "short":"BASE", "base_cost":24000, "base_days":6, "benefit":"Captação e potencial dos jovens"},
}

const STAGE_NAMES: Array[String] = [
	"Clube de bairro", "Clube em reforma", "Clube regional", "Clube competitivo",
	"Clube profissional", "Clube de elite", "Centro de treinamento",
	"Referência nacional", "Potência internacional", "Clube lendário",
]

const PROFILE_MODIFIERS := {
	"dominant":{"money":1.65, "reputation":16, "quality":9, "youth":-2},
	"stars":{"money":1.48, "reputation":13, "quality":8, "youth":0},
	"rich":{"money":1.72, "reputation":10, "quality":5, "youth":0},
	"traditional":{"money":1.12, "reputation":9, "quality":4, "youth":0},
	"historical":{"money":1.04, "reputation":11, "quality":3, "youth":-1},
	"academy":{"money":0.92, "reputation":4, "quality":1, "youth":5},
	"youth":{"money":0.84, "reputation":2, "quality":0, "youth":6},
	"modern":{"money":1.18, "reputation":6, "quality":4, "youth":2},
	"veterans":{"money":0.98, "reputation":7, "quality":3, "youth":-4},
	"defensive":{"money":0.96, "reputation":4, "quality":2, "youth":0},
	"emerging":{"money":0.88, "reputation":2, "quality":1, "youth":3},
	"gritty":{"money":0.74, "reputation":3, "quality":0, "youth":0},
	"neighborhood":{"money":0.68, "reputation":1, "quality":-1, "youth":2},
	"small":{"money":0.62, "reputation":0, "quality":-2, "youth":2},
}

static func create_club(identity: Dictionary, division_index: int, index: int, seed_value: int) -> Dictionary:
	var profile: String = String(identity.get("profile", "traditional"))
	var modifier: Dictionary = PROFILE_MODIFIERS.get(profile, PROFILE_MODIFIERS.traditional)
	var club_id: String = "club_%02d_%02d_%08x" % [division_index + 1, index + 1, absi(hash(String(identity.get("name", "club"))))]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var base_quality: int = clampi(47 + division_index * 6 + int(modifier.quality) + rng.randi_range(-3, 3), 42, 94)
	var reputation: int = clampi(12 + division_index * 11 + int(modifier.reputation) + rng.randi_range(-3, 4), 5, 96)
	var money: int = roundi(float(55000 + division_index * 72000 + reputation * 3400) * float(modifier.money))
	var roster: Array[Dictionary] = []
	for slot in range(CareerConfig.SQUAD_SIZE):
		var athlete_id: String = "%s_p%02d" % [club_id, slot + 1]
		var athlete: Dictionary = CareerAthleteManager.generate_athlete(athlete_id, club_id, division_index, slot, seed_value + slot * 977)
		if int(modifier.youth) > 0:
			athlete["age"] = maxi(17, int(athlete.age) - int(modifier.youth))
		elif int(modifier.youth) < 0:
			athlete["age"] = mini(39, int(athlete.age) - int(modifier.youth))
		athlete["market_value"] = CareerAthleteManager.calculate_market_value(athlete)
		roster.append(athlete)
	return {
		"id":club_id, "name":String(identity.get("name", "Clube")), "short":String(identity.get("short", "CLU")),
		"city":String(identity.get("city", "Brasil")), "profile":profile, "division_id":"division_%d" % (division_index + 1),
		"reputation":reputation, "fan_reputation":clampi(reputation - 8, 20, 88), "popularity":clampi(reputation + rng.randi_range(-8, 10), 10, 98),
		"prestige":clampi(reputation + division_index * 2, 5, 99), "money":money, "squad_quality":base_quality,
		"morale":rng.randi_range(58, 76), "form":[], "roster":roster, "injuries":[],
		"facilities":{"training":clampi(floori(float(division_index) / 2.0), 0, 5), "academy":clampi(floori(float(division_index + int(modifier.youth)) / 2.0), 0, 5), "analysis":clampi(floori(float(division_index) / 2.0), 0, 5), "recovery":clampi(floori(float(division_index) / 3.0), 0, 5), "arena":clampi(floori(float(division_index) / 2.0), 0, 5)},
		"stats":{"played":0, "wins":0, "losses":0, "frames_for":0, "frames_against":0, "titles":0, "promotions":0, "relegations":0},
		"transfer_profile":profile, "history":[],
	}

static func normalize_club(club: Dictionary) -> Dictionary:
	var normalized: Dictionary = club.duplicate(true)
	normalized["id"] = String(normalized.get("id", "club_%08x" % absi(hash(String(normalized.get("name", "Clube"))))))
	normalized["short"] = String(normalized.get("short", String(normalized.get("name", "CLU")).left(3).to_upper()))
	normalized["city"] = String(normalized.get("city", "Brasil"))
	normalized["profile"] = String(normalized.get("profile", "traditional"))
	normalized["division_id"] = String(normalized.get("division_id", "division_1"))
	normalized["reputation"] = clampi(int(normalized.get("reputation", 20)), 0, 100)
	normalized["fan_reputation"] = clampi(int(normalized.get("fan_reputation", normalized.reputation)), 0, 100)
	normalized["popularity"] = clampi(int(normalized.get("popularity", normalized.reputation)), 0, 100)
	normalized["prestige"] = clampi(int(normalized.get("prestige", normalized.reputation)), 0, 100)
	normalized["money"] = maxi(0, int(normalized.get("money", 55000)))
	normalized["morale"] = clampi(int(normalized.get("morale", 65)), 0, 100)
	normalized["form"] = Array(normalized.get("form", []))
	normalized["injuries"] = Array(normalized.get("injuries", []))
	normalized["history"] = Array(normalized.get("history", []))
	var facilities: Dictionary = Dictionary(normalized.get("facilities", {})).duplicate(true)
	for facility_id: String in FACILITIES:
		facilities[facility_id] = clampi(int(facilities.get(facility_id, 0)), 0, MAX_FACILITY_LEVEL)
	normalized["facilities"] = facilities
	var projects: Array[Dictionary] = []
	for project_value: Variant in Array(normalized.get("construction_projects", [])):
		if project_value is not Dictionary:
			continue
		var project: Dictionary = Dictionary(project_value).duplicate(true)
		var facility_id := String(project.get("facility_id", ""))
		if not FACILITIES.has(facility_id):
			continue
		project["target_level"] = clampi(int(project.get("target_level", int(facilities[facility_id]) + 1)), 1, MAX_FACILITY_LEVEL)
		project["started_day"] = maxi(1, int(project.get("started_day", 1)))
		project["completion_day"] = maxi(int(project.started_day) + 1, int(project.get("completion_day", int(project.started_day) + 4)))
		projects.append(project)
	normalized["construction_projects"] = projects
	normalized["development_stage"] = clampi(int(normalized.get("development_stage", normalized.get("level", 1))), 1, 10)
	normalized["development_score"] = clampf(float(normalized.get("development_score", 0.0)), 0.0, 100.0)
	normalized["level"] = int(normalized.development_stage)
	normalized["stats"] = Dictionary(normalized.get("stats", {"played":0, "wins":0, "losses":0, "frames_for":0, "frames_against":0, "titles":0, "promotions":0, "relegations":0}))
	var roster: Array[Dictionary] = []
	for athlete_value: Variant in Array(normalized.get("roster", [])):
		if athlete_value is Dictionary:
			var athlete: Dictionary = CareerAthleteManager.normalize(athlete_value)
			athlete["club_id"] = String(normalized.id)
			roster.append(athlete)
	normalized["roster"] = roster
	normalized["squad_quality"] = squad_quality(normalized)
	return normalized

static func squad_quality(club: Dictionary) -> int:
	var roster: Array = club.get("roster", [])
	if roster.is_empty():
		return clampi(int(club.get("squad_quality", 50)), 30, 99)
	var values: Array[int] = []
	for athlete: Dictionary in roster:
		if String(athlete.get("availability", "available")) == "available":
			values.append(int(CareerAthleteManager.effective_attributes(athlete).overall))
	if values.is_empty():
		for athlete: Dictionary in roster:
			values.append(int(athlete.get("overall", 50)))
	values.sort()
	values.reverse()
	var count: int = mini(3, values.size())
	var total: int = 0
	for index in range(count):
		total += values[index]
	return roundi(float(total) / maxf(1.0, float(count)))

static func best_available_athlete(club: Dictionary) -> Dictionary:
	var selected: Dictionary = {}
	for athlete: Dictionary in club.get("roster", []):
		if String(athlete.get("availability", "available")) != "available":
			continue
		if selected.is_empty() or int(athlete.get("overall", 0)) > int(selected.get("overall", 0)):
			selected = athlete
	if selected.is_empty() and not Array(club.get("roster", [])).is_empty():
		selected = Array(club.roster)[0]
	return selected

static func apply_match_result(club: Dictionary, won: bool, frames_for: int, frames_against: int) -> void:
	club["morale"] = clampi(int(club.get("morale", 65)) + (3 if won else -2), 15, 100)
	var form: Array = club.get("form", [])
	form.append("V" if won else "D")
	if form.size() > CareerConfig.MAX_RECENT_FORM:
		form.pop_front()
	club["form"] = form
	var stats: Dictionary = club.get("stats", {})
	stats["played"] = int(stats.get("played", 0)) + 1
	stats["wins"] = int(stats.get("wins", 0)) + (1 if won else 0)
	stats["losses"] = int(stats.get("losses", 0)) + (0 if won else 1)
	stats["frames_for"] = int(stats.get("frames_for", 0)) + frames_for
	stats["frames_against"] = int(stats.get("frames_against", 0)) + frames_against
	club["stats"] = stats
	club["squad_quality"] = squad_quality(club)

static func upgrade(state: Dictionary, facility_id: String) -> Dictionary:
	return start_upgrade(state, facility_id)

static func upgrade_quote(state: Dictionary, facility_id: String) -> Dictionary:
	if not FACILITIES.has(facility_id):
		return {"ok":false, "reason":"Instalação inválida"}
	var club: Dictionary = state.get("club", {})
	var facilities: Dictionary = club.get("facilities", {})
	var level := int(facilities.get(facility_id, 0))
	if level >= MAX_FACILITY_LEVEL:
		return {"ok":false, "reason":"Nível máximo"}
	for project: Dictionary in club.get("construction_projects", []):
		if String(project.get("facility_id", "")) == facility_id:
			return {"ok":false, "reason":"Esta área já está em obras", "project":project}
	var definition: Dictionary = FACILITIES[facility_id]
	var cost := roundi(float(definition.base_cost) * (1.0 + float(level) * 0.78))
	var duration: int = int(definition.base_days) + level * 2
	var maintenance_delta: int = 46 + (level + 1) * 18
	var estimated_daily_gain: int = _estimated_daily_gain(facility_id, level + 1)
	var roi_days: int = ceili(float(cost) / maxf(1.0, float(estimated_daily_gain - maintenance_delta)))
	var office_level: int = int(facilities.get("office", 0))
	var maximum_projects: int = 1 + (1 if office_level >= 3 else 0)
	var active_projects: int = Array(club.get("construction_projects", [])).size()
	return {
		"ok":active_projects < maximum_projects,
		"reason":"A equipe de obras já está ocupada" if active_projects >= maximum_projects else "",
		"facility":facility_id, "level":level, "target_level":level + 1,
		"cost":cost, "duration":duration, "maximum_projects":maximum_projects,
		"benefit":String(definition.benefit), "maintenance_delta":maintenance_delta,
		"estimated_daily_gain":estimated_daily_gain, "roi_days":roi_days,
	}

static func start_upgrade(state: Dictionary, facility_id: String) -> Dictionary:
	var quote := upgrade_quote(state, facility_id)
	if not bool(quote.get("ok", false)):
		return quote
	var cost: int = int(quote.cost)
	if not CareerEconomyManager.spend(state, cost, "club_upgrade"):
		return {"ok":false, "reason":"Créditos insuficientes", "cost":cost}
	var club: Dictionary = state.get("club", {})
	var facilities: Dictionary = club.get("facilities", {})
	var current_day: int = maxi(1, int(state.get("career_day", 1)))
	var project := {
		"id":"work_%s_%d_%d" % [facility_id, current_day, int(quote.target_level)],
		"facility_id":facility_id,
		"label":String(FACILITIES[facility_id].label),
		"target_level":int(quote.target_level),
		"cost":cost,
		"started_day":current_day,
		"completion_day":current_day + int(quote.duration),
	}
	var projects: Array = club.get("construction_projects", [])
	projects.append(project)
	club["construction_projects"] = projects
	club["facilities"] = facilities
	state["club"] = club
	return {"ok":true, "cost":cost, "level":int(quote.target_level), "facility":facility_id, "project":project, "completion_day":int(project.completion_day), "duration":int(quote.duration)}

static func process_day(state: Dictionary, current_day: int) -> Array[Dictionary]:
	var club: Dictionary = state.get("club", {})
	var facilities: Dictionary = club.get("facilities", {})
	var remaining: Array[Dictionary] = []
	var notifications: Array[Dictionary] = []
	for project: Dictionary in club.get("construction_projects", []):
		if int(project.get("completion_day", current_day + 1)) > current_day:
			remaining.append(project)
			continue
		var facility_id := String(project.get("facility_id", ""))
		if not FACILITIES.has(facility_id):
			continue
		var target_level: int = clampi(int(project.get("target_level", int(facilities.get(facility_id, 0)) + 1)), 1, MAX_FACILITY_LEVEL)
		facilities[facility_id] = maxi(int(facilities.get(facility_id, 0)), target_level)
		club["last_visual_upgrade_day"] = current_day
		notifications.append({
			"type":"construction_complete", "day":current_day,
			"title":"Obra entregue: %s" % String(FACILITIES[facility_id].label),
			"body":"A nova estrutura nível %d já aparece fisicamente no clube." % target_level,
			"facility_id":facility_id, "level":target_level,
		})
	club["construction_projects"] = remaining
	club["facilities"] = facilities
	state["club"] = club
	update_development(state)
	return notifications

static func update_development(state: Dictionary) -> Dictionary:
	var club: Dictionary = state.get("club", {})
	var facilities: Dictionary = club.get("facilities", {})
	var facility_score: float = clampf(float(_facility_total(facilities)) / float(FACILITIES.size() * MAX_FACILITY_LEVEL), 0.0, 1.0) * 34.0
	var club_reputation: int = clampi(int(state.get("reputation", club.get("reputation", 0))), 0, 100)
	var titles: int = int(Dictionary(state.get("history", {})).get("titles", 0))
	var roster: Array = state.get("roster", [])
	var quality: int = squad_quality({"roster":roster, "squad_quality":club.get("squad_quality", 50)})
	var sponsor: Dictionary = state.get("sponsor", {})
	var sponsor_tier: int = int(sponsor.get("tier", 0))
	var money: int = maxi(0, int(state.get("career_credits", 0)))
	var score: float = (
		float(club_reputation) * 0.22
		+ facility_score
		+ minf(14.0, float(titles) * 3.5)
		+ clampf(float(roster.size() - 3) * 1.7, 0.0, 9.0)
		+ clampf(float(quality - 60) * 0.34, 0.0, 8.0)
		+ clampf(float(sponsor_tier) * 1.8, 0.0, 8.0)
		+ clampf(float(money - 50000) / 125000.0, 0.0, 5.0)
	)
	score = clampf(score, 0.0, 100.0)
	var stage: int = clampi(floori(score / 10.0) + 1, 1, 10)
	club["development_score"] = score
	club["development_stage"] = stage
	club["level"] = stage
	club["reputation"] = club_reputation
	club["prestige"] = clampi(roundi(float(club_reputation) * 0.62 + score * 0.38), 0, 100)
	club["squad_quality"] = quality
	state["club"] = club
	return {"stage":stage, "score":score, "name":stage_name(stage)}

static func stage_name(stage: int) -> String:
	return STAGE_NAMES[clampi(stage, 1, 10) - 1]

static func upcoming_projects(state: Dictionary) -> Array[Dictionary]:
	var projects: Array[Dictionary] = []
	for value: Variant in Array(Dictionary(state.get("club", {})).get("construction_projects", [])):
		if value is Dictionary:
			projects.append(Dictionary(value))
	projects.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.completion_day) < int(b.completion_day))
	return projects

static func _facility_total(facilities: Dictionary) -> int:
	var total := 0
	for value in facilities.values():
		total += int(value)
	return total

static func _estimated_daily_gain(facility_id: String, target_level: int) -> int:
	match facility_id:
		"arena": return 420 + target_level * 210
		"reception": return 180 + target_level * 120
		"bar": return 520 + target_level * 260
		"shop": return 460 + target_level * 245
		"storage": return 150 + target_level * 95
		"vip": return 650 + target_level * 330
		"events": return 720 + target_level * 380
		"training", "analysis", "academy": return 260 + target_level * 145
		_: return 210 + target_level * 115
