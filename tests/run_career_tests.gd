extends SceneTree

var failures: Array[String] = []

func _init() -> void:
	_test_athlete_temporary_bonus_isolation()
	_test_strategy_uses_duplicate_profiles()
	_test_lightweight_simulation_bounds()
	_test_full_season_progression()
	_test_professional_competition_structure()
	_test_professional_transfer_market()
	_test_structured_news_feed()
	_test_separate_career_economy()
	_test_cosmetics_live_in_official_shop()
	if failures.is_empty():
		print("Modo Carreira tests: PASS • isolamento, temporada, competições, mercado, notícias, economia e loja oficial")
		quit(0)
		return
	for failure in failures:
		push_error(failure)
	quit(1)

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func _test_athlete_temporary_bonus_isolation() -> void:
	var athlete := CareerAthleteManager.starter_roster()[0]
	var base_precision := int(athlete.precision)
	var base_effective := int(CareerAthleteManager.effective_attributes(athlete).precision)
	athlete.temporary_bonuses = {"precision":4}
	var effective := CareerAthleteManager.effective_attributes(athlete)
	_expect(int(effective.precision) == base_effective + 4, "O bônus de treino deve existir no contexto efetivo")
	_expect(int(athlete.precision) == base_precision, "O bônus temporário não pode alterar o atributo base")
	CareerAthleteManager.clear_temporary_bonuses(athlete)
	_expect(int(athlete.precision) == base_precision and Dictionary(athlete.temporary_bonuses).is_empty(), "O fim da partida deve limpar só o bônus")

func _test_strategy_uses_duplicate_profiles() -> void:
	var athlete := CareerAthleteManager.starter_roster()[0]
	var global_profile := AIDifficultyProfile.for_id(&"normal")
	var base_sigma := global_profile.aim_sigma
	var context := CareerAIStrategy.build_profile(athlete, "aggressive", "attack")
	var career_profile: AIDifficultyProfile = context.profile
	_expect(career_profile != global_profile, "A estratégia da carreira deve receber Resource próprio")
	_expect(is_equal_approx(global_profile.aim_sigma, base_sigma), "A estratégia não pode alterar o perfil normal da IA")
	_expect(career_profile.offense_weight > global_profile.offense_weight, "A estratégia agressiva deve atuar somente na cópia da carreira")

func _test_lightweight_simulation_bounds() -> void:
	var strong := CareerAthleteManager.create_athlete("strong", "Forte", 25, "Brasil", 88, 92, "frio", 1)
	var weak := CareerAthleteManager.create_athlete("weak", "Fraco", 25, "Brasil", 58, 65, "instável", 2)
	var strong_wins := 0
	for seed_value in range(200):
		var result := CareerMatchSimulationManager.simulate(strong, weak, "balanced", 1.0, seed_value)
		strong_wins += 1 if bool(result.won) else 0
		_expect(int(result.home_score) >= 2 and int(result.home_score) <= 10, "A simulação gerou placar local absurdo")
		_expect(int(result.away_score) >= 2 and int(result.away_score) <= 10, "A simulação gerou placar rival absurdo")
	_expect(strong_wins > 130 and strong_wins < 200, "Um atleta muito mais forte deve vencer a maioria, sem resultado fixo")

func _test_full_season_progression() -> void:
	var athlete := CareerAthleteManager.starter_roster()[0]
	var season := CareerSeasonManager.create_season(1, 0, 31771)
	for _match_index in range(10):
		var match_data := CareerSeasonManager.next_match(season)
		var result := CareerMatchSimulationManager.simulate(athlete, match_data.opponent, "balanced", float(match_data.importance), _match_index)
		_expect(not result.is_empty(), "Cada rodada da temporada deve ser simulável")
		CareerSeasonManager.record_result(season, bool(result.won), result)
	_expect(bool(season.finished), "Dez rodadas devem concluir a temporada")
	var next_season := CareerSeasonManager.create_season(2, 12, 31771)
	_expect(int(next_season.number) == 2 and Array(next_season.schedule).size() == 10, "A temporada seguinte deve possuir calendário completo")

func _test_professional_competition_structure() -> void:
	var season := CareerSeasonManager.create_season(1, 0, 31771)
	var league_events := 0
	var tournament_events := 0
	for match_data: Dictionary in season.schedule:
		if String(match_data.event_type) == "league":
			league_events += 1
		else:
			tournament_events += 1
		_expect(match_data.has("stage") and match_data.has("location") and match_data.has("broadcast") and match_data.has("prize"), "Cada evento deve possuir apresentação profissional completa")
	_expect(CareerSeasonManager.COMPETITION_TIERS.size() == 6, "A pirâmide deve conter seis níveis até o Campeonato Mundial")
	_expect(league_events == 8 and tournament_events == 2, "A temporada deve combinar oito rodadas de liga e dois torneios")
	_expect(Array(season.tournaments).size() == 2, "Os torneios da temporada devem ter acompanhamento próprio")
	var table := CareerSeasonManager.standings(season, "Clube Aurora")
	_expect(table.size() == 8, "A classificação profissional deve reunir oito clubes")
	_expect(int(Dictionary(table[0]).position) == 1 and int(Dictionary(table[7]).position) == 8, "A classificação deve ordenar todas as posições")

func _test_professional_transfer_market() -> void:
	var state := {
		"career_credits":55000, "transactions":[], "reputation":0,
		"season":{"number":1, "week":1}, "club":{"name":"Clube Aurora", "level":1},
		"staff":{"scout":1}, "roster":CareerAthleteManager.starter_roster(),
		"active_athlete_id":"athlete_lucas", "market":[], "shortlist":[], "transfer_offers":[],
	}
	var market := CareerTransferManager.refresh_market(state)
	_expect(market.size() == 9, "O mercado deve oferecer nove relatórios profissionais")
	var target: Dictionary = market[0]
	var quote := CareerTransferManager.negotiation_quote(state, String(target.id))
	_expect(bool(quote.ok) and quote.has("fee") and quote.has("salary") and quote.has("agent_fee") and quote.has("upfront"), "A negociação deve detalhar taxa, salário, agente e custo imediato")
	_expect(CareerTransferManager.toggle_shortlist(state, String(target.id)) and Array(state.shortlist).has(String(target.id)), "A lista de observação deve persistir atletas")
	var signed := CareerTransferManager.sign_athlete(state, String(target.id))
	_expect(bool(signed.ok) and Array(state.roster).size() == 3, "Um agente livre acessível deve poder assinar contrato")
	_expect(int(state.career_credits) < 55000, "A contratação deve usar somente o orçamento da carreira")

func _test_structured_news_feed() -> void:
	var state := {"club":{"name":"Clube Aurora"}, "season":{"number":1, "week":1, "competition":"Circuito Regional"}, "news":[]}
	CareerEventManager.bootstrap_news(state)
	_expect(Array(state.news).size() >= 4, "A redação deve iniciar a carreira com cobertura editorial")
	for item: Dictionary in state.news:
		_expect(item.has("source") and item.has("category_label") and item.has("priority") and item.has("kicker"), "Cada notícia deve possuir fonte, editoria, prioridade e contexto")

func _test_separate_career_economy() -> void:
	var state := {"career_credits":55000, "transactions":[], "season":{"number":1}}
	var initial := int(state.career_credits)
	_expect(CareerEconomyManager.spend(state, 1000, "test"), "Créditos válidos devem poder pagar despesas")
	_expect(int(state.career_credits) == initial - 1000, "A despesa deve afetar apenas career_credits")
	_expect(not state.has("coins") and not state.has("premium_currency"), "A carreira não deve duplicar moedas nem o saldo premium da loja oficial")

func _test_cosmetics_live_in_official_shop() -> void:
	var manager_source := FileAccess.get_file_as_string("res://autoload/career_manager.gd")
	_expect(not manager_source.contains("unlocked_cosmetics") and not manager_source.contains("equipped_cosmetics"), "Cosméticos não devem possuir inventário paralelo na carreira")
	var app_source := FileAccess.get_file_as_string("res://ui/app.gd")
	_expect(app_source.contains("[\"LOJA OFICIAL\", \"official_shop\"]") and app_source.contains("show_shop(\"\", true)"), "A carreira deve apontar para os tacos atuais da Loja Oficial global")
	_expect(app_source.contains("GameContent.cue(String(SaveService.data.selected_cue))"), "A partida de carreira deve reutilizar o taco global equipado")
	_expect(app_source.contains("configure_career_cosmetic_physics(GameContent.cue(\"aurora\"))"), "O visual oficial deve usar física normalizada na carreira")
