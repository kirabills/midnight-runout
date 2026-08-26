extends ScrollContainer

## Arrasto direto para listas no Android. O evento so e consumido depois do
## limiar, entao um toque curto ainda aciona os botoes dentro da lista.
const TOUCH_DEADZONE := 7.0

var _touch_index: int = -1
var _touch_start := Vector2.ZERO
var _dragging := false
var _scrollbars_hidden := true

func _ready() -> void:
	set_process_input(true)
	_apply_scrollbar_visibility.call_deferred()

func set_scrollbars_hidden(hidden: bool) -> void:
	_scrollbars_hidden = hidden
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
		if touch.pressed and _touch_index == -1 and get_global_rect().has_point(touch.position):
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
		scroll_horizontal -= int(round(drag.relative.x))
		scroll_vertical -= int(round(drag.relative.y))
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var mouse_button := event as InputEventMouseButton
		if not mouse_button.pressed or not get_global_rect().has_point(mouse_button.position):
			return
		if horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED and vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED:
			if mouse_button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				scroll_horizontal += 92
				get_viewport().set_input_as_handled()
			elif mouse_button.button_index == MOUSE_BUTTON_WHEEL_UP:
				scroll_horizontal -= 92
				get_viewport().set_input_as_handled()
