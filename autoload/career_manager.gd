extends Node

signal career_changed
signal match_prepared(mode: String)

const STATE_VERSION := 2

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
	state.season = CareerSeasonManager.create_season(1, int(state.reputation), int(state.club.seed))
	CareerTransferManager.refresh_market(state)
	state.sponsor_offers = CareerSponsorManager.available_offers(int(state.reputation), 1)
	CareerEventManager.add_news(state, "Um clube nasce do zero", "%s inicia sua jornada em uma sala pequena, com uma mesa antiga e grandes planos." % String(state.club.name))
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
			_persist_changed()
			return true
	return false

func next_match() -> Dictionary:
	return CareerSeasonManager.next_match(state.get("season", {}))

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
	var seed_value := absi(hash("%s:%d:%s" % [String(match_data.id), int(active_athlete().matches), String(state.get("strategy", "balanced"))]))
	var result := CareerMatchSimulationManager.simulate(active_athlete(), match_data.opponent, String(state.get("strategy", "balanced")), float(match_data.importance), seed_value)
	_settle_match(bool(result.won), result)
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
	return result

func recover_interrupted_match() -> void:
	if Dictionary(state.get("pending_match", {})).is_empty():
		return
	state["pending_match"] = {}
	_persist_changed()

func recover_interrupted_training() -> void:
	if Dictionary(state.get("training_session", {})).is_empty():
		return
	state["training_session"] = {}
	_persist_changed()

func upgrade_club(facility_id: String) -> Dictionary:
	var result := CareerClubManager.upgrade(state, facility_id)
	if bool(result.get("ok", false)):
		CareerEventManager.add_news(state, "Estrutura ampliada", "%s chegou ao nível %d." % [String(CareerClubManager.FACILITIES[facility_id].label), int(result.level)])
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
		CareerEventManager.transfer_news(state, Dictionary(result.athlete), true)
		_persist_changed()
	return result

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
		_persist_changed()
		return true
	return false

func sign_sponsor(sponsor_id: String) -> bool:
	if CareerSponsorManager.sign(state, sponsor_id):
		_persist_changed()
		return true
	return false

func summary() -> Dictionary:
	return {
		"club":state.get("club", {}),
		"season":state.get("season", {}),
		"athlete":active_athlete(),
		"match":next_match(),
		"credits":int(state.get("career_credits", 0)),
		"reputation":int(state.get("reputation", 0)),
		"ranking":state.get("ranking", {}),
		"strategy":String(state.get("strategy", "balanced")),
	}

func _settle_match(won: bool, result: Dictionary) -> void:
	var match_data := next_match()
	if match_data.is_empty():
		return
	var athlete := active_athlete()
	var opponent: Dictionary = match_data.opponent
	var importance := float(match_data.get("importance", 1.0))
	CareerAthleteManager.apply_match_result(athlete, won, importance)
	var reward := roundi((9000.0 + float(opponent.get("overall", 60)) * 260.0) * importance * (1.0 if won else 0.32))
	CareerEconomyManager.earn(state, reward, "match_prize")
	state["reputation"] = clampi(int(state.get("reputation", 0)) + (roundi(3.0 * importance) if won else -1), 0, 100)
	var rank_change := CareerRankingManager.update_after_match(state, athlete, won, int(opponent.get("overall", 60)), importance)
	result["reward"] = reward
	result["ranking_delta"] = int(rank_change.delta)
	CareerSeasonManager.record_result(state.season, won, result)
	CareerEventManager.match_news(state, athlete, opponent, won, match_data)
	if String(match_data.get("event_type", "league")) == "tournament" and won:
		var trophies: Array = state.get("trophies", [])
		trophies.append({"season":int(state.season.number), "competition":String(match_data.competition), "name":"Troféu %s" % String(match_data.competition), "type":"tournament"})
		state["trophies"] = trophies
		state.history["titles"] = int(state.history.get("titles", 0)) + 1
		CareerEventManager.add_news(state, "%s conquista %s" % [String(state.club.name), String(match_data.competition)], "A campanha terminou com vitória na fase decisiva e mais um troféu para a sala do clube.", "title", {"priority":3, "kicker":"CAMPEÃO"})
	state["pending_match"] = {}
	for roster_athlete: Dictionary in state.get("roster", []):
		roster_athlete["fatigue"] = maxi(0, int(roster_athlete.get("fatigue", 0)) - (3 if roster_athlete == athlete else 8))
		roster_athlete["energy"] = 100 - int(roster_athlete.fatigue)
		CareerAthleteManager.develop(roster_athlete, int(Dictionary(state.club.facilities).get("training", 0)), int(Dictionary(state.get("staff", {})).get("coach", 1)))
	if bool(state.season.finished):
		_finish_season()
	_persist_changed()

func _finish_season() -> void:
	var finished_number := int(state.season.number)
	var outcome := CareerSeasonManager.season_outcome(state.season, String(state.club.name))
	state.season["league_position"] = int(outcome.position)
	var won_season := bool(outcome.champion)
	if won_season:
		state.history["titles"] = int(state.history.get("titles", 0)) + 1
		state.reputation = clampi(int(state.reputation) + 6, 0, 100)
		var trophies: Array = state.get("trophies", [])
		trophies.append({"season":finished_number, "competition":String(state.season.competition), "name":"Troféu %s" % String(state.season.competition)})
		state["trophies"] = trophies
		CareerEventManager.add_news(state, "Temporada histórica", "%s ergueu o troféu de %s." % [String(state.club.name), String(state.season.competition)], "title")
	elif bool(outcome.promoted):
		state.reputation = clampi(int(state.reputation) + 4, 0, 100)
		CareerEventManager.add_news(state, "Acesso confirmado", "%s terminou em #%d e garantiu promoção esportiva." % [String(state.club.name), int(outcome.position)], "competition", {"priority":3, "sentiment":"positive", "kicker":"FIM DE TEMPORADA"})
	elif bool(outcome.relegated):
		state.reputation = clampi(int(state.reputation) - 3, 0, 100)
		CareerEventManager.add_news(state, "Temporada de reconstrução", "%s fechou a liga em #%d. A diretoria prepara mudanças para o próximo ano." % [String(state.club.name), int(outcome.position)], "competition", {"priority":2, "sentiment":"negative", "kicker":"FIM DE TEMPORADA"})
	for athlete: Dictionary in state.get("roster", []):
		athlete["age"] = int(athlete.get("age", 20)) + 1
		athlete["contract_seasons"] = maxi(0, int(athlete.get("contract_seasons", 1)) - 1)
	state.season = CareerSeasonManager.create_season(finished_number + 1, int(state.reputation), int(state.club.seed))
	CareerTransferManager.refresh_market(state)
	state.sponsor_offers = CareerSponsorManager.available_offers(int(state.reputation), finished_number + 1)

func _normalize(value: Dictionary) -> Dictionary:
	var merged := _default_state()
	for key in value:
		merged[key] = value[key]
	merged["version"] = STATE_VERSION
	if bool(merged.get("active", false)) and Dictionary(merged.get("season", {})).is_empty():
		merged.season = CareerSeasonManager.create_season(1, int(merged.reputation), int(merged.club.seed))
	elif bool(merged.get("active", false)):
		merged.season = CareerSeasonManager.normalize_season(Dictionary(merged.season), int(merged.reputation), int(merged.club.seed))
	if Array(merged.get("roster", [])).is_empty():
		merged.roster = CareerAthleteManager.starter_roster()
	if bool(merged.get("active", false)) and (Array(merged.get("market", [])).is_empty() or not Dictionary(Array(merged.market)[0]).has("transfer_status")):
		CareerTransferManager.refresh_market(merged)
	merged["active_athlete_id"] = String(merged.get("active_athlete_id", Dictionary(merged.roster[0]).id))
	return merged

func _default_state() -> Dictionary:
	var roster := CareerAthleteManager.starter_roster()
	return {
		"version":STATE_VERSION,
		"active":false,
		"club":{"name":"Clube Aurora", "seed":31771, "level":1, "reputation_name":"Amador", "facilities":{"training":0, "academy":0, "analysis":0, "recovery":0, "arena":0}},
		"career_credits":55000,
		"reputation":0,
		"roster":roster,
		"active_athlete_id":String(roster[0].id),
		"season":{},
		"ranking":{"position":842, "best_position":842, "points":120},
		"strategy":"balanced",
		"instruction":"calm",
		"training_session":{},
		"pending_match":{},
		"market":[],
		"market_context":{},
		"shortlist":[],
		"transfer_offers":[],
		"academy":[],
		"staff":{"coach":1, "trainer":1, "scout":1, "analyst":0, "physio":0, "psychologist":0},
		"sponsor":{},
		"sponsor_offers":[],
		"trophies":[],
		"news":[],
		"transactions":[],
		"history":{"titles":0, "perfect_shots":0},
	}

func _persist_changed() -> void:
	_persist()
	career_changed.emit()

func _persist() -> void:
	if not persistence_enabled:
		return
	SaveService.data["career"] = state
	SaveService.save_now()
