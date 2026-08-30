extends SceneTree

var failures: Array[String] = []

func _init() -> void:
	call_deferred(&"_run")

func _run() -> void:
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
		var save_button := _find_button(modal, String(TranslationServer.translate(&"save_close")))
		_expect(save_button != null, "The settings flow must expose a save-and-close action")
		if save_button != null:
			save_button.pressed.emit()
			await process_frame
			_expect(app.get("modal") == null, "Saving settings must close the modal")
	if failures.is_empty():
		print("Midnight Runout UI flow: PASS (settings open, scroll, save and close)")
		quit(0)
	else:
		for failure: String in failures:
			push_error(failure)
		quit(1)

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
