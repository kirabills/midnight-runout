class_name ProceduralChallengeGenerator
extends RefCounted

const MAX_GENERATION_ATTEMPTS := 20

static func generate(seed_value: int, sector: int, layer: int, kind: String, recent_signatures: Array = []) -> Dictionary:
	for attempt in range(MAX_GENERATION_ATTEMPTS):
		var candidate_seed: int = seed_value + attempt * 7919
		var candidate: Dictionary = _build(candidate_seed, sector, layer, kind)
		var signature: String = String(candidate.get("signature", ""))
		var validation: Dictionary = ChallengeValidator.validate(candidate)
		if bool(validation.get("valid", false)) and not recent_signatures.has(signature):
			candidate["generation_attempt"] = attempt
			return candidate
	var fallback: Dictionary = _safe_fallback(seed_value, sector, layer, kind)
	fallback["generation_attempt"] = MAX_GENERATION_ATTEMPTS
	return fallback

static func daily_seed(date_key: String) -> int:
	return absi(hash("midnight-runout:daily:%s" % date_key))

static func _build(seed_value: int, sector: int, layer: int, kind: String) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(hash("challenge-generator:%d" % seed_value))
	var difficulty: Dictionary = ChallengeDifficulty.for_node(sector, layer, kind, seed_value)
	var challenge_type: String = _pick_type(rng, kind, int(difficulty.ball_count), layer)
	var templates: Array[Dictionary] = []
	var desired_tag: String = {"trick_shot":"bank", "puzzle":"sequence", "spin_master":"spin", "precision":"precision", "power_control":"direct", "pocket_target":"direct"}.get(challenge_type, "")
	for entry: Dictionary in ChallengeContent.TEMPLATES:
		if desired_tag.is_empty() or Array(entry.tags).has(desired_tag):
			templates.append(entry)
	var template: Dictionary = templates[rng.randi_range(0, templates.size() - 1)]
	var ball_count: int = int(difficulty.ball_count)
	if challenge_type in ["one_shot", "pocket_target"]:
		ball_count = 1
		difficulty["blocker_count"] = 0
		difficulty["shot_limit"] = 1 if challenge_type == "one_shot" else 3
		difficulty["par_shots"] = 1
		difficulty["perfect_shots"] = 1
	elif challenge_type == "cue_target":
		ball_count = 0
		difficulty["blocker_count"] = 1
		difficulty["shot_limit"] = 2
		difficulty["par_shots"] = 2
		difficulty["perfect_shots"] = 1
	elif challenge_type == "time" and int(difficulty.time_limit) <= 0:
		difficulty["time_limit"] = 58 + ball_count * 7
	var balls: Array[Dictionary] = []
	var target_numbers: Array[int] = _pick_target_numbers(rng, ball_count)
	if challenge_type == "cue_target":
		target_numbers.append(0)
	var slots: Array = template.get("slots", [])
	for index in range(ball_count):
		var slot: Array = slots[index % slots.size()]
		var jitter := Vector2(rng.randf_range(-7.0, 7.0), rng.randf_range(-7.0, 7.0))
		balls.append({"number":target_numbers[index], "target":true, "position":[float(slot[0]) + jitter.x, float(slot[1]) + jitter.y]})
	var blocker_numbers: Array[int] = []
	var blocker_count: int = int(difficulty.get("blocker_count", 1))
	_add_blockers(rng, balls, Array(template.cue), blocker_count, target_numbers, blocker_numbers)
	var modifiers: Array[String] = _pick_modifiers(rng, int(difficulty.modifier_count), challenge_type, template)
	if challenge_type == "spin_master" and not modifiers.has("spin_required"):
		modifiers.append("spin_required")
	if challenge_type == "trick_shot" and not modifiers.has("bank_required"):
		modifiers.append("bank_required")
	if challenge_type == "puzzle" and not modifiers.has("order_required"):
		modifiers.append("order_required")
	if challenge_type in ["precision", "puzzle", "cue_target"] and blocker_count > 0:
		modifiers.append("no_blocker_contact")
	if challenge_type == "combo":
		modifiers.append("pot_each_shot")
	if challenge_type == "power_control":
		modifiers.erase("bank_required")
		modifiers.append("no_cue_rail")
	if modifiers.has("no_blocker_contact"):
		modifiers.erase("protected_blockers")
	if blocker_count == 0:
		modifiers.erase("protected_blockers")
	if challenge_type == "puzzle":
		modifiers.assign(["order_required", "no_blocker_contact"])
	while modifiers.size() > 2:
		modifiers.pop_front()
	var required_pocket := 4 if challenge_type == "cue_target" else -1
	if challenge_type == "pocket_target":
		var first_position: Array = balls[0].position
		required_pocket = 2 if float(first_position[1]) < 250.0 else 5
	var objective: String = _objective_text(challenge_type, ball_count, blocker_count)
	if required_pocket >= 0:
		objective = "Encaçape %s na caçapa %s destacada." % ["a branca, sem tocar nos bloqueadores," if challenge_type == "cue_target" else "a bola %d" % target_numbers[0], ChallengeContent.pocket_name(required_pocket)]
	var risk_multiplier: float = 1.0
	for modifier_id: String in modifiers:
		var modifier: Dictionary = ChallengeContent.modifier_data(modifier_id)
		risk_multiplier += float(modifier.get("risk", 0.0))
	if challenge_type == "risk":
		risk_multiplier += 0.25
	var base_reward: int = roundi((18.0 + sector * 4.0 + layer * 2.0) * risk_multiplier)
	var xp_reward: int = roundi((8.0 + sector * 1.5 + layer) * risk_multiplier)
	if kind == "elite":
		base_reward = roundi(base_reward * 1.5)
		xp_reward = roundi(xp_reward * 1.35)
	elif kind == "boss":
		base_reward = roundi(base_reward * 2.1)
		xp_reward = roundi(xp_reward * 1.8)
	var type_data: Dictionary = ChallengeContent.type_data(challenge_type)
	var signature := "%s:%s:%d:%d:%s" % [challenge_type, String(template.id), ball_count, blocker_count, ",".join(modifiers)]
	return {
		"seed":seed_value,
		"sector":sector,
		"layer":layer,
		"kind":kind,
		"type":challenge_type,
		"name":String(type_data.name),
		"icon":String(type_data.icon),
		"objective":objective,
		"category":ChallengeContent.category(challenge_type),
		"hint":ChallengeContent.hint(challenge_type),
		"required_pocket":required_pocket,
		"rules_version":3,
		"template":String(template.id),
		"difficulty":difficulty,
		"rating":float(difficulty.rating),
		"shot_limit":int(difficulty.shot_limit),
		"time_limit":int(difficulty.time_limit),
		"par_shots":int(difficulty.par_shots),
		"perfect_shots":int(difficulty.perfect_shots),
		"modifiers":modifiers,
		"risk_multiplier":snappedf(risk_multiplier, 0.01),
		"reward":{"coins":base_reward, "xp":xp_reward},
		"layout":{"cue":Array(template.cue).duplicate(), "balls":balls},
		"target_numbers":target_numbers,
		"blocker_numbers":blocker_numbers,
		"signature":signature,
	}

static func _pick_type(rng: RandomNumberGenerator, kind: String, ball_count: int, layer: int) -> String:
	if kind == "boss":
		return "boss"
	var pool: Array[String] = ["precision", "trick_shot", "puzzle", "time", "clear_table", "combo", "spin_master", "risk", "pocket_target", "power_control", "cue_target"]
	if ball_count <= 2 and layer > 0:
		pool.append("one_shot")
	return pool[rng.randi_range(0, pool.size() - 1)]

static func _pick_modifiers(rng: RandomNumberGenerator, count: int, challenge_type: String, template: Dictionary) -> Array[String]:
	var pool: Array[String] = ["no_guide", "protected_blockers"]
	if challenge_type not in ["one_shot", "pocket_target", "cue_target"]:
		pool.append("order_required")
	if challenge_type == "spin_master":
		pool.append("spin_required")
	if Array(template.get("tags", [])).has("bank") and challenge_type in ["trick_shot", "boss"]:
		pool.append("bank_required")
	var result: Array[String] = []
	while result.size() < mini(count, pool.size()):
		var picked: String = pool[rng.randi_range(0, pool.size() - 1)]
		if not result.has(picked):
			result.append(picked)
	return result

static func _pick_target_numbers(rng: RandomNumberGenerator, count: int) -> Array[int]:
	var pool: Array[int] = []
	for number in range(1, 13):
		pool.append(number)
	for index in range(pool.size() - 1, 0, -1):
		var swap_index: int = rng.randi_range(0, index)
		var temporary: int = pool[index]
		pool[index] = pool[swap_index]
		pool[swap_index] = temporary
	var result: Array[int] = []
	for index in range(mini(count, pool.size())):
		result.append(pool[index])
	result.sort()
	return result

static func _add_blockers(rng: RandomNumberGenerator, balls: Array[Dictionary], cue: Array, count: int, target_numbers: Array[int], blocker_numbers: Array[int]) -> void:
	var cue_position := Vector2(float(cue[0]), float(cue[1]))
	var candidates: Array[Vector2] = []
	candidates.append_array([
		Vector2(405.0, 250.0), Vector2(555.0, 250.0), Vector2(705.0, 250.0),
		Vector2(520.0, 175.0), Vector2(520.0, 325.0), Vector2(735.0, 175.0),
		Vector2(735.0, 325.0), Vector2(365.0, 155.0), Vector2(365.0, 345.0),
	])
	var occupied: Array[Vector2] = [cue_position]
	for ball: Dictionary in balls:
		var position_value: Array = ball.position
		occupied.append(Vector2(float(position_value[0]), float(position_value[1])))
	for candidate: Vector2 in candidates:
		if blocker_numbers.size() >= count:
			break
		var position := candidate + Vector2(rng.randf_range(-5.0, 5.0), rng.randf_range(-5.0, 5.0))
		var clear := true
		for other: Vector2 in occupied:
			if position.distance_to(other) < 34.0:
				clear = false
				break
		if not clear:
			continue
		var number: int = 15 - blocker_numbers.size()
		while target_numbers.has(number):
			number -= 1
		blocker_numbers.append(number)
		balls.append({"number":number, "target":false, "position":[position.x, position.y]})
		occupied.append(position)

static func _objective_text(challenge_type: String, target_count: int, blocker_count: int) -> String:
	var obstacle_text := " sem tocar nos bloqueadores" if challenge_type in ["precision", "puzzle"] and blocker_count > 0 else ""
	match challenge_type:
		"precision": return "Encaçape %d alvos%s usando o mínimo de tacadas." % [target_count, obstacle_text]
		"trick_shot": return "Encaçape os %d alvos usando ao menos uma tabela; %d bolas fecham as linhas diretas." % [target_count, blocker_count]
		"puzzle": return "Resolva os %d alvos em ordem crescente%s." % [target_count, obstacle_text]
		"time": return "Limpe os %d alvos antes do relógio; use os %d bloqueadores a seu favor." % [target_count, blocker_count]
		"clear_table": return "Encaçape os %d alvos enquanto contorna %d bloqueadores." % [target_count, blocker_count]
		"combo": return "Encaçape pelo menos um alvo em cada tacada, sem interromper a sequência."
		"spin_master": return "Conclua os %d alvos usando efeito real em pelo menos uma tacada." % target_count
		"power_control": return "Encaçape %d alvos sem deixar a branca tocar as tabelas." % target_count
		"one_shot": return "Uma única tacada, um alvo e nenhuma segunda chance."
		"risk": return "Supere %d alvos e %d bloqueadores sob regras de alto risco." % [target_count, blocker_count]
		"boss": return "Prova final: %d alvos, %d bloqueadores e duas condições especiais." % [target_count, blocker_count]
	return "Conclua os %d alvos do desafio." % target_count

static func _safe_fallback(seed_value: int, sector: int, layer: int, kind: String) -> Dictionary:
	var difficulty: Dictionary = ChallengeDifficulty.for_node(sector, layer, kind, seed_value)
	difficulty["ball_count"] = 2
	difficulty["blocker_count"] = 1
	difficulty["shot_limit"] = maxi(4, int(difficulty.get("shot_limit", 4)))
	difficulty["par_shots"] = 3
	difficulty["perfect_shots"] = 2
	var reward_scale: float = 2.0 if kind == "boss" else 1.0
	return {
		"seed":seed_value, "sector":sector, "layer":layer, "kind":kind,
		"type":"precision", "name":"Precisão", "icon":"◎",
		"objective":"Encaçape as bolas 3 e 7 contornando a bloqueadora 15.", "template":"safe_fallback",
		"category":"Precisão", "hint":ChallengeContent.hint("precision"), "rules_version":3,
		"difficulty":difficulty, "rating":float(difficulty.rating),
		"shot_limit":int(difficulty.shot_limit), "time_limit":0,
		"par_shots":3, "perfect_shots":2, "modifiers":[], "risk_multiplier":1.0,
		"reward":{"coins":roundi((20 + sector * 4) * reward_scale), "xp":roundi((9 + sector * 2) * reward_scale)},
		"layout":{"cue":[220.0, 250.0], "balls":[{"number":3, "target":true, "position":[760.0, 105.0]}, {"number":7, "target":true, "position":[760.0, 395.0]}, {"number":15, "target":false, "position":[520.0, 250.0]}]},
		"target_numbers":[3, 7], "blocker_numbers":[15], "signature":"precision:safe_fallback:2:1:",
	}
