class_name ClubActor
extends Node2D

@export var route_offsets: PackedVector2Array = PackedVector2Array()
@export_range(12.0, 80.0, 1.0) var movement_speed: float = 28.0
@export_range(0.0, 8.0, 0.1) var start_delay: float = 0.0
@export var body_color: Color = Color("#2f756d")
@export var accent_color: Color = Color("#d6ad52")
@export var is_visitor: bool = true
@export var required_facility: String = "arena"
@export var carries_cue: bool = false

@onready var body: Polygon2D = $Body
@onready var accent: Polygon2D = $Accent
@onready var cue: Line2D = $Cue

var _origin: Vector2
var _route_index: int = 0
var _route_tween: Tween

func _ready() -> void:
	add_to_group("club_actors")
	_origin = position
	body.color = body_color
	accent.color = accent_color
	cue.visible = carries_cue

func set_active(value: bool) -> void:
	visible = value
	if not value:
		if _route_tween != null and _route_tween.is_valid():
			_route_tween.kill()
		_route_tween = null
		return
	if route_offsets.size() > 1 and (_route_tween == null or not _route_tween.is_valid()):
		_start_route.call_deferred()

func _start_route() -> void:
	if start_delay > 0.0:
		_route_tween = create_tween()
		_route_tween.tween_interval(start_delay)
		_route_tween.tween_callback(_advance_route)
	else:
		_advance_route()

func _advance_route() -> void:
	if route_offsets.is_empty() or not is_inside_tree() or not visible:
		return
	_route_index = (_route_index + 1) % route_offsets.size()
	var target: Vector2 = _origin + route_offsets[_route_index]
	var duration: float = maxf(0.7, position.distance_to(target) / movement_speed)
	_route_tween = create_tween()
	_route_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_route_tween.tween_property(self, "position", target, duration)
	_route_tween.tween_interval(0.35)
	_route_tween.tween_callback(_advance_route)
