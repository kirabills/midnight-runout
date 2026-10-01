class_name PoolAIController
extends RefCounted

signal state_changed(state: StringName)

var profile := AIDifficultyProfile.for_id(&"normal")
var personality := AIPersonalityProfile.from_descriptor(&"strategic")
const FIXED_COMPUTE_QUALITY: StringName = &"high"
const MOBILE_COMPUTE_QUALITY: StringName = &"balanced"

var quality: StringName = FIXED_COMPUTE_QUALITY
var planner := AIShotPlanner.new()
var analyzer := AITableAnalyzer.new()
var metrics := AIMetrics.new()
var rng := RandomNumberGenerator.new()
var last_result := AIShotResult.new()
var last_table: Dictionary = {}

func _init() -> void:
	rng.randomize()

func clone_for_thread() -> PoolAIController:
	var copy: PoolAIController = get_script().new()
	# Resources compartilhados entre threads ainda podem carregar estado interno
	# do engine. O worker recebe cópias independentes e só manipula dados simples.
	copy.profile = profile.duplicate() as AIDifficultyProfile
	copy.personality = personality.duplicate() as AIPersonalityProfile
	copy.quality = quality
	return copy

func configure(difficulty: StringName, personality_descriptor: Variant = &"strategic") -> void:
	profile = AIDifficultyProfile.for_id(difficulty)
	profile.apply_quality(quality)
	personality = AIPersonalityProfile.from_descriptor(personality_descriptor)

func configure_quality(_value: StringName) -> void:
	# Qualidade de cálculo não é uma opção de jogo: todos os níveis recebem a
	# melhor análise adequada à plataforma. O perfil ainda controla estratégia e
	# erro de execução. No Android, o orçamento balanceado preserva mais candidatas
	# e simulações sem voltar ao pico do perfil desktop integral.
	quality = MOBILE_COMPUTE_QUALITY if OS.has_feature("android") else FIXED_COMPUTE_QUALITY
	var difficulty := profile.id
	profile = AIDifficultyProfile.for_id(difficulty)
	profile.apply_quality(quality)

func set_deterministic_seed(value: int) -> void:
	rng.seed = value
	planner.set_deterministic_seed(value ^ 0x51A17)

func choose_shot(balls: Array, legal_numbers: Array[int], radius: float, context: Dictionary = {}) -> Dictionary:
	state_changed.emit(&"analyzing")
	var pockets: Array[Vector2] = []
	for value: Variant in context.get("pockets", _default_pockets()):
		pockets.append(Vector2(value))
	last_table = analyzer.analyze(balls, legal_numbers, pockets, radius, Vector2(context.get("table_size", Vector2(1000, 500))), context)
	state_changed.emit(&"choosing")
	last_result = planner.plan(last_table, profile, personality, Dictionary(context.get("physics", {})))
	_apply_human_error(last_result.selected)
	metrics.record_decision(last_result)
	state_changed.emit(&"preparing")
	return last_result.to_dictionary()

func choose_shot_incremental(balls: Array, legal_numbers: Array[int], radius: float, context: Dictionary, tree: SceneTree) -> Dictionary:
	state_changed.emit(&"scan_table")
	var pockets: Array[Vector2] = []
	for value: Variant in context.get("pockets", _default_pockets()):
		pockets.append(Vector2(value))
	last_table = analyzer.analyze(balls, legal_numbers, pockets, radius, Vector2(context.get("table_size", Vector2(1000, 500))), context)
	# Separa o snapshot da geração de candidatas para que a troca de turno nunca
	# acumule todo o trabalho no mesmo frame.
	await tree.process_frame
	state_changed.emit(&"evaluate_shots")
	last_result = await planner.plan_incremental(last_table, profile, personality, Dictionary(context.get("physics", {})), tree)
	_apply_human_error(last_result.selected)
	metrics.record_decision(last_result)
	state_changed.emit(&"preparing")
	return last_result.to_dictionary()

func thinking_duration() -> float:
	var complexity := last_result.complexity if last_result != null else 0.4
	var duration := lerpf(profile.minimum_think_time, profile.maximum_think_time, complexity) * personality.thinking_multiplier
	return clampf(duration, profile.minimum_think_time, profile.maximum_think_time * 1.25)

func choose_ball_in_hand_position(balls: Array, legal_numbers: Array[int], radius: float, context: Dictionary = {}) -> Vector2:
	var pockets: Array[Vector2] = []
	for value: Variant in context.get("pockets", _default_pockets()):
		pockets.append(Vector2(value))
	var table_size := Vector2(context.get("table_size", Vector2(1000, 500)))
	var table := analyzer.analyze(balls, legal_numbers, pockets, radius, table_size, context)
	var default_bounds := Rect2(Vector2(radius + 3.0, radius + 3.0), table_size - Vector2.ONE * (radius + 3.0) * 2.0)
	var bounds: Rect2 = context.get("ball_in_hand_bounds", default_bounds)
	var opening := bool(context.get("opening_placement", false))
	var best := bounds.get_center()
	var best_score := -INF
	var target := _opening_break_target(table, legal_numbers) if opening else {}
	for position: Vector2 in _ball_in_hand_candidates(table, bounds, legal_numbers, radius):
		var safety_score := clampf(analyzer.distance_to_nearest_pocket(position, table) / 180.0, 0.0, 1.0)
		var center_score := 1.0 - absf(position.y - table_size.y * 0.5) / (table_size.y * 0.5)
		var score: float
		if opening and not target.is_empty():
			var target_position := Vector2(target.position)
			var alignment := 1.0 - clampf(absf(position.y - target_position.y) / (table_size.y * 0.35), 0.0, 1.0)
			var preferred_x := bounds.end.x - minf(24.0, bounds.size.x * 0.12)
			var stance_score := 1.0 - clampf(absf(position.x - preferred_x) / maxf(bounds.size.x, 1.0), 0.0, 1.0)
			# Na abertura, prioriza impacto cheio na bola da frente e boa distância das caçapas.
			score = alignment * 0.56 + stance_score * 0.25 + safety_score * 0.12 + center_score * 0.07
		else:
			var opportunity := analyzer.ball_in_hand_opportunity(position, table)
			var rail_room := clampf(analyzer.distance_to_nearest_rail(position, table) / (radius * 8.0), 0.0, 1.0)
			score = float(opportunity.get("score", 0.0)) * 0.82 + safety_score * 0.08 + rail_room * 0.07 + center_score * 0.03
		if score > best_score:
			best_score = score
			best = position
	if opening:
		# A posição horizontal ainda vem da busca segura, mas a saída precisa ficar
		# alinhada ao ápice do rack. Favorecer distância das caçapas deslocava a
		# branca até 38 unidades do centro e transformava uma pancada cheia em uma
		# saída que levava somente uma bola à tabela.
		var target_y := Vector2(target.position).y if not target.is_empty() else table_size.y * 0.5
		best.y = clampf(target_y + rng.randf_range(-5.0, 5.0), bounds.position.y, bounds.end.y)
	return best

func choose_ball_in_hand_position_incremental(balls: Array, legal_numbers: Array[int], radius: float, context: Dictionary, tree: SceneTree) -> Vector2:
	state_changed.emit(&"scan_table")
	var pockets: Array[Vector2] = []
	for value: Variant in context.get("pockets", _default_pockets()):
		pockets.append(Vector2(value))
	var table_size := Vector2(context.get("table_size", Vector2(1000, 500)))
	var table := analyzer.analyze(balls, legal_numbers, pockets, radius, table_size, context)
	var default_bounds := Rect2(Vector2(radius + 3.0, radius + 3.0), table_size - Vector2.ONE * (radius + 3.0) * 2.0)
	var bounds: Rect2 = context.get("ball_in_hand_bounds", default_bounds)
	var opening := bool(context.get("opening_placement", false))
	var candidates: Array[Vector2] = await _ball_in_hand_candidates_incremental(table, bounds, legal_numbers, radius, tree)
	var best := bounds.get_center()
	var best_score := -INF
	var target := _opening_break_target(table, legal_numbers) if opening else {}
	var slice_started := Time.get_ticks_usec()
	for position: Vector2 in candidates:
		var safety_score := clampf(analyzer.distance_to_nearest_pocket(position, table) / 180.0, 0.0, 1.0)
		var center_score := 1.0 - absf(position.y - table_size.y * 0.5) / (table_size.y * 0.5)
		var score: float
		if opening and not target.is_empty():
			var target_position := Vector2(target.position)
			var alignment := 1.0 - clampf(absf(position.y - target_position.y) / (table_size.y * 0.35), 0.0, 1.0)
			var preferred_x := bounds.end.x - minf(24.0, bounds.size.x * 0.12)
			var stance_score := 1.0 - clampf(absf(position.x - preferred_x) / maxf(bounds.size.x, 1.0), 0.0, 1.0)
			score = alignment * 0.56 + stance_score * 0.25 + safety_score * 0.12 + center_score * 0.07
		else:
			var opportunity := analyzer.ball_in_hand_opportunity(position, table)
			var rail_room := clampf(analyzer.distance_to_nearest_rail(position, table) / (radius * 8.0), 0.0, 1.0)
			score = float(opportunity.get("score", 0.0)) * 0.82 + safety_score * 0.08 + rail_room * 0.07 + center_score * 0.03
		if score > best_score:
			best_score = score
			best = position
		if Time.get_ticks_usec() - slice_started >= 2000:
			await tree.process_frame
			slice_started = Time.get_ticks_usec()
	if opening:
		best.y = clampf(best.y + rng.randf_range(-8.0, 8.0), bounds.position.y, bounds.end.y)
	state_changed.emit(&"preparing")
	return best

func _ball_in_hand_candidates_incremental(table: Dictionary, bounds: Rect2, legal_numbers: Array[int], radius: float, tree: SceneTree) -> Array[Vector2]:
	var candidates: Array[Vector2] = []
	var seen: Dictionary = {}
	var x_step := maxf(radius * 3.5, bounds.size.x / 8.0)
	var y_step := maxf(radius * 3.5, bounds.size.y / 7.0)
	var slice_started := Time.get_ticks_usec()
	var x := bounds.position.x
	while x <= bounds.end.x + 0.01:
		var y := bounds.position.y
		while y <= bounds.end.y + 0.01:
			_append_placement_candidate(candidates, seen, Vector2(x, y), table, bounds, radius)
			y += y_step
			if Time.get_ticks_usec() - slice_started >= 2000:
				await tree.process_frame
				slice_started = Time.get_ticks_usec()
		x += x_step
	for number: int in legal_numbers:
		var ball := analyzer.find_ball(table, number)
		if ball.is_empty() or bool(ball.pocketed):
			continue
		for pocket: Vector2 in Array(table.get("pockets", [])):
			var route := pocket - Vector2(ball.position)
			if route.length_squared() < 1.0:
				continue
			var line := route.normalized()
			var ghost := Vector2(ball.position) - line * radius * 2.0
			for distance in [radius * 4.0, radius * 7.0, radius * 12.0, radius * 20.0]:
				var base := ghost - line * float(distance)
				_append_placement_candidate(candidates, seen, base, table, bounds, radius)
				_append_placement_candidate(candidates, seen, base + line.orthogonal() * radius * 0.7, table, bounds, radius)
				_append_placement_candidate(candidates, seen, base - line.orthogonal() * radius * 0.7, table, bounds, radius)
				if Time.get_ticks_usec() - slice_started >= 2000:
					await tree.process_frame
					slice_started = Time.get_ticks_usec()
	return candidates

func _ball_in_hand_candidates(table: Dictionary, bounds: Rect2, legal_numbers: Array[int], radius: float) -> Array[Vector2]:
	var candidates: Array[Vector2] = []
	var seen: Dictionary = {}
	var x_step := maxf(radius * 3.5, bounds.size.x / 8.0)
	var y_step := maxf(radius * 3.5, bounds.size.y / 7.0)
	var x := bounds.position.x
	while x <= bounds.end.x + 0.01:
		var y := bounds.position.y
		while y <= bounds.end.y + 0.01:
			_append_placement_candidate(candidates, seen, Vector2(x, y), table, bounds, radius)
			y += y_step
		x += x_step
	# Acrescenta posições de alinhamento real para toda combinação bola/caçapa.
	# Assim uma grade, por mais densa que seja, não perde o ponto ideal de uma
	# bola decisiva por cair entre duas amostras.
	for number: int in legal_numbers:
		var ball := analyzer.find_ball(table, number)
		if ball.is_empty() or bool(ball.pocketed):
			continue
		for pocket: Vector2 in Array(table.get("pockets", [])):
			var route := pocket - Vector2(ball.position)
			if route.length_squared() < 1.0:
				continue
			var line := route.normalized()
			var ghost := Vector2(ball.position) - line * radius * 2.0
			for distance in [radius * 4.0, radius * 7.0, radius * 12.0, radius * 20.0]:
				var base := ghost - line * float(distance)
				_append_placement_candidate(candidates, seen, base, table, bounds, radius)
				_append_placement_candidate(candidates, seen, base + line.orthogonal() * radius * 0.7, table, bounds, radius)
				_append_placement_candidate(candidates, seen, base - line.orthogonal() * radius * 0.7, table, bounds, radius)
	return candidates

func _append_placement_candidate(candidates: Array[Vector2], seen: Dictionary, position: Vector2, table: Dictionary, bounds: Rect2, radius: float) -> void:
	if position.x < bounds.position.x or position.x > bounds.end.x or position.y < bounds.position.y or position.y > bounds.end.y:
		return
	var key := Vector2i(roundi(position.x / 3.0), roundi(position.y / 3.0))
	if seen.has(key):
		return
	for ball_value: Variant in Array(table.get("balls", [])):
		var ball: Dictionary = ball_value
		if int(ball.number) != 0 and not bool(ball.pocketed) and position.distance_to(Vector2(ball.position)) < radius * 2.15:
			return
	seen[key] = true
	candidates.append(position)

func _opening_break_target(table: Dictionary, legal_numbers: Array[int]) -> Dictionary:
	var best: Dictionary = {}
	for ball_value: Variant in Array(table.balls):
		var ball: Dictionary = ball_value
		if bool(ball.pocketed) or int(ball.number) == 0 or not legal_numbers.has(int(ball.number)):
			continue
		if best.is_empty() or Vector2(ball.position).x < Vector2(best.position).x:
			best = ball
	return best

func debug_snapshot() -> Dictionary:
	return {
		"difficulty": String(profile.id),
		"personality": String(personality.id),
		"quality": String(quality),
		"table": last_table.duplicate(true),
		"result": last_result.to_dictionary(),
		"candidates": planner.last_candidates.map(func(item: AIShotCandidate) -> Dictionary: return item.to_dictionary()),
		"rejections": planner.last_rejections.map(func(item: AIShotCandidate) -> Dictionary: return item.to_dictionary()),
		"metrics": metrics.snapshot(),
		"incremental": {"peak_slice_ms": planner.last_peak_slice_ms, "yield_count": planner.last_yield_count},
	}

func _apply_human_error(candidate: AIShotCandidate) -> void:
	if candidate == null:
		return
	var complexity := clampf(candidate.cut_angle_deg / 80.0 * 0.55 + candidate.cue_distance / 1100.0 * 0.25 + float(candidate.computation_cost - 1) * 0.07, 0.22, 1.2)
	var power_error := clampf(_gaussian(), -2.35, 2.35) * profile.power_sigma * complexity
	# A direção e o efeito lateral já foram validados juntos pela física. Alterar
	# qualquer um deles aqui recriaria uma trajetória diferente da aprovada.
	# Próximo a uma caçapa, erro de efeito vertical muda demais o caminho da
	# branca depois do contato. A dificuldade ainda afeta a força, mas não deve
	# transformar uma decisão segura em uma tacada deliberadamente suicida.
	var scratch_safety := 1.0 - clampf(candidate.scratch_risk, 0.0, 1.0)
	if power_error > 0.0:
		power_error *= lerpf(0.2, 1.0, scratch_safety)
	var vertical_spin_error := clampf(_gaussian(), -2.35, 2.35) * profile.spin_sigma * complexity * scratch_safety
	var maximum_power := 1.0 if candidate.shot_type == &"break" else 0.96
	candidate.power = clampf(candidate.power * (1.0 + power_error), candidate.validated_power_floor, maximum_power)
	candidate.spin = Vector2(candidate.spin.x, candidate.spin.y + vertical_spin_error).limit_length(0.42)

func _gaussian() -> float:
	var first := maxf(rng.randf(), 0.000001)
	var second := rng.randf()
	return sqrt(-2.0 * log(first)) * cos(TAU * second)

func _default_pockets() -> Array[Vector2]:
	return [Vector2(0, 0), Vector2(500, 0), Vector2(1000, 0), Vector2(0, 500), Vector2(500, 500), Vector2(1000, 500)]
