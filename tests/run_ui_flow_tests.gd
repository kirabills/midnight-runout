extends SceneTree

var failures: Array[String] = []

func _init() -> void:
	call_deferred(&"_run")

func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	var main_scene: PackedScene = load("res://ui/main.tscn")
	var app: Control = main_scene.instantiate()
	root.add_child(app)
	await process_frame
	await process_frame
	app.call(&"show_settings")
	await process_frame
	var modal: Control = app.get("modal")
	_expect(modal != null, "Opening settings must create a modal")
	if modal != null:
		var scroll := _find_first(modal, ScrollContainer) as ScrollContainer
		_expect(scroll != null and scroll.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED, "Settings must remain vertically scrollable on short Android screens")
		var music_toggle := modal.find_child("MusicEnabledToggle", true, false) as CheckButton
		var music_slider := modal.find_child("MusicVolumeSlider", true, false) as HSlider
		_expect(music_toggle != null, "Settings must expose a background music on/off option")
		_expect(music_slider != null and music_slider.min_value == 0.0 and music_slider.max_value == 100.0, "Settings must expose an adjustable music volume")
		var save_button := _find_button(modal, String(TranslationServer.translate(&"save_close")))
		_expect(save_button != null, "The settings flow must expose a save-and-close action")
		if save_button != null:
			save_button.pressed.emit()
			await process_frame
			_expect(app.get("modal") == null, "Saving settings must close the modal")
	var fitted_dialog := app.call(&"_modal_panel", Vector2(560, 610)) as PanelContainer
	var fitted_scroll := ScrollContainer.new()
	fitted_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	fitted_dialog.add_child(fitted_scroll)
	var fitted_content := VBoxContainer.new()
	fitted_content.custom_minimum_size.y = 260.0
	fitted_scroll.add_child(fitted_content)
	await process_frame
	await process_frame
	await process_frame
	_expect(fitted_dialog.size.y < 400.0, "Short dialogs must shrink instead of leaving a large empty bottom margin")
	_expect(is_equal_approx(fitted_dialog.anchor_top, 0.5) and is_equal_approx(fitted_dialog.anchor_bottom, 0.5) and absf(fitted_dialog.offset_top + fitted_dialog.size.y * 0.5) < 1.0, "Dialogs must remain anchored and vertically centered")
	_expect(fitted_content.alignment == BoxContainer.ALIGNMENT_CENTER and fitted_content.size_flags_vertical == Control.SIZE_EXPAND_FILL, "Scrollable dialog content must remain centered when it is shorter than the viewport")
	app.call(&"_close_modal")
	app.call(&"show_main_menu")
	await process_frame
	await process_frame
	var main_menu_grid := app.find_child("MainMenuGrid", true, false) as GridContainer
	_expect(main_menu_grid != null, "The main menu grid must exist")
	if main_menu_grid != null:
		var main_menu_root := main_menu_grid.get_parent() as VBoxContainer
		_expect(main_menu_root != null and main_menu_root.alignment == BoxContainer.ALIGNMENT_CENTER and main_menu_root.size_flags_vertical == Control.SIZE_EXPAND_FILL, "Short full-screen menus must be vertically centered")
		for menu_node: Node in main_menu_grid.get_children():
			var menu_button := menu_node as Button
			_expect(menu_button != null and menu_button.icon != null, "Every main menu destination must use a meaningful vector icon")
			if menu_button != null:
				_expect(not menu_button.text.contains("›") and not menu_button.text.contains("→"), "Menu labels must not use text arrows as substitute icons")
	var main_menu_scroll := _find_first(app, ScrollContainer) as ScrollContainer
	_expect(main_menu_scroll != null and main_menu_scroll.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED, "The main menu must never pan horizontally on Android")
	if main_menu_scroll != null:
		var horizontal_start := main_menu_scroll.scroll_horizontal
		var horizontal_drag := InputEventScreenDrag.new()
		horizontal_drag.index = 0
		horizontal_drag.position = main_menu_scroll.get_global_rect().get_center()
		horizontal_drag.relative = Vector2(-180, 0)
		main_menu_scroll.call(&"_apply_drag_delta", horizontal_drag.relative)
		_expect(main_menu_scroll.scroll_horizontal == horizontal_start, "Horizontal drags must not move the main menu")
	app.call(&"show_profile_editor")
	await process_frame
	await process_frame
	var player_name_input := app.find_child("PlayerNameInput", true, false) as LineEdit
	_expect(player_name_input != null, "The player profile must expose its name input")
	if player_name_input != null:
		_expect(player_name_input.virtual_keyboard_enabled and bool(player_name_input.get_meta("android_keyboard_configured", false)), "Every player name input must explicitly configure the Android virtual keyboard")
		app.call(&"_request_android_text_keyboard", player_name_input)
		await process_frame
		_expect(player_name_input.has_focus(), "Touching the player name input must give it focus before opening the Android keyboard")
	app.call(&"show_lan_lobby")
	await process_frame
	await process_frame
	var room_code_input := _find_first(app, LineEdit) as LineEdit
	_expect(room_code_input != null and room_code_input.virtual_keyboard_enabled and bool(room_code_input.get_meta("android_keyboard_configured", false)), "The online room-code input must use the same Android keyboard contract")
	app.call(&"show_modes")
	await process_frame
	await process_frame
	var modes_scroll := _find_first(app, ScrollContainer) as ScrollContainer
	_expect(modes_scroll != null, "Special modes must expose a scroll container")
	if modes_scroll != null:
		var maximum_scroll: int = roundi(modes_scroll.get_v_scroll_bar().max_value - modes_scroll.get_v_scroll_bar().page)
		_expect(maximum_scroll > 0, "Special modes content must overflow inside the scrollable area")
		var scroll_rect: Rect2 = modes_scroll.get_global_rect()
		var start: Vector2 = scroll_rect.position + Vector2(scroll_rect.size.x * 0.5, minf(110.0, scroll_rect.size.y * 0.3))
		var touch_down := InputEventScreenTouch.new()
		touch_down.index = 0
		touch_down.position = start
		touch_down.pressed = true
		root.get_viewport().push_input(touch_down, true)
		for step in range(3):
			var drag := InputEventScreenDrag.new()
			drag.index = 0
			drag.relative = Vector2(0, -48)
			drag.position = start + Vector2(0, -48 * (step + 1))
			root.get_viewport().push_input(drag, true)
			await process_frame
		var touch_up := InputEventScreenTouch.new()
		touch_up.index = 0
		touch_up.position = start + Vector2(0, -144)
		touch_up.pressed = false
		root.get_viewport().push_input(touch_up, true)
		await process_frame
		_expect(modes_scroll.scroll_vertical > 0, "A vertical Android drag must scroll the special modes list")
		modes_scroll.scroll_vertical = 0
		var wheel := InputEventMouseButton.new()
		wheel.position = start
		wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
		wheel.pressed = true
		root.get_viewport().push_input(wheel, true)
		await process_frame
		_expect(modes_scroll.scroll_vertical > 0, "The mouse wheel must scroll the special modes list on PC")
		modes_scroll.scroll_vertical = 0
		var mouse_down := InputEventMouseButton.new()
		mouse_down.position = start
		mouse_down.button_index = MOUSE_BUTTON_LEFT
		mouse_down.pressed = true
		root.get_viewport().push_input(mouse_down, true)
		var mouse_drag := InputEventMouseMotion.new()
		mouse_drag.position = start + Vector2(0, -120)
		mouse_drag.relative = Vector2(0, -120)
		root.get_viewport().push_input(mouse_drag, true)
		await process_frame
		var mouse_up := InputEventMouseButton.new()
		mouse_up.position = mouse_drag.position
		mouse_up.button_index = MOUSE_BUTTON_LEFT
		mouse_up.pressed = false
		root.get_viewport().push_input(mouse_up, true)
		await process_frame
		_expect(modes_scroll.scroll_vertical > 0, "Click-dragging anywhere below the header must scroll the special modes list on PC")
	app.call(&"show_regions")
	for wait_frame in range(8):
		await process_frame
	var regions_scroll := _find_first(app, ScrollContainer) as ScrollContainer
	_expect(regions_scroll != null, "Story chapter selection must expose a scroll container")
	if regions_scroll != null:
		var regions_maximum_scroll: int = roundi(regions_scroll.get_v_scroll_bar().max_value - regions_scroll.get_v_scroll_bar().page)
		_expect(regions_maximum_scroll > 0, "Story chapters must overflow inside their scrollable area")
		var regions_wheel := InputEventMouseButton.new()
		regions_wheel.position = regions_scroll.get_global_rect().get_center()
		regions_wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
		regions_wheel.pressed = true
		root.get_viewport().push_input(regions_wheel, true)
		await process_frame
		_expect(regions_scroll.scroll_vertical > 0, "The story chapter menu must scroll with the mouse wheel")
	root.size = Vector2i(800, 480)
	root.content_scale_size = Vector2i(800, 480)
	await process_frame
	app.call(&"show_region_story", GameContent.REGIONS[0])
	for wait_frame in range(8):
		await process_frame
	var rivals_scroll := _find_first(app, ScrollContainer) as ScrollContainer
	_expect(rivals_scroll != null, "Story rival selection must expose a scroll container")
	if rivals_scroll != null:
		_expect(rivals_scroll.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED, "Story rival cards must remain vertically scrollable whenever their content exceeds the screen")
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	await process_frame
	app.call(&"show_coin_store")
	await process_frame
	await process_frame
	_expect(app.get("screen") == &"coin_store", "The coin store must open without script warnings")
	var original_window_size := root.size
	var original_content_size := root.content_scale_size
	for viewport_size: Vector2i in [Vector2i(800, 600), Vector2i(1280, 720)]:
		root.size = viewport_size
		root.content_scale_size = viewport_size
		await process_frame
		app.call(&"show_customization", "table")
		await process_frame
		await process_frame
		_expect(app.get("screen") == &"customization", "Customization must open in compact and wide layouts")
	root.size = original_window_size
	root.content_scale_size = original_content_size
	app.set("current_mode", &"quick_match")
	app.call(&"show_match")
	await process_frame
	await process_frame
	var match_game: PoolSimulation = app.get("game")
	var left_arrow: Button = app.get("aim_left_button")
	var right_arrow: Button = app.get("aim_right_button")
	var player_ring: Control = app.get("_player_turn_ring")
	var rival_ring: Control = app.get("_rival_turn_ring")
	_expect(match_game != null and left_arrow != null and right_arrow != null, "A real match must create both aim arrows")
	_expect(player_ring != null and rival_ring != null, "A competitive match must show its shot clock rings on the avatars")
	if match_game != null and player_ring != null:
		app.call(&"_close_modal")
		match_game.paused = false
		match_game.turn_clock_changed.emit(5, 24, 0)
		await process_frame
		_expect(app.get("_match_clock_seconds") == 5, "The shot clock HUD must sync remaining seconds")
		match_game._lag_active = false
		match_game._opening_draw_visible = false
		match_game._shot_active = false
		match_game.rules.current_player = 0
		match_game._start_turn_clock(0, 20)
		match_game._process_turn_clock(20.1)
		_expect(match_game.rules.current_player == 1 and match_game.controls_locked, "A real match timeout must immediately pass control from the player to the rival")
		_expect(app.get("_match_clock_seconds") == 0, "The HUD must visibly reach zero when a shot expires")
		match_game._ai_analysis_token += 1
	if match_game != null and left_arrow != null and right_arrow != null:
		app.call(&"_close_modal")
		match_game.paused = false
		match_game._opening_draw_visible = false
		match_game._opening_placement_active = false
		match_game.ball_in_hand = false
		match_game.rules.current_player = 0
		match_game.controls_locked = false
		match_game.status_changed.emit(&"status_your_turn")
		await process_frame
		_expect(not left_arrow.disabled and not right_arrow.disabled, "Both aim arrows must be enabled whenever it is the local player's turn")
		match_game.controls_locked = true
		match_game.status_changed.emit(&"status_ai_thinking")
		await process_frame
		_expect(left_arrow.disabled and right_arrow.disabled, "Both aim arrows must remain disabled while the rival controls the table")
		match_game.controls_locked = false
		match_game.turn_changed.emit(0, &"group_open")
		await process_frame
		_expect(not left_arrow.disabled and not right_arrow.disabled, "A turn-change event must immediately restore both aim arrows")
	if failures.is_empty():
		print("Midnight Runout UI flow: PASS (Android keyboard, aim arrows, shot clock, semantic icons, responsive menus and scrolling)")
	else:
		for failure: String in failures:
			push_error(failure)
	var audio_service: Node = root.get_node("AudioService")
	audio_service.stop_all()
	audio_service.stop_tick()
	for child: Node in audio_service.get_children():
		if child is AudioStreamPlayer:
			(child as AudioStreamPlayer).stream = null
	app.free()
	await process_frame
	await create_timer(0.25).timeout
	quit(0 if failures.is_empty() else 1)

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func _find_first(node: Node, target_type: Variant) -> Node:
	for child: Node in node.get_children():
		if is_instance_of(child, target_type):
			return child
		var nested := _find_first(child, target_type)
		if nested != null:
			return nested
	return null

func _find_button(node: Node, expected_text: String) -> Button:
	for child: Node in node.get_children():
		if child is Button and (child as Button).text == expected_text:
			return child as Button
		var nested := _find_button(child, expected_text)
		if nested != null:
			return nested
	return null
