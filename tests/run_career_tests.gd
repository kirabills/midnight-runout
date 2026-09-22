extends SceneTree

var failures: Array[String] = []
var max_round_simulation_usec := 0

func _init() -> void:
	_test_league_structure()
	_test_result_and_standings()
	_test_competitive_context_and_profiles()
	_test_exact_season_outcomes()
	_test_season_transition()
	_test_season_reward_configuration()
	_test_removed_mode_references()
	_finish()

func _finish() -> void:
	if failures.is_empty():
		print("Career league tests: PASS • offline, contexto, IA, classificação, temporadas, recompensas e migração • pico NPC %.2f ms" % (float(max_round_simulation_usec) / 1000.0))
		quit(0)
		return
	for failure: String in failures:
		push_error(failure)
	quit(1)

func _test_league_structure() -> void:
	var season: Dictionary = CareerSeasonManager.create_season(1, 31771, "Você")
	var divisions: Array = Dictionary(season.get("world", {})).get("divisions", [])
	_expect(divisions.size() == CareerConfig.DIVISION_COUNT, "A liga deve manter seis divisões")
	_expect(CareerSeasonManager.all_competitors(season).size() == CareerConfig.DIVISION_COUNT * CareerConfig.PLAYERS_PER_DIVISION, "O circuito perdeu competidores")
	for division_value: Variant in divisions:
		var division: Dictionary = division_value
		_expect(Array(division.get("competitor_ids", [])).size() == CareerConfig.PLAYERS_PER_DIVISION, "Uma divisão não possui doze jogadores")
		_expect(Array(division.get("rounds", [])).size() == CareerSeasonManager.league_round_count(), "Turno e returno não foram gerados")
	_expect(CareerSeasonManager.standings(season).size() == CareerConfig.PLAYERS_PER_DIVISION, "A classificação inicial está incompleta")

func _test_result_and_standings() -> void:
	var season: Dictionary = CareerSeasonManager.create_season(1, 48121, "Você")
	var opening: Dictionary = CareerSeasonManager.next_match(season)
	_expect(not opening.is_empty(), "A primeira partida da liga não foi criada")
	_expect(CareerSeasonManager.record_result(season, true, {"player_frames":4, "opponent_frames":2}), "O resultado da partida foi recusado")
	var player_row: Dictionary = _player_row(season)
	_expect(int(player_row.get("played", 0)) == 1, "Partidas jogadas não foram atualizadas")
	_expect(int(player_row.get("wins", 0)) == 1 and int(player_row.get("losses", 0)) == 0, "Vitória/derrota da classificação está incorreta")
	_expect(int(player_row.get("points", 0)) == CareerConfig.LEAGUE_WIN_POINTS, "Pontuação da vitória está incorreta")
	var calendar: Array[Dictionary] = CareerSeasonManager.player_calendar(season)
	_expect(not Dictionary(calendar[0].get("result", {})).is_empty() and bool(calendar[0].get("won", false)), "Calendário não registrou o resultado")
	var ranked: Array[Dictionary] = CareerRankingManager.rebuild_rankings(season)
	_expect(ranked.size() == CareerConfig.DIVISION_COUNT * CareerConfig.PLAYERS_PER_DIVISION, "Ranking mundial está incompleto")

func _test_competitive_context_and_profiles() -> void:
	var season: Dictionary = CareerSeasonManager.create_season(1, 58211, "Você")
	for index in range(6):
		CareerSeasonManager.record_result(season, index < 4, {"player_frames":4 if index < 4 else 2, "opponent_frames":2 if index < 4 else 4})
	var context: Dictionary = CareerSeasonManager.competitive_context(season)
	_expect(int(context.get("played", 0)) == 6 and int(context.get("wins", 0)) == 4 and int(context.get("losses", 0)) == 2, "O resumo competitivo não reflete a campanha")
	_expect(context.has("points_to_title") and context.has("points_to_promotion") and context.has("matches_remaining"), "Distâncias competitivas não foram calculadas")
	var next_match: Dictionary = CareerSeasonManager.next_match(season)
	var stakes: Dictionary = CareerSeasonManager.match_stakes(season, next_match)
	_expect(not String(stakes.get("statement", "")).is_empty() and int(stakes.get("opponent_position", 0)) > 0, "A próxima partida não explica o que está em jogo")
	var personalities: Dictionary = {}
	for competitor: Dictionary in CareerSeasonManager.all_competitors(season):
		if String(competitor.get("id", "")) == CareerSeasonManager.PLAYER_ID:
			continue
		personalities[String(competitor.get("personality", ""))] = true
		_expect(competitor.has("precision") and competitor.has("defense") and competitor.has("power_control"), "Um adversário perdeu seus parâmetros de comportamento")
	_expect(personalities.size() >= 4, "Os adversários da Liga não possuem estilos variados")

func _test_exact_season_outcomes() -> void:
	var promotion_season: Dictionary = CareerSeasonManager.create_season(1, 61111, "Você")
	_force_player_position(promotion_season, 1)
	var champion: Dictionary = CareerSeasonManager.season_outcome(promotion_season)
	_expect(bool(champion.get("champion", false)) and bool(champion.get("promoted", false)), "O campeão da divisão inicial não foi promovido")

	var stable_season: Dictionary = CareerSeasonManager.create_season(1, 62222, "Você")
	_force_player_position(stable_season, 8)
	var stable: Dictionary = CareerSeasonManager.season_outcome(stable_season)
	_expect(not bool(stable.get("promoted", false)) and not bool(stable.get("relegated", false)), "A permanência foi classificada incorretamente")

	var relegation_season: Dictionary = _season_in_tier(1, 63333)
	_force_player_position(relegation_season, CareerConfig.PLAYERS_PER_DIVISION)
	var relegated: Dictionary = CareerSeasonManager.season_outcome(relegation_season)
	_expect(bool(relegated.get("relegated", false)) and not bool(relegated.get("promoted", false)), "O rebaixamento não foi reconhecido")

	var playoff_season: Dictionary = CareerSeasonManager.create_season(1, 64007, "Você")
	_force_player_position(playoff_season, CareerConfig.PLAYOFF_FIRST_POSITION)
	var playoff_rows: Array[Dictionary] = CareerSeasonManager.standings(playoff_season)
	var playoff_winner: String = CareerSeasonManager._playoff_winner(playoff_season, playoff_rows, 0)
	var playoff_outcome: Dictionary = CareerSeasonManager.season_outcome(playoff_season)
	_expect(bool(playoff_outcome.get("promoted", false)) == (playoff_winner == CareerSeasonManager.PLAYER_ID), "Participar dos playoffs foi tratado como promoção automática")

func _test_season_transition() -> void:
	var season: Dictionary = CareerSeasonManager.create_season(1, 77831, "Você")
	for round_index in range(CareerSeasonManager.league_round_count()):
		var won: bool = round_index < 18
		var started_usec := Time.get_ticks_usec()
		CareerSeasonManager.record_result(season, won, {"player_frames":4 if won else 2, "opponent_frames":2 if won else 4})
		max_round_simulation_usec = maxi(max_round_simulation_usec, Time.get_ticks_usec() - started_usec)
	_expect(bool(season.get("finished", false)), "A temporada não terminou após todas as rodadas")
	var outcome: Dictionary = CareerSeasonManager.season_outcome(season)
	var report: Dictionary = CareerSeasonManager.finalize_season(season)
	_expect(not report.is_empty() and bool(season.get("finalized", false)), "Fechamento de temporada falhou")
	var finalized_outcome: Dictionary = CareerSeasonManager.season_outcome(season)
	_expect(finalized_outcome == outcome, "O fechamento alterou retroativamente o resumo da temporada")
	_expect(not _player_row(season).is_empty(), "O fechamento removeu o jogador da classificação encerrada")
	var serialized_season: Variant = JSON.parse_string(JSON.stringify(season))
	_expect(serialized_season is Dictionary, "A temporada encerrada não sobreviveu ao round-trip do save")
	var next_season: Dictionary = CareerSeasonManager.create_next_season(Dictionary(serialized_season), "Você", 88111)
	_expect(int(next_season.get("number", 0)) == 2, "A temporada seguinte perdeu a numeração")
	_expect(CareerSeasonManager.all_competitors(next_season).size() == CareerConfig.DIVISION_COUNT * CareerConfig.PLAYERS_PER_DIVISION, "Promoções/rebaixamentos alteraram o total de jogadores")
	for division_value: Variant in Dictionary(next_season.get("world", {})).get("divisions", []):
		var division: Dictionary = division_value
		_expect(Array(division.get("competitor_ids", [])).size() == CareerConfig.PLAYERS_PER_DIVISION, "Promoções/rebaixamentos quebraram o tamanho da divisão")
	_expect(outcome.has("position") and outcome.has("points"), "Resumo competitivo da temporada está incompleto")
	_expect(max_round_simulation_usec < 33300, "A simulação estatística dos NPCs excedeu um frame de 30 FPS no ambiente de teste")

func _test_season_reward_configuration() -> void:
	_expect(CareerConfig.DIVISION_REWARDS.size() == CareerConfig.DIVISION_COUNT, "Cada divisão precisa de uma configuração central de recompensa")
	for tier in range(CareerConfig.DIVISION_COUNT):
		var rewards: Array[Dictionary] = CareerConfig.season_rewards(tier, {"promoted":tier < CareerConfig.DIVISION_COUNT - 1, "champion":true}, tier + 1)
		var reward_ids: Dictionary = {}
		for reward: Dictionary in rewards:
			var reward_id: String = String(reward.get("id", ""))
			_expect(not reward_id.is_empty() and not reward_ids.has(reward_id), "Recompensas sazonais precisam de IDs únicos")
			reward_ids[reward_id] = true
			_expect(String(reward.get("type", "")) in ["coins", "cosmetic"], "A Liga concedeu uma vantagem competitiva permanente")
			if String(reward.get("type", "")) == "cosmetic":
				_expect(not CosmeticData.item(String(reward.get("item_id", ""))).is_empty(), "A Liga referencia um cosmético inexistente")

func _test_removed_mode_references() -> void:
	var app_source: String = FileAccess.get_file_as_string("res://ui/app.gd").to_lower()
	var shell_source: String = FileAccess.get_file_as_string("res://ui/app/app_shell.gd").to_lower()
	var career_source: String = FileAccess.get_file_as_string("res://ui/app/career_flow.gd").to_lower()
	var ui_source := app_source + shell_source + career_source
	_expect(not career_source.contains("treinador"), "A Liga ainda menciona o Modo Treinador removido")
	_expect(not ui_source.contains("res://ui/career"), "A UI ainda referencia cenas removidas")
	_expect(ui_source.contains("ligas\\ntemporada individual"), "A entrada de Ligas não está presente no menu")
	_expect(not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path("res://ui/career")), "Cenas exclusivas do treinador ainda existem")
	_expect(not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path("res://assets/environments/club")), "Assets exclusivos do clube ainda existem")

func _player_row(season: Dictionary) -> Dictionary:
	for row: Dictionary in CareerSeasonManager.standings(season):
		if bool(row.get("player", false)):
			return row
	return {}

func _season_in_tier(tier: int, seed_value: int) -> Dictionary:
	var season: Dictionary = CareerSeasonManager.create_season(1, seed_value, "Você")
	var competitors: Dictionary = Dictionary(Dictionary(season.get("world", {})).get("competitors", {}))
	var player: Dictionary = competitors.get(CareerSeasonManager.PLAYER_ID, {})
	var target_division := "division_%d" % (tier + 1)
	var source_division: Dictionary = CareerSeasonManager.division_by_id(season, "division_1")
	var destination_division: Dictionary = CareerSeasonManager.division_by_id(season, target_division)
	var destination_ids: Array = destination_division.get("competitor_ids", [])
	var swap_id: String = String(destination_ids[0])
	var swap: Dictionary = competitors.get(swap_id, {})
	swap["division_id"] = "division_1"
	player["division_id"] = target_division
	var source_ids: Array = source_division.get("competitor_ids", [])
	source_ids[source_ids.find(CareerSeasonManager.PLAYER_ID)] = swap_id
	destination_ids[destination_ids.find(swap_id)] = CareerSeasonManager.PLAYER_ID
	source_ids.sort()
	destination_ids.sort()
	var source_table: Dictionary = source_division.get("table", {})
	var destination_table: Dictionary = destination_division.get("table", {})
	source_table.erase(CareerSeasonManager.PLAYER_ID)
	source_table[swap_id] = CareerSeasonManager._empty_table_row(swap_id)
	destination_table.erase(swap_id)
	destination_table[CareerSeasonManager.PLAYER_ID] = CareerSeasonManager._empty_table_row(CareerSeasonManager.PLAYER_ID)
	return season

func _force_player_position(season: Dictionary, target_position: int) -> void:
	var division: Dictionary = CareerSeasonManager.player_division(season)
	var ordered_ids: Array[String] = []
	for competitor_id_value: Variant in division.get("competitor_ids", []):
		var competitor_id: String = String(competitor_id_value)
		if competitor_id != CareerSeasonManager.PLAYER_ID:
			ordered_ids.append(competitor_id)
	ordered_ids.insert(clampi(target_position - 1, 0, ordered_ids.size()), CareerSeasonManager.PLAYER_ID)
	var table: Dictionary = division.get("table", {})
	for index in range(ordered_ids.size()):
		var row: Dictionary = table.get(ordered_ids[index], {})
		row["played"] = CareerSeasonManager.league_round_count()
		row["wins"] = ordered_ids.size() - index
		row["losses"] = index
		row["points"] = (ordered_ids.size() - index) * CareerConfig.LEAGUE_WIN_POINTS
		row["frames_for"] = (ordered_ids.size() - index) * 4
		row["frames_against"] = index * 2
		row["frame_difference"] = int(row.frames_for) - int(row.frames_against)
	season["current_round"] = CareerSeasonManager.league_round_count() + 1
	season["finished"] = true

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
