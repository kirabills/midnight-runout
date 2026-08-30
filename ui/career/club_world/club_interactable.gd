class_name ClubInteractable
extends Area2D

signal facility_pressed(facility_id: String)

@export var facility_id: String = "arena"

var _highlight_target: CanvasItem
var _highlight_visual: CanvasItem
var _hovered: bool = false
var _selected: bool = false

func _ready() -> void:
	add_to_group("club_interactables")
	input_pickable = true
	_highlight_target = get_parent() as CanvasItem
	_highlight_visual = get_parent().get_node_or_null("SelectionGlow") as CanvasItem
	if _highlight_visual != null:
		_highlight_visual.visible = false
	input_event.connect(_on_input_event)
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)

func set_selected(value: bool) -> void:
	_selected = value
	_refresh_highlight()

func _on_input_event(_viewport: Node, event: InputEvent, _shape_index: int) -> void:
	var activated: bool = false
	if event is InputEventMouseButton:
		var mouse_event: InputEventMouseButton = event
		activated = mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_LEFT
	elif event is InputEventScreenTouch:
		activated = (event as InputEventScreenTouch).pressed
	if activated:
		facility_pressed.emit(facility_id)

func _on_mouse_entered() -> void:
	_hovered = true
	_refresh_highlight()

func _on_mouse_exited() -> void:
	_hovered = false
	_refresh_highlight()

func _refresh_highlight() -> void:
	if _highlight_visual != null:
		_highlight_visual.visible = _selected or _hovered
		_highlight_visual.modulate = Color(0.38, 1.0, 0.82, 0.95) if _selected else Color(0.95, 0.76, 0.32, 0.72)
		return
	if _highlight_target == null:
		return
	if _selected:
		_highlight_target.self_modulate = Color(0.90, 1.06, 1.02, 1.0)
	elif _hovered:
		_highlight_target.self_modulate = Color(1.04, 1.03, 0.96, 1.0)
	else:
		_highlight_target.self_modulate = Color.WHITE
