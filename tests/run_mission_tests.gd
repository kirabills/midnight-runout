extends SceneTree

const Catalog := preload("res://data/mission_catalog.gd")
const Tracker := preload("res://gameplay/mission_match_tracker.gd")
const COSMETIC_DATA := preload("res://data/cosmetic_data.gd")

var failures: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var missions: Node = root.get_node("MissionManager")
	var progression: Node = root.get_node("ProgressionManager")
	var save: Node = root.get_node("SaveService")
	var cosmetics: Node = root.get_node("CosmeticManager")
	var original_save: Dictionary = save.data.duplicate(true)
	var original_progression: Dictionary = progression.state.duplicate(true)
	var original_cosmetics: Dictionary = cosmetics.state.duplicate(true)
	var original_persistence: bool = missions.persistence_enabled
	missions.persistence_enabled = false
	save.data = save.defaults()
	progression.reset_for_tests()
	missions.state = {}
	missions.clock_override = 1788739199
	missions.refresh()
	_test_content(missions)
	_test_generator()
	_test_legacy_bucket_migration(missions)
	_test_eligibility_and_fallback(missions)
	_test_rotation_and_history(missions)
	_reset_state(missions, 1788739199)
	_test_criteria_and_sets(missions)
	_test_rewards(missions, progression, save, cosmetics)
	_test_resets(missions)
	_test_tracker()
	missions.persistence_enabled = true
	_test_persistence(missions, save)
	save.data = original_save
	progression.state = original_progression
	cosmetics.state = original_cosmetics
	missions.state = Dictionary(original_save.get("missions", {})).duplicate(true)
	missions.persistence_enabled = original_persistence
	missions.clock_override = -1
	missions.eligibility_activity_override = null
	print("MISSION_SYSTEM_TESTS: %d failures" % failures.size())
	quit(0 if failures.is_empty() else 1)

func _test_content(missions: Node) -> void:
	var counts: Dictionary = missions.library_counts()
	check(int(counts.daily) >= 50, "A biblioteca diária precisa conter pelo menos 50 missões")
	check(int(counts.weekly) >= 40, "A biblioteca semanal precisa conter pelo menos 40 missões")
	check(int(counts.monthly) >= 30, "A biblioteca mensal precisa conter pelo menos 30 missões")
	check(int(counts.achievements) >= 100, "A biblioteca precisa conter pelo menos 100 conquistas")
	print("MISSION_LIBRARY: %d daily, %d weekly, %d monthly, %d achievements" % [int(counts.daily), int(counts.weekly), int(counts.monthly), int(counts.achievements)])
	var ids: Dictionary = {}
	var semantics: Dictionary = {}
	var titles: Dictionary = {}
	var families: Dictionary = {}
	var represented_tags: Dictionary = {}
	var secret_count := 0
	var forbidden := ["faça uma atividade", "jogue partidas", "complete tarefas", "ganhe partidas", "faça pontos", "encaçape bolas", "complete o desafio"]
	for definition: Dictionary in missions.catalog:
		check(not ids.has(definition.id), "ID duplicado: %s" % definition.id)
		ids[definition.id] = true
		check(not semantics.has(definition.semantic), "Objetivo semântico duplicado: %s" % definition.semantic)
		semantics[definition.semantic] = true
		check(not titles.has(String(definition.title).to_lower()), "Título duplicado: %s" % definition.title)
		titles[String(definition.title).to_lower()] = true
		check(String(definition.title).length() >= 4 and String(definition.description).length() >= 24, "Texto insuficiente: %s" % definition.id)
		check(int(definition.target) > 0, "Meta inválida: %s" % definition.id)
		check(not Dictionary(definition.reward).is_empty(), "Recompensa ausente: %s" % definition.id)
		check(["sum", "count", "best", "streak", "set"].has(String(definition.kind)), "Regra de progresso inválida: %s" % definition.id)
		check(["easy", "medium", "hard", "master"].has(String(definition.difficulty)), "Dificuldade inválida: %s" % definition.id)
		check(not Array(definition.tags).is_empty(), "Categoria comportamental ausente: %s" % definition.id)
		for tag: Variant in Array(definition.tags):
			represented_tags[String(tag)] = true
		_validate_reward(definition)
		_validate_requirements(definition)
		var family := String(definition.get("family", ""))
		if not family.is_empty():
			families[family] = int(families.get(family, 0)) + 1
		for phrase: String in forbidden:
			check(String(definition.description).to_lower().find(phrase) < 0, "Texto genérico proibido: %s" % definition.id)
		if bool(definition.get("secret", false)):
			secret_count += 1
	check(secret_count >= 8, "Conquistas secretas insuficientes")
	var required_tags := ["precisao", "controle", "posicionamento", "sequencia", "consistencia", "tabela", "efeito", "potencia", "quebra", "finalizacao", "defesa", "risco", "estrategia", "recuperacao", "vitoria"]
	for tag: String in required_tags:
		check(represented_tags.has(tag), "Família comportamental ausente: %s" % tag)
	check(families.values().filter(func(count: Variant) -> bool: return int(count) >= 2).size() >= 7, "Poucas famílias de conquistas com marcos progressivos")

func _test_generator() -> void:
	check(Catalog.generated_combination_count() >= 2000, "O espaço combinatório precisa oferecer milhares de combinações")
	check(Catalog.generated_valid_combination_count() >= 2000, "O gerador precisa preservar milhares de combinações válidas")
	print("MISSION_GENERATOR: %d valid combinations (%d total)" % [Catalog.generated_valid_combination_count(), Catalog.generated_combination_count()])
	for category: String in ["daily", "weekly", "monthly"]:
		var candidates: Array[Dictionary] = Catalog.generated_candidates(category, "audit-period", 64)
		check(candidates.size() >= 48, "Poucas combinações válidas para %s" % category)
		var semantics: Dictionary = {}
		for definition: Dictionary in candidates:
			check(not semantics.has(definition.semantic), "Gerador repetiu semanticamente em %s" % category)
			semantics[definition.semantic] = true
			check(not String(definition.description).contains("  "), "Descrição gerada malformada")

func _test_legacy_bucket_migration(missions: Node) -> void:
	var current_periods: Dictionary = {}
	for category: String in ["daily", "weekly", "monthly", "achievements"]:
		current_periods[category] = String(missions.state[category].period)
	missions.state = {
		"version":1,
		"last_time":missions.now(),
		"daily":{"period":current_periods.daily},
		"weekly":{"period":current_periods.weekly},
		"monthly":{"period":current_periods.monthly},
		"achievements":{"period":current_periods.achievements},
	}
	missions.refresh()
	for category: String in ["daily", "weekly", "monthly"]:
		check(missions.entries(category).size() == int({"daily":4, "weekly":4, "monthly":3}[category]), "Migração não recompôs a rotação %s" % category)
	check(missions.state.achievements.has("progress") and missions.state.achievements.has("claimed"), "Migração não normalizou conquistas")

func _test_eligibility_and_fallback(missions: Node) -> void:
	var expected := {"daily":4, "weekly":4, "monthly":3}
	missions.eligibility_activity_override = ["quick_match"]
	_reset_state(missions, 1788739199)
	for category: String in expected:
		var selected: Array[Dictionary] = missions.entries(category)
		check(selected.size() == int(expected[category]), "Perfil restrito ficou sem rotação completa: %s" % category)
		check(selected.all(func(definition: Dictionary) -> bool: return missions.is_definition_eligible(definition)), "Perfil restrito recebeu missão de modo indisponível: %s" % category)
		check(selected.any(func(definition: Dictionary) -> bool: return bool(definition.get("generated", false))), "Fallback removeu conteúdo gerado: %s" % category)

	missions.eligibility_activity_override = []
	_reset_state(missions, 1788825599)
	for category: String in expected:
		var selected: Array[Dictionary] = missions.entries(category)
		check(selected.size() == int(expected[category]), "Fallback universal incompleto: %s" % category)
		check(selected.all(func(definition: Dictionary) -> bool:
			var requirements: Dictionary = definition.get("requirements", {})
			return not requirements.has("activity_in") and not requirements.has("game_mode_in") and not requirements.has("collect")
		), "Fallback universal incluiu objetivo dependente de modo: %s" % category)

	var preserved_daily: Array[Dictionary] = missions.entries("daily").duplicate(true)
	missions.state.daily.progress[String(preserved_daily[0].id)] = 2
	missions.eligibility_activity_override = ["quick_match"]
	missions.refresh()
	check(missions.entries("daily") == preserved_daily, "Migração trocou uma rotação ativa do save")
	check(int(missions.state.daily.progress.get(String(preserved_daily[0].id), 0)) == 2, "Migração apagou progresso da rotação ativa")

	missions.eligibility_activity_override = ["quick_match"]
	_reset_state(missions, 1788739199)
	for cycle: int in range(30):
		missions.clock_override += 86400
		missions.refresh()
		for category: String in expected:
			check(missions.entries(category).all(func(definition: Dictionary) -> bool: return missions.is_definition_eligible(definition)), "Ciclo %d gerou objetivo impossível em %s" % [cycle, category])

	var before_invalid_event: Dictionary = missions.state.duplicate(true)
	check(missions.record_activity("unknown_mode", {"event_id":"invalid:mode", "completed":true}).is_empty(), "Atividade desconhecida foi aceita")
	check(missions.record_activity("quick_match", {"event_id":"invalid:incomplete", "completed":false}).is_empty(), "Atividade incompleta foi aceita")
	check(missions.record_activity("quick_match", {"completed":true}).is_empty(), "Evento sem ID único foi aceito")
	check(missions.state == before_invalid_event, "Evento inválido alterou o estado de missões")
	missions.eligibility_activity_override = null
	_reset_state(missions, 1788739199)

func _test_rotation_and_history(missions: Node) -> void:
	var expected := {"daily":4, "weekly":4, "monthly":3}
	for category: String in expected:
		var selected: Array[Dictionary] = missions.entries(category)
		check(selected.size() == int(expected[category]), "Quantidade ativa incorreta: %s" % category)
		check(selected.any(func(value: Dictionary) -> bool: return bool(value.get("generated", false))), "Rotação sem conteúdo combinatório: %s" % category)
		var primary_tags: Dictionary = {}
		var difficulty_counts: Dictionary = {}
		var reward_counts: Dictionary = {}
		for definition: Dictionary in selected:
			var primary := String(Array(definition.tags).front())
			check(not primary_tags.has(primary), "Rotação concentrou o comportamento %s" % primary)
			primary_tags[primary] = true
			var difficulty := String(definition.difficulty)
			difficulty_counts[difficulty] = int(difficulty_counts.get(difficulty, 0)) + 1
			var reward_type := String(Dictionary(definition.reward).type)
			reward_counts[reward_type] = int(reward_counts.get(reward_type, 0)) + 1
		check(difficulty_counts.values().max() <= 2, "Rotação concentrou uma dificuldade: %s" % category)
		check(reward_counts.values().max() <= 2, "Rotação concentrou uma recompensa: %s" % category)
	var old_daily: Array[Dictionary] = missions.entries("daily").duplicate(true)
	missions.clock_override += 86400
	missions.refresh()
	var new_daily: Array[Dictionary] = missions.entries("daily")
	for old_definition: Dictionary in old_daily:
		check(not new_daily.any(func(value: Dictionary) -> bool: return value.id == old_definition.id or value.semantic == old_definition.semantic), "Rotação diária repetiu objetivo recente")
	check(Array(missions.state.history.daily).size() == 1, "Histórico diário não foi arquivado")
	check(not Array(missions.state.history.daily[0].difficulties).is_empty(), "Histórico não registrou dificuldades")

func _test_criteria_and_sets(missions: Node) -> void:
	var context := {
		"event_id":"criteria:1", "completed":true, "won":true, "pocketed":6,
		"legal_shots":8, "scoring_shots":4, "fouls":0, "scratches":0,
		"bank_pots":1, "kick_pots":1, "spin_pots":2, "power_pots":1,
		"soft_pots":1, "center_control_shots":2, "multi_ball_shots":1,
		"max_balls_shot":2, "max_run":4, "break_pots":1, "rail_contacts":14,
		"player_balls":6, "opponent_balls":4, "max_deficit":2, "comeback_win":true,
		"duration_seconds":240.0, "shots":8, "dry_shots":2,
	}
	var progress_changes: Array = missions.call("record_activity", "quick_match", context)
	check(not progress_changes.is_empty(), "Resultado não informou missões que avançaram")
	check(progress_changes.all(func(change: Variant) -> bool:
		return change is Dictionary and int(Dictionary(change).get("after", 0)) > int(Dictionary(change).get("before", 0))
	), "Resumo de progresso contém objetivo sem avanço")
	check(missions.progress(find_definition(missions, "achievements_first_conversion")) == 1, "Soma de conversões falhou")
	check(missions.progress(find_definition(missions, "achievements_first_clean_frame")) == 1, "Critério composto sem falta falhou")
	check(missions.progress(find_definition(missions, "achievements_first_comeback")) == 1, "Critério booleano de virada falhou")
	check(missions.progress(find_definition(missions, "achievements_first_double")) == 2, "Melhor marca de tacada falhou")
	var before: Dictionary = missions.state.duplicate(true)
	var duplicate_changes: Array = missions.call("record_activity", "quick_match", context)
	check(missions.state == before, "Evento duplicado avançou objetivos")
	check(duplicate_changes.is_empty(), "Evento duplicado produziu resumo de progresso")
	for activity: String in ["story_match", "league_match", "tournament_match", "nine_ball", "ten_ball", "odd_even", "mode_61", "time_attack", "precision", "trick_shot", "arcade"]:
		context.event_id = "set:" + activity
		missions.record_activity(activity, context)
	check(missions.progress(find_definition(missions, "achievements_all_modes")) == 12, "Coleção de modos falhou")
	check(missions.progress(find_definition(missions, "achievements_all_mode_wins")) == 8, "Coleção de vitórias por regra falhou")

func _test_rewards(missions: Node, progression: Node, save: Node, cosmetics: Node) -> void:
	var coin_definition := find_reward_definition(missions, "coins")
	var xp_definition := find_reward_definition(missions, "xp")
	var title_definition := find_reward_definition(missions, "title")
	var cosmetic_definition := find_reward_definition(missions, "cosmetic")
	for definition: Dictionary in [coin_definition, xp_definition, title_definition, cosmetic_definition]:
		missions.state[definition.category].progress[definition.id] = int(definition.target)
	var coins_before := int(save.data.coins)
	var coin_amount := int(coin_definition.reward.amount)
	check(missions.claim(coin_definition.id, missions.state[coin_definition.category].period).ok, "Resgate de moedas falhou")
	check(int(save.data.coins) == coins_before + coin_amount, "Crédito de moedas incorreto")
	var xp_before: int = progression.total_xp()
	check(missions.claim(xp_definition.id, missions.state[xp_definition.category].period).ok, "Resgate de XP falhou")
	check(progression.total_xp() > xp_before, "XP não foi creditado")
	check(missions.claim(title_definition.id, "lifetime").ok, "Resgate de título falhou")
	check(Array(progression.state.unlocked_titles).has(title_definition.reward.value), "Título não foi desbloqueado")
	check(missions.claim(cosmetic_definition.id, "lifetime").ok, "Resgate de cosmético falhou")
	check(Array(cosmetics.state.owned).has(cosmetic_definition.reward.item_id), "Cosmético não foi desbloqueado")
	check(not missions.claim(title_definition.id, "lifetime").ok, "Resgate duplo foi aceito")
	var failure_definition := find_reward_definition(missions, "badge")
	missions.state.achievements.progress[failure_definition.id] = int(failure_definition.target)
	var state_before: Dictionary = missions.state.duplicate(true)
	var progression_before: Dictionary = progression.state.duplicate(true)
	var cosmetics_before: Dictionary = cosmetics.state.duplicate(true)
	var profiles: Node = root.get_node("PlayerProfileManager")
	var old_path: String = profiles.local_save.temporary_path
	profiles.local_save.temporary_path = "user://missing-mission-directory/profile.tmp"
	missions.persistence_enabled = true
	check(not missions.claim(failure_definition.id, "lifetime").ok, "Falha de gravação reportou sucesso")
	check(missions.state == state_before and progression.state == progression_before and cosmetics.state == cosmetics_before, "Falha de gravação não desfez o resgate")
	profiles.local_save.temporary_path = old_path
	missions.persistence_enabled = false

func _test_resets(missions: Node) -> void:
	var weekly_period := String(missions.state.weekly.period)
	var achievements_before: Dictionary = missions.state.achievements.duplicate(true)
	missions.clock_override = 1788739200
	missions.refresh()
	check(String(missions.state.weekly.period) != weekly_period, "Reset semanal de segunda-feira falhou")
	check(missions.state.daily.progress.is_empty(), "Reset diário não limpou progresso")
	check(missions.state.achievements.progress == achievements_before.progress, "Reset apagou conquistas")
	var current_week := String(missions.state.weekly.period)
	missions.clock_override -= 86400 * 3
	missions.refresh()
	check(String(missions.state.weekly.period) == current_week, "Relógio regressivo reabriu período")
	missions.clock_override = int(Time.get_unix_time_from_datetime_string("2026-10-01T00:00:00"))
	missions.refresh()
	check(String(missions.state.monthly.period) == "2026-10", "Reset mensal falhou")

func _test_tracker() -> void:
	var tracker := Tracker.new()
	tracker.begin_shot(0.9, Vector2(0.6, 0.0))
	tracker.record_pocket(false, 4)
	tracker.record_pocket(false, 5)
	tracker.record_cue_cushion_before_contact()
	tracker.record_numbered_cushion_contact()
	tracker.record_numbered_cushion_contact()
	tracker.record_pocket(true, 2)
	tracker.record_pocket(true, 3)
	tracker.record_local_shot({"legal":true}, [2, 3], {2:true}, false, true, Vector2(500, 250), Vector2(1000, 500))
	var snapshot: Dictionary = tracker.snapshot(true, 90.0)
	check(int(snapshot.bank_pots) == 1 and int(snapshot.kick_pots) == 2, "Telemetria de tabelas falhou")
	check(int(snapshot.rail_contacts) == 2, "Contatos individuais com as tabelas não foram preservados")
	check(int(snapshot.spin_pots) == 2 and int(snapshot.power_pots) == 2, "Telemetria de efeito/potência falhou")
	check(int(snapshot.multi_ball_shots) == 1 and int(snapshot.break_pots) == 2, "Telemetria de múltiplas/saída falhou")
	check(bool(snapshot.comeback_win), "Telemetria de recuperação falhou")

func _test_persistence(missions: Node, save: Node) -> void:
	save.data.missions = missions.state
	check(save.save_now(), "Gravação de missões falhou")
	var restored: Dictionary = save._load_or_default()
	check(restored.missions == JSON.parse_string(JSON.stringify(missions.state)), "Persistência não preservou o estado")

func _reset_state(missions: Node, timestamp: int) -> void:
	missions.state = {}
	missions.clock_override = timestamp
	missions.refresh()

func find_definition(missions: Node, id: String) -> Dictionary:
	for definition: Dictionary in missions.catalog:
		if String(definition.id) == id:
			return definition
	check(false, "Definição ausente: " + id)
	return {}

func find_reward_definition(missions: Node, reward_type: String) -> Dictionary:
	for definition: Dictionary in missions.entries("achievements"):
		if String(Dictionary(definition.reward).type) == reward_type and not missions.is_claimed(definition):
			return definition
	for category: String in ["daily", "weekly", "monthly"]:
		for definition: Dictionary in missions.entries(category):
			if String(Dictionary(definition.reward).type) == reward_type and not missions.is_claimed(definition):
				return definition
	check(false, "Recompensa ausente: " + reward_type)
	return {}

func _validate_reward(definition: Dictionary) -> void:
	var reward: Dictionary = definition.reward
	var reward_type := String(reward.get("type", ""))
	check(["coins", "xp", "bundle", "title", "badge", "cosmetic"].has(reward_type), "Tipo de recompensa inválido: %s" % definition.id)
	if reward_type in ["coins", "xp"]:
		check(int(reward.get("amount", 0)) > 0, "Valor de recompensa inválido: %s" % definition.id)
	elif reward_type == "bundle":
		check(int(reward.get("coins", 0)) > 0 and int(reward.get("xp", 0)) > 0, "Pacote de recompensa inválido: %s" % definition.id)
	elif reward_type in ["title", "badge"]:
		check(not String(reward.get("value", "")).is_empty(), "Desbloqueio textual inválido: %s" % definition.id)
	elif reward_type == "cosmetic":
		check(not COSMETIC_DATA.item(String(reward.get("item_id", ""))).is_empty(), "Cosmético inexistente: %s" % definition.id)

func _validate_requirements(definition: Dictionary) -> void:
	var requirements: Dictionary = definition.requirements
	var minimums: Dictionary = requirements.get("min", {})
	var maximums: Dictionary = requirements.get("max", {})
	for metric: String in minimums:
		if maximums.has(metric):
			check(float(minimums[metric]) <= float(maximums[metric]), "Requisitos contraditórios: %s" % definition.id)
	if String(definition.kind) == "set":
		check(Array(requirements.get("collect", [])).size() == int(definition.target), "Coleção com meta impossível: %s" % definition.id)

func check(value: bool, message: String) -> void:
	if not value:
		failures.append(message)
		push_error(message)
