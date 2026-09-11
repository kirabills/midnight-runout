extends SceneTree

const FAMILY_CATALOG := preload("res://challenge/challenge_family_catalog.gd")
const SECTOR_PLANNER := preload("res://challenge/challenge_sector_planner.gd")

var failures: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	_test_family_catalog_and_sector_plan()
	_test_determinism()
	_test_map_structure_and_reachability()
	_test_difficulty_curve()
	_test_score_and_stars()
	_test_breath_and_recovery()
	_test_complete_sector_and_reload()
	_test_save_bounds()
	_test_batch_sizes()
	_finish()

func _test_family_catalog_and_sector_plan() -> void:
	_expect(FAMILY_CATALOG.FAMILIES.size() == 6, "A primeira entrega precisa de seis famílias técnicas")
	_expect(FAMILY_CATALOG.GRAMMARS.size() == 30, "A biblioteca inicial precisa de 30 gramáticas curadas")
	for family_id: String in FAMILY_CATALOG.FAMILY_IDS:
		_expect(FAMILY_CATALOG.grammars_for(family_id).size() == 5, "A família %s precisa de cinco gramáticas" % family_id)
	var sector_plan: Dictionary = SECTOR_PLANNER.plan(12345, 1)
	_expect(not String(sector_plan.get("primary_family", "")).is_empty(), "O setor precisa declarar uma família principal")
	_expect(Array(sector_plan.get("support_families", [])).size() == 2, "O setor precisa de duas famílias de apoio")
	var planned_map: Dictionary = ChallengeMapGenerator.generate(12345, 1)
	for node_value: Variant in planned_map.get("nodes", []):
		if node_value is Dictionary and String(Dictionary(node_value).get("kind", "")) == "boss":
			var boss: Dictionary = Dictionary(node_value).get("challenge", {})
			_expect(not String(boss.get("support_family", "")).is_empty(), "O chefe precisa combinar a família principal com uma técnica de apoio")
			_expect(not Array(boss.get("modifiers", [])).is_empty() or not Dictionary(boss.get("target_zone", {})).is_empty() or int(boss.get("time_limit", 0)) > 0, "A técnica de apoio do chefe precisa alterar a prova")

func _test_determinism() -> void:
	var raw: Dictionary = ProceduralChallengeGenerator._build(778899, 5, 3, "challenge")
	var raw_validation: Dictionary = ChallengeValidator.validate(raw)
	_expect(raw_validation.has("errors"), "O validador deve explicar candidatos rejeitados antes da repetição")
	var first: Dictionary = ProceduralChallengeGenerator.generate(778899, 5, 3, "challenge")
	var second: Dictionary = ProceduralChallengeGenerator.generate(778899, 5, 3, "challenge")
	_expect(first == second, "A mesma seed deve gerar o mesmo desafio")
	var encoded := JSON.stringify(first)
	var decoded: Variant = JSON.parse_string(encoded)
	_expect(decoded is Dictionary and ChallengeValidator.validate(decoded).valid, "O desafio deve sobreviver ao ciclo JSON do save")
	var avoided: Dictionary = ProceduralChallengeGenerator.generate(778899, 5, 3, "challenge", [String(first.signature)])
	_expect(String(avoided.signature) != String(first.signature), "O histórico recente deve evitar repetição imediata (%s/%d -> %s/%d)" % [String(first.signature), int(first.get("generation_attempt", -1)), String(avoided.signature), int(avoided.get("generation_attempt", -1))])
	_expect(String(avoided.semantic_key) != String(first.semantic_key), "O histórico precisa evitar repetição semântica, não apenas a impressão exata")

func _test_map_structure_and_reachability() -> void:
	var target_sets: Dictionary = {}
	var obstacle_challenges := 0
	for sector in range(1, 101):
		var map_data: Dictionary = ChallengeMapGenerator.generate(44000 + sector, sector)
		var validation: Dictionary = ChallengeMapGenerator.validate(map_data)
		_expect(bool(validation.valid), "O mapa do setor %d deve ser válido: %s" % [sector, validation.errors])
		var nodes: Array = map_data.nodes
		_expect(nodes.size() == 16, "Um setor deve usar exatamente 16 nós no orçamento móvel")
		var reached: Dictionary = {}
		var opening_nodes := 0
		var recovery_nodes := 0
		for node_value: Variant in nodes:
			if node_value is Dictionary and int(Dictionary(node_value).layer) == 0:
				reached[String(Dictionary(node_value).id)] = true
				opening_nodes += 1
			if node_value is Dictionary and String(Dictionary(node_value).kind) == "recovery":
				recovery_nodes += 1
		_expect(opening_nodes == 3, "O setor precisa abrir com três escolhas de rota")
		_expect(recovery_nodes == 1, "O setor precisa oferecer um ponto de recuperação")
		for _pass_index in range(7):
			for edge_value: Variant in map_data.edges:
				if edge_value is Array and reached.has(String(edge_value[0])):
					reached[String(edge_value[1])] = true
		_expect(reached.size() == nodes.size(), "Todos os nós precisam ser alcançáveis no setor %d" % sector)
		for node_value: Variant in nodes:
			if not node_value is Dictionary:
				continue
			var challenge: Dictionary = Dictionary(node_value).get("challenge", {})
			if challenge.is_empty():
				continue
			var targets: Array = challenge.get("target_numbers", [])
			var obstacles: Array = Dictionary(challenge.get("layout", {})).get("obstacles", [])
			target_sets[JSON.stringify(targets)] = true
			obstacle_challenges += 1 if not obstacles.is_empty() else 0
			if String(challenge.get("type", "")) not in ["one_shot", "pocket_target", "cue_target"]:
				_expect(targets.size() >= 2 and obstacles.size() >= 1, "Desafios comuns precisam de múltiplos alvos e obstáculos estáticos")
			for obstacle_value: Variant in obstacles:
				_expect(obstacle_value is Dictionary and String(Dictionary(obstacle_value).get("type", "")) == "static_bumper", "Bloqueadores precisam ser objetos estáticos, não bolas")
			_expect(Array(Dictionary(challenge.get("layout", {})).get("balls", [])).size() == targets.size(), "A mesa não pode representar obstáculos como bolas numeradas")
			if String(challenge.get("route_id", "")) == "pressure":
				_expect(not Array(challenge.get("modifiers", [])).has("no_guide"), "A rota Pressão deve preservar a mira")
	_expect(target_sets.size() >= 20, "Os números dos alvos precisam variar entre desafios")
	_expect(obstacle_challenges >= 900, "A maioria das provas precisa usar obstáculos físicos")

func _test_difficulty_curve() -> void:
	var early: Dictionary = ChallengeDifficulty.for_node(1, 0, "challenge", 10)
	var middle: Dictionary = ChallengeDifficulty.for_node(8, 3, "challenge", 20)
	var late: Dictionary = ChallengeDifficulty.for_node(40, 6, "boss", 30)
	_expect(float(early.rating) < float(middle.rating) and float(middle.rating) < float(late.rating), "A dificuldade precisa crescer com profundidade e setor")
	_expect(float(late.rating) <= 5.0 and int(late.ball_count) <= 6 and int(late.modifier_count) <= 2, "A curva deve preservar limites jogáveis")
	for axis: String in ["execution", "planning", "pressure", "restrictions"]:
		_expect(int(late.get(axis, 0)) in range(1, 6), "O eixo %s deve ficar entre 1 e 5" % axis)
	for layer in range(7):
		var difficulty: Dictionary = ChallengeDifficulty.for_node(3, layer, "challenge", 999)
		_expect(int(difficulty.shot_limit) >= int(difficulty.ball_count), "A prova não pode exigir menos tacadas que sua base segura")

func _test_score_and_stars() -> void:
	var challenge: Dictionary = ProceduralChallengeGenerator.generate(9911, 3, 2, "challenge", [], {"family_id":"precision", "route_id":"control", "role":"prática", "sector_rule":"steady_line"})
	challenge["par_shots"] = 4
	challenge["perfect_shots"] = 3
	challenge["time_limit"] = 60
	var perfect: Dictionary = ChallengeScore.evaluate(challenge, {"success":true, "shots_taken":3, "elapsed":30.0, "scratch_count":0})
	var basic: Dictionary = ChallengeScore.evaluate(challenge, {"success":true, "shots_taken":6, "elapsed":55.0, "scratch_count":1})
	var failure: Dictionary = ChallengeScore.evaluate(challenge, {"success":false, "shots_taken":2})
	_expect(int(perfect.stars) == 3 and int(basic.stars) == 1 and int(failure.stars) == 0, "As três faixas de estrelas devem ser consistentes")
	_expect(int(perfect.score) > int(basic.score) and int(failure.score) == 0, "Pontuação deve premiar eficiência, não repetição")
	var zone_challenge: Dictionary = ProceduralChallengeGenerator.generate(8812, 2, 1, "challenge", [], {"family_id":"cue_control", "route_id":"control", "role":"prática", "sector_rule":"position_bonus"})
	var zone_perfect: Dictionary = ChallengeScore.evaluate(zone_challenge, {"success":true, "shots_taken":int(zone_challenge.perfect_shots), "zone_distance":0.0, "scratch_count":0})
	_expect(int(zone_perfect.stars) == 3 and String(zone_perfect.feedback).contains("Branca"), "Zona da Branca precisa de estrelas e feedback próprios")

func _test_breath_and_recovery() -> void:
	var manager: Node = root.get_node_or_null("ChallengeModeManager")
	_expect(manager != null, "ChallengeModeManager precisa estar ativo para testar fôlego")
	if manager == null:
		return
	manager.persistence_enabled = false
	manager.reset_for_tests()
	manager.start_run(556677, 1)
	var first_node: String = manager.available_node_ids()[0]
	manager.select_node(first_node)
	var first_failure: Dictionary = manager.complete_current({"success":false, "shots_taken":1})
	_expect(bool(manager.has_active_run()) and int(first_failure.get("breath", -1)) == 2, "A primeira falha deve consumir um fôlego sem encerrar a run")
	manager.complete_current({"success":true, "shots_taken":2, "scratch_count":0, "zone_distance":0.0, "time_remaining":60.0, "bank_used":true, "max_combo":3})
	for _layer in range(3):
		var next_ids: Array[String] = manager.available_node_ids()
		_expect(not next_ids.is_empty(), "A rota precisa continuar até o ponto de recuperação")
		if next_ids.is_empty():
			break
		manager.select_node(next_ids[0])
		manager.complete_current({"success":true, "shots_taken":2, "scratch_count":0, "zone_distance":0.0, "time_remaining":60.0, "bank_used":true, "max_combo":3})
	var recovery_ids: Array[String] = manager.available_node_ids()
	var recovery_id := ""
	for node_id: String in recovery_ids:
		for node_value: Variant in Dictionary(manager.current_run().get("map", {})).get("nodes", []):
			if node_value is Dictionary and String(Dictionary(node_value).get("id", "")) == node_id and String(Dictionary(node_value).get("kind", "")) == "recovery":
				recovery_id = node_id
	_expect(not recovery_id.is_empty(), "A rota de controle precisa alcançar o ponto de recuperação")
	if not recovery_id.is_empty():
		var recovery: Dictionary = manager.collect_recovery_node(recovery_id)
		_expect(int(recovery.get("restored", 0)) == 1 and int(manager.current_run().get("breath", 0)) == 3, "O ponto de recuperação deve restaurar um fôlego")
	manager.abandon_run()
	manager.start_run(667788, 1)
	manager.select_node(manager.available_node_ids()[0])
	for expected_breath in [2, 1, 0]:
		var failed: Dictionary = manager.complete_current({"success":false, "shots_taken":1})
		_expect(int(failed.get("breath", -1)) == expected_breath, "A falha deve atualizar o fôlego para %d" % expected_breath)
	_expect(not manager.has_active_run(), "A terceira falha deve encerrar a run")
	manager.persistence_enabled = true

func _test_save_bounds() -> void:
	var value: Dictionary = ChallengeSaveData.defaults()
	for index in range(80):
		value.meta.recent_signatures.append("signature-%d" % index)
		value.meta.records.append({"score":index})
	var normalized: Dictionary = ChallengeSaveData.normalize(value)
	_expect(normalized.meta.recent_signatures.size() == ChallengeSaveData.RECENT_SIGNATURE_LIMIT, "Histórico anti-repetição deve permanecer limitado")
	_expect(normalized.meta.records.size() == ChallengeSaveData.RECORD_LIMIT, "Recordes persistidos devem permanecer limitados")
	var legacy: Dictionary = value.duplicate(true)
	legacy["version"] = 1
	legacy["run"] = {"active":true, "map":{"version":1}}
	var migrated: Dictionary = ChallengeSaveData.normalize(legacy)
	_expect(Dictionary(migrated.get("run", {})).is_empty(), "Runs antigas de uma bola precisam ser regeradas na nova versão")
	var version_three: Dictionary = ChallengeSaveData.defaults()
	version_three["version"] = 3
	version_three["run"] = {"active":true, "seed":9090, "sector":2, "map":{"version":3}, "completed":["old"], "current_node":"old"}
	var upgraded: Dictionary = ChallengeSaveData.normalize(version_three)
	_expect(int(Dictionary(upgraded.run).get("breath", 0)) == ChallengeSaveData.MAX_BREATH and Array(Dictionary(upgraded.run).completed).is_empty(), "A migração deve iniciar o novo setor com fôlego seguro")

func _test_complete_sector_and_reload() -> void:
	var manager: Node = root.get_node_or_null("ChallengeModeManager")
	if manager == null:
		_expect(false, "ChallengeModeManager precisa estar ativo para completar um setor")
		return
	manager.persistence_enabled = false
	manager.reset_for_tests()
	manager.start_run(778811, 1)
	for _step in range(10):
		if int(manager.current_run().get("sector", 1)) > 1:
			break
		var node_ids: Array[String] = manager.available_node_ids()
		_expect(not node_ids.is_empty(), "A run completa precisa sempre oferecer o próximo nó")
		if node_ids.is_empty():
			break
		var node_id: String = node_ids[0]
		var selected_node: Dictionary = {}
		for node_value: Variant in Dictionary(manager.current_run().get("map", {})).get("nodes", []):
			if node_value is Dictionary and String(Dictionary(node_value).get("id", "")) == node_id:
				selected_node = Dictionary(node_value)
				break
		if String(selected_node.get("kind", "")) == "recovery":
			manager.collect_recovery_node(node_id)
		else:
			manager.select_node(node_id)
			manager.complete_current({"success":true, "shots_taken":1, "elapsed":8.0, "scratch_count":0, "zone_distance":0.0, "time_remaining":60.0, "bank_used":true, "max_combo":6})
	_expect(int(manager.current_run().get("sector", 1)) == 2 and manager.has_active_run(), "Vencer o chefe precisa avançar uma run ativa ao setor seguinte")
	var encoded_state := JSON.stringify(manager.state)
	var decoded_state: Variant = JSON.parse_string(encoded_state)
	var reloaded: Dictionary = ChallengeSaveData.normalize(decoded_state if decoded_state is Dictionary else {})
	_expect(bool(Dictionary(reloaded.get("run", {})).get("active", false)) and int(Dictionary(reloaded.run).get("sector", 0)) == 2, "O save recarregado precisa preservar a run no setor seguinte")
	_expect(bool(ChallengeMapGenerator.validate(Dictionary(reloaded.run).get("map", {})).get("valid", false)), "O mapa recarregado precisa continuar válido")
	manager.persistence_enabled = true

func _test_batch_sizes() -> void:
	var manager: Node = root.get_node_or_null("ChallengeModeManager")
	_expect(manager != null, "ChallengeModeManager precisa estar ativo")
	if manager == null:
		return
	for amount in [100, 500, 1000]:
		var report: Dictionary = manager.debug_generate_batch(amount, 24680 + amount)
		_expect(int(report.requested) == amount, "O lote deve gerar exatamente %d desafios" % amount)
		_expect(int(report.invalid) == 0, "O lote de %d contém desafios inválidos" % amount)
		_expect(int(report.fallbacks) == 0, "O lote de %d caiu no desafio fallback %d vezes" % [amount, int(report.fallbacks)])
		_expect(int(report.unique_signatures) >= mini(20, amount), "O lote de %d apresenta pouca variedade" % amount)
		_expect(int(report.get("unique_semantic_keys", 0)) >= mini(20, amount), "O lote de %d apresenta pouca variedade semântica" % amount)
		var expected_families: int = mini(6, ceili(float(amount) / 32.0))
		_expect(Dictionary(report.get("families", {})).size() >= expected_families, "O lote de %d precisa percorrer %d famílias" % [amount, expected_families])
		_expect(float(report.get("average_ms", 99.0)) < 4.0, "A geração média de %d provas ultrapassou o orçamento: %.3f ms" % [amount, float(report.get("average_ms", 0.0))])

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func _finish() -> void:
	if failures.is_empty():
		print("CHALLENGE MODE TESTS: PASS • determinismo, 100 mapas, run completa, reload, curva e lotes 100/500/1000")
		quit(0)
		return
	for failure: String in failures:
		push_error(failure)
	quit(1)
