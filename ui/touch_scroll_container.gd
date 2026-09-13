extends ScrollContainer

## Arrasto direto para listas no Android. O evento so e consumido depois do
## limiar, entao um toque curto ainda aciona os botoes dentro da lista.
const TOUCH_DEADZONE := 7.0
const WHEEL_SCROLL_STEP := 92

var _touch_index: int = -1
var _touch_start := Vector2.ZERO
var _dragging := false
var _mouse_pressed := false
var _mouse_start := Vector2.ZERO
var _mouse_dragging := false
var _scrollbars_hidden := true

func _ready() -> void:
	set_process_input(true)
	_apply_scrollbar_visibility.call_deferred()

func set_scrollbars_hidden(should_hide: bool) -> void:
	_scrollbars_hidden = should_hide
	_apply_scrollbar_visibility.call_deferred()

func _apply_scrollbar_visibility() -> void:
	for scrollbar in [get_h_scroll_bar(), get_v_scroll_bar()]:
		if scrollbar == null:
			continue
		scrollbar.self_modulate = Color(1, 1, 1, 0 if _scrollbars_hidden else 1)
		scrollbar.mouse_filter = Control.MOUSE_FILTER_IGNORE if _scrollbars_hidden else Control.MOUSE_FILTER_STOP

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and _touch_index == -1 and get_global_rect().has_point(touch.position) and not _is_over_interactive_range(touch.position):
			_touch_index = touch.index
			_touch_start = touch.position
			_dragging = false
		elif not touch.pressed and touch.index == _touch_index:
			if _dragging:
				get_viewport().set_input_as_handled()
			_touch_index = -1
			_dragging = false
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index != _touch_index:
			return
		if not _dragging and drag.position.distance_to(_touch_start) >= TOUCH_DEADZONE:
			_dragging = true
		if not _dragging:
			return
		_apply_drag_delta(drag.relative)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if not _mouse_pressed:
			return
		if not _mouse_dragging and motion.position.distance_to(_mouse_start) >= TOUCH_DEADZONE:
			_mouse_dragging = true
		if not _mouse_dragging:
			return
		_apply_drag_delta(motion.relative)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var mouse_button := event as InputEventMouseButton
		if mouse_button.button_index == MOUSE_BUTTON_LEFT:
			if mouse_button.pressed and get_global_rect().has_point(mouse_button.position) and not _is_over_visible_scrollbar(mouse_button.position) and not _is_over_interactive_range(mouse_button.position):
				_mouse_pressed = true
				_mouse_start = mouse_button.position
				_mouse_dragging = false
			elif not mouse_button.pressed and _mouse_pressed:
				if _mouse_dragging:
					get_viewport().set_input_as_handled()
				_mouse_pressed = false
				_mouse_dragging = false
			return
		if not mouse_button.pressed or not get_global_rect().has_point(mouse_button.position):
			return
		if vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
			var previous_vertical := scroll_vertical
			if mouse_button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				scroll_vertical += WHEEL_SCROLL_STEP
			elif mouse_button.button_index == MOUSE_BUTTON_WHEEL_UP:
				scroll_vertical -= WHEEL_SCROLL_STEP
			if scroll_vertical != previous_vertical:
				get_viewport().set_input_as_handled()
		elif horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
			var previous_horizontal := scroll_horizontal
			if mouse_button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				scroll_horizontal += WHEEL_SCROLL_STEP
			elif mouse_button.button_index == MOUSE_BUTTON_WHEEL_UP:
				scroll_horizontal -= WHEEL_SCROLL_STEP
			if scroll_horizontal != previous_horizontal:
				get_viewport().set_input_as_handled()

func _apply_drag_delta(relative: Vector2) -> void:
	var horizontal_enabled := horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED
	var vertical_enabled := vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED
	if horizontal_enabled and vertical_enabled:
		# Uma lista vertical que ganhou poucos pixels extras por arredondamento nao
		# deve passear para os lados durante o gesto principal do usuario.
		if absf(relative.x) > absf(relative.y):
			scroll_horizontal -= roundi(relative.x)
		else:
			scroll_vertical -= roundi(relative.y)
	elif horizontal_enabled:
		scroll_horizontal -= roundi(relative.x)
	elif vertical_enabled:
		scroll_vertical -= roundi(relative.y)

func _is_over_visible_scrollbar(screen_position: Vector2) -> bool:
	if _scrollbars_hidden:
		return false
	for scrollbar: ScrollBar in [get_h_scroll_bar(), get_v_scroll_bar()]:
		if scrollbar.visible and scrollbar.get_global_rect().has_point(screen_position):
			return true
	return false

func _is_over_interactive_range(screen_position: Vector2) -> bool:
	return _range_at_position(self, screen_position)

func _range_at_position(node: Node, screen_position: Vector2) -> bool:
	for child: Node in node.get_children():
		var control := child as Control
		if control != null and control.visible and control.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			if control is Range and not control is ScrollBar and control.get_global_rect().has_point(screen_position):
				return true
		if _range_at_position(child, screen_position):
			return true
	return false
