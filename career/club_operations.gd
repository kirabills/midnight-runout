class_name CareerClubOperations
extends RefCounted

const STAFF_ROLES := {
	"attendant":{"label":"Atendente", "salary":95, "facility":"reception", "effect":"Filas e satisfação"},
	"bartender":{"label":"Bartender", "salary":125, "facility":"bar", "effect":"Receita e velocidade do bar"},
	"seller":{"label":"Vendedor", "salary":118, "facility":"shop", "effect":"Conversão da loja"},
	"technician":{"label":"Técnico", "salary":140, "facility":"workshop", "effect":"Manutenção e qualidade"},
	"cleaner":{"label":"Faxineiro", "salary":82, "facility":"arena", "effect":"Ambiente e satisfação"},
	"manager":{"label":"Gerente", "salary":210, "facility":"office", "effect":"Eficiência geral"},
	"security":{"label":"Segurança", "salary":132, "facility":"events", "effect":"Eventos e VIP"},
}

const SPECIALIZATIONS := {
	"hybrid":{"label":"Clube híbrido", "description":"Equilíbrio entre receita, treino e eventos"},
	"competitive":{"label":"Clube competitivo", "description":"Treinamento e torneios"},
	"social":{"label":"Clube social", "description":"Clientes, bar e fidelidade"},
	"premium":{"label":"Clube premium", "description":"VIPs, prestígio e produtos caros"},
	"events":{"label":"Clube de eventos", "description":"Público e grandes noites"},
}

const ARCHITECTURES := {
	"modern":{"label":"Moderno", "description":"Vidro, metal e iluminação contemporânea"},
	"classic":{"label":"Clássico", "description":"Madeira, tijolos, couro e luz quente"},
	"sporting":{"label":"Esportivo", "description":"Arena, tecnologia e identidade competitiva"},
}

static func normalize_state(state: Dictionary) -> void:
	CareerClubCommerce.normalize_state(state)
	var business: Dictionary = state.club_business
	var staff: Dictionary = Dictionary(business.get("staff", {})).duplicate(true)
	for role_id: String in STAFF_ROLES:
		var member: Dictionary = Dictionary(staff.get(role_id, {})).duplicate(true)
		member["hired"] = bool(member.get("hired", false))
		member["level"] = clampi(int(member.get("level", 1)), 1, 5)
		member["experience"] = clampi(int(member.get("experience", 0)), 0, 100)
		member["satisfaction"] = clampi(int(member.get("satisfaction", 72)), 0, 100)
		staff[role_id] = member
	business["staff"] = staff
	business["reports"] = Array(business.get("reports", []))
	business["pending_events"] = Array(business.get("pending_events", []))
	business["event_history"] = Array(business.get("event_history", []))
	business["specialization"] = String(business.get("specialization", "hybrid"))
	var architecture_style: String = String(business.get("architecture_style", "modern"))
	business["architecture_style"] = architecture_style if ARCHITECTURES.has(architecture_style) else "modern"
	business["lifetime_profit"] = int(business.get("lifetime_profit", 0))
	state["club_business"] = business

static func hire(state: Dictionary, role_id: String) -> Dictionary:
	normalize_state(state)
	if not STAFF_ROLES.has(role_id):
		return {"ok":false, "reason":"Função inválida"}
	var definition: Dictionary = STAFF_ROLES[role_id]
	var facility_level: int = int(Dictionary(Dictionary(state.get("club", {})).get("facilities", {})).get(String(definition.facility), 0))
	if facility_level <= 0:
		return {"ok":false, "reason":"Instalação necessária: %s" % String(definition.facility).to_upper()}
	if bool(state.club_business.staff[role_id].hired):
		return {"ok":false, "reason":"Funcionário já contratado"}
	var hiring_cost: int = int(definition.salary) * 5
	if not CareerEconomyManager.spend(state, hiring_cost, "club_staff_hiring"):
		return {"ok":false, "reason":"Caixa insuficiente", "cost":hiring_cost}
	state.club_business.staff[role_id]["hired"] = true
	return {"ok":true, "cost":hiring_cost, "role":role_id}

static func dismiss(state: Dictionary, role_id: String) -> Dictionary:
	normalize_state(state)
	if not STAFF_ROLES.has(role_id) or not bool(state.club_business.staff[role_id].hired):
		return {"ok":false, "reason":"Funcionário não está ativo"}
	state.club_business.staff[role_id]["hired"] = false
	return {"ok":true, "role":role_id}

static func set_specialization(state: Dictionary, specialization_id: String) -> Dictionary:
	normalize_state(state)
	if not SPECIALIZATIONS.has(specialization_id):
		return {"ok":false, "reason":"Especialização inválida"}
	if int(Dictionary(state.get("club", {})).get("development_stage", 1)) < 6:
		return {"ok":false, "reason":"Disponível a partir do estágio 6"}
	state.club_business["specialization"] = specialization_id
	return {"ok":true, "specialization":specialization_id}

static func set_architecture(state: Dictionary, architecture_id: String) -> Dictionary:
	normalize_state(state)
	if not ARCHITECTURES.has(architecture_id):
		return {"ok":false, "reason":"Arquitetura inválida"}
	if int(Dictionary(state.get("club", {})).get("development_stage", 1)) < 6:
		return {"ok":false, "reason":"Disponível a partir do estágio 6"}
	state.club_business["architecture_style"] = architecture_id
	return {"ok":true, "architecture":architecture_id}

static func staff_efficiency(state: Dictionary, role_id: String) -> float:
	var staff: Dictionary = Dictionary(Dictionary(state.get("club_business", {})).get("staff", {}))
	var member: Dictionary = staff.get(role_id, {})
	if not bool(member.get("hired", false)):
		return 0.76
	return 1.0 + float(member.get("level", 1) - 1) * 0.08 + float(member.get("experience", 0)) * 0.0015

static func simulate_day(state: Dictionary, current_day: int) -> Dictionary:
	normalize_state(state)
	var customer_report: Dictionary = CareerClubCustomers.simulate_day(state, current_day)
	var sales: Dictionary = CareerClubCommerce.simulate_day(state, customer_report, current_day)
	var facilities: Dictionary = Dictionary(state.get("club", {})).get("facilities", {})
	var facility_levels := 0
	for value: Variant in facilities.values():
		facility_levels += int(value)
	var maintenance: int = 110 + facility_levels * 46
	var workshop_discount: float = clampf(float(facilities.get("workshop", 0)) * 0.055, 0.0, 0.25)
	maintenance = roundi(float(maintenance) * (1.0 - workshop_discount))
	var energy: int = 65 + facility_levels * 24
	var salaries := 0
	for role_id: String in STAFF_ROLES:
		var member: Dictionary = state.club_business.staff[role_id]
		if bool(member.hired):
			salaries += int(STAFF_ROLES[role_id].salary) * int(member.level)
			member["experience"] = mini(100, int(member.experience) + 1)
	var expenses: int = maintenance + energy + salaries
	var paid: int = mini(expenses, int(state.get("career_credits", 0)))
	if paid > 0:
		CareerEconomyManager.spend(state, paid, "club_daily_operations")
	var unpaid: int = expenses - paid
	var queue_capacity: int = 14 + int(facilities.get("reception", 0)) * 18 + (12 if bool(state.club_business.staff.attendant.hired) else 0)
	var queue_losses: int = maxi(0, int(customer_report.visitors) - queue_capacity)
	var served: int = maxi(0, int(customer_report.visitors) - queue_losses)
	var quality: float = 45.0 + float(facility_levels) * 1.1 + staff_efficiency(state, "cleaner") * 7.0
	CareerClubCustomers.apply_experience(state, served, int(sales.lost_to_price), queue_losses, quality - float(unpaid) * 0.02)
	if unpaid > 0:
		state["reputation"] = maxi(0, int(state.get("reputation", 0)) - 1)
	var net: int = int(sales.revenue) - expenses
	state.club_business["lifetime_profit"] = int(state.club_business.lifetime_profit) + net
	var report := {
		"day":current_day, "visitors":int(customer_report.visitors), "returning":int(customer_report.returning),
		"revenue":int(sales.revenue), "expenses":expenses, "paid_expenses":paid, "unpaid":unpaid, "net":net,
		"maintenance":maintenance, "energy":energy, "salaries":salaries, "items":int(sales.items),
		"lost_to_price":int(sales.lost_to_price), "queue_losses":queue_losses, "item_sales":sales.item_sales,
		"satisfaction":float(state.club_business.customers.satisfaction), "loyalty":float(state.club_business.customers.loyalty),
	}
	var reports: Array = state.club_business.reports
	reports.push_front(report)
	if reports.size() > 28:
		reports.resize(28)
	state.club_business["reports"] = reports
	_maybe_generate_event(state, current_day)
	return report

static func respond_event(state: Dictionary, event_id: String, choice_id: String) -> Dictionary:
	normalize_state(state)
	var pending: Array = state.club_business.pending_events
	for index in range(pending.size()):
		var event: Dictionary = pending[index]
		if String(event.get("id", "")) != event_id:
			continue
		for choice: Dictionary in event.get("choices", []):
			if String(choice.get("id", "")) != choice_id:
				continue
			var cost: int = int(choice.get("cost", 0))
			if cost > 0 and not CareerEconomyManager.spend(state, cost, "club_event"):
				return {"ok":false, "reason":"Caixa insuficiente"}
			if int(choice.get("income", 0)) > 0:
				CareerEconomyManager.earn(state, int(choice.income), "club_event")
			state["reputation"] = clampi(int(state.get("reputation", 0)) + int(choice.get("reputation", 0)), 0, 100)
			CareerClubCustomers.boost_demand(state, float(choice.get("demand", 0.0)))
			state.club_business.customers["satisfaction"] = clampf(float(state.club_business.customers.satisfaction) + float(choice.get("satisfaction", 0)), 0.0, 100.0)
			pending.remove_at(index)
			state.club_business["pending_events"] = pending
			var history: Array = state.club_business.event_history
			history.push_front({"event":event_id, "choice":choice_id, "day":int(state.get("career_day", 1)), "result":String(choice.result)})
			if history.size() > 20:
				history.resize(20)
			state.club_business["event_history"] = history
			return {"ok":true, "title":String(event.title), "result":String(choice.result)}
	return {"ok":false, "reason":"Evento não está mais disponível"}

static func weekly_summary(state: Dictionary) -> Dictionary:
	normalize_state(state)
	var reports: Array = state.club_business.reports
	var summary := {"days":mini(7, reports.size()), "revenue":0, "expenses":0, "net":0, "visitors":0, "items":0, "lost_to_price":0, "best_product":"", "stalled_product":""}
	var product_totals: Dictionary = {}
	for index in range(mini(7, reports.size())):
		var report: Dictionary = reports[index]
		for key in ["revenue", "expenses", "net", "visitors", "items", "lost_to_price"]:
			summary[key] = int(summary[key]) + int(report.get(key, 0))
		for product_id: String in report.get("item_sales", {}):
			product_totals[product_id] = int(product_totals.get(product_id, 0)) + int(report.item_sales[product_id])
	var best_amount := -1
	var stalled_amount := 999999
	for product_id: String in product_totals:
		var amount: int = int(product_totals[product_id])
		if amount > best_amount:
			best_amount = amount
			summary["best_product"] = String(CareerClubCommerce.PRODUCTS[product_id].label)
		if amount < stalled_amount:
			stalled_amount = amount
			summary["stalled_product"] = String(CareerClubCommerce.PRODUCTS[product_id].label)
	return summary

static func _maybe_generate_event(state: Dictionary, current_day: int) -> void:
	if not Array(state.club_business.pending_events).is_empty() or current_day < 5 or current_day % 9 != 0:
		return
	var variant: int = absi(hash("business_event:%s:%d" % [str(Dictionary(state.get("club", {})).get("seed", 1)), current_day])) % 4
	var events: Array[Dictionary] = [
		{"title":"Noite da comunidade", "body":"Um grupo quer reservar o salão e trazer novos clientes.", "choices":[{"id":"host", "label":"ORGANIZAR  •  € 1.200", "cost":1200, "income":0, "reputation":2, "demand":0.18, "satisfaction":4, "result":"A noite aproximou o bairro do clube."},{"id":"decline", "label":"MANTER OPERAÇÃO NORMAL", "cost":0, "income":0, "reputation":0, "demand":0, "satisfaction":0, "result":"A agenda permaneceu estável."}]},
		{"title":"Fornecedor em liquidação", "body":"Um lote de acessórios pode ser comprado abaixo do mercado.", "choices":[{"id":"buy", "label":"COMPRAR LOTE  •  € 2.400", "cost":2400, "income":3300, "reputation":0, "demand":0.05, "satisfaction":0, "result":"O lote foi revendido com margem segura."},{"id":"skip", "label":"RECUSAR", "cost":0, "income":0, "reputation":0, "demand":0, "satisfaction":0, "result":"O caixa foi preservado."}]},
		{"title":"Influenciador local", "body":"Uma visita pode ampliar o alcance, mas exige atendimento especial.", "choices":[{"id":"invite", "label":"RECEBER  •  € 1.800", "cost":1800, "income":0, "reputation":3, "demand":0.24, "satisfaction":1, "result":"A visita colocou o clube em evidência."},{"id":"focus", "label":"PRIORIZAR CLIENTES", "cost":0, "income":0, "reputation":0, "demand":0, "satisfaction":2, "result":"Os frequentadores valorizaram o atendimento."}]},
		{"title":"Concorrente reduz preços", "body":"Um novo salão disputa o público casual do bairro.", "choices":[{"id":"quality", "label":"REFORÇAR EXPERIÊNCIA  •  € 1.500", "cost":1500, "income":0, "reputation":1, "demand":0.08, "satisfaction":3, "result":"O clube defendeu valor sem entrar em guerra de preços."},{"id":"hold", "label":"MANTER ESTRATÉGIA", "cost":0, "income":0, "reputation":0, "demand":-0.08, "satisfaction":0, "result":"Parte do público testou o concorrente."}]},
	]
	var event: Dictionary = events[variant].duplicate(true)
	event["id"] = "club_event_%d_%d" % [current_day, variant]
	event["day"] = current_day
	state.club_business["pending_events"] = [event]
