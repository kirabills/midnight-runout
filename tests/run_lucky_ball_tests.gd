extends SceneTree

const MODE := preload("res://gameplay/modes/lucky_ball/lucky_ball_game_mode.gd")
const ADAPTER := preload("res://gameplay/modes/lucky_ball/lucky_ball_ai_adapter.gd")
const RESPOT := preload("res://gameplay/modes/lucky_ball/lucky_ball_respot.gd")

var failures: Array[String] = []

func _init() -> void:
	_test_correct_target_and_continuation()
	_test_wrong_balls_and_scratch()
	_test_target_with_wrong_ball()
	_test_successful_carom_keeps_turn()
	_test_target_first_carom()
	_test_final_ball_and_tiebreak()
	_test_instant_final_and_duplicate_resolution()
	_test_ai_adapter()
	_test_respot_candidates()
	print("LUCKY_BALL_TESTS: %d failures" % failures.size())
	quit(0 if failures.is_empty() else 1)

func _armed_mode(player: int, target: int, final_ball: bool = false) -> LuckyBallGameMode:
	var mode := MODE.new() as LuckyBallGameMode
	mode.current_player = player
	mode.target_ball = target
	mode._target_was_final = final_ball
	mode.state = LuckyBallGameMode.State.AIMING
	check(mode.mark_shot_started(), "A tacada deve iniciar somente a partir de AIMING")
	mode.begin_resolution()
	return mode

func _test_correct_target_and_continuation() -> void:
	var mode := _armed_mode(0, 5)
	var outcome := mode.resolve_shot([5], false)
	check(bool(outcome.correct), "A bola-alvo deve pontuar")
	check(int(outcome.points) == 1 and mode.scores == [1, 0], "O alvo comum deve valer +1")
	check(bool(outcome.continue_turn) and mode.current_player == 0, "O jogador deve continuar após acerto limpo")
	mode.free()

func _test_wrong_balls_and_scratch() -> void:
	var wrong_mode := _armed_mode(0, 6)
	var wrong := wrong_mode.resolve_shot([2, 4], false)
	check(Array(wrong.respot) == [2, 4], "Todas as bolas erradas devem voltar")
	check(not bool(wrong.correct) and int(wrong.next_player) == 1, "Erro deve trocar o turno")
	wrong_mode.free()
	var scratch_mode := _armed_mode(1, 7)
	var scratch := scratch_mode.resolve_shot([0, 7], true)
	check(Array(scratch.respot) == [7], "Alvo encaçapado com branca deve voltar")
	check(scratch_mode.scores == [0, 0] and int(scratch.next_player) == 0, "Scratch não deve pontuar e deve trocar o turno")
	scratch_mode.free()

func _test_target_with_wrong_ball() -> void:
	var mode := _armed_mode(1, 3)
	var outcome := mode.resolve_shot([3, 9], false, 3)
	check(bool(outcome.correct) and int(outcome.points) == 1, "Alvo deve contar mesmo junto de bola errada")
	check(Array(outcome.respot) == [9], "Somente a bola errada deve voltar")
	check(bool(outcome.successful_carom) and bool(outcome.continue_turn) and int(outcome.next_player) == 1, "Alvo primeiro e outras bolas encaçapadas devem manter a vez")
	mode.free()

func _test_successful_carom_keeps_turn() -> void:
	var mode := _armed_mode(1, 3)
	var outcome := mode.resolve_shot([9, 3], false, 9)
	check(bool(outcome.correct) and bool(outcome.successful_carom), "Encaçapar o alvo por uma intermediária deve ser uma carambola válida")
	check(Array(outcome.respot) == [9], "A intermediária encaçapada deve voltar à mesa")
	check(bool(outcome.continue_turn) and int(outcome.next_player) == 1, "Carambola válida deve preservar a vez do jogador")
	mode.free()

func _test_target_first_carom() -> void:
	for shooter: int in [0, 1]:
		var mode := _armed_mode(shooter, 3)
		var sounds: Array[StringName] = []
		mode.audio_hook_requested.connect(func(event_name: StringName) -> void: sounds.append(event_name))
		var outcome := mode.resolve_shot([9, 11], false, 3)
		check(bool(outcome.successful_carom), "Alvo primeiro e outra bola encaçapada deve ser carambola válida")
		check(bool(outcome.continue_turn) and int(outcome.next_player) == shooter, "Carambola no alvo deve manter a vez de ambos os jogadores")
		check(int(outcome.points) == 0 and mode.scores == [0, 0], "Bolas devolvidas não devem pontuar como alvo")
		check(Array(outcome.respot) == [9, 11], "Bolas fora do alvo devem voltar mesmo numa carambola válida")
		check(not sounds.has(&"wrong_ball") and not sounds.has(&"point"), "Carambola válida sem alvo encaçapado não deve tocar erro nem conceder ponto")
		mode.free()
	var scratched := _armed_mode(0, 3)
	var scratch := scratched.resolve_shot([9, 0], true, 3)
	check(not bool(scratch.successful_carom) and not bool(scratch.continue_turn), "Branca encaçapada deve invalidar a carambola e passar a vez")
	scratched.free()
	var wrong_first := _armed_mode(0, 3)
	var wrong := wrong_first.resolve_shot([9], false, 11)
	check(not bool(wrong.successful_carom) and int(wrong.next_player) == 1, "Encaçapar outra bola sem tocar primeiro no alvo não mantém a vez")
	wrong_first.free()

func _test_final_ball_and_tiebreak() -> void:
	var victory_mode := _armed_mode(0, 8, true)
	victory_mode.scores = [2, 1]
	var victory := victory_mode.resolve_shot([8], false)
	check(bool(victory.match_finished) and int(victory.winner) == 0, "A última bola deve encerrar por pontos")
	check(victory_mode.scores == [4, 1], "A última bola deve valer +2")
	victory_mode.free()
	var tie_mode := _armed_mode(0, 15, true)
	tie_mode.scores = [1, 3]
	var tie := tie_mode.resolve_shot([15], false)
	check(bool(tie.tiebreak_started) and not tie_mode.is_finished, "Placar empatado deve chamar o desempate separado")
	check(tie_mode.is_tiebreak and tie_mode.tiebreak_round == 1, "O desempate deve manter estado próprio")
	tie_mode.target_ball = 8
	tie_mode._target_was_final = true
	tie_mode.state = LuckyBallGameMode.State.AIMING
	check(tie_mode.mark_shot_started(), "Desempate deve aceitar a tacada no alvo")
	tie_mode.begin_resolution()
	var sudden_death := tie_mode.resolve_shot([8], false)
	check(bool(sudden_death.match_finished) and int(sudden_death.winner) == 0, "Acerto no desempate deve decidir a partida")
	tie_mode.free()

func _test_instant_final_and_duplicate_resolution() -> void:
	var mode := _armed_mode(1, 12, true)
	mode.final_ball_instant_win = true
	mode.scores = [9, 0]
	var outcome := mode.resolve_shot([12], false)
	check(bool(outcome.match_finished) and int(outcome.winner) == 1, "Vitória instantânea configurada deve favorecer quem encaçapou a última bola")
	check(mode.resolve_shot([12], false).is_empty(), "A mesma tacada não pode pontuar nem finalizar duas vezes")
	mode.free()

func _test_ai_adapter() -> void:
	check(ADAPTER.legal_targets(5, [1, 5, 9]) == [5], "IA deve receber somente a bola sorteada")
	check(ADAPTER.legal_targets(5, [1, 9]).is_empty(), "IA não deve mirar alvo ausente")
	var context := ADAPTER.augment_context({"mode":&"lucky_ball"}, 5)
	check(int(context.lucky_target) == 5 and bool(context.avoid_wrong_pockets), "Contexto da IA deve penalizar bolas erradas")

func _test_respot_candidates() -> void:
	var candidates: Array[Vector2] = RESPOT.candidates(Vector2(1000, 500), Vector2(675, 250))
	var unique: Dictionary = {}
	for position: Vector2 in candidates:
		unique[position] = true
	check(candidates.size() >= 40, "Reposição deve possuir alternativas suficientes")
	check(unique.size() == candidates.size(), "Candidatas de reposição não podem se repetir")

func check(condition: bool, message: String) -> void:
	if condition:
		return
	failures.append(message)
	push_error("LUCKY_BALL_TEST: %s" % message)
