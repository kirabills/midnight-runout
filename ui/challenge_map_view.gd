class_name ChallengeMapView
extends Control

signal node_selected(node_id: String)

const WORLD_SIZE := Vector2(1000.0, 540.0)
const NODE_RADIUS := 27.0
const HIT_RADIUS := 34.0
const COLOR_LOCKED := Color("#30354b")
const COLOR_COMPLETED := Color("#53dca2")
const COLOR_AVAILABLE := Color("#54e8f5")
const COLOR_SKIPPED := Color("#202435")

var map_data: Dictionary = {}
var completed: Array = []
var available: Array[String] = []
var zoom := 1.0
var pan := Vector2.ZERO
var _drag_touch := -1
var _drag_last := Vector2.ZERO
var _drag_distance := 0.0
var _pulse := 0.0
var _pulse_accumulator := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	set_process(true)

func configure(value: Dictionary, completed_ids: Array, available_ids: Array[String]) -> void:
	map_data = value.duplicate(true)
	completed = completed_ids.duplicate()
	available = available_ids.duplicate()
	zoom = 1.0
	pan = Vector2.ZERO
	queue_redraw()

func zoom_in() -> void:
	zoom = clampf(zoom + 0.15, 0.72, 1.45)
	queue_redraw()

func zoom_out() -> void:
	zoom = clampf(zoom - 0.15, 0.72, 1.45)
	queue_redraw()

func center_map() -> void:
	pan = Vector2.ZERO
	zoom = 1.0
	queue_redraw()

func _process(delta: float) -> void:
	if available.is_empty():
		return
	_pulse_accumulator += delta
	if _pulse_accumulator < 0.05:
		return
	_pulse_accumulator = 0.0
	_pulse = fmod(_pulse + 0.12, TAU)
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		if touch.pressed and _drag_touch == -1:
			_drag_touch = touch.index
			_drag_last = touch.position
			_drag_distance = 0.0
		elif not touch.pressed and touch.index == _drag_touch:
			if _drag_distance < 14.0:
				_select_at(touch.position)
			_drag_touch = -1
		accept_event()
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event
		if drag.index == _drag_touch:
			pan += drag.position - _drag_last
			_drag_distance += drag.position.distance_to(_drag_last)
			_drag_last = drag.position
			_clamp_pan()
			queue_redraw()
			accept_event()
	elif event is InputEventMouseButton:
		var button: InputEventMouseButton = event
		if button.button_index == MOUSE_BUTTON_WHEEL_UP and button.pressed:
			zoom_in()
		elif button.button_index == MOUSE_BUTTON_WHEEL_DOWN and button.pressed:
			zoom_out()
		elif button.button_index == MOUSE_BUTTON_LEFT:
			if button.pressed:
				_drag_touch = -2
				_drag_last = button.position
				_drag_distance = 0.0
			else:
				if _drag_touch == -2 and _drag_distance < 8.0:
					_select_at(button.position)
				_drag_touch = -1
			accept_event()
	elif event is InputEventMouseMotion and _drag_touch == -2:
		var motion: InputEventMouseMotion = event
		pan += motion.position - _drag_last
		_drag_distance += motion.position.distance_to(_drag_last)
		_drag_last = motion.position
		_clamp_pan()
		queue_redraw()
		accept_event()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#080b17"), true)
	var accent := Color(String(Dictionary(map_data.get("theme", {})).get("color", "#54e8f5")))
	for line_index in range(9):
		var x := float(line_index) / 8.0 * size.x
		draw_line(Vector2(x, 0), Vector2(x, size.y), Color(accent, 0.025), 1.0)
	for edge_value: Variant in map_data.get("edges", []):
		if not edge_value is Array or edge_value.size() != 2:
			continue
		var source: Dictionary = _node(String(edge_value[0]))
		var target: Dictionary = _node(String(edge_value[1]))
		if source.is_empty() or target.is_empty():
			continue
		var source_id: String = String(source.id)
		var target_id: String = String(target.id)
		var active: bool = completed.has(source_id) and (available.has(target_id) or completed.has(target_id))
		var color := Color(accent, 0.85) if active else Color("#343a51")
		draw_line(_screen_position(source), _screen_position(target), color, 4.0 if active else 2.0, true)
	for node_value: Variant in map_data.get("nodes", []):
		if node_value is Dictionary:
			_draw_node(node_value, accent)

func _draw_node(node: Dictionary, accent: Color) -> void:
	var center := _screen_position(node)
	var node_id: String = String(node.get("id", ""))
	var kind: String = String(node.get("kind", "challenge"))
	var frontier_layer := 99
	for available_id: String in available:
		var available_node: Dictionary = _node(available_id)
		if not available_node.is_empty():
			frontier_layer = mini(frontier_layer, int(available_node.get("layer", 99)))
	var state := "completed" if completed.has(node_id) else ("available" if available.has(node_id) else ("skipped" if int(node.get("layer", 0)) < frontier_layer else "locked"))
	var color := COLOR_COMPLETED if state == "completed" else (COLOR_AVAILABLE if state == "available" else (COLOR_SKIPPED if state == "skipped" else COLOR_LOCKED))
	var radius: float = NODE_RADIUS * zoom
	if state == "available":
		draw_circle(center, radius + (6.0 + sin(_pulse) * 3.0) * zoom, Color(accent, 0.14))
	if kind == "boss":
		draw_circle(center, radius + 7.0 * zoom, Color("#f6c85f"), false, 3.0 * zoom, true)
	elif kind == "elite":
		draw_circle(center, radius + 5.0 * zoom, Color("#b58cff"), false, 2.5 * zoom, true)
	elif kind == "recovery":
		draw_circle(center, radius + 5.0 * zoom, Color("#58e39b"), false, 2.5 * zoom, true)
	draw_circle(center, radius, Color(color, 0.95))
	var plan: Dictionary = node.get("plan", {})
	var challenge: Dictionary = node.get("challenge", {})
	var route_color := Color(String(challenge.get("route_color", plan.get("route_color", "#9b7cff"))))
	draw_circle(center, radius, Color.WHITE if state == "available" else route_color.darkened(0.18), false, 2.0 * zoom, true)
	var icon := "✓" if state == "completed" else ("—" if state == "skipped" else ("♥" if kind == "recovery" else String(challenge.get("icon", "●"))))
	var font := ThemeDB.fallback_font
	var font_size: int = maxi(14, roundi(20.0 * zoom))
	draw_string(font, center + Vector2(-radius, font_size * 0.36), icon, HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, font_size, Color("#07101a") if state != "locked" else Color("#8d93aa"))
	var route_label: String = String(challenge.get("route_label", plan.get("route_label", "")))
	var layer_label := "CHEFE" if kind == "boss" else ("FÔLEGO" if kind == "recovery" else (route_label if int(node.get("layer", 0)) == 0 else "%d" % (int(node.get("layer", 0)) + 1)))
	draw_string(font, center + Vector2(-44.0 * zoom, radius + 18.0 * zoom), layer_label, HORIZONTAL_ALIGNMENT_CENTER, 88.0 * zoom, maxi(10, roundi(11.0 * zoom)), Color("#e8eefc") if state != "locked" else Color("#6c7287"))

func _screen_position(node: Dictionary) -> Vector2:
	var value: Array = node.get("position", [0.0, 0.0])
	var world := Vector2(float(value[0]), float(value[1]))
	var canvas_world_size := WORLD_SIZE
	if size.y > size.x * 1.15:
		world = Vector2(world.y, world.x)
		canvas_world_size = Vector2(WORLD_SIZE.y, WORLD_SIZE.x)
	var fit: float = minf(size.x / canvas_world_size.x, size.y / canvas_world_size.y)
	var offset := (size - canvas_world_size * fit * zoom) * 0.5
	return offset + world * fit * zoom + pan

func _select_at(screen_position: Vector2) -> void:
	var nearest_id := ""
	var nearest_distance := INF
	for node_value: Variant in map_data.get("nodes", []):
		if not node_value is Dictionary:
			continue
		var node: Dictionary = node_value
		var node_id: String = String(node.get("id", ""))
		if not available.has(node_id):
			continue
		var distance: float = screen_position.distance_to(_screen_position(node))
		if distance <= HIT_RADIUS * maxf(1.0, zoom) and distance < nearest_distance:
			nearest_distance = distance
			nearest_id = node_id
	if not nearest_id.is_empty():
		node_selected.emit(nearest_id)

func _node(node_id: String) -> Dictionary:
	for node_value: Variant in map_data.get("nodes", []):
		if node_value is Dictionary and String(Dictionary(node_value).get("id", "")) == node_id:
			return node_value
	return {}

func _clamp_pan() -> void:
	pan.x = clampf(pan.x, -size.x * 0.45, size.x * 0.45)
	pan.y = clampf(pan.y, -size.y * 0.45, size.y * 0.45)
