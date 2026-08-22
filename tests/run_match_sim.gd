## Simula uma partida completa de 8 bolas entre dois AIs
extends SceneTree

const BALL_RADIUS := 12.0
const TABLE_W := 1000.0
const TABLE_H := 500.0

class BallSt:
	var number: int
	var position: Vector2
	var pocketed: bool = false
	func _init(n: int, p: Vector2) -> void:
		number = n
		position = p

var balls: Array = []
var groups: Array = [[], []]
var groups_assigned := false
var eight_done := false
var current_player := 0
var turn_number := 0
var shot_count := 0

var ai_a := PoolAIController.new()
var ai_b := PoolAIController.new()
var simulator := AIPhysicsSimulator.new()

var POCKETS: Array[Vector2] = [
	Vector2(0,0), Vector2(500,0), Vector2(1000,0),
	Vector2(0,500), Vector2(500,500), Vector2(1000,500)
]

func _init() -> void:
	ai_a.configure(&"normal")
	ai_b.configure(&"hard")
	_setup_rack()
	print("═══════════════════════════════════════════════════════════")
	print("   🎱  MIDNIGHT RUNOUT — SIMULAÇÃO DE PARTIDA  🎱")
	print("   Modo: 8 Bolas  |  AI-Normal  vs  AI-Hard")
	print("═══════════════════════════════════════════════════════════\n")
	for _i in range(40):
		if eight_done or _all_done():
			break
		await _do_turn()
	print("\n═══════════════════════════════════════════════════════════")
	print("   Fim de jogo após %d tacadas em %d turnos." % [shot_count, turn_number])
	print("═══════════════════════════════════════════════════════════")
	quit()

func _all_done() -> bool:
	for b in balls:
		if b.number != 0 and not b.pocketed:
			return false
	return true

func _find_ball(n: int):
	for b in balls:
		if b.number == n:
			return b
	return null

func _setup_rack() -> void:
	balls.clear()
	balls.append(BallSt.new(0, Vector2(260, 250)))
	var d := BALL_RADIUS * 2.05
	var cx := 720.0; var cy := 250.0
	var pos := [
		Vector2(cx, cy),
		Vector2(cx+d*0.866, cy-d*0.5), Vector2(cx+d*0.866, cy+d*0.5),
		Vector2(cx+d*1.732, cy-d), Vector2(cx+d*1.732, cy), Vector2(cx+d*1.732, cy+d),
		Vector2(cx+d*2.598, cy-d*1.5), Vector2(cx+d*2.598, cy-d*0.5), Vector2(cx+d*2.598, cy+d*0.5), Vector2(cx+d*2.598, cy+d*1.5),
		Vector2(cx+d*3.464, cy-d*2), Vector2(cx+d*3.464, cy-d), Vector2(cx+d*3.464, cy), Vector2(cx+d*3.464, cy+d), Vector2(cx+d*3.464, cy+d*2),
	]
	var rack := [1,9,2,10,8,3,11,4,12,5,13,6,14,7,15]
	for i in range(15):
		balls.append(BallSt.new(rack[i], pos[i]))

func _legal(player: int) -> Array[int]:
	var out: Array[int] = []
	if not groups_assigned:
		for b in balls:
			if b.number != 0 and b.number != 8 and not b.pocketed:
				out.append(b.number)
		return out
	var mg: Array = groups[player]
	var left := mg.filter(func(n):
		var bo = _find_ball(n)
		return bo != null and not bo.pocketed
	)
	if left.is_empty():
		out.append(8)
	else:
		out = left
	return out

func _pname(p: int) -> String:
	return ("🔵 AI-Normal" if p == 0 else "🔴 AI-Hard")

func _blabel(n: int) -> String:
	if n == 0: return "branca"
	if n == 8: return "⚫ 8"
	return ("●%d" % n if n <= 7 else "○%d" % n)

func _do_turn() -> void:
	turn_number += 1
	var ai := (ai_a if current_player == 0 else ai_b)
	var legal := _legal(current_player)
	if legal.is_empty():
		print("  [T%d] %s — sem bolas legais, passa vez" % [turn_number, _pname(current_player)])
		current_player = 1 - current_player
		await create_timer(0.6).timeout
		return

	var ctx := {
		"pockets": POCKETS, "table_size": Vector2(TABLE_W, TABLE_H),
		"mode": &"eight_ball", "current_player": current_player,
		"groups": groups.duplicate(true), "is_break": turn_number == 1, "physics": {}
	}
	print("─────────────────────────────────────────────────────────")
	print("  TURNO %d  |  %s  |  Legais: %s" % [turn_number, _pname(current_player), _fmt(legal)])

	var shot: Dictionary = ai.choose_shot(balls, legal, BALL_RADIUS, ctx)
	shot_count += 1
	var target_n: int = shot.get("target_number", -1)
	var obj_n: int = shot.get("object_number", target_n)
	var stype: String = shot.get("shot_type", "?")
	var power: float = shot.get("power", 0.5)
	var dir: Vector2 = Vector2(shot.get("direction", Vector2.RIGHT)).normalized()
	print("  🎯 Alvo: %s  |  Tipo: %s  |  Força: %.0f%%" % [_blabel(target_n), stype, power * 100.0])

	var candidate := AIShotCandidate.new()
	candidate.shot_type = StringName(stype)
	candidate.target_number = target_n
	candidate.object_number = obj_n if obj_n >= 0 else target_n
	candidate.direction = dir
	candidate.power = clampf(power, 0.06, 0.96)
	candidate.pocket = Vector2(shot.get("pocket", Vector2.ZERO))
	candidate.spin = Vector2(shot.get("spin", Vector2.ZERO))

	var td := _table_dict(legal)
	var profile := AIDifficultyProfile.for_id(&"normal")
	var sr: Dictionary = simulator.simulate(candidate, td, profile, {})

	var pocketed_list: Array = sr.get("pocketed", [])
	var cue_pocketed: bool = sr.get("cue_pocketed", false)
	var scored := false

	for n: int in pocketed_list:
		if n == 0: continue
		var bo = _find_ball(n)
		if bo == null or bo.pocketed: continue
		bo.pocketed = true
		if n == 8:
			eight_done = true
			var my_done := _legal(current_player).is_empty() or (_legal(current_player).size() == 1 and _legal(current_player)[0] == 8)
			if my_done and not cue_pocketed:
				print("  ⚫ Bola 8 encaçapada!")
				print("  🏆 %s VENCEU A PARTIDA!" % _pname(current_player))
			else:
				print("  ⚫ Bola 8 encaçapada fora de hora!")
				print("  ❌ %s PERDEU!" % _pname(current_player))
			await create_timer(0.8).timeout
			return
		print("  ✅ Encaçapou: %s" % _blabel(n))
		if not groups_assigned:
			if n <= 7:
				groups[current_player] = [1,2,3,4,5,6,7]
				groups[1-current_player] = [9,10,11,12,13,14,15]
			else:
				groups[current_player] = [9,10,11,12,13,14,15]
				groups[1-current_player] = [1,2,3,4,5,6,7]
			groups_assigned = true
			var g0 := ("sólidas" if groups[0][0] <= 7 else "listradas")
			var g1 := ("sólidas" if groups[1][0] <= 7 else "listradas")
			print("  📋 Grupos: AI-Normal→%s | AI-Hard→%s" % [g0, g1])
		if groups_assigned and groups[current_player].has(n):
			scored = true
		elif not groups_assigned:
			scored = true

	if cue_pocketed:
		print("  ⚠️  FOUL — bola branca encaçapada!")
		var cue = _find_ball(0)
		if cue: cue.position = Vector2(260, 250)
		scored = false

	var active := balls.filter(func(b): return not b.pocketed and b.number != 0).size()
	print("  📍 Bolas restantes na mesa: %d" % active)

	if scored:
		print("  ▶️  Mantém a vez")
	else:
		current_player = 1 - current_player

	await create_timer(0.8).timeout

func _fmt(arr: Array[int]) -> String:
	var ps := PackedStringArray()
	for n in arr: ps.append(str(n))
	return ", ".join(ps)

func _table_dict(legal: Array[int]) -> Dictionary:
	var ba: Array[Dictionary] = []
	for b in balls:
		ba.append({"number": b.number, "position": b.position, "pocketed": b.pocketed})
	var cue_b = _find_ball(0)
	return {
		"balls": ba,
		"cue": {"number": 0, "position": (cue_b.position if cue_b else Vector2(260,250)), "pocketed": false},
		"legal_numbers": legal.duplicate(),
		"pockets": POCKETS,
		"radius": BALL_RADIUS,
		"table_size": Vector2(TABLE_W, TABLE_H),
		"active_objects": balls.filter(func(b): return b.number != 0 and not b.pocketed).size(),
		"cluster_pairs": 0, "complexity": 0.5,
		"mode": &"eight_ball", "current_player": current_player,
		"groups": groups.duplicate(true), "is_break": turn_number == 1,
		"point_scores": [0,0], "target_score": 61,
	}
