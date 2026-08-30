class_name CareerClubCustomers
extends RefCounted

const SEGMENTS := {
	"casual":{"label":"Casual", "weight":28.0, "budget":42.0, "price_sensitivity":0.88, "pool":0.52, "bar":0.72, "shop":0.28},
	"player":{"label":"Jogador", "weight":24.0, "budget":68.0, "price_sensitivity":0.62, "pool":0.95, "bar":0.45, "shop":0.66},
	"professional":{"label":"Profissional", "weight":8.0, "budget":180.0, "price_sensitivity":0.38, "pool":1.0, "bar":0.32, "shop":0.92},
	"social":{"label":"Social", "weight":19.0, "budget":75.0, "price_sensitivity":0.58, "pool":0.38, "bar":0.96, "shop":0.34},
	"vip":{"label":"VIP", "weight":5.0, "budget":310.0, "price_sensitivity":0.24, "pool":0.72, "bar":0.88, "shop":0.82},
	"collector":{"label":"Colecionador", "weight":4.0, "budget":420.0, "price_sensitivity":0.28, "pool":0.60, "bar":0.25, "shop":1.0},
	"novice":{"label":"Novato", "weight":12.0, "budget":32.0, "price_sensitivity":1.0, "pool":0.64, "bar":0.48, "shop":0.24},
}

static func normalize_state(state: Dictionary) -> void:
	var business: Dictionary = Dictionary(state.get("club_business", {})).duplicate(true)
	var customers: Dictionary = Dictionary(business.get("customers", {})).duplicate(true)
	customers["satisfaction"] = clampf(float(customers.get("satisfaction", 68.0)), 0.0, 100.0)
	customers["loyalty"] = clampf(float(customers.get("loyalty", 24.0)), 0.0, 100.0)
	customers["last_visitors"] = maxi(0, int(customers.get("last_visitors", 0)))
	customers["returning"] = maxi(0, int(customers.get("returning", 0)))
	customers["lost_to_price"] = maxi(0, int(customers.get("lost_to_price", 0)))
	customers["segments"] = Dictionary(customers.get("segments", {})).duplicate(true)
	business["customers"] = customers
	business["demand_momentum"] = clampf(float(business.get("demand_momentum", 1.0)), 0.72, 1.65)
	state["club_business"] = business

static func simulate_day(state: Dictionary, current_day: int) -> Dictionary:
	normalize_state(state)
	var business: Dictionary = state.club_business
	var customers: Dictionary = business.customers
	var club: Dictionary = state.get("club", {})
	var facilities: Dictionary = club.get("facilities", {})
	var arena: int = int(facilities.get("arena", 0))
	var reception: int = int(facilities.get("reception", 0))
	var vip: int = int(facilities.get("vip", 0))
	var events: int = int(facilities.get("events", 0))
	var reputation: float = float(state.get("reputation", 0))
	var prestige: float = float(club.get("prestige", 0))
	var satisfaction: float = float(customers.satisfaction)
	var capacity: int = 22 + arena * 24 + reception * 5 + vip * 8 + events * 12
	var weekend_factor: float = 1.28 if current_day % 7 in [0, 6] else 1.0
	var momentum: float = float(business.get("demand_momentum", 1.0))
	var specialization: String = String(business.get("specialization", "hybrid"))
	var specialization_factor: float = 1.15 if specialization == "social" else (1.12 if specialization == "events" and weekend_factor > 1.0 else (0.94 if specialization in ["premium", "competitive"] else 1.0))
	var base_demand: float = (14.0 + arena * 12.0 + reputation * 0.34 + prestige * 0.22) * weekend_factor * momentum * specialization_factor
	var deterministic_variance: float = 0.90 + float(absi(hash("visitors:%s:%d" % [str(club.get("seed", 1)), current_day])) % 21) / 100.0
	var visitors: int = clampi(roundi(base_demand * deterministic_variance), 4, capacity)
	var returning: int = mini(visitors, roundi(float(visitors) * (0.10 + float(customers.loyalty) * 0.0065)))
	var segments := _segment_mix(state, visitors)
	customers["last_visitors"] = visitors
	customers["returning"] = returning
	customers["segments"] = segments
	business["customers"] = customers
	business["demand_momentum"] = lerpf(momentum, 1.0, 0.12)
	state["club_business"] = business
	return {"visitors":visitors, "capacity":capacity, "returning":returning, "segments":segments, "satisfaction":satisfaction}

static func apply_experience(state: Dictionary, served: int, lost_to_price: int, queue_losses: int, quality_score: float) -> void:
	normalize_state(state)
	var business: Dictionary = state.club_business
	var customers: Dictionary = business.customers
	var total: int = maxi(1, served + lost_to_price + queue_losses)
	var service_rate: float = float(served) / float(total)
	var target_satisfaction: float = clampf(42.0 + service_rate * 42.0 + quality_score * 0.16 - float(lost_to_price) * 0.10, 20.0, 96.0)
	customers["satisfaction"] = clampf(lerpf(float(customers.satisfaction), target_satisfaction, 0.16), 0.0, 100.0)
	customers["loyalty"] = clampf(float(customers.loyalty) + (0.35 if target_satisfaction >= 70.0 else -0.45), 0.0, 100.0)
	customers["lost_to_price"] = lost_to_price
	business["customers"] = customers
	state["club_business"] = business

static func boost_demand(state: Dictionary, amount: float) -> void:
	normalize_state(state)
	state.club_business["demand_momentum"] = clampf(float(state.club_business.get("demand_momentum", 1.0)) + amount, 0.72, 1.65)

static func _segment_mix(state: Dictionary, visitors: int) -> Dictionary:
	var facilities: Dictionary = Dictionary(state.get("club", {})).get("facilities", {})
	var prestige: float = float(Dictionary(state.get("club", {})).get("prestige", 0))
	var specialization: String = String(Dictionary(state.get("club_business", {})).get("specialization", "hybrid"))
	var weights: Dictionary = {}
	var total_weight := 0.0
	for id: String in SEGMENTS:
		var weight: float = float(SEGMENTS[id].weight)
		if id == "vip":
			weight *= 0.25 + float(facilities.get("vip", 0)) * 0.36 + prestige / 180.0
		elif id in ["professional", "collector"]:
			weight *= 0.65 + float(facilities.get("training", 0)) * 0.10 + prestige / 210.0
		elif id == "social":
			weight *= 0.70 + float(facilities.get("bar", 0)) * 0.18
		if specialization == "premium" and id in ["vip", "collector"]:
			weight *= 1.65
		elif specialization == "competitive" and id in ["player", "professional"]:
			weight *= 1.42
		elif specialization == "social" and id in ["casual", "social"]:
			weight *= 1.35
		weights[id] = weight
		total_weight += weight
	var result: Dictionary = {}
	var assigned := 0
	for id: String in SEGMENTS:
		var amount: int = floori(float(visitors) * float(weights[id]) / maxf(1.0, total_weight))
		result[id] = amount
		assigned += amount
	result["casual"] = int(result.get("casual", 0)) + visitors - assigned
	return result
