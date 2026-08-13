class_name AIDebugVisualizer
extends Node2D

var snapshot: Dictionary = {}
var enabled: bool = false

func update_snapshot(value: Dictionary) -> void:
	snapshot = value
	queue_redraw()

func _draw() -> void:
	if not enabled or not OS.is_debug_build():
		return
	var result: Dictionary = snapshot.get("result", {})
	var cue := Vector2.ZERO
	for ball: Variant in Array(snapshot.get("table", {}).get("balls", [])):
		if int(ball.get("number", -1)) == 0:
			cue = Vector2(ball.position)
			break
	var ghost := Vector2(result.get("ghost", cue))
	var pocket := Vector2(result.get("pocket", ghost))
	draw_dashed_line(cue, ghost, Color("70eaff"), 2.0, 8.0)
	draw_dashed_line(ghost, pocket, Color("ffd75c"), 2.0, 8.0)
	draw_circle(ghost, 12.0, Color(0.4, 0.9, 1.0, 0.18), false, 2.0)
	var bank := Vector2(result.get("bank_point", Vector2.ZERO))
	if bank != Vector2.ZERO:
		draw_circle(bank, 6.0, Color("ff7ad9"), false, 2.0)
