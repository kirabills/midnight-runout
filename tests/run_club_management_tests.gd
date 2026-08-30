extends SceneTree

var failures: Array[String] = []

func _init() -> void:
	_test_construction_and_progression()
	_test_training_load_and_development()
	_test_board_story_and_sponsor()
	_test_commerce_customers_and_reports()
	_test_staff_events_and_business_persistence()
	_test_architecture_progression_and_persistence()
	_test_persistence_and_scenes()
	if failures.is_empty():
		print("Club management tests: PASS • obras, visual, arquiteturas, loading, clientes, comércio, equipe, eventos e save")
		quit(0)
		return
	for failure: String in failures:
		push_error(failure)
	quit(1)

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func _state() -> Dictionary:
	var roster: Array[Dictionary] = CareerAthleteManager.starter_roster()
	var club: Dictionary = CareerClubManager.normalize_club({
		"id":CareerSeasonManager.PLAYER_CLUB_ID, "name":"Clube Obra", "money":900000,
		"roster":roster, "facilities":{"arena":0, "training":0, "academy":0, "analysis":0, "recovery":0},
	})
	var state := {
		"career_credits":900000, "career_day":1, "transactions":[], "reputation":0, "fan_reputation":55,
		"club":club, "roster":roster, "history":{"titles":0}, "sponsor":{}, "sponsor_offers":[],
		"training_activities":[], "training_history":[], "season":{"number":1, "league_wins":0},
		"coach_reputation":5, "board":{}, "club_decisions":[], "decision_history":[],
	}
	CareerTrainingManager.normalize_state(state)
	CareerBoardManager.normalize_state(state)
	CareerClubManager.update_development(state)
	return state

func _test_construction_and_progression() -> void:
	var state := _state()
	var initial_stage: int = int(state.club.development_stage)
	var quote: Dictionary = CareerClubManager.upgrade_quote(state, "training")
	_expect(bool(quote.ok) and int(quote.duration) >= 4 and int(quote.cost) > 0, "Orçamento/prazo da obra não foi calculado")
	var result: Dictionary = CareerClubManager.start_upgrade(state, "training")
	_expect(bool(result.ok) and int(state.club.facilities.training) == 0, "Melhoria foi aplicada instantaneamente ou não iniciou")
	_expect(Array(state.club.construction_projects).size() == 1 and int(result.completion_day) > int(state.career_day), "Obra não entrou no calendário")
	_expect(CareerClubManager.process_day(state, int(result.completion_day) - 1).is_empty(), "Obra terminou antes do prazo")
	var delivered: Array[Dictionary] = CareerClubManager.process_day(state, int(result.completion_day))
	_expect(delivered.size() == 1 and int(state.club.facilities.training) == 1, "Obra não alterou a instalação na entrega")
	_expect(Array(state.club.construction_projects).is_empty(), "Obra concluída permaneceu ativa")
	_expect(int(state.club.development_stage) >= initial_stage, "Evolução física regrediu após investimento")

func _test_training_load_and_development() -> void:
	var state := _state()
	state.club.facilities["training"] = 3
	state.club.facilities["recovery"] = 1
	var athlete: Dictionary = state.roster[0]
	var fatigue_before: int = int(athlete.fatigue)
	var result: Dictionary = CareerTrainingManager.schedule_individual(state, String(athlete.id), "precision", "intense")
	_expect(bool(result.ok) and int(result.activity.day) == 2, "Treino individual não foi programado para o próximo dia")
	var notifications: Array[Dictionary] = CareerTrainingManager.process_day(state, 2)
	_expect(not notifications.is_empty(), "Treino programado não foi executado")
	_expect(int(athlete.fatigue) > fatigue_before and Dictionary(athlete.development_progress).has("precision"), "Carga não afetou fadiga/progresso")
	_expect(Array(state.training_history).size() == 1 and Array(state.training_activities).is_empty(), "Histórico/agenda de treino ficaram inconsistentes")
	state["career_day"] = 2
	var team: Dictionary = CareerTrainingManager.schedule_team(state, "strategy", "light")
	_expect(bool(team.ok), "Treino coletivo válido foi recusado")
	CareerTrainingManager.process_day(state, 3)
	for roster_athlete: Dictionary in state.roster:
		_expect(Dictionary(roster_athlete.get("development_progress", {})).has("strategy"), "Treino coletivo não alcançou todo o elenco")

func _test_board_story_and_sponsor() -> void:
	var state := _state()
	_expect(Array(state.board.objectives).size() == 3, "Diretoria não criou objetivos obrigatórios/opcionais")
	CareerBoardManager.after_match(state, true)
	_expect(int(state.coach_reputation) > 5 and int(state.board.confidence) > 55, "Vitória não afetou treinador/diretoria")
	var story: Array[Dictionary] = CareerBoardManager.process_day(state, 15)
	_expect(story.size() == 1 and Array(state.club_decisions).size() == 1, "Evento de história não gerou decisão")
	var decision: Dictionary = state.club_decisions[0]
	var choice: Dictionary = decision.choices[0]
	var response: Dictionary = CareerBoardManager.respond_decision(state, String(decision.id), String(choice.id))
	_expect(bool(response.ok) and Array(state.club_decisions).is_empty() and Array(state.decision_history).size() == 1, "Consequência narrativa não foi persistida")
	state["reputation"] = 80
	state["sponsor_offers"] = CareerSponsorManager.available_offers(80, 1)
	_expect(CareerSponsorManager.sign(state, "apex_global"), "Patrocinador de elite disponível não assinou")
	_expect(int(state.sponsor.tier) == 5 and Array(state.sponsor.palette).size() == 2, "Patrocínio não trouxe identidade visual/tier")

func _test_commerce_customers_and_reports() -> void:
	var state := _state()
	for facility_id in ["arena", "reception", "bar", "shop", "storage"]:
		state.club.facilities[facility_id] = 2
	CareerClubOperations.normalize_state(state)
	var restock_shop: Dictionary = CareerClubCommerce.restock(state, "chalk", 10)
	var restock_bar: Dictionary = CareerClubCommerce.restock(state, "water", 10)
	_expect(bool(restock_shop.ok) and bool(restock_bar.ok), "Reposição não integrou custo e estoque")
	var normal_analysis: Dictionary = CareerClubCommerce.price_analysis(state, "chalk")
	CareerClubCommerce.set_price(state, "chalk", int(normal_analysis.market) * 3)
	var expensive_analysis: Dictionary = CareerClubCommerce.price_analysis(state, "chalk")
	_expect(String(expensive_analysis.demand) == "Muito baixa", "Preço absurdo não sinalizou demanda muito baixa")
	var credits_before: int = int(state.career_credits)
	var report: Dictionary = CareerClubOperations.simulate_day(state, 2)
	_expect(int(report.visitors) > 0 and Array(state.club_business.reports).size() == 1, "Simulação diária não gerou clientes/relatório")
	_expect(int(report.expenses) > 0 and int(state.career_credits) != credits_before, "Operação não afetou a economia real")
	_expect(float(state.club_business.customers.satisfaction) >= 0.0 and float(state.club_business.customers.loyalty) >= 0.0, "Satisfação/fidelidade não foram calculadas")

func _test_staff_events_and_business_persistence() -> void:
	var state := _state()
	state.club.facilities["reception"] = 1
	CareerClubOperations.normalize_state(state)
	var hired: Dictionary = CareerClubOperations.hire(state, "attendant")
	_expect(bool(hired.ok) and bool(state.club_business.staff.attendant.hired), "Contratação não foi persistida")
	CareerClubOperations.simulate_day(state, 9)
	_expect(Array(state.club_business.pending_events).size() == 1, "Evento procedural de gestão não foi gerado")
	var event: Dictionary = state.club_business.pending_events[0]
	var choice: Dictionary = event.choices[0]
	var response: Dictionary = CareerClubOperations.respond_event(state, String(event.id), String(choice.id))
	_expect(bool(response.ok) and Array(state.club_business.pending_events).is_empty(), "Decisão econômica não aplicou consequências")
	var decoded: Variant = JSON.parse_string(JSON.stringify(state))
	if decoded is Dictionary:
		var restored: Dictionary = Dictionary(decoded)
		CareerClubOperations.normalize_state(restored)
		_expect(bool(restored.club_business.staff.attendant.hired) and Array(restored.club_business.reports).size() == 1, "Save/load perdeu equipe ou relatório comercial")

func _test_architecture_progression_and_persistence() -> void:
	var state := _state()
	var locked: Dictionary = CareerClubOperations.set_architecture(state, "classic")
	_expect(not bool(locked.ok), "Arquitetura avançada foi liberada antes do estágio 6")
	state["reputation"] = 100
	state["career_credits"] = 2000000
	for facility_id: String in CareerClubManager.FACILITIES:
		state.club.facilities[facility_id] = CareerClubManager.MAX_FACILITY_LEVEL
	CareerClubManager.update_development(state)
	_expect(int(state.club.development_stage) >= 6, "Clube completo não alcançou o estágio de escolha arquitetônica")
	var selected: Dictionary = CareerClubOperations.set_architecture(state, "classic")
	_expect(bool(selected.ok) and String(state.club_business.architecture_style) == "classic", "Escolha arquitetônica válida não foi aplicada")
	var decoded: Variant = JSON.parse_string(JSON.stringify(state))
	if decoded is Dictionary:
		var restored: Dictionary = Dictionary(decoded)
		CareerClubOperations.normalize_state(restored)
		_expect(String(restored.club_business.architecture_style) == "classic", "Save/load perdeu a arquitetura escolhida")
		var invalid_business: Dictionary = Dictionary(restored.club_business)
		invalid_business["architecture_style"] = "unknown"
		restored["club_business"] = invalid_business
		CareerClubOperations.normalize_state(restored)
		_expect(String(restored.club_business.architecture_style) == "modern", "Migração não recuperou uma arquitetura inválida")

func _test_persistence_and_scenes() -> void:
	var state := _state()
	CareerClubManager.start_upgrade(state, "office")
	CareerTrainingManager.schedule_individual(state, String(Dictionary(state.roster[0]).id), "defense", "balanced")
	var decoded: Variant = JSON.parse_string(JSON.stringify(state))
	_expect(decoded is Dictionary, "Estado de gestão não sobreviveu ao JSON")
	if decoded is Dictionary:
		var restored: Dictionary = Dictionary(decoded)
		restored["club"] = CareerClubManager.normalize_club(Dictionary(restored.club))
		CareerTrainingManager.normalize_state(restored)
		CareerBoardManager.normalize_state(restored)
		_expect(Array(restored.club.construction_projects).size() == 1 and Array(restored.training_activities).size() == 1, "Save/load perdeu obra ou treinamento")
	_expect(ResourceLoader.load("res://ui/career/club_environment.tscn") is PackedScene, "Cena modular do clube não carrega")
	_expect(ResourceLoader.load("res://ui/career/club_world/club_world.tscn") is PackedScene, "ClubWorld físico não carrega")
	_expect(ResourceLoader.load("res://ui/career/club_world/club_world_prototype.tscn") is PackedScene, "Protótipo físico isolado não carrega")
	for component_path: String in [
		"res://ui/career/club_world/components/pool_table.tscn",
		"res://ui/career/club_world/components/reception.tscn",
		"res://ui/career/club_world/components/bar.tscn",
		"res://ui/career/club_world/components/shop.tscn",
		"res://ui/career/club_world/components/entrance.tscn",
	]:
		_expect(ResourceLoader.load(component_path) is PackedScene, "Componente físico não carrega: %s" % component_path)
	_expect(ResourceLoader.load("res://ui/career/club_facility_room.tscn") is PackedScene, "Cena reutilizável de instalação não carrega")
	_expect(ResourceLoader.load("res://ui/loading/loading_manager.tscn") is PackedScene, "Cena global de loading não carrega")
	_expect(ResourceLoader.load("res://ui/career/club_depth.gdshader") is Shader, "Shader leve de profundidade não carrega")
	for visual_path: String in [
		"res://assets/environments/club/club_room_bar.png",
		"res://assets/environments/club/club_room_shop.png",
		"res://assets/environments/club/club_room_training.png",
	]:
		_expect(ResourceLoader.load(visual_path) is Texture2D, "Arte arquitetônica não carrega: %s" % visual_path)
