extends SceneTree

const ORIENTATION := preload("res://ui/core/mobile_orientation_controller.gd")
var failures: Array[String] = []

class FakeRunnable extends RefCounted:
	var callback: Callable
	func _init(value: Callable) -> void:
		callback = value
	func run() -> void:
		callback.call()

class FakeActivity extends RefCounted:
	var requested: int = 11
	var changes: int = 0
	var finishing: bool = false
	var destroyed: bool = false
	var queue: Array[Object] = []
	func isFinishing() -> bool:
		return finishing
	func isDestroyed() -> bool:
		return destroyed
	func getRequestedOrientation() -> int:
		return requested
	func setRequestedOrientation(value: int) -> void:
		requested = value
		changes += 1
	func runOnUiThread(runnable: Object) -> void:
		queue.append(runnable)
	func flush_ui_thread() -> void:
		while not queue.is_empty():
			var runnable: Object = queue.pop_front()
			runnable.run()

class FakeAndroidRuntime extends RefCounted:
	var activity: FakeActivity = FakeActivity.new()
	var create_runnable: bool = true
	func getActivity() -> Object:
		return activity
	func createRunnableFromGodotCallable(callback: Callable) -> Object:
		if not create_runnable:
			return null
		return FakeRunnable.new(callback)

class InjectedOrientation extends ORIENTATION:
	var runtime: FakeAndroidRuntime = FakeAndroidRuntime.new()
	var requests: int = 0
	func configure() -> void:
		requests += 1
		apply_android_runtime(runtime)

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	_test_android_bridge()
	await _test_main_scene_lifecycle()
	if failures.is_empty():
		print("MOBILE_ORIENTATION_TESTS: PASS")
		quit(0)
	else:
		for failure: String in failures:
			push_error(failure)
		quit(1)

func _test_android_bridge() -> void:
	var controller := ORIENTATION.new()
	var runtime := FakeAndroidRuntime.new()
	for previous: int in [0, 8, 11, 13]:
		runtime.activity.requested = previous
		var before := runtime.activity.changes
		_expect(controller.apply_android_runtime(runtime), "A Activity deve receber o pedido nativo")
		_expect(runtime.activity.requested == previous, "A alteração deve aguardar a thread de UI do Android")
		runtime.activity.flush_ui_thread()
		_expect(runtime.activity.requested == 6, "A orientação deve usar SENSOR_LANDSCAPE, independente da preferência do usuário")
		_expect(runtime.activity.changes == before + 1, "O modo antigo deve ser substituído uma única vez")
	var changes := runtime.activity.changes
	controller.apply_android_runtime(runtime)
	controller.apply_android_runtime(runtime)
	runtime.activity.flush_ui_thread()
	_expect(runtime.activity.changes == changes, "Retomadas repetidas não devem recriar a configuração já aplicada")
	for state: String in ["finishing", "destroyed"]:
		runtime.activity.requested = 11
		controller.apply_android_runtime(runtime)
		runtime.activity.set(state, true)
		runtime.activity.flush_ui_thread()
		_expect(runtime.activity.requested == 11, "Uma Activity encerrada enquanto aguarda a thread não deve ser alterada")
		runtime.activity.set(state, false)
	runtime.activity = FakeActivity.new()
	controller.apply_android_runtime(runtime)
	runtime.activity.flush_ui_thread()
	_expect(runtime.activity.requested == 6, "A retomada deve obter a Activity atual após recriação")
	runtime.create_runnable = false
	_expect(not controller.apply_android_runtime(runtime), "Uma ponte indisponível deve permitir o fallback")
	runtime.activity = null
	_expect(not controller.apply_android_runtime(runtime), "Ausência temporária de Activity deve ser tratada")
	_expect(not controller.apply_android_runtime(null), "Ausência de runtime deve ser tratada")

func _test_main_scene_lifecycle() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	Engine.max_fps = 60
	var save_service := root.get_node("SaveService")
	_expect(save_service.get("_storage_scope") == "tests", "A validação deve preservar o save real")
	save_service.data.tutorial_complete = true
	var scene: PackedScene = load("res://ui/main.tscn")
	var app := scene.instantiate() as Control
	var controller := InjectedOrientation.new()
	app.set("_mobile_orientation", controller)
	root.add_child(app)
	var deadline := Time.get_ticks_msec() + 10000
	while app.get("screen") != &"menu" and Time.get_ticks_msec() < deadline:
		await process_frame
	_expect(app.get("screen") == &"menu", "A cena principal deve concluir a inicialização desde o processo fechado")
	_expect(controller.requests >= 1, "A abertura real deve configurar a orientação")
	controller.runtime.activity.flush_ui_thread()
	_expect(controller.runtime.activity.requested == 6, "A abertura deve solicitar ambos os sentidos horizontais")
	app.set("current_mode", &"practice")
	app.call("show_match")
	await create_timer(2.5).timeout
	var game := app.get("game") as PoolSimulation
	_expect(game != null, "A partida real deve abrir após configurar a orientação")
	var positions: Dictionary = {}
	for ball: PoolSimulation.BallState in game.balls:
		positions[ball.number] = ball.position
	var requests_before := controller.requests
	controller.runtime.activity = FakeActivity.new()
	app.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	controller.runtime.activity.flush_ui_thread()
	await process_frame
	_expect(controller.requests == requests_before + 1 and controller.runtime.activity.requested == 6, "A retomada da partida deve reaplicar o modo nativo na Activity atual")
	app.call("_on_device_orientation_changed", DisplayServer.SCREEN_REVERSE_LANDSCAPE)
	await process_frame
	app.call("_on_device_orientation_changed", DisplayServer.SCREEN_LANDSCAPE)
	await process_frame
	_expect(app.get("game") == game and app.get("screen") == &"match", "Trocar o sentido horizontal deve preservar a partida e a navegação")
	for ball: PoolSimulation.BallState in game.balls:
		_expect(ball.position.is_equal_approx(Vector2(positions[ball.number])), "A orientação não deve modificar a física das bolas")
	for size: Vector2i in [Vector2i(1600, 720), Vector2i(1280, 800)]:
		root.size = size
		root.content_scale_size = size
		for _frame in range(4):
			await process_frame
		var center := Vector2(330, 170)
		_expect(game._screen_to_table(game._table_to_screen(center)).is_equal_approx(center), "Touch e mira devem manter as coordenadas corretas após a alteração do viewport")
	var left := MobileUIPolicy.display_safe_margins(Vector2(1280, 720), Vector2(2400, 1080), Rect2(80, 0, 2320, 1080), false)
	var right := MobileUIPolicy.display_safe_margins(Vector2(1280, 720), Vector2(2400, 1080), Rect2(0, 0, 2320, 1080), false)
	_expect(left.x > 0.0 and is_zero_approx(left.z) and right.z > 0.0 and is_zero_approx(right.x), "A margem do recorte deve acompanhar o sentido horizontal")
	app.queue_free()
	await process_frame

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
