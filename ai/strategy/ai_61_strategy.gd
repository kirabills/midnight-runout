class_name AI61Strategy
extends RefCounted

func target_priority(number: int, ease_score: float, table: Dictionary, profile: AIDifficultyProfile) -> float:
	var scores: Array = table.get("point_scores", [0, 0])
	var target_score: int = int(table.get("target_score", 61))
	var ai_score: int = int(scores[1]) if scores.size() > 1 else 0
	var remaining: int = maxi(target_score - ai_score, 0)
	var strategy_depth: float = _strategy_depth(profile)
	var value_bonus: float = float(number) * lerpf(13.0, 48.0, strategy_depth)
	var winning_bonus: float = 520.0 * strategy_depth if number >= remaining and remaining > 0 else 0.0
	return ease_score + value_bonus + winning_bonus

func adjust_candidate(candidate: AIShotCandidate, table: Dictionary, profile: AIDifficultyProfile) -> void:
	if candidate == null or StringName(table.get("mode", &"")) != &"mode_61":
		return
	var scores: Array = table.get("point_scores", [0, 0])
	var player_score: int = int(scores[0]) if not scores.is_empty() else 0
	var ai_score: int = int(scores[1]) if scores.size() > 1 else 0
	var target_score: int = int(table.get("target_score", 61))
	var remaining: int = maxi(target_score - ai_score, 0)
	var opponent_remaining: int = maxi(target_score - player_score, 0)
	var score_difference: int = ai_score - player_score
	var depth: float = _strategy_depth(profile)
	var highest_active := _highest_active_ball(table)
	if candidate.shot_type == &"safety":
		var protect_lead: float = clampf(float(score_difference) / 30.0, 0.0, 1.0)
		var opponent_close: float = clampf(float(player_score - (target_score - 15)) / 15.0, 0.0, 1.0)
		candidate.total_score += (protect_lead * 360.0 + opponent_close * 280.0) * depth
		if score_difference < -18:
			candidate.total_score -= absf(float(score_difference)) * 12.0 * depth
		candidate.total_score -= candidate.scratch_risk * float(highest_active) * 72.0 * depth
		# Um contato defensivo em bola alta também remove uma ameaça valiosa e pode
		# preparar pontuação; entre defesas geométricas parecidas, preserve essa
		# prioridade específica do 61.
		candidate.total_score += float(clampi(candidate.object_number, 1, 15)) * 38.0 * depth
		candidate.reason = "defesa para proteger o placar e dificultar bolas altas"
		return
	var ball_value: int = clampi(candidate.object_number, 1, 15)
	var expected_value: float = candidate.success_probability * float(ball_value)
	var value_weight: float = lerpf(22.0, 76.0, depth)
	candidate.total_score += expected_value * value_weight
	candidate.total_score += candidate.next_shot_quality * float(ball_value) * 8.0 * depth
	if ball_value >= remaining and remaining > 0:
		# Uma bola de vitória recebe prioridade forte, mas uma chance ruim ainda custa caro.
		candidate.total_score += candidate.success_probability * 980.0 * depth
		candidate.total_score -= (1.0 - candidate.success_probability) * 420.0 * depth
		candidate.reason = "bola de vitória avaliada por valor, chance e risco"
	if score_difference <= -15:
		candidate.total_score += expected_value * absf(float(score_difference)) * 2.1 * depth
		candidate.total_score += profile.risk_weight * 35.0
	elif score_difference >= 15:
		candidate.total_score -= (candidate.foul_risk * 360.0 + candidate.scratch_risk * 480.0) * depth
	# No 61, uma branca não é apenas perda de turno: ela entrega ao oponente a
	# bola encaçapada ou, sem bola numérica, a maior bola ativa. O planejamento
	# incorpora esse valor e reconhece quando a penalidade pode encerrar o jogo.
	var scratch_value := maxi(ball_value, highest_active)
	candidate.total_score -= candidate.scratch_risk * float(scratch_value) * 78.0 * depth
	if scratch_value >= opponent_remaining and opponent_remaining > 0:
		candidate.total_score -= candidate.scratch_risk * 1150.0 * depth

func _highest_active_ball(table: Dictionary) -> int:
	var highest := 1
	for ball_value: Variant in Array(table.get("balls", [])):
		var ball: Dictionary = ball_value
		if not bool(ball.get("pocketed", false)):
			highest = maxi(highest, int(ball.get("number", 0)))
	return clampi(highest, 1, 15)

func _strategy_depth(profile: AIDifficultyProfile) -> float:
	match profile.id:
		&"beginner", &"easy": return 0.22
		&"normal": return 0.58
		&"hard": return 0.82
		&"professional", &"master": return 1.0
		_: return clampf(0.45 + float(profile.planning_depth) * 0.18, 0.2, 1.0)
