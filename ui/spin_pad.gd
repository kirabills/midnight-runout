class_name SpinPad
extends Control

signal value_changed(value: Vector2)

var value := Vector2.ZERO
var _touch_index: int = -1
var _mouse_restore_position := Vector2.ZERO
var _virtual_mouse_position := Vector2.ZERO

func _ready() -> void:
	custom_minimum_size = Vector2(220, 220)
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()

func _exit_tree() -> void:
	_release_mouse_lock()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_touch_index = -1
		_release_mouse_lock()

func set_value(new_value: Vector2) -> void:
	value = new_value.limit_length(1.0)
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_touch_index = touch.index
			_update_from_event_position(touch.position)
		elif touch.index == _touch_index:
			_update_from_event_position(touch.position)
			_touch_index = -1
	elif event is InputEventScreenDrag and (event as InputEventScreenDrag).index == _touch_index:
		_update_from_event_position((event as InputEventScreenDrag).position)
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var mouse_button := event as InputEventMouseButton
		if mouse_button.pressed:
			_touch_index = 999
			_update_from_event_position(mouse_button.position)
			_virtual_mouse_position = size * 0.5 + Vector2(value.x, -value.y) * minf(size.x, size.y) * 0.42
			_lock_mouse(mouse_button.global_position)
		elif _touch_index == 999:
			_touch_index = -1
			_release_mouse_lock()
	elif event is InputEventMouseMotion and _touch_index == 999:
		var motion := event as InputEventMouseMotion
		if DisplayServer.get_name() == "headless":
			_update_from_event_position(motion.position)
		else:
			_virtual_mouse_position += motion.relative
			_update_from_local_position(_virtual_mouse_position)

func _lock_mouse(global_mouse_position: Vector2) -> void:
	if DisplayServer.get_name() == "headless":
		return
	_mouse_restore_position = global_mouse_position
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _release_mouse_lock() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		Input.warp_mouse(_mouse_restore_position)

func _update_from_event_position(event_position: Vector2) -> void:
	# Eventos GUI normalmente chegam em coordenadas locais; o fallback cobre touch
	# de plataformas que ainda os entregam em coordenadas de viewport.
	var local_position := event_position
	if not Rect2(Vector2.ZERO, size).grow(24.0).has_point(local_position):
		local_position = event_position - global_position
	_update_from_local_position(local_position)

func _update_from_local_position(local_position: Vector2) -> void:
	var radius := minf(size.x, size.y) * 0.42
	var normalized := (local_position - size * 0.5) / radius
	value = Vector2(normalized.x, -normalized.y).limit_length(1.0)
	value_changed.emit(value)
	queue_redraw()

func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.42
	draw_circle(center, radius + 7.0, Color("#37dce8"))
	draw_circle(center, radius, Color("#f2f1ec"))
	draw_arc(center, radius * 0.67, 0, TAU, 48, Color(0.25, 0.28, 0.35, 0.25), 2.0)
	draw_line(center - Vector2(radius * 0.65, 0), center + Vector2(radius * 0.65, 0), Color(0.2, 0.22, 0.3, 0.2), 2.0)
	draw_line(center - Vector2(0, radius * 0.65), center + Vector2(0, radius * 0.65), Color(0.2, 0.22, 0.3, 0.2), 2.0)
	var marker := center + Vector2(value.x, -value.y) * radius
	draw_circle(marker, 14.0, Color("#9f43de"))
	draw_circle(marker, 7.0, Color("#f4ca58"))
