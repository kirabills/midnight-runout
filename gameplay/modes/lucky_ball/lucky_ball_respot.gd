class_name LuckyBallRespot
extends RefCounted
## Gera posições determinísticas; a simulação valida colisores, caçapas e bolas.

static func candidates(table_size: Vector2, preferred: Vector2) -> Array[Vector2]:
	var result: Array[Vector2] = []
	_append_unique(result, preferred)
	var spacing := 30.0
	for ring in range(1, 8):
		for direction in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			_append_unique(result, preferred + direction * spacing * float(ring))
		for diagonal in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			_append_unique(result, preferred + diagonal * spacing * float(ring))
	for row in range(1, 5):
		for column in range(2, 9):
			_append_unique(result, Vector2(table_size.x * float(column) / 10.0, table_size.y * float(row) / 5.0))
	return result

static func _append_unique(result: Array[Vector2], position: Vector2) -> void:
	if not result.has(position):
		result.append(position)
