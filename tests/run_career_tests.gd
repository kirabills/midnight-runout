extends SceneTree

var failures: Array[String] = []
var simulated_match_count := 0

func _init() -> void:
	_test_athlete_and_strategy_isolation()
	_test_central_simulator()
	_test_world_and_schedule()
	_test_round_atomicity()
	_test_twenty_seasons()
	_test_transfer_market()
	_test_economy_and_underground()
	_test_save_migration()
	_test_news_and_cosmetics()
	if failures.is_empty():
		print("Modo Carreira tests: PASS • 20 temporadas, %d partidas, ligas, copas, mercado, economia e save" % simulated_match_count)
		quit(0)
		return
	for failure: String in failures:
		push_error(failure)
	quit(1)

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func _test_athlete_and_strategy_isolation() -> void:
	var athlete: Dictionary = CareerAthleteManager.starter_roster()[0]
	var base_precision: int = int(athlete.precision)
	var base_effective: int = int(CareerAthleteManager.effective_attributes(athlete).precision)
	athlete["temporary_bonuses"] = {"precision":4}
	_expect(int(CareerAthleteManager.effective_attributes(athlete).precision) == base_effective + 4, "Bônus de treino inválido")
	CareerAthleteManager.clear_temporary_bonuses(athlete)
	_expect(int(athlete.precision) == base_precision, "Treino alterou atributo base")
	var global_profile: AIDifficultyProfile = AIDifficultyProfile.for_id(&"normal")
	var base_sigma: float = global_profile.aim_sigma
	var context: Dictionary = CareerAIStrategy.build_profile(athlete, "aggressive", "attack")
	var career_profile: AIDifficultyProfile = context.profile
	_expect(career_profile != global_profile and is_equal_approx(global_profile.aim_sigma, base_sigma), "Estratégia contaminou perfil global da IA")

func _test_central_simulator() -> void:
	var strong: Dictionary = CareerAthleteManager.create_athlete("strong", "Forte", 25, "Brasil", 88, 92, "frio", 1)
	var weak: Dictionary = CareerAthleteManager.create_athlete("weak", "Fraco", 25, "Brasil", 58, 65, "instável", 2)
	var club_a := {"id":"strong_club", "name":"Fortes", "roster":[strong], "squad_quality":88, "reputation":80, "prestige":80, "morale":70, "form":[], "injuries":[]}
	var club_b := {"id":"weak_club", "name":"Fracos", "roster":[weak], "squad_quality":58, "reputation":20, "prestige":20, "morale":65, "form":[], "injuries":[]}
	var strong_wins := 0
	for seed_value in range(240):
		var rules: Dictionary = CareerConfig.match_rules([5, 7, 9, 11, 13][seed_value % 5], 1.0, "Teste")
		var result: Dictionary = CareerMatchSimulationManager.simulate_match(club_a, club_b, rules, seed_value)
		strong_wins += 1 if String(result.winner_id) == "strong_club" else 0
		_expect(CareerMatchSimulationManager.is_legal_score(result, rules), "Simulador gerou placar incompatível com melhor de frames")
	_expect(strong_wins > 150 and strong_wins < 238, "Força precisa importar sem eliminar zebras")

func _test_world_and_schedule() -> void:
	var season: Dictionary = CareerSeasonManager.create_season(1, 0, 31771, {"name":"Clube Aurora", "roster":CareerAthleteManager.starter_roster()})
	var clubs: Array[Dictionary] = CareerSeasonManager.all_clubs(season)
	_expect(clubs.size() == 72, "O mundo deve conter 72 clubes")
	var ids := {}
	var names := {}
	for club: Dictionary in clubs:
		ids[String(club.id)] = true
		names[String(club.name)] = true
		_expect(Array(club.roster).size() >= CareerConfig.SQUAD_SIZE, "Clube gerado sem elenco completo")
	_expect(ids.size() == 72 and names.size() == 72, "Clubes devem ter IDs e identidades únicas")
	for division: Dictionary in Dictionary(season.world).divisions:
		_expect(Array(division.club_ids).size() == 12 and Array(division.rounds).size() == 22, "Divisão deve ter 12 clubes e 22 rodadas")
		var directed_pairs := {}
		for round_data: Dictionary in division.rounds:
			_expect(Array(round_data.matches).size() == 6, "Rodada deve ter seis partidas")
			for match_data: Dictionary in round_data.matches:
				var key := "%s>%s" % [String(match_data.club_a_id), String(match_data.club_b_id)]
				directed_pairs[key] = int(directed_pairs.get(key, 0)) + 1
		_expect(directed_pairs.size() == 132, "Turno e returno devem inverter todos os mandos")
	var calendar: Array[Dictionary] = CareerSeasonManager.player_calendar(season)
	_expect(calendar.size() == Array(season.event_queue).size() and calendar.size() > 22, "Calendário precisa combinar liga e copas")
	_expect(int(season.league_played) == 0, "Abrir calendário/tabela simulou partidas")

func _test_round_atomicity() -> void:
	var season: Dictionary = CareerSeasonManager.create_season(1, 0, 42177)
	var match_data: Dictionary = CareerSeasonManager.next_match(season)
	var player_id: String = String(Dictionary(season.world).player_club_id)
	var result: Dictionary = _simulate_fixture(season, match_data, 10)
	var won: bool = String(result.winner_id) == player_id
	_expect(CareerSeasonManager.record_result(season, won, result), "Resultado do jogador não foi registrado")
	for division: Dictionary in Dictionary(season.world).divisions:
		var round_data: Dictionary = CareerSeasonManager.round_by_number(division, 1)
		_expect(bool(round_data.stats_applied), "Uma divisão não concluiu a rodada simultânea")
		for fixture: Dictionary in round_data.matches:
			_expect(String(fixture.status) == CareerSeasonManager.MATCH_FINISHED, "Partida da rodada ficou pendente")
	var player_division: Dictionary = CareerSeasonManager.player_division(season)
	var played_before: int = int(Dictionary(player_division.table)[player_id].played)
	_expect(not CareerSeasonManager.record_result(season, won, result), "Partida encerrada foi aceita novamente")
	_expect(int(Dictionary(player_division.table)[player_id].played) == played_before, "Estatística foi duplicada ao reabrir rodada")

func _test_twenty_seasons() -> void:
	var initial_club := {"name":"Clube Aurora", "seed":31771, "money":75000, "fan_reputation":55, "roster":CareerAthleteManager.starter_roster(), "facilities":{"training":1, "academy":1, "analysis":1, "recovery":1, "arena":1}}
	var season: Dictionary = CareerSeasonManager.create_season(1, 0, 31771, initial_club)
	var economy_state := {"career_credits":75000, "transactions":[], "fan_reputation":55, "season":season, "club":CareerSeasonManager.club_by_id(season, CareerSeasonManager.PLAYER_CLUB_ID), "roster":CareerAthleteManager.starter_roster(), "sponsor":{}, "staff":{}}
	for season_number in range(1, 21):
		_play_full_season(season, season_number * 100000)
		_expect(bool(season.finished), "Temporada %d não terminou" % season_number)
		_validate_finished_season(season, season_number)
		var report: Dictionary = CareerSeasonManager.finalize_season(season)
		_expect(Array(report.promotions).size() == 20 and Array(report.relegations).size() == 20, "Movimentação divisional incorreta na temporada %d" % season_number)
		for playoff: Dictionary in report.playoffs:
			var division_report: Dictionary = {}
			for candidate: Dictionary in report.divisions:
				if String(candidate.division_id) == String(playoff.division_id): division_report = candidate
			var playoff_table: Array = division_report.get("table", [])
			if playoff_table.size() >= 7:
				var semifinal_one: Dictionary = Array(playoff.semifinals)[0]
				var semifinal_two: Dictionary = Array(playoff.semifinals)[1]
				_expect(String(semifinal_one.club_a_id) == String(Dictionary(playoff_table[3]).club_id) and String(semifinal_one.club_b_id) == String(Dictionary(playoff_table[6]).club_id), "Playoff não respeitou 4º × 7º")
				_expect(String(semifinal_two.club_a_id) == String(Dictionary(playoff_table[4]).club_id) and String(semifinal_two.club_b_id) == String(Dictionary(playoff_table[5]).club_id), "Playoff não respeitou 5º × 6º")
		_expect(CareerSeasonManager.finalize_season(season) == report, "Fechamento de temporada não é idempotente")
		for division: Dictionary in Dictionary(season.world).divisions:
			_expect(Array(division.club_ids).size() == 12, "Promoções/rebaixamentos quebraram o tamanho da divisão")
		var player_club: Dictionary = CareerSeasonManager.club_by_id(season, CareerSeasonManager.PLAYER_CLUB_ID)
		for calendar_match: Dictionary in CareerSeasonManager.player_calendar(season):
			if bool(calendar_match.get("participating", false)) and not Dictionary(calendar_match.get("result", {})).is_empty():
				CareerEconomyManager.settle_match(economy_state, player_club, bool(calendar_match.get("won", false)), String(calendar_match.event_type), Dictionary(calendar_match.get("rules", CareerConfig.LEAGUE_RULES)), String(calendar_match.venue))
		CareerEconomyManager.season_balance(economy_state, player_club, season_number)
		_expect(int(economy_state.career_credits) >= 0 and int(economy_state.career_credits) < 100000000, "Economia negativa ou inflacionada após %d temporadas" % season_number)
		season = CareerSeasonManager.create_next_season(season, player_club, Array(player_club.roster), 35, 31771)
		economy_state["season"] = season
		economy_state["club"] = CareerSeasonManager.club_by_id(season, CareerSeasonManager.PLAYER_CLUB_ID)
		economy_state["roster"] = Dictionary(economy_state.club).get("roster", [])
		_expect(int(season.number) == season_number + 1 and CareerSeasonManager.all_clubs(season).size() == 72, "Virada de temporada perdeu continuidade")
		_expect(CareerSeasonManager.all_athletes(season).size() >= 72 * CareerConfig.SQUAD_SIZE, "Aposentadorias não foram repostas por newgens")
		var athlete_ids := {}
		for athlete: Dictionary in CareerSeasonManager.all_athletes(season): athlete_ids[String(athlete.id)] = true
		_expect(athlete_ids.size() == CareerSeasonManager.all_athletes(season).size(), "Jogadores duplicados após virada de temporada")

func _play_full_season(season: Dictionary, seed_base: int) -> void:
	var guard := 0
	while not bool(season.finished) and guard < 80:
		var match_data: Dictionary = CareerSeasonManager.next_match(season)
		if match_data.is_empty():
			CareerSeasonManager.advance_non_playable_events(season)
			guard += 1
			continue
		var result: Dictionary = _simulate_fixture(season, match_data, seed_base + guard)
		CareerSeasonManager.record_result(season, String(result.winner_id) == String(Dictionary(season.world).player_club_id), result)
		guard += 1
	_expect(guard < 80, "Calendário entrou em loop sem fim")

func _simulate_fixture(season: Dictionary, match_data: Dictionary, seed_value: int) -> Dictionary:
	simulated_match_count += 1
	var result: Dictionary = CareerMatchSimulationManager.simulate_match(CareerSeasonManager.club_by_id(season, String(match_data.club_a_id)), CareerSeasonManager.club_by_id(season, String(match_data.club_b_id)), Dictionary(match_data.rules), seed_value, {"season_progress":0.5})
	result["match_id"] = String(match_data.id)
	return result

func _validate_finished_season(season: Dictionary, season_number: int) -> void:
	for division: Dictionary in Dictionary(season.world).divisions:
		var table: Array[Dictionary] = CareerSeasonManager.standings_for_division(season, String(division.id))
		_expect(table.size() == 12, "Tabela perdeu clubes na temporada %d" % season_number)
		for row: Dictionary in table:
			_expect(int(row.played) == 22 and int(row.wins) + int(row.losses) == 22, "Clube não disputou exatamente 22 jogos")
		for round_data: Dictionary in division.rounds:
			for match_data: Dictionary in round_data.matches:
				_expect(CareerMatchSimulationManager.is_legal_score(Dictionary(match_data.result), Dictionary(match_data.rules)), "Liga contém placar inválido")
	for tournament: Dictionary in season.tournaments:
		_expect(String(tournament.status) == "completed" and not String(tournament.champion_id).is_empty(), "Copa terminou sem campeão")
		for round_data: Dictionary in tournament.rounds:
			for match_data: Dictionary in round_data.matches:
				_expect(CareerMatchSimulationManager.is_legal_score(Dictionary(match_data.result), Dictionary(match_data.rules)), "Copa contém placar inválido")

func _test_transfer_market() -> void:
	var roster: Array[Dictionary] = CareerAthleteManager.starter_roster()
	var season: Dictionary = CareerSeasonManager.create_season(1, 0, 701, {"name":"Clube Mercado", "money":5000000, "roster":roster})
	var state := {"career_credits":5000000, "career_day":1, "career_notifications":[], "transactions":[], "reputation":45, "fan_reputation":60, "season":season, "club":CareerSeasonManager.club_by_id(season, CareerSeasonManager.PLAYER_CLUB_ID), "staff":{"scout":3}, "roster":roster, "active_athlete_id":String(roster[0].id), "market":[], "shortlist":[], "negotiations":[], "transfer_offers":[]}
	var market: Array[Dictionary] = CareerTransferManager.refresh_market(state)
	_expect(market.size() == 12, "Mercado deve trazer 12 atletas reais do mundo")
	var target: Dictionary = {}
	for candidate: Dictionary in market:
		if String(candidate.transfer_status) == "transfer":
			target = candidate
			break
	_expect(not target.is_empty(), "Mercado precisa oferecer ao menos uma transferência entre clubes")
	if target.is_empty(): return
	var quote: Dictionary = CareerTransferManager.negotiation_quote(state, String(target.id))
	_expect(bool(quote.ok) and int(quote.minimum_fee) <= int(quote.fee) and int(quote.fee) <= int(quote.maximum_fee), "Faixa dinâmica da proposta é inválida")
	_expect(int(quote.market_value) > 0 and int(quote.fee_step) == CareerTransferManager.adaptive_step(int(quote.market_value)), "Valor de mercado ou incremento adaptativo ausente")
	_expect(not bool(CareerTransferManager.submit_offer(state, String(target.id), int(quote.minimum_fee) - int(quote.fee_step)).ok), "Oferta abaixo do mínimo foi aceita")
	_expect(bool(CareerTransferManager.start_negotiation(state, String(target.id)).ok), "Negociação não iniciou")
	var response: Dictionary = CareerTransferManager.submit_offer(state, String(target.id), int(quote.minimum_fee))
	_expect(bool(response.ok) and String(response.status) == "awaiting_club_response", "Proposta não entrou em espera")
	_expect(int(Dictionary(response.negotiation).response_due_day) > int(state.career_day), "Resposta do clube não recebeu prazo variável")
	var serialized: Variant = JSON.parse_string(JSON.stringify(state.negotiations))
	var restored_state: Dictionary = state.duplicate(true)
	restored_state["negotiations"] = serialized
	CareerTransferManager.normalize_negotiations(restored_state)
	_expect(int(Dictionary(Array(restored_state.negotiations)[0]).response_due_day) == int(Dictionary(response.negotiation).response_due_day), "Save/load alterou o prazo da proposta")
	CareerTransferManager.advance_day(state, 6)
	var negotiation: Dictionary = CareerTransferManager.negotiation_by_athlete(state, String(target.id))
	_expect(String(negotiation.status) in ["counter_offer_received", "preparing_contract", "rejected"], "Clube não processou a proposta no calendário")
	if String(negotiation.status) == "counter_offer_received":
		quote = CareerTransferManager.negotiation_quote(state, String(target.id))
		_expect(bool(CareerTransferManager.submit_offer(state, String(target.id), int(quote.maximum_fee)).ok), "Nova rodada após contraproposta falhou")
		CareerTransferManager.advance_day(state, 6)
		negotiation = CareerTransferManager.negotiation_by_athlete(state, String(target.id))
	_expect(String(negotiation.get("status", "")) in ["preparing_contract", "rejected"], "Oferta máxima não encerrou a fase com o clube")
	if String(negotiation.get("status", "")) == "preparing_contract":
		quote = CareerTransferManager.negotiation_quote(state, String(target.id))
		var contract_result: Dictionary = CareerTransferManager.submit_contract_offer(state, String(target.id), int(quote.minimum_salary), 1, 0, "prospect")
		_expect(bool(contract_result.ok) and String(contract_result.status) == "awaiting_player_response", "Contrato não entrou em espera")
		CareerTransferManager.advance_day(state, 6)
		negotiation = CareerTransferManager.negotiation_by_athlete(state, String(target.id))
		if String(negotiation.get("status", "")) == "contract_counter_received":
			quote = CareerTransferManager.negotiation_quote(state, String(target.id))
			_expect(bool(CareerTransferManager.submit_contract_offer(state, String(target.id), int(quote.maximum_salary), 5, int(quote.maximum_bonus), "star").ok), "Nova proposta de contrato falhou")
			CareerTransferManager.advance_day(state, 6)
		_expect(CareerTransferManager.negotiation_by_athlete(state, String(target.id)).is_empty(), "Negociação concluída/recusada permaneceu ativa")
	_expect(int(state.career_credits) >= 0 and not Array(state.career_notifications).is_empty(), "Negociação quebrou orçamento ou notificações")
	var ai_deals: Array[Dictionary] = CareerTransferManager.process_ai_market(state, 1)
	_expect(not ai_deals.is_empty() and String(ai_deals[0].status) == "awaiting_player_response", "IA não respeitou o tempo de negociação")
	var deadline_target: Dictionary = {}
	for candidate: Dictionary in market:
		if String(candidate.id) != String(target.id) and String(candidate.transfer_status) == "transfer": deadline_target = candidate; break
	if not deadline_target.is_empty():
		state["career_day"] = int(CareerConfig.TRANSFERS.first_window_days)
		var deadline_quote: Dictionary = CareerTransferManager.negotiation_quote(state, String(deadline_target.id))
		_expect(bool(CareerTransferManager.submit_offer(state, String(deadline_target.id), int(deadline_quote.minimum_fee)).ok), "Proposta no último dia da janela falhou")
		CareerTransferManager.advance_day(state, 1)
		_expect(CareerTransferManager.negotiation_by_athlete(state, String(deadline_target.id)).is_empty(), "Negociação ultrapassou o fechamento da janela")

func _test_economy_and_underground() -> void:
	var roster: Array[Dictionary] = CareerAthleteManager.starter_roster()
	var season: Dictionary = CareerSeasonManager.create_season(1, 0, 9981, {"name":"Clube Econômico", "money":80000, "roster":roster})
	var club: Dictionary = CareerSeasonManager.club_by_id(season, CareerSeasonManager.PLAYER_CLUB_ID)
	var state := {"career_credits":80000, "transactions":[], "fan_reputation":55, "reputation":10, "season":season, "club":club, "roster":roster, "active_athlete_id":String(roster[0].id), "strategy":"balanced", "staff":{"scout":1}, "sponsor":{}, "underground":{}, "negotiations":[]}
	var settlement: Dictionary = CareerEconomyManager.settle_match(state, club, true, "league", CareerConfig.LEAGUE_RULES, "CASA")
	_expect(int(settlement.attendance) > 0 and int(settlement.revenue) > 0 and int(settlement.expenses) > 0, "Economia não contabilizou público, receita e custos")
	_expect(int(state.fan_reputation) > 55 and int(state.career_credits) >= 0, "Torcida ou saldo ficaram incoerentes")
	var opponents: Array[Dictionary] = CareerUndergroundManager.available_opponents(state)
	var first: Dictionary = opponents[0]
	var bet_quote: Dictionary = CareerUndergroundManager.bet_quote(state, String(first.id))
	_expect(bool(bet_quote.ok) and int(bet_quote.minimum) <= int(bet_quote.selected) and int(bet_quote.selected) <= int(bet_quote.maximum), "Seletor de aposta não respeita mínimo/máximo")
	_expect(int(bet_quote.total_return) == roundi(float(bet_quote.selected) * float(bet_quote.multiplier)) and int(bet_quote.profit) == int(bet_quote.total_return) - int(bet_quote.selected), "Retorno ou lucro potencial incorreto")
	_expect(not bool(CareerUndergroundManager.prepare_match(state, String(first.id), int(bet_quote.minimum) - int(bet_quote.step), "watch").ok), "Aposta abaixo do mínimo foi aceita")
	_expect(not bool(CareerUndergroundManager.prepare_match(state, String(first.id), int(state.career_credits) + int(bet_quote.step), "watch").ok), "Aposta acima do saldo foi aceita")
	_expect(bool(CareerUndergroundManager.prepare_match(state, String(first.id), int(first.min_bet), "watch").ok), "Aposta clandestina válida foi rejeitada")
	var result: Dictionary = CareerUndergroundManager.simulate_pending(state)
	_expect(not result.is_empty() and Dictionary(state.underground.pending_match).is_empty(), "Desafio clandestino não liquidou aposta/risco")
	_expect(int(state.career_credits) >= 0, "Circuito clandestino criou saldo negativo")

func _test_save_migration() -> void:
	var legacy := {"number":4, "wins":6, "losses":2, "points":18, "current_match_index":5}
	var migrated: Dictionary = CareerSeasonManager.normalize_season(legacy, 18, 31771, {"name":"Clube Legado", "roster":CareerAthleteManager.starter_roster()})
	_expect(int(migrated.career_structure_version) == CareerConfig.STATE_VERSION and migrated.has("legacy_snapshot"), "Save antigo não migrou aditivamente")
	var decoded: Variant = JSON.parse_string(JSON.stringify(migrated))
	_expect(decoded is Dictionary, "Estado não sobreviveu ao round-trip JSON")
	var restored: Dictionary = CareerSeasonManager.normalize_season(Dictionary(decoded), 18, 31771, {"name":"Clube Legado", "roster":CareerAthleteManager.starter_roster()})
	_expect(CareerSeasonManager.all_clubs(restored).size() == 72 and CareerSeasonManager.player_calendar(restored).size() == Array(restored.event_queue).size(), "Save restaurado perdeu mundo/calendário")

func _test_news_and_cosmetics() -> void:
	var state := {"club":{"name":"Clube Aurora"}, "season":{"number":1, "week":1, "competition":"Circuito Regional"}, "news":[]}
	CareerEventManager.bootstrap_news(state)
	_expect(Array(state.news).size() >= 4, "Feed editorial não foi criado")
	for item: Dictionary in state.news:
		_expect(item.has("source") and item.has("category_label") and item.has("priority") and item.has("kicker"), "Notícia sem metadados profissionais")
	var manager_source: String = FileAccess.get_file_as_string("res://autoload/career_manager.gd")
	_expect(not manager_source.contains("unlocked_cosmetics") and not manager_source.contains("equipped_cosmetics"), "Carreira duplicou inventário cosmético")
	var app_source: String = FileAccess.get_file_as_string("res://ui/app.gd")
	_expect(app_source.contains("[\"LOJA OFICIAL\", \"official_shop\"]") and app_source.contains("show_shop(\"\", true)"), "Carreira não reutiliza Loja Oficial global")
