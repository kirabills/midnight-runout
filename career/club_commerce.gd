class_name CareerClubCommerce
extends RefCounted

const PRODUCTS := {
	"chalk":{"label":"Giz profissional", "channel":"shop", "cost":18, "market":32, "quality":52, "popularity":0.82, "unlock":1},
	"glove":{"label":"Luva de precisão", "channel":"shop", "cost":42, "market":75, "quality":62, "popularity":0.68, "unlock":1},
	"basic_cue":{"label":"Taco Club Series", "channel":"shop", "cost":360, "market":590, "quality":66, "popularity":0.54, "unlock":2},
	"carbon_cue":{"label":"Taco Carbon Pro", "channel":"shop", "cost":920, "market":1540, "quality":88, "popularity":0.34, "unlock":4},
	"club_shirt":{"label":"Camisa oficial", "channel":"shop", "cost":58, "market":110, "quality":64, "popularity":0.60, "unlock":2},
	"water":{"label":"Água mineral", "channel":"bar", "cost":4, "market":9, "quality":45, "popularity":0.96, "unlock":1},
	"soda":{"label":"Refrigerante artesanal", "channel":"bar", "cost":8, "market":18, "quality":62, "popularity":0.78, "unlock":1},
	"snack":{"label":"Porção da casa", "channel":"bar", "cost":16, "market":38, "quality":70, "popularity":0.66, "unlock":2},
	"premium_combo":{"label":"Combo Mesa Premium", "channel":"bar", "cost":42, "market":96, "quality":86, "popularity":0.42, "unlock":4},
}

static func normalize_state(state: Dictionary) -> void:
	CareerClubCustomers.normalize_state(state)
	var business: Dictionary = state.club_business
	var inventory: Dictionary = Dictionary(business.get("inventory", {})).duplicate(true)
	for product_id: String in PRODUCTS:
		var definition: Dictionary = PRODUCTS[product_id]
		var item: Dictionary = Dictionary(inventory.get(product_id, {})).duplicate(true)
		item["stock"] = maxi(0, int(item.get("stock", 0)))
		item["price"] = maxi(1, int(item.get("price", definition.market)))
		item["sold_total"] = maxi(0, int(item.get("sold_total", 0)))
		item["last_sold"] = maxi(0, int(item.get("last_sold", 0)))
		item["revenue_total"] = maxi(0, int(item.get("revenue_total", 0)))
		item["promo_days"] = maxi(0, int(item.get("promo_days", 0)))
		inventory[product_id] = item
	business["inventory"] = inventory
	business["sales_history"] = Array(business.get("sales_history", []))
	state["club_business"] = business

static func set_price(state: Dictionary, product_id: String, price: int) -> Dictionary:
	normalize_state(state)
	if not PRODUCTS.has(product_id):
		return {"ok":false, "reason":"Produto inválido"}
	var market: int = int(PRODUCTS[product_id].market)
	var safe_price: int = clampi(price, maxi(1, roundi(float(market) * 0.35)), roundi(float(market) * 3.0))
	state.club_business.inventory[product_id]["price"] = safe_price
	return {"ok":true, "product_id":product_id, "price":safe_price, "analysis":price_analysis(state, product_id)}

static func restock(state: Dictionary, product_id: String, quantity: int) -> Dictionary:
	normalize_state(state)
	if not PRODUCTS.has(product_id) or quantity <= 0:
		return {"ok":false, "reason":"Reposição inválida"}
	if not is_unlocked(state, product_id):
		return {"ok":false, "reason":"Melhore a instalação para desbloquear"}
	var item: Dictionary = state.club_business.inventory[product_id]
	var maximum: int = stock_capacity(state, product_id)
	var accepted: int = mini(quantity, maximum - int(item.stock))
	if accepted <= 0:
		return {"ok":false, "reason":"Estoque cheio"}
	var cost: int = accepted * int(PRODUCTS[product_id].cost)
	if not CareerEconomyManager.spend(state, cost, "club_stock"):
		return {"ok":false, "reason":"Caixa insuficiente", "cost":cost}
	item["stock"] = int(item.stock) + accepted
	state.club_business.inventory[product_id] = item
	return {"ok":true, "quantity":accepted, "cost":cost, "stock":int(item.stock)}

static func price_analysis(state: Dictionary, product_id: String) -> Dictionary:
	normalize_state(state)
	if not PRODUCTS.has(product_id):
		return {}
	var definition: Dictionary = PRODUCTS[product_id]
	var item: Dictionary = state.club_business.inventory[product_id]
	var market: int = int(definition.market)
	var price: int = int(item.price)
	var ratio: float = float(price) / maxf(1.0, float(market))
	var label := "Muito baixa" if ratio > 1.48 else ("Baixa" if ratio > 1.18 else ("Alta" if ratio < 0.86 else "Média"))
	return {
		"cost":int(definition.cost), "market":market, "recommended_min":roundi(float(market) * 0.92),
		"recommended_max":roundi(float(market) * 1.08), "price":price,
		"margin":price - int(definition.cost), "demand":label, "ratio":ratio,
	}

static func simulate_day(state: Dictionary, customer_report: Dictionary, current_day: int) -> Dictionary:
	normalize_state(state)
	var business: Dictionary = state.club_business
	var inventory: Dictionary = business.inventory
	var facilities: Dictionary = Dictionary(state.get("club", {})).get("facilities", {})
	var prestige: float = float(Dictionary(state.get("club", {})).get("prestige", 0))
	var reputation: float = float(state.get("reputation", 0))
	var loyalty: float = float(Dictionary(business.get("customers", {})).get("loyalty", 0))
	var staff_effect: float = float(CareerClubOperations.staff_efficiency(state, "seller"))
	var specialization: String = String(business.get("specialization", "hybrid"))
	var revenue := 0
	var cost_of_goods := 0
	var sold_count := 0
	var lost_to_price := 0
	var item_sales: Dictionary = {}
	for product_id: String in PRODUCTS:
		var item: Dictionary = inventory[product_id]
		item["last_sold"] = 0
		if not is_unlocked(state, product_id) or int(item.stock) <= 0:
			inventory[product_id] = item
			continue
		var definition: Dictionary = PRODUCTS[product_id]
		var channel: String = String(definition.channel)
		var facility_level: int = int(facilities.get(channel, 0))
		var interest_pool := 0.0
		for segment_id: String in customer_report.get("segments", {}):
			var segment: Dictionary = CareerClubCustomers.SEGMENTS.get(segment_id, {})
			interest_pool += float(customer_report.segments[segment_id]) * float(segment.get(channel, 0.3))
		var price_ratio: float = float(item.price) / float(definition.market)
		var price_penalty: float = pow(maxf(0.35, price_ratio), 1.75)
		var attractiveness: float = float(definition.popularity) * (0.72 + float(definition.quality) / 170.0) * (0.82 + prestige / 240.0 + reputation / 320.0 + loyalty / 500.0)
		if specialization == "social" and channel == "bar":
			attractiveness *= 1.18
		elif specialization == "premium" and price_ratio >= 1.0:
			attractiveness *= 1.16
		elif specialization == "competitive" and channel == "shop":
			attractiveness *= 1.12
		var chance: float = clampf(attractiveness / price_penalty * (0.045 + facility_level * 0.011) * staff_effect, 0.002, 0.38)
		var expected: float = interest_pool * chance
		var variance: float = 0.82 + float(absi(hash("sale:%s:%d" % [product_id, current_day])) % 37) / 100.0
		var sold: int = mini(int(item.stock), maxi(0, roundi(expected * variance)))
		if price_ratio > 1.20:
			lost_to_price += roundi(expected * (price_ratio - 1.0) * 0.55)
		item["stock"] = int(item.stock) - sold
		item["last_sold"] = sold
		item["sold_total"] = int(item.sold_total) + sold
		item["revenue_total"] = int(item.revenue_total) + sold * int(item.price)
		item["promo_days"] = maxi(0, int(item.promo_days) - 1)
		inventory[product_id] = item
		item_sales[product_id] = sold
		revenue += sold * int(item.price)
		cost_of_goods += sold * int(definition.cost)
		sold_count += sold
	if revenue > 0:
		CareerEconomyManager.earn(state, revenue, "club_sales")
	business["inventory"] = inventory
	state["club_business"] = business
	return {"revenue":revenue, "cost_of_goods":cost_of_goods, "gross_margin":revenue - cost_of_goods, "items":sold_count, "lost_to_price":lost_to_price, "item_sales":item_sales}

static func is_unlocked(state: Dictionary, product_id: String) -> bool:
	if not PRODUCTS.has(product_id):
		return false
	var definition: Dictionary = PRODUCTS[product_id]
	var level: int = int(Dictionary(Dictionary(state.get("club", {})).get("facilities", {})).get(String(definition.channel), 0))
	return level >= int(definition.unlock)

static func stock_capacity(state: Dictionary, product_id: String) -> int:
	var facilities: Dictionary = Dictionary(state.get("club", {})).get("facilities", {})
	var storage_level: int = int(facilities.get("storage", 0))
	var channel: String = String(PRODUCTS.get(product_id, {}).get("channel", "shop"))
	var channel_level: int = int(facilities.get(channel, 0))
	return 12 + storage_level * 18 + channel_level * 8
