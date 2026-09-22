class_name TouchHSlider
extends HSlider

## O HSlider depende da emulação touch->mouse em algumas plataformas. Este
## controle trata o dedo diretamente para que o volume responda mesmo quando
## está dentro de um ScrollContainer no Android.
var _touch_index: int = -1

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and _touch_index == -1:
			_touch_index = touch.index
			_set_value_from_local_x(touch.position.x)
			accept_event()
		elif not touch.pressed and touch.index == _touch_index:
			_set_value_from_local_x(touch.position.x)
			_touch_index = -1
			accept_event()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _touch_index:
			_set_value_from_local_x(drag.position.x)
			accept_event()

func _set_value_from_local_x(local_x: float) -> void:
	if not editable or size.x <= 1.0:
		return
	var normalized_ratio := clampf(local_x / size.x, 0.0, 1.0)
	value = lerpf(float(min_value), float(max_value), normalized_ratio)
