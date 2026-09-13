extends SceneTree

var failures: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var app: Control = load("res://ui/main.tscn").instantiate()
	root.add_child(app)
	await create_timer(1.8).timeout
	var max_build_us := 0
	for dimensions: Vector2i in [Vector2i(1280, 720), Vector2i(800, 480), Vector2i(844, 390)]:
		root.size = dimensions
		root.content_scale_size = dimensions
		app.show_missions()
		await process_frame
		var view: Node = _find_view(app)
		for category: String in ["daily", "weekly", "monthly", "achievements"]:
			var started: int = Time.get_ticks_usec()
			view.tab_buttons[category].pressed.emit()
			max_build_us = maxi(max_build_us, Time.get_ticks_usec() - started)
			await process_frame
			await process_frame
			check(view.category == category, "Tab navigation failed")
			check(view.size.x <= dimensions.x, "Content overflows viewport")
			for key: String in view.tab_buttons:
				check(view.tab_buttons[key].size.y >= 48.0, "Touch target is too small")
		await create_timer(0.4).timeout
		var scroll := _find_scroll_ancestor(view)
		check(scroll != null, "Mission content must remain inside a touch scroll container")
		if scroll == null:
			continue
		check(scroll.get_v_scroll_bar().max_value > scroll.get_v_scroll_bar().page, "Achievements must scroll")
		var start: Vector2 = scroll.get_global_rect().get_center()
		var touch := InputEventScreenTouch.new()
		touch.index = 0
		touch.position = start
		touch.pressed = true
		root.push_input(touch, true)
		var drag := InputEventScreenDrag.new()
		drag.index = 0
		drag.position = start - Vector2(0, 130)
		drag.relative = Vector2(0, -130)
		root.push_input(drag, true)
		touch.pressed = false
		touch.position = drag.position
		root.push_input(touch, true)
		await process_frame
		check(scroll.scroll_vertical > 0, "Touch scrolling failed")
		app.show_main_menu()
		await process_frame
	print("MISSION_UI: %d failures; max tab construction %.2f ms; memory %.1f MiB (desktop)" % [failures.size(), float(max_build_us) / 1000.0, float(Performance.get_monitor(Performance.MEMORY_STATIC)) / 1048576.0])
	app.free()
	await process_frame
	await create_timer(0.1).timeout
	quit(0 if failures.is_empty() else 1)

func check(value: bool, message: String) -> void:
	if not value:
		failures.append(message)
		push_error(message)

func _find_scroll_ancestor(node: Node) -> ScrollContainer:
	var ancestor := node.get_parent()
	while ancestor != null:
		if ancestor is ScrollContainer:
			return ancestor as ScrollContainer
		ancestor = ancestor.get_parent()
	return null

func _find_view(node: Node) -> Node:
	if node.get_script() != null and node.get_script().resource_path == "res://ui/mission_screen.gd":
		return node
	for child: Node in node.get_children():
		var found := _find_view(child)
		if found != null:
			return found
	return null



