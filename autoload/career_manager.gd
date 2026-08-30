extends Node

signal career_changed
signal match_prepared(mode: String)

const STATE_VERSION := CareerConfig.STATE_VERSION

var state: Dictionary = {}
var persistence_enabled := true

func _ready() -> void:
	var saved: Variant = SaveService.data.get("career", {})
	var original: Dictionary = Dictionary(saved).duplicate(true) if saved is Dictionary else {}
	state = _normalize(saved if saved is Dictionary else {})
	SaveService.data["career"] = state
	if persistence_enabled and original != state:
		SaveService.save_now()

func has_career() -> bool:
	return bool(state.get("active", false))

func create_career(club_name: String = "Clube Aurora") -> bool:
	if has_career():
		return false
	state = _default_state()
	state["active"] = true
	state.club["name"] = club_name.strip_edges() if not club_name.strip_edges().is_empty() else "Clube Aurora"
	state.club["roster"] = state.roster
	state.season = CareerSeasonManager.create_season(1, int(state.reputation), int(state.club.seed), state.club)
	_sync_player_club_refs()
	_sync_active_ranking()
	CareerTransferManager.refresh_market(state)
	state.sponsor_offers = CareerSponsorManager.available_offers(_sponsor_reputation(), 1)
	CareerTrainingManager.normalize_state(state)
	CareerBoardManager.normalize_state(state)
	CareerClubOperations.normalize_state(state)
	CareerClubManager.update_development(state)
	CareerEventManager.add_news(state, "Um clube nasce do zero", "%s inicia sua jornada em uma sala pequena, com uma mesa antiga e grandes planos." % String(state.club.name))
	CareerEventManager.add_news(state, "Missão: reconstruir o clube", "A diretoria entregou uma sede simples e um orçamento limitado. Resultados, estrutura e decisões farão o ambiente crescer diante dos seus olhos.", "club", {"priority":3, "kicker":"NOVO PROJETO"})
	CareerEventManager.bootstrap_news(state)
	_persist()
	career_changed.emit()
	return true

func reset_career() -> void:
	state = _default_state()
	_persist()
	career_changed.emit()

func active_athlete() -> Dictionary:
	var roster: Array = state.get("roster", [])
	if roster.is_empty():
		return {}
	var active_id := String(state.get("active_athlete_id", ""))
	for athlete: Dictionary in roster:
		if String(athlete.get("id", "")) == active_id:
			return athlete
	return roster[0]

func select_athlete(athlete_id: String) -> bool:
	for athlete: Dictionary in state.get("roster", []):
		if String(athlete.get("id", "")) == athlete_id:
			state["active_athlete_id"] = athlete_id
			_sync_active_ranking()
			_persist_changed()
			return true
	return false

func next_match() -> Dictionary:
	var match_data: Dictionary = CareerSeasonManager.next_match(state.get("season", {}))
	if match_data.is_empty():
		return {}
	var player_id: String = String(Dictionary(state.season.world).get("player_club_id", CareerSeasonManager.PLAYER_CLUB_ID))
	var player_is_home: bool = String(match_data.club_a_id) == player_id
	var opponent_id: String = String(match_data.club_b_id) if player_is_home else String(match_data.club_a_id)
	var opponent_club: Dictionary = CareerSeasonManager.club_by_id(state.season, opponent_id)
	var event: Dictionary = CareerSeasonManager.current_event(state.season)
	match_data["opponent_club_id"] = opponent_id
	match_data["opponent_club"] = String(opponent_club.get("name", "Adversário"))
	match_data["opponent"] = CareerClubManager.best_available_athlete(opponent_club)
	match_data["week"] = int(state.season.get("week", 1))
	match_data["date_label"] = "SEMANA %02d" % int(match_data.week)
	match_data["competition"] = String(state.season.competition) if String(event.get("type", "league")) == "league" else String(CareerSeasonManager.tournament_by_id(state.season, String(event.get("tournament_id", ""))).get("name", "Torneio"))
	match_data["stage"] = String(event.get("label", "RODADA %d" % int(match_data.get("round", 1))))
	match_data["importance"] = float(Dictionary(match_data.get("rules", {})).get("importance", 1.0))
	match_data["venue"] = "CASA" if player_is_home else "FORA"
	match_data["location"] = String(opponent_club.get("city", "Circuito"))
	match_data["broadcast"] = "TRANSMISSÃO GLOBAL" if float(match_data.importance) >= 1.45 else ("TV ESPORTIVA" if float(match_data.importance) >= 1.0 else "STREAM DO CIRCUITO")
	match_data["prize"] = int(Dictionary(match_data.get("rules", {})).get("prize", CareerConfig.ECONOMY.league_win_prize))
	return match_data

func set_strategy(strategy: String) -> bool:
	if strategy not in ["balanced", "aggressive", "defensive", "position", "precision"]:
		return false
	state["strategy"] = strategy
	_persist_changed()
	return true

func set_instruction(instruction: String) -> bool:
	if instruction not in ["calm", "attack", "safe", "patient"]:
		return false
	state["instruction"] = instruction
	_persist_changed()
	return true

func begin_training(attribute: String) -> bool:
	if not has_career() or next_match().is_empty():
		return false
	if not CareerTrainingManager.begin_session(state, attribute):
		return false
	_persist_changed()
	return true

func record_training_pocket(ball_number: int) -> void:
	CareerTrainingManager.record_pocket(state, ball_number)

func finish_training(score: int = -1) -> Dictionary:
	var result := CareerTrainingManager.finish_session(state, active_athlete(), score)
	if not result.is_empty():
		CareerEventManager.add_news(state, "Preparação concluída", "%s marcou %d/100 no treino de %s. Bônus temporário: +%d." % [String(active_athlete().name), int(result.score), CareerTrainingManager.TRAINING_LABELS.get(String(result.attribute), String(result.attribute)), int(result.bonus)], "training")
		_persist_changed()
	return result

func prepare_match(mode: String) -> Dictionary:
	if mode not in ["play", "watch"] or next_match().is_empty() or not Dictionary(state.get("pending_match", {})).is_empty():
		return {}
	var match_data := next_match()
	state["pending_match"] = {"id":String(match_data.id), "mode":mode, "started_at":int(Time.get_unix_time_from_system())}
	_persist()
	match_prepared.emit(mode)
	return {
		"mode":mode,
		"athlete":active_athlete(),
		"opponent":Dictionary(match_data.opponent),
		"opponent_club":String(match_data.opponent_club),
		"strategy":String(state.get("strategy", "balanced")),
		"instruction":String(state.get("instruction", "calm")),
	}

func ai_context_for(athlete: Dictionary, is_local: bool) -> Dictionary:
	var strategy := String(state.get("strategy", "balanced")) if is_local else "balanced"
	var instruction := String(state.get("instruction", "calm")) if is_local else ""
	return CareerAIStrategy.build_profile(athlete, strategy, instruction)

func simulate_next_match() -> Dictionary:
	var match_data := next_match()
	if match_data.is_empty():
		return {}
	var player_id: String = String(Dictionary(state.season.world).get("player_club_id", CareerSeasonManager.PLAYER_CLUB_ID))
	var club_a: Dictionary = CareerSeasonManager.club_by_id(state.season, String(match_data.club_a_id))
	var club_b: Dictionary = CareerSeasonManager.club_by_id(state.season, String(match_data.club_b_id))
	var seed_value: int = absi(hash("%s:%d:%s" % [String(match_data.id), int(active_athlete().get("matches", 0)), String(state.get("strategy", "balanced"))]))
	var context := {
		"strategy_a":String(state.get("strategy", "balanced")) if String(match_data.club_a_id) == player_id else "balanced",
		"strategy_b":String(state.get("strategy", "balanced")) if String(match_data.club_b_id) == player_id else "balanced",
		"season_progress":float(state.season.get("league_played", 0)) / 22.0,
	}
	var result: Dictionary = CareerMatchSimulationManager.simulate_match(club_a, club_b, Dictionary(match_data.rules), seed_value, context)
	var won: bool = String(result.get("winner_id", "")) == player_id
	_settle_match(won, result)
	return result

func complete_real_match(won: bool, home_score: int = 1, away_score: int = 0, assumed: bool = false) -> Dictionary:
	var match_data := next_match()
	if match_data.is_empty():
		return {}
	var pending: Dictionary = state.get("pending_match", {})
	if pending.is_empty() or String(pending.get("id", "")) != String(match_data.id):
		return {}
	var result := {"won":won, "home_score":home_score, "away_score":away_score, "mode":String(pending.get("mode", "play")), "assumed":assumed}
	_settle_match(won, result)
	var official: Dictionary = match_data.get("result", {})
	for key: Variant in official:
		result[key] = official[key]
	return result

func recover_interrupted_match() -> void:
	var changed: bool = false
	if not Dictionary(state.get("pending_match", {})).is_empty():
		state["pending_match"] = {}
		changed = true
	if not Dictionary(Dictionary(state.get("underground", {})).get("pending_match", {})).is_empty():
		CareerUndergroundManager.recover_interrupted_match(state)
		changed = true
	if changed:
		_persist_changed()

func recover_interrupted_training() -> void:
	if Dictionary(state.get("training_session", {})).is_empty():
		return
	state["training_session"] = {}
	_persist_changed()

func upgrade_club(facility_id: String) -> Dictionary:
	var result := CareerClubManager.upgrade(state, facility_id)
	if bool(result.get("ok", false)):
		CareerEventManager.add_news(state, "Obra iniciada", "%s será ampliado para o nível %d. Entrega prevista para o dia %d." % [String(CareerClubManager.FACILITIES[facility_id].label), int(result.level), int(result.completion_day)], "club", {"kicker":"INFRAESTRUTURA"})
		_persist_changed()
	return result

func club_upgrade_quote(facility_id: String) -> Dictionary:
	return CareerClubManager.upgrade_quote(state, facility_id)

func set_club_product_price(product_id: String, price: int) -> Dictionary:
	var result: Dictionary = CareerClubCommerce.set_price(state, product_id, price)
	if bool(result.get("ok", false)):
		_persist_changed()
	return result

func restock_club_product(product_id: String, quantity: int) -> Dictionary:
	var result: Dictionary = CareerClubCommerce.restock(state, product_id, quantity)
	if bool(result.get("ok", false)):
		_persist_changed()
	return result

func hire_club_staff(role_id: String) -> Dictionary:
	var result: Dictionary = CareerClubOperations.hire(state, role_id)
	if bool(result.get("ok", false)):
		_persist_changed()
	return result

func dismiss_club_staff(role_id: String) -> Dictionary:
	var result: Dictionary = CareerClubOperations.dismiss(state, role_id)
	if bool(result.get("ok", false)):
		_persist_changed()
	return result

func respond_club_business_event(event_id: String, choice_id: String) -> Dictionary:
	var result: Dictionary = CareerClubOperations.respond_event(state, event_id, choice_id)
	if bool(result.get("ok", false)):
		CareerEventManager.add_news(state, String(result.title), String(result.result), "club", {"kicker":"GESTÃO DO CLUBE"})
		_persist_changed()
	return result

func set_club_specialization(specialization_id: String) -> Dictionary:
	var result: Dictionary = CareerClubOperations.set_specialization(state, specialization_id)
	if bool(result.get("ok", false)):
		_persist_changed()
	return result

func set_club_architecture(architecture_id: String) -> Dictionary:
	var result: Dictionary = CareerClubOperations.set_architecture(state, architecture_id)
	if bool(result.get("ok", false)):
		_persist_changed()
	return result

func schedule_individual_training(athlete_id: String, attribute: String, training_load: String) -> Dictionary:
	var result := CareerTrainingManager.schedule_individual(state, athlete_id, attribute, training_load)
	if bool(result.get("ok", false)):
		_persist_changed()
	return result

func schedule_team_training(attribute: String, training_load: String) -> Dictionary:
	var result := CareerTrainingManager.schedule_team(state, attribute, training_load)
	if bool(result.get("ok", false)):
		_persist_changed()
	return result

func respond_club_decision(decision_id: String, choice_id: String) -> Dictionary:
	var result := CareerBoardManager.respond_decision(state, decision_id, choice_id)
	if bool(result.get("ok", false)):
		CareerClubManager.update_development(state)
		CareerEventManager.add_news(state, String(result.title), String(result.result), "club", {"kicker":"DECISÃO DO TREINADOR"})
		_persist_changed()
	return result

func refresh_market() -> Array[Dictionary]:
	var market := CareerTransferManager.refresh_market(state)
	CareerEventManager.add_news(state, "Relatórios de mercado atualizados", "A equipe de scouting entregou %d perfis com situação contratual, custo total e interesse no projeto." % market.size(), "market", {"kicker":"SCOUTING"})
	_persist_changed()
	return market

func transfer_quote(athlete_id: String) -> Dictionary:
	return CareerTransferManager.negotiation_quote(state, athlete_id)

func toggle_shortlist(athlete_id: String) -> bool:
	var changed := CareerTransferManager.toggle_shortlist(state, athlete_id)
	if changed:
		_persist_changed()
	return changed

func sign_athlete(athlete_id: String) -> Dictionary:
	var result := CareerTransferManager.sign_athlete(state, athlete_id)
	if bool(result.get("ok", false)):
		_persist_changed()
	return result

func start_transfer_negotiation(athlete_id: String) -> Dictionary:
	var result: Dictionary = CareerTransferManager.start_negotiation(state, athlete_id)
	if bool(result.get("ok", false)):
		_persist_changed()
	return result

func submit_transfer_offer(athlete_id: String, fee: int, salary: int, contract_seasons: int) -> Dictionary:
	var result: Dictionary = CareerTransferManager.submit_offer(state, athlete_id, fee, salary, contract_seasons)
	if bool(result.get("ok", false)):
		_persist_changed()
	return result

func submit_transfer_contract(athlete_id: String, salary: int, contract_seasons: int, bonus: int, role: String) -> Dictionary:
	var result: Dictionary = CareerTransferManager.submit_contract_offer(state, athlete_id, salary, contract_seasons, bonus, role)
	if bool(result.get("ok", false)):
		_persist_changed()
	return result

func close_transfer_negotiation(athlete_id: String) -> Dictionary:
	var result: Dictionary = CareerTransferManager.close_negotiation(state, athlete_id)
	if bool(result.get("ok", false)):
		_persist_changed()
	return result

func advance_career_day(days: int = 1) -> Array[Dictionary]:
	var notifications := _advance_career_systems(days)
	_persist_changed()
	return notifications

func _advance_career_systems(days: int) -> Array[Dictionary]:
	var previous_day: int = CareerTransferManager.current_day(state)
	var pending_events_before: int = Array(Dictionary(state.get("club_business", {})).get("pending_events", [])).size()
	var notifications: Array[Dictionary] = CareerTransferManager.advance_day(state, days)
	_after_transfer_processing(notifications)
	var current_day: int = CareerTransferManager.current_day(state)
	var club_notifications: Array[Dictionary] = CareerClubManager.process_day(state, current_day)
	var training_notifications: Array[Dictionary] = CareerTrainingManager.process_day(state, current_day)
	var board_notifications: Array[Dictionary] = CareerBoardManager.process_day(state, current_day)
	for simulated_day in range(previous_day + 1, current_day + 1):
		CareerClubOperations.simulate_day(state, simulated_day)
	if pending_events_before == 0 and not Array(Dictionary(state.get("club_business", {})).get("pending_events", [])).is_empty():
		var business_event: Dictionary = Array(state.club_business.pending_events)[0]
		notifications.append({"type":"club_business_event", "day":current_day, "title":String(business_event.title), "body":String(business_event.body)})
	for system_notice: Dictionary in club_notifications + training_notifications + board_notifications:
		notifications.append(system_notice)
		CareerEventManager.add_news(state, String(system_notice.title), String(system_notice.body), "training" if String(system_notice.get("type", "")) == "training_complete" else "club", {"kicker":"AGENDA DO CLUBE"})
	CareerClubManager.update_development(state)
	return notifications

func _after_transfer_processing(notifications: Array[Dictionary]) -> void:
	if notifications.is_empty():
		return
	_sync_player_club_refs()
	if notifications.size() == 1:
		var transfer_notice: Dictionary = notifications[0]
		CareerEventManager.add_news(state, String(transfer_notice.title), String(transfer_notice.body), "market", {"priority":2, "kicker":"NEGOCIAÇÃO"})
	else:
		CareerEventManager.add_news(state, "%d respostas de transferência" % notifications.size(), "A central de negociações recebeu novas decisões de clubes e atletas.", "market", {"priority":2, "kicker":"MERCADO"})

func renew_athlete_contract(athlete_id: String) -> Dictionary:
	var result := CareerTransferManager.renew_contract(state, athlete_id)
	if bool(result.get("ok", false)):
		var athlete: Dictionary = result.athlete
		CareerEventManager.add_news(state, "Contrato renovado", "%s assinou por mais três temporadas." % String(athlete.name), "market", {"kicker":"ELENCO"})
		_persist_changed()
	return result

func respond_transfer_offer(offer_id: String, accept: bool) -> Dictionary:
	var result := CareerTransferManager.respond_to_offer(state, offer_id, accept)
	if bool(result.get("ok", false)):
		var offer: Dictionary = result.get("offer", {})
		var title := "Proposta aceita" if accept else "Proposta recusada"
		var body := "%s receberá € %s pela transferência de %s." % [String(state.club.name), str(int(offer.get("value", 0))), String(offer.get("athlete_name", "atleta"))] if accept else "%s continuará no elenco após a direção rejeitar a oferta do %s." % [String(offer.get("athlete_name", "O atleta")), String(offer.get("club", "clube interessado"))]
		CareerEventManager.add_news(state, title, body, "market", {"priority":2, "sentiment":"positive" if accept else "neutral", "kicker":"NEGOCIAÇÃO"})
		_sync_player_club_refs()
		_persist_changed()
	return result

func scout_youth() -> Dictionary:
	var result := CareerScoutingManager.scout_youth(state)
	if bool(result.get("ok", false)):
		var athlete: Dictionary = result.athlete
		CareerEventManager.add_news(state, "Novo talento encontrado", "%s, %d anos, entrou no radar da academia." % [String(athlete.name), int(athlete.age)], "academy")
		_persist_changed()
	return result

func promote_youth(athlete_id: String) -> bool:
	var academy: Array = state.get("academy", [])
	for index in range(academy.size()):
		var athlete: Dictionary = academy[index]
		if String(athlete.get("id", "")) != athlete_id:
			continue
		athlete.erase("scouting_range")
		var roster: Array = state.get("roster", [])
		roster.append(athlete)
		state["roster"] = roster
		academy.remove_at(index)
		_sync_player_club_refs()
		_persist_changed()
		return true
	return false

func sign_sponsor(sponsor_id: String) -> bool:
	if CareerSponsorManager.sign(state, sponsor_id):
		_persist_changed()
		return true
	return false

func underground_opponents() -> Array[Dictionary]:
	return CareerUndergroundManager.available_opponents(state)

func underground_bet_quote(opponent_id: String, selected_bet: int = -1) -> Dictionary:
	return CareerUndergroundManager.bet_quote(state, opponent_id, selected_bet)

func prepare_underground_match(opponent_id: String, bet: int, mode: String = "play") -> Dictionary:
	if not Dictionary(state.get("pending_match", {})).is_empty():
		return {"ok":false, "reason":"Há uma partida oficial em andamento"}
	var result: Dictionary = CareerUndergroundManager.prepare_match(state, opponent_id, bet, mode)
	if bool(result.get("ok", false)):
		_persist_changed()
	return result

func simulate_underground_match() -> Dictionary:
	var result: Dictionary = CareerUndergroundManager.simulate_pending(state)
	if not result.is_empty():
		_sync_player_club_refs()
		_persist_changed()
	return result

func complete_underground_match(won: bool, result_value: Dictionary) -> Dictionary:
	var result: Dictionary = CareerUndergroundManager.complete_match(state, won, result_value)
	if not result.is_empty():
		_sync_player_club_refs()
		_persist_changed()
	return result

func summary() -> Dictionary:
	return {
		"club":state.get("club", {}),
		"season":state.get("season", {}),
		"athlete":active_athlete(),
		"match":next_match(),
		"credits":int(state.get("career_credits", 0)),
		"reputation":int(state.get("reputation", 0)),
		"fan_reputation":int(state.get("fan_reputation", 55)),
		"ranking":state.get("ranking", {}),
		"strategy":String(state.get("strategy", "balanced")),
		"event":CareerSeasonManager.current_event(state.get("season", {})),
		"round_results":Array(Dictionary(state.get("season", {})).get("last_round_results", [])).duplicate(true),
	}

func _settle_match(won: bool, result: Dictionary) -> void:
	var match_data := next_match()
	if match_data.is_empty():
		return
	result["match_id"] = String(match_data.id)
	var athlete: Dictionary = active_athlete()
	var opponent: Dictionary = match_data.opponent
	var importance: float = float(match_data.get("importance", 1.0))
	var event_type: String = String(match_data.get("event_type", "league"))
	var event: Dictionary = CareerSeasonManager.current_event(state.season).duplicate(true)
	var player_id: String = String(Dictionary(state.season.world).get("player_club_id", CareerSeasonManager.PLAYER_CLUB_ID))
	if not CareerSeasonManager.record_result(state.season, won, result):
		return
	var official: Dictionary = Dictionary(match_data.get("result", {})).duplicate(true)
	for key: Variant in official:
		result[key] = official[key]
	result["won"] = won
	state["reputation"] = clampi(int(state.get("reputation", 0)) + (roundi(3.0 * importance) if won else -1), 0, 100)
	var previous_rank: int = int(Dictionary(state.get("ranking", {})).get("position", 999))
	CareerRankingManager.update_after_match(state, athlete, won, int(opponent.get("overall", 60)), importance)
	_sync_active_ranking()
	var economy: Dictionary = CareerEconomyManager.settle_match(state, state.club, won, event_type, Dictionary(match_data.rules), String(match_data.venue))
	CareerClubCustomers.boost_demand(state, 0.16 * importance if won else -0.03)
	result["reward"] = int(economy.get("prize", 0))
	result["economy"] = economy
	result["ranking_delta"] = previous_rank - int(Dictionary(state.get("ranking", {})).get("position", previous_rank))
	result["round_results"] = Array(state.season.get("last_round_results", [])).duplicate(true)
	CareerEventManager.match_news(state, athlete, opponent, won, match_data)
	CareerBoardManager.after_match(state, won)
	if event_type == "tournament" and won:
		var tournament: Dictionary = CareerSeasonManager.tournament_by_id(state.season, String(event.get("tournament_id", "")))
		var title_won: bool = String(tournament.get("status", "")) == "completed" and String(tournament.get("champion_id", "")) == player_id
		if title_won:
			_add_trophy(int(state.season.number), String(match_data.competition), "tournament")
			state.history["titles"] = int(state.history.get("titles", 0)) + 1
			state["fan_reputation"] = CareerEconomyManager.update_fan_reputation(state, state.club, true, "tournament", "title")
			CareerEventManager.add_news(state, "%s conquista %s" % [String(state.club.name), String(match_data.competition)], "A campanha terminou com vitória na decisão e mais um troféu para o clube.", "title", {"priority":3, "kicker":"CAMPEÃO"})
	state["pending_match"] = {}
	_advance_career_systems(7)
	for roster_athlete: Dictionary in state.get("roster", []):
		roster_athlete["fatigue"] = maxi(0, int(roster_athlete.get("fatigue", 0)) - (3 if roster_athlete == athlete else 8))
		roster_athlete["energy"] = 100 - int(roster_athlete.fatigue)
		var unavailable_rounds: int = maxi(0, int(roster_athlete.get("unavailable_rounds", 0)) - 1)
		roster_athlete["unavailable_rounds"] = unavailable_rounds
		if unavailable_rounds == 0:
			roster_athlete["availability"] = "available"
	if bool(state.season.finished):
		_finish_season()
	else:
		_sync_player_club_refs()
	_persist_changed()

func _finish_season() -> void:
	var finished_season: Dictionary = state.season
	var finished_number: int = int(finished_season.number)
	var outcome: Dictionary = CareerSeasonManager.season_outcome(finished_season, String(state.club.name))
	var report: Dictionary = CareerSeasonManager.finalize_season(finished_season)
	var player_id: String = String(Dictionary(finished_season.world).get("player_club_id", CareerSeasonManager.PLAYER_CLUB_ID))
	var promoted: bool = Array(report.get("promotions", [])).has(player_id)
	var relegated: bool = Array(report.get("relegations", [])).has(player_id)
	var qualified_world: bool = Array(report.get("world_qualifiers", [])).has(player_id)
	finished_season["league_position"] = int(outcome.position)
	var won_season: bool = bool(outcome.champion)
	if won_season:
		state.history["titles"] = int(state.history.get("titles", 0)) + 1
		state["reputation"] = clampi(int(state.reputation) + 6, 0, 100)
		_add_trophy(finished_number, String(finished_season.competition), "league")
		state["fan_reputation"] = CareerEconomyManager.update_fan_reputation(state, state.club, true, "league", "title")
		CareerEventManager.add_news(state, "Temporada histórica", "%s ergueu o troféu de %s." % [String(state.club.name), String(finished_season.competition)], "title")
	elif promoted:
		state["reputation"] = clampi(int(state.reputation) + 4, 0, 100)
		state["fan_reputation"] = CareerEconomyManager.update_fan_reputation(state, state.club, true, "league", "promotion")
		CareerEventManager.add_news(state, "Acesso confirmado", "%s terminou em #%d e garantiu promoção esportiva." % [String(state.club.name), int(outcome.position)], "competition", {"priority":3, "sentiment":"positive", "kicker":"FIM DE TEMPORADA"})
	elif relegated:
		state["reputation"] = clampi(int(state.reputation) - 3, 0, 100)
		state["fan_reputation"] = CareerEconomyManager.update_fan_reputation(state, state.club, false, "league", "relegation")
		CareerEventManager.add_news(state, "Temporada de reconstrução", "%s fechou a liga em #%d. A diretoria prepara mudanças para o próximo ano." % [String(state.club.name), int(outcome.position)], "competition", {"priority":2, "sentiment":"negative", "kicker":"FIM DE TEMPORADA"})
	var season_history: Array = state.history.get("seasons", [])
	var final_ranking: Array[Dictionary] = CareerRankingManager.rebuild_individual_rankings(finished_season)
	var best_player: Dictionary = final_ranking[0] if not final_ranking.is_empty() else {}
	var revelation: Dictionary = {}
	for ranked_athlete: Dictionary in final_ranking:
		if int(ranked_athlete.get("age", 99)) <= 21:
			revelation = ranked_athlete
			break
	var tournament_history: Array[Dictionary] = []
	for tournament: Dictionary in finished_season.get("tournaments", []):
		tournament_history.append({"id":String(tournament.id), "name":String(tournament.name), "champion_id":String(tournament.get("champion_id", "")), "runner_up_id":String(tournament.get("runner_up_id", ""))})
	season_history.push_front({
		"season":finished_number, "competition":String(finished_season.competition), "position":int(outcome.position),
		"points":int(outcome.points), "promoted":promoted, "relegated":relegated, "champion":won_season,
		"qualified_world":qualified_world, "wins":int(finished_season.league_wins), "losses":int(finished_season.league_losses),
		"frames_for":int(finished_season.frames_for), "frames_against":int(finished_season.frames_against),
		"report":report.duplicate(true), "tournaments":tournament_history,
		"best_player":{"id":String(best_player.get("id", "")), "name":String(best_player.get("name", "")), "points":int(best_player.get("ranking_points", 0))},
		"revelation":{"id":String(revelation.get("id", "")), "name":String(revelation.get("name", "")), "age":int(revelation.get("age", 0)), "overall":int(revelation.get("overall", 0))},
	})
	if season_history.size() > CareerConfig.MAX_HISTORY_SEASONS:
		season_history.resize(CareerConfig.MAX_HISTORY_SEASONS)
	state.history["seasons"] = season_history
	state.history["promotions"] = int(state.history.get("promotions", 0)) + (1 if promoted else 0)
	state.history["relegations"] = int(state.history.get("relegations", 0)) + (1 if relegated else 0)
	state.history["world_qualifications"] = int(state.history.get("world_qualifications", 0)) + (1 if qualified_world else 0)
	CareerEconomyManager.season_balance(state, state.club, finished_number)
	var board_report: Dictionary = CareerBoardManager.finalize_season(state)
	CareerEventManager.add_news(state, "Avaliação da diretoria", "%d de %d objetivos cumpridos. Confiança atual: %d/100." % [int(board_report.completed), int(board_report.total), int(board_report.confidence)], "club", {"kicker":"DIRETORIA"})
	_after_transfer_processing(CareerTransferManager.close_open_negotiations(state, "A temporada terminou antes da conclusão do acordo."))
	state.season = CareerSeasonManager.create_next_season(finished_season, state.club, state.roster, int(state.reputation), int(state.club.seed))
	state["career_day"] = 1
	_sync_player_club_refs()
	CareerTransferManager.process_ai_market(state, finished_number + 1)
	_sync_active_ranking()
	CareerTransferManager.refresh_market(state)
	state.sponsor_offers = CareerSponsorManager.available_offers(_sponsor_reputation(), finished_number + 1)
	CareerBoardManager.begin_new_season(state)
	CareerClubManager.update_development(state)

func _normalize(value: Dictionary) -> Dictionary:
	var merged := _default_state()
	for key in value:
		merged[key] = value[key]
	merged["version"] = STATE_VERSION
	var roster: Array = merged.get("roster", [])
	if roster.is_empty():
		roster = CareerAthleteManager.starter_roster()
	for index in range(roster.size()):
		if roster[index] is Dictionary:
			roster[index] = CareerAthleteManager.normalize(roster[index])
	merged["roster"] = roster
	var history_defaults: Dictionary = _default_state().history
	var history: Dictionary = merged.get("history", {})
	for history_key: Variant in history_defaults:
		if not history.has(history_key):
			history[history_key] = history_defaults[history_key]
	merged["history"] = history
	merged["underground"] = CareerUndergroundManager.normalize(merged.get("underground", {}))
	CareerTransferManager.normalize_negotiations(merged)
	CareerTrainingManager.normalize_state(merged)
	CareerClubOperations.normalize_state(merged)
	merged["fan_reputation"] = clampi(int(merged.get("fan_reputation", Dictionary(merged.get("club", {})).get("fan_reputation", 55))), 0, 100)
	var club: Dictionary = merged.get("club", {})
	club["roster"] = roster
	club["money"] = maxi(0, int(merged.get("career_credits", 0)))
	club["fan_reputation"] = int(merged.fan_reputation)
	merged["club"] = CareerClubManager.normalize_club(club)
	if bool(merged.get("active", false)) and Dictionary(merged.get("season", {})).is_empty():
		merged.season = CareerSeasonManager.create_season(1, int(merged.reputation), int(merged.club.seed), merged.club)
	elif bool(merged.get("active", false)):
		merged.season = CareerSeasonManager.normalize_season(Dictionary(merged.season), int(merged.reputation), int(merged.club.seed), merged.club)
	if bool(merged.get("active", false)):
		_sync_player_club_refs(merged)
		_sync_active_ranking(merged)
		CareerBoardManager.normalize_state(merged)
		CareerClubManager.update_development(merged)
	if bool(merged.get("active", false)) and (Array(merged.get("market", [])).is_empty() or not Dictionary(Array(merged.market)[0]).has("transfer_status")):
		CareerTransferManager.refresh_market(merged)
	var default_active_id: String = String(Dictionary(merged.roster[0]).id) if not Array(merged.roster).is_empty() else ""
	merged["active_athlete_id"] = String(merged.get("active_athlete_id", default_active_id))
	return merged

func _default_state() -> Dictionary:
	var roster := CareerAthleteManager.starter_roster()
	return {
		"version":STATE_VERSION,
		"active":false,
		"club":{"id":CareerSeasonManager.PLAYER_CLUB_ID, "name":"Clube Aurora", "short":"AUR", "city":"São Paulo", "seed":31771, "level":1, "development_stage":1, "development_score":0.0, "reputation_name":"Amador", "reputation":0, "fan_reputation":55, "popularity":42, "prestige":0, "money":55000, "morale":65, "form":[], "injuries":[], "facilities":{"training":0, "academy":0, "analysis":0, "recovery":0, "arena":0, "workshop":0, "player_area":0, "office":0, "trophy_room":0}, "construction_projects":[], "stats":{"played":0, "wins":0, "losses":0, "frames_for":0, "frames_against":0, "titles":0, "promotions":0, "relegations":0}, "history":[], "roster":roster},
		"career_credits":55000,
		"reputation":0,
		"fan_reputation":55,
		"roster":roster,
		"active_athlete_id":String(roster[0].id),
		"season":{},
		"ranking":{"position":842, "best_position":842, "points":120},
		"strategy":"balanced",
		"instruction":"calm",
		"training_session":{},
		"training_activities":[],
		"training_history":[],
		"pending_match":{},
		"market":[],
		"market_context":{},
		"shortlist":[],
		"negotiations":[],
		"career_day":1,
		"career_notifications":[],
		"club_business":{},
		"transfer_offers":[],
		"academy":[],
		"staff":{"coach":1, "trainer":1, "scout":1, "analyst":0, "physio":0, "psychologist":0},
		"sponsor":{},
		"sponsor_offers":[],
		"coach_reputation":5,
		"board":{"confidence":55, "status":"stable", "season":1, "objectives":[], "history":[], "last_evaluation_day":0},
		"club_decisions":[],
		"decision_history":[],
		"trophies":[],
		"news":[],
		"transactions":[],
		"underground":CareerUndergroundManager.normalize({}),
		"history":{"titles":0, "perfect_shots":0, "promotions":0, "relegations":0, "world_qualifications":0, "largest_transfer":{}, "seasons":[]},
	}

func _sync_player_club_refs(target_state: Dictionary = {}) -> void:
	var working_state: Dictionary = state if target_state.is_empty() else target_state
	if working_state.is_empty():
		return
	var season: Dictionary = working_state.get("season", {})
	if season.is_empty():
		return
	var player_id: String = String(Dictionary(season.get("world", {})).get("player_club_id", CareerSeasonManager.PLAYER_CLUB_ID))
	var world_club: Dictionary = CareerSeasonManager.club_by_id(season, player_id)
	if world_club.is_empty():
		return
	var prior_club: Dictionary = working_state.get("club", {})
	for persistent_key: String in ["construction_projects", "development_stage", "development_score"]:
		if prior_club.has(persistent_key):
			world_club[persistent_key] = prior_club[persistent_key]
	var prior_facilities: Dictionary = prior_club.get("facilities", {})
	var world_facilities: Dictionary = world_club.get("facilities", {})
	for facility_id: String in CareerClubManager.FACILITIES:
		world_facilities[facility_id] = int(prior_facilities.get(facility_id, world_facilities.get(facility_id, 0)))
	world_club["facilities"] = world_facilities
	var normalized_world: Dictionary = CareerClubManager.normalize_club(world_club)
	for normalized_key: Variant in normalized_world:
		world_club[normalized_key] = normalized_world[normalized_key]
	var roster: Array = world_club.get("roster", working_state.get("roster", []))
	for index in range(roster.size()):
		if roster[index] is Dictionary:
			var athlete: Dictionary = roster[index]
			athlete["club_id"] = player_id
			athlete["current_club"] = String(world_club.get("name", "Seu clube"))
			roster[index] = athlete
	world_club["roster"] = roster
	world_club["money"] = maxi(0, int(working_state.get("career_credits", world_club.get("money", 0))))
	world_club["fan_reputation"] = clampi(int(working_state.get("fan_reputation", world_club.get("fan_reputation", 55))), 0, 100)
	world_club["squad_quality"] = CareerClubManager.squad_quality(world_club)
	working_state["club"] = world_club
	working_state["roster"] = roster
	if roster.is_empty():
		working_state["active_athlete_id"] = ""
	elif not _roster_has_id(roster, String(working_state.get("active_athlete_id", ""))):
		working_state["active_athlete_id"] = String(Dictionary(roster[0]).get("id", ""))

func _roster_has_id(roster: Array, athlete_id: String) -> bool:
	for athlete_value: Variant in roster:
		if athlete_value is Dictionary and String(Dictionary(athlete_value).get("id", "")) == athlete_id:
			return true
	return false

func _add_trophy(season_number: int, competition_name: String, trophy_type: String) -> void:
	var trophies: Array = state.get("trophies", [])
	for trophy: Dictionary in trophies:
		if int(trophy.get("season", -1)) == season_number and String(trophy.get("competition", "")) == competition_name:
			return
	trophies.append({"season":season_number, "competition":competition_name, "name":"Troféu %s" % competition_name, "type":trophy_type})
	state["trophies"] = trophies

func _sponsor_reputation() -> int:
	return clampi(roundi(float(int(state.get("reputation", 0)) + int(state.get("fan_reputation", 55))) / 2.0), 0, 100)

func _sync_active_ranking(target_state: Dictionary = {}) -> void:
	var working_state: Dictionary = state if target_state.is_empty() else target_state
	var season: Dictionary = working_state.get("season", {})
	if season.is_empty():
		return
	CareerRankingManager.rebuild_individual_rankings(season)
	var active_id: String = String(working_state.get("active_athlete_id", ""))
	for athlete: Dictionary in working_state.get("roster", []):
		if String(athlete.get("id", "")) != active_id:
			continue
		var old_ranking: Dictionary = working_state.get("ranking", {})
		working_state["ranking"] = {"position":int(athlete.get("ranking_position", 999)), "best_position":mini(int(old_ranking.get("best_position", 999)), int(athlete.get("best_ranking", 999))), "points":int(athlete.get("ranking_points", 0))}
		return

func _persist_changed() -> void:
	_persist()
	career_changed.emit()

func _persist() -> void:
	if not persistence_enabled:
		return
	SaveService.data["career"] = state
	SaveService.save_now()
