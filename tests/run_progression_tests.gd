extends SceneTree

var failures: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var progression_manager: Node = root.get_node_or_null("ProgressionManager")
	var save_service: Node = root.get_node_or_null("SaveService")
	var cosmetic_manager: Node = root.get_node_or_null("CosmeticManager")
	_expect(progression_manager != null and save_service != null and cosmetic_manager != null, "Autoloads de progressão, save e cosméticos precisam estar ativos")
	if progression_manager == null or save_service == null or cosmetic_manager == null:
		_finish()
		return
	var original_progression: Dictionary = progression_manager.state.duplicate(true)
	var original_save: Dictionary = save_service.data.duplicate(true)
	var original_cosmetics: Dictionary = cosmetic_manager.state.duplicate(true)
	var original_progression_persistence: bool = progression_manager.persistence_enabled
	var original_cosmetic_persistence: bool = cosmetic_manager.persistence_enabled
	progression_manager.persistence_enabled = false
	cosmetic_manager.persistence_enabled = false
	save_service.data = save_service.defaults()
	cosmetic_manager.state = cosmetic_manager.normalize(CosmeticData.defaults())
	save_service.data["cosmetics"] = cosmetic_manager.state
	progression_manager.reset_for_tests()
	_test_curve()
	_test_rewards_are_non_competitive()
	_test_legacy_migration(save_service)
	_test_profile_migration(save_service)
	_test_single_level_and_excess(progression_manager)
	_test_awards_and_anti_exploit(progression_manager, cosmetic_manager, save_service)
	_test_loss_caps(progression_manager)
	_test_activity_coverage(progression_manager)
	_test_history_bound(progression_manager)
	_test_max_level(progression_manager)
	progression_manager.state = original_progression
	save_service.data = original_save
	cosmetic_manager.state = original_cosmetics
	progression_manager.persistence_enabled = original_progression_persistence
	cosmetic_manager.persistence_enabled = original_cosmetic_persistence
	_finish()

func _test_curve() -> void:
	_expect(PlayerProgressionConfig.MAX_LEVEL == 200, "A progressão deve alcançar o nível 200")
	_expect(PlayerProgressionConfig.xp_for_next_level(1) == 150, "O nível 1 deve começar com a nova meta de 150 XP")
	_expect(PlayerProgressionConfig.xp_for_next_level(2) == 194, "A curva configurável perdeu o crescimento inicial")
	_expect(PlayerProgressionConfig.xp_for_next_level(50) == 4507, "A curva intermediária ficou abaixo do balanceamento esperado")
	_expect(PlayerProgressionConfig.xp_for_next_level(199) == 26188, "A curva final ficou abaixo do balanceamento esperado")
	var previous := 0
	for level in range(1, PlayerProgressionConfig.MAX_LEVEL):
		var required := PlayerProgressionConfig.xp_for_next_level(level)
		_expect(required > previous, "A curva de XP deve crescer em todos os níveis")
		previous = required
	_expect(PlayerProgressionConfig.xp_for_next_level(PlayerProgressionConfig.MAX_LEVEL) == 0, "O nível máximo não pode exigir outro nível")

func _test_rewards_are_non_competitive() -> void:
	var reward_ids: Dictionary = {}
	for reward: Dictionary in PlayerProgressionConfig.LEVEL_REWARDS:
		var reward_id: String = String(reward.get("id", ""))
		_expect(not reward_id.is_empty() and not reward_ids.has(reward_id), "Recompensas precisam de IDs únicos")
		reward_ids[reward_id] = true
		_expect(String(reward.get("type", "")) != "cue", "XP não pode liberar tacos com atributos competitivos")
		if String(reward.get("type", "")) == "cosmetic":
			var item: Dictionary = CosmeticData.item(String(reward.get("item_id", "")))
			_expect(not item.is_empty(), "Recompensa cosmética referencia item inexistente")
			for forbidden_key in ["power", "aim", "spin", "control", "mass", "radius", "friction", "restitution"]:
				_expect(not item.has(forbidden_key), "Recompensa de nível não pode alterar %s" % forbidden_key)

func _test_legacy_migration(save_service: Node) -> void:
	var migrated: Dictionary = save_service._migrate({"version":12, "settings":{}, "xp":240, "coins":725})
	var progression: Dictionary = migrated.get("progression", {})
	_expect(int(migrated.get("version", 0)) == SaveService.CURRENT_VERSION, "A versão do save não avançou")
	_expect(int(progression.get("level", 0)) == 2 and int(progression.get("current_xp", -1)) == 90, "O XP legado não migrou para a nova curva corretamente")
	_expect(int(migrated.get("coins", 0)) == 725, "A migração alterou a carteira existente")
	var previous_curve_state: Dictionary = {
		"version":1,
		"level":50,
		"current_xp":1354,
		"total_xp":69257,
		"overflow_xp":0,
	}
	var converted: Dictionary = PlayerProgressionConfig.normalize(previous_curve_state)
	_expect(int(converted.get("version", 0)) == PlayerProgressionConfig.STATE_VERSION, "A versão interna da progressão não foi atualizada")
	_expect(int(converted.get("level", 0)) == 50, "A troca de curva rebaixou o nível já conquistado")
	_expect(absf(float(converted.get("current_xp", 0)) / float(PlayerProgressionConfig.xp_for_next_level(50)) - 0.5) < 0.01, "A troca de curva não preservou o progresso dentro do nível")

func _test_profile_migration(save_service: Node) -> void:
	var migrated: Dictionary = save_service._migrate({"version":13, "settings":{}, "career":{"player_name":"Alex"}})
	var profile: Dictionary = migrated.get("player_profile", {})
	_expect(String(profile.get("name", "")) == "Alex" and int(profile.get("avatar", -1)) == 0, "A migração não preservou o nome legado da Liga")
	var sanitized: Dictionary = save_service._migrate({"version":13, "settings":{}, "player_profile":{"name":"  \n  ", "avatar":999}})
	var safe_profile: Dictionary = sanitized.get("player_profile", {})
	_expect(String(safe_profile.get("name", "")) == "Jogador" and int(safe_profile.get("avatar", -1)) == SaveService.PLAYER_AVATAR_COUNT - 1, "O perfil inválido não foi normalizado com segurança")

func _test_single_level_and_excess(progression_manager: Node) -> void:
	progression_manager.reset_for_tests(145)
	var result: Dictionary = progression_manager.award_activity("quick_match", _context(true, 1), "test:single-level", false)
	_expect(Array(result.get("levels_gained", [])).size() == 1 and int(result.get("new_level", 0)) == 2, "Um ganho comum não detectou o level up único")
	_expect(int(result.get("xp_awarded", 0)) == 62, "Uma vitória rápida comum deve conceder apenas 62 XP")
	_expect(int(result.get("new_current_xp", -1)) == 57, "O XP excedente do level up único não foi preservado")

func _test_awards_and_anti_exploit(progression_manager: Node, cosmetic_manager: Node, save_service: Node) -> void:
	progression_manager.reset_for_tests()
	var loss: Dictionary = progression_manager.award_activity("quick_match", _context(false, 2), "test:loss", false)
	_expect(bool(loss.get("ok", false)) and int(loss.get("xp_awarded", 0)) == 10, "Uma derrota concluída deve respeitar o teto baixo de XP")
	var before_duplicate: int = progression_manager.total_xp()
	var duplicate: Dictionary = progression_manager.award_activity("quick_match", _context(false, 2), "test:loss", false)
	_expect(String(duplicate.get("reason", "")) == "duplicate_event" and progression_manager.total_xp() == before_duplicate, "O mesmo evento concedeu XP duas vezes")
	var incomplete: Dictionary = progression_manager.award_activity("quick_match", {"completed":false, "actions":0}, "test:abandon", false)
	_expect(String(incomplete.get("reason", "")) == "incomplete_activity", "Atividade abandonada recebeu XP")
	var coins_before: int = int(save_service.data.get("coins", 0))
	var champion_context := _context(true, 8)
	champion_context["stage"] = "final"
	champion_context["champion"] = true
	champion_context["table_clear"] = true
	var champion: Dictionary = progression_manager.award_activity("tournament_match", champion_context, "test:champion", false)
	_expect(Array(champion.get("levels_gained", [])).size() > 1, "Um grande prêmio não processou múltiplos level ups")
	_expect(int(progression_manager.state.get("current_xp", -1)) >= 0, "O XP excedente foi perdido ou ficou negativo")
	_expect(int(save_service.data.get("coins", 0)) > coins_before, "A recompensa de nível não reutilizou a carteira existente")
	_expect(cosmetic_manager.is_owned("pocket_stars"), "A recompensa cosmética não reutilizou o inventário existente")
	_expect(Array(progression_manager.state.get("claimed_rewards", [])).size() >= 2, "Recompensas intermediárias de múltiplos níveis não foram registradas")

func _test_loss_caps(progression_manager: Node) -> void:
	progression_manager.reset_for_tests()
	for activity_id: String in PlayerProgressionConfig.ACTIVITY_XP:
		var context := _context(false, 99)
		context["table_clear"] = true
		context["promoted"] = true
		context["league_champion"] = true
		context["champion"] = true
		context["stage"] = "final"
		var result: Dictionary = progression_manager.award_activity(activity_id, context, "test:loss-cap:%s" % activity_id, false)
		var definition: Dictionary = PlayerProgressionConfig.ACTIVITY_XP[activity_id]
		var cap: int = int(definition.get("loss_cap", PlayerProgressionConfig.DEFAULT_LOSS_XP_CAP))
		_expect(bool(result.get("ok", false)) and int(result.get("xp_awarded", 0)) <= cap, "%s ultrapassou o teto de XP na derrota" % activity_id)
		_expect(Array(result.get("bonuses", [])).is_empty(), "%s concedeu bônus de vitória ao perdedor" % activity_id)
	_expect(int(progression_manager.state.get("league_titles", 0)) == 0 and int(progression_manager.state.get("tournament_titles", 0)) == 0, "Uma derrota contabilizou título competitivo")

func _test_activity_coverage(progression_manager: Node) -> void:
	for activity_id in ["league_match", "tournament_match", "trick_shot", "ten_ball", "nine_ball", "mode_61", "precision", "arcade"]:
		var context := _context(true, 3)
		if activity_id == "tournament_match":
			context["stage"] = "quarterfinal"
		var result: Dictionary = progression_manager.award_activity(activity_id, context, "test:activity:%s" % activity_id, false)
		_expect(bool(result.get("ok", false)) and int(result.get("xp_awarded", 0)) > 0, "%s não possui caminho válido de XP" % activity_id)

func _test_history_bound(progression_manager: Node) -> void:
	for index in range(PlayerProgressionConfig.HISTORY_LIMIT + 5):
		progression_manager.award_activity("quick_match", _context(index % 2 == 0, 1), "test:history:%d" % index, false)
	_expect(Array(progression_manager.state.get("recent_xp", [])).size() == PlayerProgressionConfig.HISTORY_LIMIT, "O histórico de XP ultrapassou o limite de memória")

func _test_max_level(progression_manager: Node) -> void:
	var total_for_max := 0
	for level in range(1, PlayerProgressionConfig.MAX_LEVEL):
		total_for_max += PlayerProgressionConfig.xp_for_next_level(level)
	progression_manager.reset_for_tests(total_for_max)
	var result: Dictionary = progression_manager.award_activity("quick_match", _context(true, 8), "test:max", false)
	_expect(bool(result.get("ok", false)), "O nível máximo recusou o registro seguro de XP")
	_expect(progression_manager.level_value() == PlayerProgressionConfig.MAX_LEVEL, "O nível ultrapassou o máximo configurado")
	_expect(int(progression_manager.state.get("current_xp", -1)) == 0 and int(progression_manager.state.get("overflow_xp", 0)) > 0, "XP no nível máximo não foi contabilizado separadamente")

func _context(won: bool, pocketed: int) -> Dictionary:
	return {"completed":true, "actions":3, "won":won, "pocketed":pocketed, "table_clear":false}

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func _finish() -> void:
	if failures.is_empty():
		print("PLAYER PROGRESSION TESTS: PASS • curva, XP, níveis, excedente, recompensas, anti-exploit, migração e nível máximo")
		quit(0)
		return
	for failure: String in failures:
		push_error(failure)
	quit(1)
