extends ScrollContainer

## Arrasto direto para listas no Android. O evento so e consumido depois do
## limiar, entao um toque curto ainda aciona os botoes dentro da lista.
const TOUCH_DEADZONE := 7.0

var _touch_index: int = -1
var _touch_start := Vector2.ZERO
var _dragging := false

func _ready() -> void:
	set_process_input(true)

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
