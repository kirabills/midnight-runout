extends Node

var _target: Control
var _text_template := "%s"
var _accessibility_template := ""
var _formatted := false

func configure(target: Control, text_template: String = "%s", formatted: bool = false, accessibility_template: String = "") -> void:
	_target = target
	_text_template = text_template
	_accessibility_template = accessibility_template
	_formatted = formatted
	if is_inside_tree():
		_connect_and_refresh()

func _ready() -> void:
	_connect_and_refresh()

func _connect_and_refresh() -> void:
	var profile_manager := get_node_or_null("/root/PlayerProfileManager")
	var callback := Callable(self, "_on_runtime_profile_applied")
	if profile_manager != null and not profile_manager.is_connected(&"runtime_profile_applied", callback):
		profile_manager.connect(&"runtime_profile_applied", callback)
	var save_service := get_node_or_null("/root/SaveService")
	if save_service != null:
		var game_state: Variant = save_service.get("data")
		if game_state is Dictionary:
			_update_amount(int(game_state.get("coins", 0)))

func _on_runtime_profile_applied(game_state: Dictionary) -> void:
	_update_amount(int(game_state.get("coins", 0)))

func _update_amount(amount: int) -> void:
	if not is_instance_valid(_target):
		return
	var rendered_amount := _format_number(amount) if _formatted else str(amount)
	var rendered_text := _text_template % rendered_amount
	if _target is Label:
		(_target as Label).text = rendered_text
	elif _target is BaseButton:
		var target_button := _target as BaseButton
		target_button.text = rendered_text
		if not _accessibility_template.is_empty():
			target_button.accessibility_name = _accessibility_template % rendered_amount

func _format_number(value: int) -> String:
	var source := str(absi(value))
	var chunks: Array[String] = []
	while source.length() > 3:
		chunks.push_front(source.right(3))
		source = source.left(source.length() - 3)
	chunks.push_front(source)
	var rendered := ".".join(PackedStringArray(chunks))
	return "-%s" % rendered if value < 0 else rendered
