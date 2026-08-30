class_name CareerClubNpc
extends Control

var role := "player"
var body_color := Color("#36d8e8")
var helmet := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(18, 30)
	size = custom_minimum_size

func configure(npc_role: String, color: Color, is_worker: bool = false) -> void:
	role = npc_role
	body_color = color
	helmet = is_worker
	tooltip_text = role
	queue_redraw()

func start_route(points: Array[Vector2], duration: float = 4.0) -> void:
	if points.size() < 2:
		return
	position = points[0]
	var tween := create_tween().set_loops()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for index in range(1, points.size()):
		tween.tween_property(self, "position", points[index], duration / float(points.size() - 1))
	for index in range(points.size() - 2, -1, -1):
		tween.tween_property(self, "position", points[index], duration / float(points.size() - 1))

func _draw() -> void:
	var skin := Color("#d9a77e")
	draw_circle(Vector2(9, 6), 5.0, skin)
	if helmet:
		draw_arc(Vector2(9, 5), 6.0, PI, TAU, 12, Color("#f2c84b"), 3.0)
	draw_rect(Rect2(4, 11, 10, 12), body_color, true)
	draw_line(Vector2(5, 22), Vector2(3, 29), body_color.lightened(0.1), 3.0)
	draw_line(Vector2(13, 22), Vector2(15, 29), body_color.lightened(0.1), 3.0)
	draw_line(Vector2(4, 14), Vector2(0, 20), skin, 2.0)
	draw_line(Vector2(14, 14), Vector2(18, 20), skin, 2.0)
