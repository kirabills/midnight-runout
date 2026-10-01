extends SceneTree

const DRAWER := preload("res://ui/pocketed_ball_drawer.gd")
var _failures: Array[String] = []

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	for pocket: int in [0, 1, 2]:
		for removed: int in [1, 2, 3, 4, 5]:
			var drawer := _new_drawer()
			for number: int in range(1, 6):
				drawer.add_ball(number, pocket)
				_advance(drawer, 3.0)
			var previous_order := _order(drawer)
			previous_order.erase(removed)
			drawer.remove_ball(removed)
			_advance(drawer, 3.0)
			_expect(_order(drawer) == previous_order, "Remover uma bola deve preservar a ordem física das restantes")
			_expect_contiguous(drawer)
			drawer.free()
	for progress_time: float in [0.1, 0.45, 1.1]:
		var drawer := _new_drawer()
		for number: int in [1, 2, 3]:
			drawer.add_ball(number, 1)
			_advance(drawer, 1.0)
		drawer.add_ball(4, 0)
		_advance(drawer, progress_time)
		drawer.remove_ball(2)
		drawer.remove_ball(3)
		_advance(drawer, 5.0)
		_expect_contiguous(drawer)
		drawer.add_ball(5, 1)
		_advance(drawer, 3.0)
		_expect_contiguous(drawer)
		_expect(drawer.get("_entries").size() == 3, "Novas chegadas após devoluções devem manter somente as bolas presentes")
		drawer.free()
	for removed: int in [4, 5]:
		for progress_time: float in [0.1, 0.45, 1.1]:
			var drawer := _new_drawer()
			for number: int in [1, 2, 3]:
				drawer.add_ball(number, 1)
				_advance(drawer, 1.0)
			drawer.add_ball(4, 1)
			drawer.add_ball(5, 2)
			_advance(drawer, progress_time)
			drawer.remove_ball(removed)
			_advance(drawer, 5.0)
			_expect_contiguous(drawer)
			_expect(not _order(drawer).has(removed), "Uma bola devolvida durante a chegada ou espera não deve reaparecer na canaleta")
			drawer.free()
	if _failures.is_empty():
		print("BALL_DRAWER_TESTS_OK")
		quit(0)
	else:
		for failure: String in _failures:
			push_error(failure)
		quit(1)

func _new_drawer() -> PocketedBallDrawer:
	var drawer := DRAWER.new() as PocketedBallDrawer
	drawer.size = Vector2(800, 62)
	root.add_child(drawer)
	drawer.set_process(false)
	return drawer

func _advance(drawer: PocketedBallDrawer, seconds: float) -> void:
	for _frame: int in range(ceili(seconds * 60.0)):
		drawer._process(1.0 / 60.0)

func _order(drawer: PocketedBallDrawer) -> Array[int]:
	var sorted_entries: Array = drawer.get("_entries").duplicate()
	sorted_entries.sort_custom(func(left: Dictionary, right: Dictionary) -> bool: return float(left.x) < float(right.x))
	var numbers: Array[int] = []
	for entry: Dictionary in sorted_entries:
		numbers.append(int(entry.number))
	return numbers

func _expect_contiguous(drawer: PocketedBallDrawer) -> void:
	_expect(not drawer.is_processing(), "Canaleta deve parar de processar ao terminar suas animações")
	var positions: Array[float] = []
	for entry: Dictionary in drawer.get("_entries"):
		positions.append(float(entry.x))
	positions.sort()
	for index: int in range(1, positions.size()):
		_expect(is_equal_approx(positions[index] - positions[index - 1], DRAWER.BALL_SPACING), "Canaleta deve ficar compacta, sem lacunas nem bolas sobrepostas")

func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
