extends SceneTree

var failures: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	_test_determinism()
	_test_map_structure_and_reachability()
	_test_difficulty_curve()
	_test_score_and_stars()
	_test_save_bounds()
	_test_batch_sizes()
	_finish()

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

func _test_map_structure_and_reachability() -> void:
	var target_sets: Dictionary = {}
	var obstacle_challenges := 0
	for sector in range(1, 101):
		var map_data: Dictionary = ChallengeMapGenerator.generate(44000 + sector, sector)
		var validation: Dictionary = ChallengeMapGenerator.validate(map_data)
		_expect(bool(validation.valid), "O mapa do setor %d deve ser válido: %s" % [sector, validation.errors])
		var nodes: Array = map_data.nodes
		_expect(nodes.size() <= 16, "Um setor não pode manter Nodes ilimitados em memória")
		var reached: Dictionary = {}
		for node_value: Variant in nodes:
			if node_value is Dictionary and int(Dictionary(node_value).layer) == 0:
				reached[String(Dictionary(node_value).id)] = true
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
			var blockers: Array = challenge.get("blocker_numbers", [])
			target_sets[JSON.stringify(targets)] = true
			obstacle_challenges += 1 if not blockers.is_empty() else 0
			if String(challenge.get("type", "")) not in ["one_shot", "pocket_target", "cue_target"]:
				_expect(targets.size() >= 2 and blockers.size() >= 1, "Desafios comuns precisam de múltiplos alvos e obstáculos")
	_expect(target_sets.size() >= 20, "Os números dos alvos precisam variar entre desafios")
	_expect(obstacle_challenges >= 900, "A maioria das provas precisa usar obstáculos físicos")

func _test_difficulty_curve() -> void:
	var early: Dictionary = ChallengeDifficulty.for_node(1, 0, "challenge", 10)
	var middle: Dictionary = ChallengeDifficulty.for_node(8, 3, "challenge", 20)
	var late: Dictionary = ChallengeDifficulty.for_node(40, 6, "boss", 30)
	_expect(float(early.rating) < float(middle.rating) and float(middle.rating) < float(late.rating), "A dificuldade precisa crescer com profundidade e setor")
	_expect(int(late.ball_count) <= 8 and int(late.modifier_count) <= 2, "A curva deve preservar limites jogáveis")
	for layer in range(7):
		var difficulty: Dictionary = ChallengeDifficulty.for_node(3, layer, "challenge", 999)
		_expect(int(difficulty.shot_limit) >= int(difficulty.ball_count), "A prova não pode exigir menos tacadas que sua base segura")

func _test_score_and_stars() -> void:
	var challenge: Dictionary = ProceduralChallengeGenerator.generate(9911, 3, 2, "challenge")
	challenge["par_shots"] = 4
	challenge["perfect_shots"] = 3
	challenge["time_limit"] = 60
	var perfect: Dictionary = ChallengeScore.evaluate(challenge, {"success":true, "shots_taken":3, "elapsed":30.0, "scratch_count":0})
	var basic: Dictionary = ChallengeScore.evaluate(challenge, {"success":true, "shots_taken":6, "elapsed":55.0, "scratch_count":1})
	var failure: Dictionary = ChallengeScore.evaluate(challenge, {"success":false, "shots_taken":2})
	_expect(int(perfect.stars) == 3 and int(basic.stars) == 1 and int(failure.stars) == 0, "As três faixas de estrelas devem ser consistentes")
	_expect(int(perfect.score) > int(basic.score) and int(failure.score) == 0, "Pontuação deve premiar eficiência, não repetição")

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

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func _finish() -> void:
	if failures.is_empty():
		print("CHALLENGE MODE TESTS: PASS • determinismo, 100 mapas, curva, save e lotes 100/500/1000")
		quit(0)
		return
	for failure: String in failures:
		push_error(failure)
	quit(1)
