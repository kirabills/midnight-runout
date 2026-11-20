extends SceneTree

const ANIMATION := preload("res://gameplay/visual/rack_preparation_animation.gd")
const GEOMETRY := preload("res://gameplay/physics/pool_table_geometry.gd")

var failures: Array[String] = []

func _init() -> void:
	_test_animation_contract()
	_test_rack_shapes()
	_test_pocket_departures_and_rolling()
	if failures.is_empty():
		print("RACK_PREPARATION_ANIMATION_TESTS: PASS")
		quit(0)
	else:
		for failure: String in failures:
			push_error(failure)
		quit(1)

func _test_animation_contract() -> void:
	var animation = ANIMATION.new()
	var entries := _triangle_entries()
	_expect(animation.play(entries, &"triangle", GEOMETRY.pocket_positions()), "A preparação deve iniciar para um rack válido")
	_expect(animation.is_active(), "A preparação deve permanecer ativa durante a montagem")
	var target := Vector2(entries[0].position)
	var start: Vector2 = animation.visual_position(int(entries[0].number), target)
	_expect(start.distance_to(target) > 80.0, "As bolas devem chegar visualmente até o rack")
	animation.advance_for_test(ANIMATION.DURATION * 0.45)
	var middle: Vector2 = animation.visual_position(int(entries[0].number), target)
	_expect(middle.distance_to(target) < start.distance_to(target), "A animação deve aproximar progressivamente cada bola")
	animation.advance_for_test(ANIMATION.DURATION)
	_expect(not animation.is_active(), "A preparação deve encerrar sem processamento contínuo")
	_expect(animation.visual_position(int(entries[0].number), target).is_equal_approx(target), "A posição visual final deve coincidir com a posição física")
	animation.free()

func _test_rack_shapes() -> void:
	var animation = ANIMATION.new()
	animation.play(_triangle_entries(), &"triangle", GEOMETRY.pocket_positions())
	_expect(animation._outline_points.size() == 4, "O rack triangular deve usar um contorno triangular fechado")
	animation.play(_diamond_entries(), &"diamond", GEOMETRY.pocket_positions())
	_expect(animation._outline_points.size() == 5, "A Bola 9 deve usar um suporte em losango fiel ao rack")
	animation.cancel()
	animation.free()

func _test_pocket_departures_and_rolling() -> void:
	var animation := ANIMATION.new() as RackPreparationAnimation
	var entries := _triangle_entries()
	var original := entries.duplicate(true)
	var completed_count: Array[int] = [0]
	var arrival_count: Array[int] = [0]
	animation.completed.connect(func() -> void: completed_count[0] += 1)
	animation.balls_arrived.connect(func() -> void: arrival_count[0] += 1)
	var pockets := GEOMETRY.pocket_positions()
	pockets.reverse()
	animation.play(entries, &"triangle", pockets)
	var routes: Dictionary = {}
	for entry: Dictionary in entries:
		var entry_number := int(entry.number)
		var start := animation.visual_position(entry_number, Vector2(entry.position))
		_expect(start == Vector2(1000, 0) or start == Vector2(1000, 500), "Todas as bolas devem partir das caçapas reais da direita, mesmo se a ordem das caçapas mudar")
		_expect(animation.visual_scale(entry_number) == 0.0, "Bolas aguardando saída devem permanecer ocultas")
		routes[start] = true
	_expect(routes.size() == 2, "A montagem deve usar ambas as caçapas da direita")
	animation.advance_for_test(0.18)
	var number := int(entries[0].number)
	var orientation := animation.visual_orientation(number, Quaternion())
	animation.advance_for_test(0.12)
	_expect(not animation.visual_orientation(number, Quaternion()).is_equal_approx(orientation), "O material da bola deve rolar durante o deslocamento")
	animation.advance_for_test(1.38)
	for entry: Dictionary in entries:
		_expect(animation.visual_position(int(entry.number), Vector2(entry.position)).is_equal_approx(Vector2(entry.position)), "Todas as bolas devem encaixar antes da retirada do suporte")
		_expect(animation.visual_orientation(int(entry.number), Quaternion()).is_equal_approx(Quaternion()), "A orientação deve convergir sem salto à orientação física")
	_expect(animation.is_active(), "A retirada do suporte deve fazer parte dos dois segundos")
	_expect(entries == original, "Preparação visual não pode modificar os dados físicos originais")
	animation.advance_for_test(0.32)
	_expect(not animation.is_active() and not animation.is_processing() and completed_count[0] == 1, "A preparação deve terminar em exatamente dois segundos e emitir conclusão uma vez")
	animation.advance_for_test(1.0)
	_expect(completed_count[0] == 1 and arrival_count[0] > 0, "Áudio deve acompanhar chegadas, sem repetir conclusão")
	animation.play(entries, &"triangle", pockets)
	animation.advance_for_test(0.3)
	animation.cancel()
	_expect(not animation.is_active() and animation.visual_scale(number) == 1.0, "Cancelar durante a montagem deve restaurar a renderização normal")
	animation.free()

func _triangle_entries() -> Array[Dictionary]:
	return [
		{"number":1, "position":Vector2(675, 250)},
		{"number":2, "position":Vector2(696, 238)},
		{"number":3, "position":Vector2(696, 262)},
		{"number":4, "position":Vector2(717, 226)},
		{"number":8, "position":Vector2(717, 250)},
		{"number":5, "position":Vector2(717, 274)},
	]

func _diamond_entries() -> Array[Dictionary]:
	return [
		{"number":1, "position":Vector2(675, 250)},
		{"number":2, "position":Vector2(696, 238)},
		{"number":3, "position":Vector2(696, 262)},
		{"number":9, "position":Vector2(717, 250)},
		{"number":4, "position":Vector2(738, 250)},
	]

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
