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
	await create_timer(1.35).timeout
	app.call(&"show_main_menu")
	for _wait_frame in range(4):
		await process_frame
	var grid := app.find_child("MainMenuGrid", true, false) as GridContainer
	var play_button := app.find_child("MainPlayButton", true, false) as Button
	var top_bar := app.find_child("MainMenuTopBar", true, false) as HBoxContainer
	var navigation := app.find_child("MainMenuNavigation", true, false) as GridContainer
	var viewport_size: Vector2 = app.get_viewport_rect().size
	_expect(viewport_size.x >= 1500.0 and viewport_size.y >= 700.0, "A 20:9 Android screen must preserve the original 1280x720 logical reference with horizontal expansion")
	_expect(grid != null, "The Android main menu grid must exist")
	_expect(top_bar != null, "Player identity, progression, economy and settings must stay in the upper header")
	_expect(play_button != null and play_button.size.y >= 100.0, "The primary PLAY action must dominate the Android home screen")
	_expect(navigation != null, "The primary destination navigation must remain visible on the main menu")
	if navigation != null:
		_expect(_find_button(navigation, "INÍCIO") != null, "Home must remain a top-level destination")
		_expect(_find_button(navigation, "COMPETIR") != null, "Individual competition must remain a top-level destination")
		_expect(_find_button(navigation, "MISSÕES") != null, "Missions must remain a top-level destination")
		_expect(_find_button(navigation, "INVENTÁRIO") != null, "Inventory must remain an independent top-level destination")
		_expect(_find_button(navigation, "LOJA") != null, "Shop must remain a top-level destination")
		_expect(_find_button(navigation, "ROLETA") != null, "Roulette must remain a top-level destination")
		_expect(_find_button(navigation, "PERFIL") != null, "Profile must remain a top-level destination")
	if grid != null:
		_expect(grid.columns == 2, "The home shortcuts must use the same two-column hierarchy as the reference layout")
		_expect(grid.size_flags_vertical == Control.SIZE_EXPAND_FILL, "The Android menu grid must consume the available vertical space")
		_expect(grid.get_global_rect().position.x >= -0.5, "The menu grid must not start outside the left edge")
		_expect(grid.get_global_rect().end.x <= viewport_size.x + 0.5, "The menu grid must not end outside the right edge")
		for menu_node: Node in grid.get_children():
			var menu_button := menu_node as Button
			_expect(menu_button != null and menu_button.size.y >= 76.0, "Every Android menu shortcut must provide a large touch surface")
	if navigation != null:
		_expect(navigation.get_global_rect().end.y <= viewport_size.y + 0.5, "Primary destinations must not be pushed below the Android viewport")
		_expect(viewport_size.y - navigation.get_global_rect().end.y <= 50.0, "Primary destinations must stay near the lower safe edge")
		for navigation_node: Node in navigation.get_children():
			var navigation_button := navigation_node as Button
			_expect(navigation_button != null and navigation_button.size.y >= 66.0, "Bottom destinations must retain large Android touch targets")
	app.call(&"show_shop", "", "cosmetics")
	await create_timer(1.35).timeout
	for _shop_layout_frame in range(4):
		await process_frame
	var shop_navigation := app.find_child("MainMenuNavigation", true, false) as GridContainer
	var shop_scroll := app.find_child("ShopScreenScroll", true, false) as ScrollContainer
	_expect(shop_scroll != null, "The shop content must scroll independently from its fixed bottom navigation")
	_expect(shop_navigation != null and shop_navigation.get_global_rect().end.y <= viewport_size.y + 0.5, "The shop bottom navigation must remain entirely inside the Android viewport")
	if shop_navigation != null:
		_expect(_find_button(shop_navigation, "MISSÕES") != null and _find_button(shop_navigation, "ROLETA") != null, "Missions and roulette must remain directly visible in the Android shop navigation")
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
		print("MOBILE LAYOUT REGRESSION: PASS • 20:9 com cabeçalho, navegação e mesa ampla")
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
