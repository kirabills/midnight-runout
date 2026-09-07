extends SceneTree

var failures: Array[String] = []

func _init() -> void:
	call_deferred(&"_run")

func _run() -> void:
	# O aparelho das fotos usa 1280x576 (20:9). O projeto conserva a referencia
	# 1280x720 e `expand` oferece 1600x720 logicos, como antes da regressao de DPI.
	root.size = Vector2i(1280, 576)
	root.content_scale_size = Vector2i(1280, 720)
	var app: Control = load("res://ui/main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	await process_frame
	app.call(&"show_main_menu")
	for _wait_frame in range(4):
		await process_frame
	var scroll := _find_named_type(app, "", ScrollContainer) as ScrollContainer
	var grid := app.find_child("MainMenuGrid", true, false) as GridContainer
	var top_bar := app.find_child("MainMenuTopBar", true, false) as HBoxContainer
	var footer := app.find_child("MainMenuFooter", true, false) as HBoxContainer
	var viewport_size: Vector2 = app.get_viewport_rect().size
	_expect(viewport_size.x >= 1500.0 and viewport_size.y >= 700.0, "A 20:9 Android screen must preserve the original 1280x720 logical reference with horizontal expansion")
	_expect(scroll != null, "The Android main menu must have a vertical scroll container")
	_expect(grid != null, "The Android main menu grid must exist")
	_expect(top_bar != null and _find_button(top_bar, "EQUIPAR") != null and _find_button(top_bar, "AJUSTES") != null, "Equipment and settings must stay in the upper header")
	_expect(footer != null and _find_button(footer, "CRÉDITOS") != null and _find_button(footer, "SAIR") != null, "Credits and exit must remain visible in the main menu footer")
	if scroll != null:
		var maximum_horizontal := scroll.get_h_scroll_bar().max_value - scroll.get_h_scroll_bar().page
		var maximum_vertical := scroll.get_v_scroll_bar().max_value - scroll.get_v_scroll_bar().page
		_expect(scroll.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED, "The Android main menu must disable horizontal scrolling")
		_expect(maximum_horizontal <= 0.5, "The Android main menu content must fit its visible width")
		_expect(maximum_vertical <= 0.5, "The complete main menu, including credits and exit, must fit without hidden rows")
		_expect(scroll.scroll_horizontal == 0, "The Android main menu must start at horizontal position zero")
	if grid != null:
		_expect(grid.columns == 3, "The 20:9 main menu must use three balanced columns")
		_expect(grid.get_global_rect().position.x >= -0.5, "The menu grid must not start outside the left edge")
		_expect(grid.get_global_rect().end.x <= viewport_size.x + 0.5, "The menu grid must not end outside the right edge")
	if footer != null:
		_expect(footer.get_global_rect().end.y <= viewport_size.y + 0.5, "Credits and exit must not be pushed below the Android viewport")
	app.call(&"show_match")
	for _wait_frame in range(8):
		await process_frame
	var table_slot := app.find_child("TablePlayArea", true, false) as Control
	_expect(table_slot != null, "The Android match must create the table play area")
	if table_slot != null:
		var table_rect := table_slot.get_global_rect()
		var game: Node = app.get("game")
		var simulation_area: Rect2 = game.get("_play_area")
		var render_scale: float = game.get("_render_scale")
		_expect(table_rect.position.x >= -0.5 and table_rect.end.x <= viewport_size.x + 0.5 and table_rect.position.y >= -0.5 and table_rect.end.y <= viewport_size.y + 0.5, "The table play area must remain inside the Android viewport")
		_expect(table_rect.size.x >= 900.0 and table_rect.size.y >= 500.0, "The table must recover the large play area used before the DPI regression")
		_expect(render_scale >= 0.9, "The rendered table must occupy most of the 20:9 screen")
		_expect(simulation_area.position.distance_to(table_rect.position) <= 2.0, "The rendered table must follow the final HUD slot instead of a transient layout: slot=%s simulation=%s" % [str(table_rect), str(simulation_area)])
	app.queue_free()
	await process_frame
	if failures.is_empty():
		print("MOBILE LAYOUT REGRESSION: PASS • 20:9 com cabeçalho, rodapé e mesa ampla")
		quit(0)
	else:
		for failure: String in failures:
			push_error(failure)
		quit(1)

func _find_named_type(node: Node, expected_name: String, target_type: Variant) -> Node:
	for child: Node in node.get_children():
		if is_instance_of(child, target_type) and (expected_name.is_empty() or child.name == expected_name):
			return child
		var nested := _find_named_type(child, expected_name, target_type)
		if nested != null:
			return nested
	return null

func _find_button(node: Node, expected_text: String) -> Button:
	if node is Button and (node as Button).text == expected_text:
		return node as Button
	for child: Node in node.get_children():
		var result: Button = _find_button(child, expected_text)
		if result != null:
			return result
	return null

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
